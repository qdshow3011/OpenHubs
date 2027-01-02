import Darwin
import Foundation
import NetworkExtension

/// Packet tunnel provider for OpenHubs.
///
/// The Go core runs in this extension. It reads its home directory from
/// the shared app group (`group.io.shtong.app`, `home/` inside it), where
/// the app persists `setup-params.json` with the last init/setup params;
/// `config.yaml` there is written by the core itself. The tunnel starts
/// without capturing traffic (no included routes, no DNS) so the app can
/// reach the core before the user turns the proxy on; the app flips
/// capture with a `setCapture` provider message. Without the `Mobile`
/// framework the provider fails closed with an explicit error.
///
/// The utun file descriptor is found by scanning the extension's
/// descriptors for the `com.apple.net.utun_control` socket (the
/// WireGuard production approach): the older `packetFlow`
/// `socket.fileDescriptor` key path returns nil on iOS 16+. The
/// descriptor is dup'd because the system owns the original.
final class PacketTunnelProvider: NEPacketTunnelProvider {
    private static let appGroupIdentifier = "group.io.shtong.app"
    private static let ipv4Address = "198.18.0.1"
    private static let ipv4SubnetMask = "255.255.255.252"
    private static let ipv4Dns = "198.18.0.2"
    // No IPv6 in the tunnel: the core runs with IPv6 disabled on iOS
    // (guardGeoRules/withPlatformLimits force raw.IPv6 and DNS.IPv6
    // off for the extension memory budget), so capturing the IPv6
    // default route only blackholes v6 traffic -- HTTPDNS answers,
    // cached AAAA and literal v6 from other apps stall until timeout
    // while the same apps work with the VPN off. Android likewise
    // only adds v6 routes when its (default-off) IPv6 setting is on.
    // Leaving v6 out lets it use the native network directly, which
    // in smart routing is the domestic-direct path those apps want;
    // the trade-off is v6 bypassing the node in global mode, which
    // is still better than capturing and dropping it.
    private static let mtu = 1500
    private static let maxBufferedEvents = 512

    private let eventLock = NSLock()
    private var bufferedEvents: [String] = []
    private var tokenGateway: TokenGatewayServer?

