import Darwin
import Foundation

/// iOS local token gateway (127.0.0.1:3011) inside the PacketTunnel
/// extension, plus the memory probe that decides whether it may stay.
///
/// This is the item-6 verification build: the listener only runs while
/// the tunnel process is alive and the app has written an enabled
/// `token-gateway.json` into the app group home. Software on the phone
/// keeps using the cloud address until the probe verdict passes on a
/// real device (see GATEWAY_PROBE.md); nothing here claims that pass.
///
/// Memory discipline for the ~50MB extension jetsam budget: loopback
/// BSD sockets, at most 4 concurrent requests, request bodies capped
/// at 8MB, upstream responses streamed chunk-by-chunk to the client
/// socket without buffering the whole body, and new requests refused
/// with 503 when available memory drops under the guard floor so the
/// VPN core keeps priority over the gateway.
enum TokenGatewayConstants {
    static let port: UInt16 = 3011
    static let virtualModel = "openhubs-auto"
    static let defaultCloudBaseURL = "https://ad3011.getopenhubs.com/v1"
    static let maxConcurrent = 4
    static let maxHeaderBytes = 64 * 1024
    static let maxBodyBytes = 8 * 1024 * 1024
    static let memoryGuardFloorMB = 6
    static let configFileName = "token-gateway.json"
    static let probeLogFileName = "gateway-probe.jsonl"
}

struct TokenGatewayConfig {
    var enabled = false
    var cloudKey = ""
    var selectedModel = ""
    var forceSelected = false
    var localKeys: [String: String] = [:]
    var knownModels: Set<String> = []
    var catalog: [(id: String, vendor: String)] = []
    var cloudBaseURL = TokenGatewayConstants.defaultCloudBaseURL

    static func load(from url: URL) -> TokenGatewayConfig? {
        guard
            let data = try? Data(contentsOf: url),
            let object = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any]
        else {
            return nil
        }
        var config = TokenGatewayConfig()
        config.enabled = (object["enabled"] as? NSNumber)?.boolValue ?? false
        config.cloudKey = (object["cloud_key"] as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        config.selectedModel = object["selected_model"] as? String ?? ""
        config.forceSelected =
            (object["force_selected"] as? NSNumber)?.boolValue ?? false
        if let keys = object["local_keys"] as? [String: Any] {
            for (software, key) in keys {
                if let key = key as? String, !key.isEmpty {
                    config.localKeys[software] = key
                }
            }
        }
        if let known = object["known_models"] as? [Any] {
            config.knownModels = Set(known.compactMap { $0 as? String })
        }
        if let catalog = object["catalog"] as? [[String: Any]] {
            config.catalog = catalog.compactMap { entry in
                guard let id = entry["id"] as? String, !id.isEmpty else {
                    return nil
                }
                return (id: id, vendor: entry["vendor"] as? String ?? "")
            }
        }
        if let base = object["cloud_base_url"] as? String, !base.isEmpty {
            config.cloudBaseURL = base
        }
        return config
    }

    func softwareId(forToken token: String) -> String? {
        if token.isEmpty { return nil }
        for (software, key) in localKeys where key == token {
            return software
        }
        return nil
    }

    /// Mirrors resolveGatewayModel in token_gateway_models.dart.
    func resolveModel(requested: String?) -> String {
        let pick = selectedModel.trimmingCharacters(in: .whitespaces)
        let ask = (requested ?? "").trimmingCharacters(in: .whitespaces)
        if pick.isEmpty { return ask }
        if forceSelected { return pick }
        if ask.isEmpty || ask == TokenGatewayConstants.virtualModel {
            return pick
        }
        if knownModels.contains(ask) { return ask }
        return pick
    }
}

/// Samples extension memory and appends JSONL evidence to the app
/// group so a jetsam kill or a long-background run still leaves the
/// peak footprint, the lowest available memory and the uptime behind.
final class GatewayProbe {
    private let home: URL
    private let lock = NSLock()
    private var timer: DispatchSourceTimer?
    private var startedAt: Date?
    private var peakFootprintMB = 0.0
    private var minAvailableMB = Double.greatestFiniteMagnitude
    private var samples = 0
    private var requests = 0
    private var streamOk = 0
    private var streamFail = 0
    private var guardRejections = 0
    private var lastError = ""
    var onTick: (() -> Void)?

    init(home: URL) {
        self.home = home
    }

    static func footprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<task_vm_info_data_t>.size
                / MemoryLayout<integer_t>.size
        )
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(
                to: integer_t.self,
                capacity: Int(count)
            ) { rebound in
                task_info(
                    mach_task_self_,
                    task_flavor_t(TASK_VM_INFO),
                    rebound,
                    &count
                )
            }
        }
        if result == KERN_SUCCESS, info.phys_footprint > 0 {
            return Double(info.phys_footprint) / (1024 * 1024)
        }
        return Double(info.resident_size) / (1024 * 1024)
    }

    static func availableMB() -> Double {
        Double(os_proc_available_memory()) / (1024 * 1024)
    }

    func start() {
        lock.lock()
        if startedAt == nil {
            startedAt = Date()
        }
        lock.unlock()
        sample(event: "probe_start")
        let timer = DispatchSource.makeTimerSource(
            queue: DispatchQueue.global(qos: .utility)
        )
        timer.schedule(deadline: .now() + 5, repeating: 5)
        timer.setEventHandler { [weak self] in
            guard let self = self else { return }
            self.sample(event: nil)
            self.onTick?()
        }
        timer.resume()
        lock.lock()
        self.timer = timer
        lock.unlock()
    }

    func stop(reason: String) {
        lock.lock()
        let timer = self.timer
        self.timer = nil
        lock.unlock()
        timer?.cancel()
        sample(event: "probe_stop:\(reason)")
    }

    func resetStats() {
        lock.lock()
        peakFootprintMB = 0
        minAvailableMB = Double.greatestFiniteMagnitude
        samples = 0
        requests = 0
        streamOk = 0
        streamFail = 0
        guardRejections = 0
        lastError = ""
        startedAt = Date()
        lock.unlock()
        sample(event: "probe_reset")
    }

    func recordRequest(stream: Bool, ok: Bool, error: String = "") {
        lock.lock()
        requests += 1
        if stream {
            if ok {
                streamOk += 1
            } else {
                streamFail += 1
            }
        }
        if !error.isEmpty {
            lastError = error
        }
        lock.unlock()
    }

    func recordGuardRejection() {
        lock.lock()
        guardRejections += 1
        lock.unlock()
        sample(event: "memory_guard_reject")
    }

    @discardableResult
    func sample(event: String?) -> (footprintMB: Double, availableMB: Double) {
        let footprint = GatewayProbe.footprintMB()
        let available = GatewayProbe.availableMB()
        lock.lock()
        samples += 1
        let newPeak = footprint > peakFootprintMB
        if newPeak {
            peakFootprintMB = footprint
        }
        if available < minAvailableMB {
            minAvailableMB = available
        }
        let shouldLog = event != nil || newPeak || samples % 6 == 0
        let snapshot = statusLocked(
            footprintMB: footprint,
            availableMB: available
        )
        lock.unlock()
        if shouldLog {
            var fields = snapshot
            fields["event"] = event ?? (newPeak ? "peak" : "heartbeat")
            appendLog(fields)
        }
        return (footprint, available)
    }

    func status() -> [String: Any] {
        lock.lock()
        defer { lock.unlock() }
        return statusLocked(
            footprintMB: GatewayProbe.footprintMB(),
            availableMB: GatewayProbe.availableMB()
        )
    }

    private func statusLocked(
        footprintMB: Double,
        availableMB: Double
    ) -> [String: Any] {
        let uptime = startedAt.map { Date().timeIntervalSince($0) } ?? 0
        return [
            "ts": ISO8601DateFormatter().string(from: Date()),
            "uptime_sec": Int(uptime),
            "footprint_mb": (footprintMB * 10).rounded() / 10,
            "peak_footprint_mb": (peakFootprintMB * 10).rounded() / 10,
            "available_mb": (availableMB * 10).rounded() / 10,
            "min_available_mb": minAvailableMB == .greatestFiniteMagnitude
                ? -1
                : (minAvailableMB * 10).rounded() / 10,
            "samples": samples,
            "requests": requests,
            "stream_ok": streamOk,
            "stream_fail": streamFail,
            "guard_rejections": guardRejections,
            "last_error": lastError,
        ]
    }

    private func appendLog(_ fields: [String: Any]) {
        guard
            let data = try? JSONSerialization.data(withJSONObject: fields),
            var line = String(data: data, encoding: .utf8)
        else {
            return
        }
        line += "\n"
        let file = home.appendingPathComponent(
            TokenGatewayConstants.probeLogFileName
        )
        lock.lock()
        defer { lock.unlock() }
        let size = (try? FileManager.default.attributesOfItem(
            atPath: file.path
        )[.size] as? NSNumber)?.intValue ?? 0
        if size > 512 * 1024 {
            let rotated = home.appendingPathComponent(
                TokenGatewayConstants.probeLogFileName + ".1"
            )
            try? FileManager.default.removeItem(at: rotated)
            try? FileManager.default.moveItem(at: file, to: rotated)
        }
        if let handle = try? FileHandle(forWritingTo: file) {
            handle.seekToEndOfFile()
            handle.write(Data(line.utf8))
            try? handle.close()
        } else {
            try? Data(line.utf8).write(to: file)
        }
    }
}