    private var groupHome: URL? {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier:
                PacketTunnelProvider.appGroupIdentifier
        )?.appendingPathComponent("home", isDirectory: true)
    }

    private func failure(_ message: String) -> NSError {
        recordError(message)
        return NSError(
            domain: "io.shtong.app.PacketTunnel",
            code: -1,
            userInfo: [NSLocalizedDescriptionKey: message]
        )
    }

    /// A failed setup/start leaves the Go core half-initialized;
    /// exiting after reporting keeps the next start clean instead of
    /// reusing a zombie extension process.
    private func failAndExit(
        _ message: String,
        finish: @escaping (Error?) -> Void
    ) {
        finish(failure(message))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            exit(EXIT_FAILURE)
        }
    }

    /// startVPNTunnel only reports a status change to the app, so the
    /// provider leaves its start failure in the app group for
    /// CoreChannel to read and show in the UI banner.
    /// Available memory before jetsam kills the extension; the stage
    /// note carries it so a killed setup still reports how close it was.
    private func stageNote(_ stage: String) -> String {
        let available = os_proc_available_memory() / (1024 * 1024)
        // Memory first: the app banner truncates long messages, and
        // the figures are the evidence that must survive truncation.
        return "stage: \(stage) | mem \(available)MB"
    }

    private func recordError(_ message: String) {
        guard let home = groupHome else { return }
        try? FileManager.default.createDirectory(
            at: home,
            withIntermediateDirectories: true
        )
        let stamped = message + " | "
            + ISO8601DateFormatter().string(from: Date())
        try? Data(stamped.utf8).write(
            to: home.appendingPathComponent("tunnel-error.txt")
        )
    }

    private func clearRecordedError() {
        guard let home = groupHome else { return }
        try? FileManager.default.removeItem(
            at: home.appendingPathComponent("tunnel-error.txt")
        )
    }

    override func startTunnel(
        options: [String: NSObject]?,
        completionHandler: @escaping (Error?) -> Void
    ) {
        recordError(stageNote("startTunnel entered"))
        guard CoreBridge.isAvailable else {
            completionHandler(failure(CoreBridge.unavailableMessage))
            return
        }
        guard let home = groupHome else {
            completionHandler(
                failure(
                    "app group container is unavailable; check the "
                        + "group.io.shtong.app entitlement"
                )
            )
            return
        }
        do {
            try FileManager.default.createDirectory(
                at: home,
                withIntermediateDirectories: true
            )
            let config = home.appendingPathComponent("config.yaml")
            if !FileManager.default.fileExists(atPath: config.path) {
                try Data().write(to: config)
            }
        } catch {
            recordError("prepare app group home failed: \(error)")
            completionHandler(error)
            return
        }
        let params = setupParams(home: home)
        CoreBridge.setEventListener { [weak self] data in
            self?.bufferEvent(data)
        }
        setTunnelNetworkSettings(settings(capture: false)) { [weak self] error in
            guard let self = self else { return }
            if let error = error {
                self.recordError(
                    "setTunnelNetworkSettings failed: \(error)"
                )
                completionHandler(error)
                return
            }
            self.recordError(self.stageNote("tunnel settings applied"))
            let configSize = (try? FileManager.default.attributesOfItem(
                atPath: home.appendingPathComponent("config.yaml").path
            )[.size] as? NSNumber)?.intValue ?? -1
            let paramsSize = (try? FileManager.default.attributesOfItem(
                atPath: home.appendingPathComponent("setup-params.json").path
            )[.size] as? NSNumber)?.intValue ?? -1
            let ruleSetNames = ["geosite-cn.mrs", "geoip-cn.mrs"]
            let geoState = ruleSetNames.map { name in
                let path = home.appendingPathComponent("ruleset")
                    .appendingPathComponent(name).path
                let size = (try? FileManager.default.attributesOfItem(
                    atPath: path
                )[.size] as? NSNumber)?.intValue ?? -1
                return "\(name)=\(size)"
            }.joined(separator: " ")
            self.recordError(
                self.stageNote(
                    "core setup starting | cfg \(configSize)B "
                        + "params \(paramsSize)B | \(geoState)"
                )
            )
            var finished = false
            let finish: (Error?) -> Void = { error in
                DispatchQueue.main.async {
                    if finished { return }
                    finished = true
                    completionHandler(error)
                }
            }
            // A setup that never answers must fail the tunnel with the
            // stage note instead of leaving it in connecting until the
            // app times out; if the extension is killed first, the last
            // stage note with its available memory is what survives.
            DispatchQueue.global().asyncAfter(deadline: .now() + 25) {
                [weak self] in
                guard let self = self, !finished else { return }
                self.recordError(
                    self.stageNote("core setup timed out after 25s")
                )
                finish(
                    self.failure(
                        "core setup timed out after 25s; "
                            + self.stageNote("last stage")
                    )
                )
            }
            self.setupCore(params: params) { message in
                DispatchQueue.main.async {
                    if !message.isEmpty {
                        self.failAndExit(message, finish: finish)
                        return
                    }
                    self.recordError(self.stageNote("core setup done"))
                    self.startCoreTun(finish: finish)
                }
            }
        }
    }

    /// Phase 1: initialize the core and apply the config. No TUN yet.
    private func setupCore(
        params: (initParams: String, setupParams: String),
        completion: @escaping (String) -> Void
    ) {
        CoreBridge.quickSetup(
            initParams: params.initParams,
            setupParams: params.setupParams,
            completion: completion
        )
    }

    /// Phase 2: hand the utun descriptor to the core (gvisor stack).
    private func startCoreTun(
        finish: @escaping (Error?) -> Void,
        attempt: Int = 0
    ) {
        guard let fd = tunFileDescriptor() else {
            if attempt < 10 {
                DispatchQueue.main.asyncAfter(
                    deadline: .now() + 0.3
                ) { [weak self] in
                    self?.startCoreTun(finish: finish, attempt: attempt + 1)
                }
                return
            }
            failAndExit(
                "utun file descriptor is unavailable",
                finish: finish
            )
            return
        }
        recordError(stageNote("starting core TUN fd \(fd)"))
        let started = CoreBridge.startTun(
            fd: fd,
            stack: "gvisor",
            address: PacketTunnelProvider.ipv4Address + "/30",
            dns: PacketTunnelProvider.ipv4Dns,
            options: "{\"mtu\":\(PacketTunnelProvider.mtu),"
                + "\"congestion-controller\":\"\"}"
        )
        if started {
            clearRecordedError()
            startTokenGateway()
            finish(nil)
        } else {
            failAndExit("core TUN did not start", finish: finish)
        }
    }

    /// The local token gateway lives and dies with this extension
    /// process: it starts after the core TUN is up (so a gateway
    /// failure can never block the VPN) and stops with the tunnel.
    /// Whether the 127.0.0.1:3011 listener actually binds is decided
    /// by the app-written token-gateway.json in the app group.
    private func startTokenGateway() {
        guard let home = groupHome else { return }
        if tokenGateway == nil {
            tokenGateway = TokenGatewayServer(home: home)
        }
        tokenGateway?.start()
    }

    override func stopTunnel(
        with reason: NEProviderStopReason,
        completionHandler: @escaping () -> Void
    ) {
        tokenGateway?.stop(reason: "tunnel_stop_\(reason.rawValue)")
        CoreBridge.stopTun()
        CoreBridge.setEventListener(nil)
        completionHandler()
    }

    override func handleAppMessage(
        _ messageData: Data,
        completionHandler: ((Data?) -> Void)?
    ) {
        guard
            let object = try? JSONSerialization.jsonObject(with: messageData)
                as? [String: Any],
            let type = object["type"] as? String
        else {
            completionHandler?(nil)
            return
        }
        switch type {
        case "invokeMethod":
            guard let payload = object["payload"] as? String else {
                completionHandler?(nil)
                return
            }
            CoreBridge.invokeMethod(payload) { response in
                completionHandler?(response ?? self.unavailableResponse())
            }
        case "getConnections":
            invokeCoreMethod("connection.list", completionHandler)
        case "getTraffic":
            invokeCoreMethod("traffic.current", completionHandler)
        case "getTotalTraffic":
            invokeCoreMethod("traffic.total", completionHandler)
        case "gatewayStatus", "gatewayReload", "gatewayResetStats":
            if tokenGateway == nil {
                startTokenGateway()
            }
            if type == "gatewayReload" {
                tokenGateway?.reloadConfig(force: true)
            } else if type == "gatewayResetStats" {
                tokenGateway?.probe.resetStats()
            }
            let status = tokenGateway?.status()
                ?? ["running": false, "enabled": false]
            completionHandler?(
                try? JSONSerialization.data(withJSONObject: status)
            )
        case "pollEvents":
            let events = drainEvents()
            completionHandler?(
                try? JSONSerialization.data(
                    withJSONObject: ["events": events]
                )
            )
        case "setCapture":
            let enabled = (object["enabled"] as? NSNumber)?.boolValue ?? false
            recordError(stageNote("setCapture \(enabled)"))
            setTunnelNetworkSettings(settings(capture: enabled)) { error in
                if let error = error {
                    self.recordError(
                        self.stageNote(
                            "setCapture failed: \(error.localizedDescription)"
                        )
                    )
                } else {
                    self.recordError(
                        self.stageNote("setCapture \(enabled) applied")
                    )
                }
                var reply: [String: Any] = ["ok": error == nil]
                if let error = error {
                    reply["error"] = error.localizedDescription
                }
                completionHandler?(
                    try? JSONSerialization.data(withJSONObject: reply)
                )
            }
        default:
            completionHandler?(nil)
        }
    }

    private func invokeCoreMethod(
        _ method: String,
        _ completionHandler: ((Data?) -> Void)?
    ) {
        let payload = "{\"method\":\"\(method)\"}"
        CoreBridge.invokeMethod(payload) { response in
            completionHandler?(response ?? self.unavailableResponse())
        }
    }

    private func settings(capture: Bool) -> NEPacketTunnelNetworkSettings {
        let settings = NEPacketTunnelNetworkSettings(
            tunnelRemoteAddress: PacketTunnelProvider.ipv4Address
        )
        let ipv4 = NEIPv4Settings(
            addresses: [PacketTunnelProvider.ipv4Address],
            subnetMasks: [PacketTunnelProvider.ipv4SubnetMask]
        )
        ipv4.includedRoutes = capture ? [NEIPv4Route.default()] : []
        // LAN/private destinations bypass the tunnel outright, the
        // same bypassPrivateRoute default the built config carries as
        // route-exclude-address -- which the core cannot apply on iOS
        // because the routes come from these settings, not auto-route.
        // Without this, LAN apps hairpin through the extension (and
        // multicast discovery never arrives) for no routing benefit:
        // the rules would send them DIRECT anyway.
        ipv4.excludedRoutes = capture
            ? [
                NEIPv4Route(
                    destinationAddress: "10.0.0.0",
                    subnetMask: "255.0.0.0"
                ),
                NEIPv4Route(
                    destinationAddress: "172.16.0.0",
                    subnetMask: "255.240.0.0"
                ),
                NEIPv4Route(
                    destinationAddress: "192.168.0.0",
                    subnetMask: "255.255.0.0"
                ),
                NEIPv4Route(
                    destinationAddress: "169.254.0.0",
                    subnetMask: "255.255.0.0"
                ),
            ]
            : []
        settings.ipv4Settings = ipv4
        if capture {
            let dns = NEDNSSettings(
                servers: [PacketTunnelProvider.ipv4Dns]
            )
            dns.matchDomains = [""]
            settings.dnsSettings = dns
        }
        settings.mtu = NSNumber(value: PacketTunnelProvider.mtu)
        return settings
    }

    private func tunFileDescriptor() -> Int32? {
        if let fd = scannedTunFileDescriptor() {
            return fd
        }
        guard
            let number = packetFlow.value(
                forKeyPath: "socket.fileDescriptor"
            ) as? NSNumber
        else {
            return nil
        }
        let fd = dup(number.int32Value)
        return fd >= 0 ? fd : nil
    }

    private func scannedTunFileDescriptor() -> Int32? {
        // SYSPROTO_CONTROL / UTUN_OPT_IFNAME; the ctl_info types are
        // not exposed to Swift without a C shim.
        for candidate: Int32 in 0...1024 {
            var name = [CChar](repeating: 0, count: 16)
            var len = socklen_t(name.count)
            let ret = getsockopt(candidate, 2, 2, &name, &len)
            if ret != 0 {
                continue
            }
            let interface = String(cString: name)
            if interface.hasPrefix("utun") {
                let fd = dup(candidate)
                return fd >= 0 ? fd : nil
            }
        }
        return nil
    }

    private func setupParams(
        home: URL
    ) -> (initParams: String, setupParams: String) {
        var initParams: [String: Any] = [
            "home-dir": home.path,
            "version": 0,
        ]
        var setupParams: [String: Any] = [
            "selected-map": [String: String](),
            "options": ["test-url": "https://www.gstatic.com/generate_204"],
        ]
        let file = home.appendingPathComponent("setup-params.json")
        if
            let data = try? Data(contentsOf: file),
            let object = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any]
        {
            if let saved = object["init"] as? [String: Any] {
                initParams = saved
                initParams["home-dir"] = home.path
            }
            if let saved = object["setup"] as? [String: Any] {
                setupParams = saved
            }
        }
        return (
            jsonString(initParams),
            jsonString(setupParams)
        )
    }

    private func jsonString(_ object: [String: Any]) -> String {
        guard
            let data = try? JSONSerialization.data(withJSONObject: object),
            let text = String(data: data, encoding: .utf8)
        else {
            return "{}"
        }
        return text
    }

    private func unavailableResponse() -> Data {
        let response: [String: Any] = [
            "error": [
                "code": "core_unavailable",
                "message": CoreBridge.unavailableMessage,
            ],
        ]
        return (try? JSONSerialization.data(withJSONObject: response))
            ?? Data()
    }

    private func bufferEvent(_ data: Data) {
        guard let text = String(data: data, encoding: .utf8) else {
            return
        }
        eventLock.lock()
        bufferedEvents.append(text)
        if bufferedEvents.count > PacketTunnelProvider.maxBufferedEvents {
            bufferedEvents.removeFirst(
                bufferedEvents.count - PacketTunnelProvider.maxBufferedEvents
            )
        }
        eventLock.unlock()
    }

    private func drainEvents() -> [String] {
        eventLock.lock()
        let events = bufferedEvents
        bufferedEvents = []
        eventLock.unlock()
        return events
    }
}