final class TokenGatewayServer {
    private let home: URL
    let probe: GatewayProbe
    private let lock = NSLock()
    private var config = TokenGatewayConfig()
    private var configModified: Date?
    private var listenFd: Int32 = -1
    private var clientFds: Set<Int32> = []
    private var inFlight = 0
    private var lastStartError = ""

    init(home: URL) {
        self.home = home
        self.probe = GatewayProbe(home: home)
        probe.onTick = { [weak self] in
            self?.reloadConfigIfChanged()
        }
    }

    var running: Bool {
        lock.lock()
        defer { lock.unlock() }
        return listenFd >= 0
    }

    /// Starts the probe and, when the app enabled it, the listener.
    /// Safe to call on every tunnel start and config reload.
    func start() {
        probe.start()
        reloadConfig(force: true)
    }

    func stop(reason: String) {
        stopListener()
        probe.stop(reason: reason)
    }

    func reloadConfigIfChanged() {
        let file = home.appendingPathComponent(
            TokenGatewayConstants.configFileName
        )
        let modified = (try? FileManager.default.attributesOfItem(
            atPath: file.path
        )[.modificationDate] as? Date) ?? nil
        lock.lock()
        let changed = modified != configModified
        lock.unlock()
        if changed {
            reloadConfig(force: false)
        }
    }

    func reloadConfig(force: Bool) {
        let file = home.appendingPathComponent(
            TokenGatewayConstants.configFileName
        )
        let loaded = TokenGatewayConfig.load(from: file)
        let modified = (try? FileManager.default.attributesOfItem(
            atPath: file.path
        )[.modificationDate] as? Date) ?? nil
        lock.lock()
        config = loaded ?? TokenGatewayConfig()
        configModified = modified
        let enabled = config.enabled
        let isRunning = listenFd >= 0
        lock.unlock()
        if enabled && !isRunning {
            startListener()
        } else if !enabled && isRunning {
            stopListener()
        }
        if force || enabled {
            probe.sample(
                event: "config_reload enabled=\(enabled) running=\(running)"
            )
        }
    }

    func status() -> [String: Any] {
        lock.lock()
        let snapshot: [String: Any] = [
            "running": listenFd >= 0,
            "port": Int(TokenGatewayConstants.port),
            "enabled": config.enabled,
            "selected_model": config.selectedModel,
            "has_cloud_key": !config.cloudKey.isEmpty,
            "local_keys": config.localKeys.count,
            "in_flight": inFlight,
            "last_start_error": lastStartError,
        ]
        lock.unlock()
        var result = snapshot
        result["probe"] = probe.status()
        return result
    }

    private func startListener() {
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        if fd < 0 {
            recordStartError("socket failed errno \(errno)")
            return
        }
        var reuse: Int32 = 1
        setsockopt(
            fd,
            SOL_SOCKET,
            SO_REUSEADDR,
            &reuse,
            socklen_t(MemoryLayout<Int32>.size)
        )
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = TokenGatewayConstants.port.bigEndian
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        let bound = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        if bound != 0 || listen(fd, 16) != 0 {
            recordStartError("bind/listen 127.0.0.1:3011 failed errno \(errno)")
            close(fd)
            return
        }
        lock.lock()
        listenFd = fd
        lastStartError = ""
        lock.unlock()
        probe.sample(event: "gateway_listening 127.0.0.1:3011")
        DispatchQueue.global(qos: .utility).async { [weak self] in
            self?.acceptLoop(fd: fd)
        }
    }

    private func recordStartError(_ message: String) {
        lock.lock()
        lastStartError = message
        lock.unlock()
        probe.sample(event: "gateway_start_error \(message)")
    }

    private func stopListener() {
        lock.lock()
        let fd = listenFd
        listenFd = -1
        let clients = clientFds
        clientFds = []
        lock.unlock()
        if fd >= 0 {
            shutdown(fd, SHUT_RDWR)
            close(fd)
        }
        for client in clients {
            shutdown(client, SHUT_RDWR)
            close(client)
        }
    }

    private func acceptLoop(fd: Int32) {
        while true {
            let client = accept(fd, nil, nil)
            if client < 0 {
                lock.lock()
                let stillListening = listenFd == fd
                lock.unlock()
                if !stillListening {
                    return
                }
                continue
            }
            var noSigPipe: Int32 = 1
            setsockopt(
                client,
                SOL_SOCKET,
                SO_NOSIGPIPE,
                &noSigPipe,
                socklen_t(MemoryLayout<Int32>.size)
            )
            var timeout = timeval(tv_sec: 60, tv_usec: 0)
            setsockopt(
                client,
                SOL_SOCKET,
                SO_RCVTIMEO,
                &timeout,
                socklen_t(MemoryLayout<timeval>.size)
            )
            setsockopt(
                client,
                SOL_SOCKET,
                SO_SNDTIMEO,
                &timeout,
                socklen_t(MemoryLayout<timeval>.size)
            )
            lock.lock()
            clientFds.insert(client)
            let full = inFlight >= TokenGatewayConstants.maxConcurrent
            if !full {
                inFlight += 1
            }
            lock.unlock()
            if full {
                sendJSON(
                    fd: client,
                    status: 429,
                    body: errorBody(
                        "本地网关并发已满，请稍后重试",
                        code: "rate_limit_exceeded"
                    )
                )
                finishClient(client, counted: false)
                continue
            }
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self = self else {
                    close(client)
                    return
                }
                self.handle(client: client)
                self.finishClient(client, counted: true)
            }
        }
    }

    private func finishClient(_ fd: Int32, counted: Bool) {
        lock.lock()
        let owned = clientFds.remove(fd) != nil
        if counted && inFlight > 0 {
            inFlight -= 1
        }
        lock.unlock()
        // stopListener may already have closed this descriptor; closing
        // again could hit a reused fd belonging to a new socket.
        if owned {
            shutdown(fd, SHUT_RDWR)
            close(fd)
        }
    }

    private func currentConfig() -> TokenGatewayConfig {
        lock.lock()
        defer { lock.unlock() }
        return config
    }

    private func handle(client fd: Int32) {
        guard let request = readRequest(fd: fd) else {
            return
        }
        let config = currentConfig()
        let path = request.path
        if path == "/health" || path == "/" {
            var body = status()
            body["status"] = "ok"
            body["service"] = "openhubs-token-gateway-ios"
            body["selected_model"] = config.selectedModel
            sendJSON(fd: fd, status: 200, body: body)
            return
        }
        let token = bearerToken(from: request.headers)
        guard let softwareId = config.softwareId(forToken: token) else {
            sendJSON(
                fd: fd,
                status: 401,
                body: errorBody(
                    "本地虚拟密钥无效，请在 OpenHubs 接入AI页重新配置",
                    code: "invalid_api_key"
                )
            )
            return
        }
        if request.method == "GET" && path == "/v1/models" {
            var data: [[String: Any]] = [[
                "id": TokenGatewayConstants.virtualModel,
                "object": "model",
                "owned_by": "openhubs",
                "selected_model": config.selectedModel,
            ]]
            for model in config.catalog {
                data.append([
                    "id": model.id,
                    "object": "model",
                    "owned_by": model.vendor,
                ])
            }
            sendJSON(
                fd: fd,
                status: 200,
                body: ["object": "list", "data": data]
            )
            probe.recordRequest(stream: false, ok: true)
            return
        }
        let passthrough: Set<String> = [
            "/v1/chat/completions",
            "/v1/responses",
            "/v1/embeddings",
            "/v1/images/generations",
            "/v1/messages",
        ]
        let isGemini = path.hasPrefix("/v1beta/models/")
        guard
            request.method == "POST",
            passthrough.contains(path) || isGemini
        else {
            sendJSON(
                fd: fd,
                status: 404,
                body: errorBody("不支持的路径：\(path)", code: "not_found")
            )
            return
        }
        proxy(
            fd: fd,
            request: request,
            config: config,
            softwareId: softwareId,
            isGemini: isGemini
        )
    }

    private func proxy(
        fd: Int32,
        request: GatewayRequest,
        config: TokenGatewayConfig,
        softwareId: String,
        isGemini: Bool
    ) {
        let available = GatewayProbe.availableMB()
        if available < Double(TokenGatewayConstants.memoryGuardFloorMB) {
            probe.recordGuardRejection()
            sendJSON(
                fd: fd,
                status: 503,
                body: errorBody(
                    "本地网关内存保护中（可用 \(Int(available))MB），请稍后重试",
                    code: "gateway_memory_guard"
                )
            )
            return
        }
        var bodyObject: [String: Any] = [:]
        if !request.body.isEmpty {
            guard
                let parsed = try? JSONSerialization.jsonObject(
                    with: request.body
                ) as? [String: Any]
            else {
                sendJSON(
                    fd: fd,
                    status: 400,
                    body: errorBody(
                        "请求体不是有效 JSON",
                        code: "invalid_request"
                    )
                )
                return
            }
            bodyObject = parsed
        }
        let resolved = config.resolveModel(
            requested: bodyObject["model"] as? String
        )
        if resolved.isEmpty {
            sendJSON(
                fd: fd,
                status: 400,
                body: errorBody(
                    "尚未在 OpenHubs 接入AI页选定模型",
                    code: "no_model_selected"
                )
            )
            return
        }
        if config.cloudKey.isEmpty {
            sendJSON(
                fd: fd,
                status: 503,
                body: errorBody(
                    "尚未登录或无可用 AI 虚拟密钥，请打开 OpenHubs 接入AI页完成配置",
                    code: "no_cloud_key"
                )
            )
            return
        }
        bodyObject["model"] = resolved
        let isStream = (bodyObject["stream"] as? NSNumber)?.boolValue ?? false
        var upstreamPath = request.path
        if isGemini {
            upstreamPath = geminiPath(request.path, model: resolved)
        }
        var root = config.cloudBaseURL
        if root.hasSuffix("/v1") {
            root = String(root.dropLast(3))
        }
        var urlText = root + upstreamPath
        if !request.query.isEmpty {
            urlText += "?" + request.query
        }
        guard let url = URL(string: urlText) else {
            sendJSON(
                fd: fd,
                status: 502,
                body: errorBody("云网关地址无效", code: "gateway_error")
            )
            return
        }
        guard
            let payload = try? JSONSerialization.data(
                withJSONObject: bodyObject
            )
        else {
            sendJSON(
                fd: fd,
                status: 400,
                body: errorBody("请求体不是有效 JSON", code: "invalid_request")
            )
            return
        }
        var upstream = URLRequest(url: url)
        upstream.httpMethod = "POST"
        upstream.httpBody = payload
        upstream.setValue("application/json", forHTTPHeaderField: "Content-Type")
        upstream.setValue(
            "Bearer \(config.cloudKey)",
            forHTTPHeaderField: "Authorization"
        )
        upstream.setValue(config.cloudKey, forHTTPHeaderField: "X-Api-Key")
        upstream.setValue(
            "token-gateway-ios",
            forHTTPHeaderField: "X-Openhubs-Source"
        )
        upstream.setValue(
            softwareId,
            forHTTPHeaderField: "X-Openhubs-Software"
        )
        if let version = request.headers["anthropic-version"] {
            upstream.setValue(version, forHTTPHeaderField: "Anthropic-Version")
        }
        let started = Date()
        probe.sample(event: "request_start model=\(resolved) stream=\(isStream)")
        let relay = StreamRelay(fd: fd, model: resolved)
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.timeoutIntervalForRequest = 120
        sessionConfig.timeoutIntervalForResource = 900
        sessionConfig.waitsForConnectivity = false
        sessionConfig.httpMaximumConnectionsPerHost = 4
        sessionConfig.urlCache = nil
        let session = URLSession(
            configuration: sessionConfig,
            delegate: relay,
            delegateQueue: nil
        )
        let task = session.dataTask(with: upstream)
        task.resume()
        let finished = relay.wait(timeout: 900)
        session.invalidateAndCancel()
        let durationMs = Int(Date().timeIntervalSince(started) * 1000)
        let ok = finished && relay.statusCode >= 200
            && relay.statusCode < 300 && relay.errorMessage.isEmpty
        probe.recordRequest(
            stream: isStream,
            ok: ok,
            error: relay.errorMessage
        )
        probe.sample(
            event: "request_done model=\(resolved) stream=\(isStream) "
                + "status=\(relay.statusCode) bytes=\(relay.bytes) "
                + "ttfb_ms=\(relay.firstByteMs) duration_ms=\(durationMs) "
                + "ok=\(ok) \(relay.errorMessage)"
        )
        if !relay.wroteHead {
            sendJSON(
                fd: fd,
                status: 502,
                body: errorBody(
                    "无法连接云网关 ad3011：\(relay.errorMessage)",
                    code: "upstream_unreachable"
                )
            )
        }
    }

    private func geminiPath(_ path: String, model: String) -> String {
        let prefix = "/v1beta/models/"
        let rest = String(path.dropFirst(prefix.count))
        if let colon = rest.firstIndex(of: ":") {
            return prefix + model + String(rest[colon...])
        }
        return prefix + model
    }

    private func bearerToken(from headers: [String: String]) -> String {
        let raw = headers["authorization"] ?? headers["x-api-key"] ?? ""
        if raw.lowercased().hasPrefix("bearer ") {
            return String(raw.dropFirst(7))
                .trimmingCharacters(in: .whitespaces)
        }
        return raw.trimmingCharacters(in: .whitespaces)
    }

    private func errorBody(_ message: String, code: String) -> [String: Any] {
        ["error": ["message": message, "type": code, "code": code]]
    }

    // MARK: - HTTP wire

    struct GatewayRequest {
        var method: String
        var path: String
        var query: String
        var headers: [String: String]
        var body: Data
    }

    private func readRequest(fd: Int32) -> GatewayRequest? {
        var buffer = Data()
        let headerEnd = Data("\r\n\r\n".utf8)
        while buffer.range(of: headerEnd) == nil {
            if buffer.count > TokenGatewayConstants.maxHeaderBytes {
                sendJSON(
                    fd: fd,
                    status: 431,
                    body: errorBody("请求头过大", code: "invalid_request")
                )
                return nil
            }
            guard let chunk = recvChunk(fd: fd, capacity: 8192) else {
                return nil
            }
            buffer.append(chunk)
        }
        guard let split = buffer.range(of: headerEnd) else { return nil }
        let headData = buffer.subdata(in: 0..<split.lowerBound)
        var rest = buffer.subdata(in: split.upperBound..<buffer.count)
        guard let head = String(data: headData, encoding: .utf8) else {
            return nil
        }
        let lines = head.components(separatedBy: "\r\n")
        guard let first = lines.first else { return nil }
        let parts = first.split(separator: " ")
        guard parts.count >= 2 else { return nil }
        let method = String(parts[0]).uppercased()
        let target = String(parts[1])
        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let name = String(line[..<colon]).lowercased()
                .trimmingCharacters(in: .whitespaces)
            let value = String(line[line.index(after: colon)...])
                .trimmingCharacters(in: .whitespaces)
            headers[name] = value
        }
        if (headers["expect"] ?? "").lowercased() == "100-continue" {
            _ = sendAll(fd: fd, data: Data("HTTP/1.1 100 Continue\r\n\r\n".utf8))
        }
        var body = Data()
        if (headers["transfer-encoding"] ?? "")
            .lowercased().contains("chunked")
        {
            guard let decoded = readChunked(fd: fd, initial: &rest) else {
                return nil
            }
            body = decoded
        } else if let lengthText = headers["content-length"],
            let length = Int(lengthText), length > 0
        {
            if length > TokenGatewayConstants.maxBodyBytes {
                sendJSON(
                    fd: fd,
                    status: 413,
                    body: errorBody("请求体过大", code: "invalid_request")
                )
                return nil
            }
            body = rest
            while body.count < length {
                guard
                    let chunk = recvChunk(
                        fd: fd,
                        capacity: min(65536, length - body.count)
                    )
                else {
                    return nil
                }
                body.append(chunk)
            }
            body = body.prefix(length)
        }
        var path = target
        var query = ""
        if let question = target.firstIndex(of: "?") {
            path = String(target[..<question])
            query = String(target[target.index(after: question)...])
        }
        return GatewayRequest(
            method: method,
            path: path,
            query: query,
            headers: headers,
            body: body
        )
    }

    private func readChunked(fd: Int32, initial: inout Data) -> Data? {
        var buffer = initial
        var body = Data()
        while true {
            while buffer.range(of: Data("\r\n".utf8)) == nil {
                guard let chunk = recvChunk(fd: fd, capacity: 8192) else {
                    return nil
                }
                buffer.append(chunk)
                if buffer.count > TokenGatewayConstants.maxHeaderBytes {
                    return nil
                }
            }
            guard let lineEnd = buffer.range(of: Data("\r\n".utf8)) else {
                return nil
            }
            let sizeText = String(
                data: buffer.subdata(in: 0..<lineEnd.lowerBound),
                encoding: .utf8
            ) ?? ""
            let sizeField = sizeText.split(separator: ";").first ?? ""
            guard let size = Int(sizeField, radix: 16) else { return nil }
            buffer = buffer.subdata(in: lineEnd.upperBound..<buffer.count)
            if size == 0 {
                return body
            }
            if body.count + size > TokenGatewayConstants.maxBodyBytes {
                sendJSON(
                    fd: fd,
                    status: 413,
                    body: errorBody("请求体过大", code: "invalid_request")
                )
                return nil
            }
            while buffer.count < size + 2 {
                guard let chunk = recvChunk(fd: fd, capacity: 65536) else {
                    return nil
                }
                buffer.append(chunk)
            }
            body.append(buffer.prefix(size))
            buffer = buffer.subdata(in: (size + 2)..<buffer.count)
        }
    }

    private func recvChunk(fd: Int32, capacity: Int) -> Data? {
        var bytes = [UInt8](repeating: 0, count: capacity)
        let received = recv(fd, &bytes, capacity, 0)
        if received <= 0 {
            return nil
        }
        return Data(bytes[0..<received])
    }

    @discardableResult
    func sendAll(fd: Int32, data: Data) -> Bool {
        var sent = 0
        return data.withUnsafeBytes { raw -> Bool in
            guard let base = raw.baseAddress else { return false }
            while sent < data.count {
                let written = send(
                    fd,
                    base.advanced(by: sent),
                    data.count - sent,
                    0
                )
                if written <= 0 {
                    return false
                }
                sent += written
            }
            return true
        }
    }

    private func sendJSON(fd: Int32, status: Int, body: [String: Any]) {
        let payload = (try? JSONSerialization.data(withJSONObject: body))
            ?? Data("{}".utf8)
        let head = "HTTP/1.1 \(status) \(reasonPhrase(status))\r\n"
            + "Content-Type: application/json\r\n"
            + "Content-Length: \(payload.count)\r\n"
            + "Connection: close\r\n\r\n"
        _ = sendAll(fd: fd, data: Data(head.utf8))
        _ = sendAll(fd: fd, data: payload)
    }

    private func reasonPhrase(_ status: Int) -> String {
        switch status {
        case 200: return "OK"
        case 400: return "Bad Request"
        case 401: return "Unauthorized"
        case 404: return "Not Found"
        case 413: return "Payload Too Large"
        case 429: return "Too Many Requests"
        case 431: return "Request Header Fields Too Large"
        case 502: return "Bad Gateway"
        case 503: return "Service Unavailable"
        default: return "Status"
        }
    }
}

/// Streams the upstream response to the client socket chunk by chunk;
/// the whole body is never held in memory.
private final class StreamRelay: NSObject, URLSessionDataDelegate {
    private let fd: Int32
    private let model: String
    private let done = DispatchSemaphore(value: 0)
    private let started = Date()
    private(set) var wroteHead = false
    private(set) var statusCode = 0
    private(set) var bytes = 0
    private(set) var firstByteMs = -1
    private(set) var errorMessage = ""
    private var sendFailed = false

    init(fd: Int32, model: String) {
        self.fd = fd
        self.model = model
    }

    func wait(timeout: TimeInterval) -> Bool {
        done.wait(timeout: .now() + timeout) == .success
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        let http = response as? HTTPURLResponse
        statusCode = http?.statusCode ?? 502
        let contentType = http?.value(forHTTPHeaderField: "Content-Type")
            ?? "application/json"
        let head = "HTTP/1.1 \(statusCode) Status\r\n"
            + "Content-Type: \(contentType)\r\n"
            + "X-Openhubs-Model: \(model)\r\n"
            + "Transfer-Encoding: chunked\r\n"
            + "Connection: close\r\n\r\n"
        wroteHead = sendRaw(Data(head.utf8))
        if !wroteHead {
            sendFailed = true
            completionHandler(.cancel)
            return
        }
        completionHandler(.allow)
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive data: Data
    ) {
        if firstByteMs < 0 {
            firstByteMs = Int(Date().timeIntervalSince(started) * 1000)
        }
        bytes += data.count
        if sendFailed {
            return
        }
        let sizeLine = String(data.count, radix: 16) + "\r\n"
        if !sendRaw(Data(sizeLine.utf8))
            || !sendRaw(data)
            || !sendRaw(Data("\r\n".utf8))
        {
            sendFailed = true
            dataTask.cancel()
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        if let error = error, !sendFailed {
            errorMessage = error.localizedDescription
        }
        if sendFailed && errorMessage.isEmpty {
            errorMessage = "client disconnected"
        }
        if wroteHead {
            _ = sendRaw(Data("0\r\n\r\n".utf8))
        }
        done.signal()
    }

    private func sendRaw(_ data: Data) -> Bool {
        var sent = 0
        return data.withUnsafeBytes { raw -> Bool in
            guard let base = raw.baseAddress else { return false }
            while sent < data.count {
                let written = send(
                    fd,
                    base.advanced(by: sent),
                    data.count - sent,
                    0
                )
                if written <= 0 {
                    return false
                }
                sent += written
            }
            return true
        }
    }
}
