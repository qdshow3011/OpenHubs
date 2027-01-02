# iOS 本地网关内存验证（完善方案一第 6 项）

状态：**代码已实现，真机待验（Partial）**。本文件是验证工具说明与判定标准，
不是验证结论。验证通过前，iOS 软件配置继续用云端地址一键配置（降级明示）；
通过后才把 iOS 配置地址切到 `http://127.0.0.1:3011/v1` 正式启用；
不通过则维持云端降级并在本文件记录数据与结论。

## 实现

- `TokenGateway.swift`：PacketTunnel 扩展内 loopback HTTP 服务
  `127.0.0.1:3011`，路由/鉴权/模型解析与桌面 Dart 网关同口径
  （`/health`、GET `/v1/models`、POST chat/responses/embeddings/
  images/messages、Gemini `/v1beta/models/*`）；上游
  `https://ad3011.getopenhubs.com/v1`，响应逐块流式直通客户端，
  不整包缓冲。并发上限 4、请求体上限 8MB、可用内存 <6MB 时
  503 内存保护（VPN 核心优先）。
- 配置：App 写 app-group `home/token-gateway.json`
  （enabled/cloud_key/selected_model/force_selected/local_keys/
  known_models/catalog），扩展启动时读、每 5 秒查 mtime 热重载。
  已选模型且有云密钥时 App 自动同步 enabled=true；监听只在
  隧道进程存活期间存在——关 VPN 即关网关，这是 iOS 扩展模型
  的固有限制，验证与正式启用都按此口径明示。
- 内存探针 `GatewayProbe`：每 5 秒采样 `phys_footprint` 与
  `os_proc_available_memory`，跟踪峰值/最低可用/存活时长/
  流式成败，JSONL 追加写 app-group `home/gateway-probe.jsonl`
  （512KB 轮转留 `.1`），扩展被 jetsam 杀掉后日志仍在。
- App 侧 `ios_gateway_probe.dart`：写配置、经 service channel
  `gatewayMessage` 读状态（gatewayStatus/gatewayReload/
  gatewayResetStats）、流式自检（首字节/块数/[DONE]）、
  判定门 `iosGatewayVerdict`（纯函数，有单元测试）。

## 真机验证步骤（用户设备，TestFlight 新 build）

1. 登录、接入AI 选一个模型；开联网/VPN（普通跨境即可），
   回接入AI 页开启网关，应显示运行中；浏览器或 Chatbox 填
   `http://127.0.0.1:3011/v1` + 本地密钥 + `openhubs-auto`
   发一条消息能回（此步只验通路，不改正式配置口径）。
2. 基线：VPN 开、网关开、静置 10 分钟，记探针
   peak_footprint_mb / min_available_mb。
3. 流式压力：连续 ≥20 次流式调用（可混 3 并发长回复），
   记 stream_ok/stream_fail、request_done 的 ttfb_ms；
   期间切场景/节点、刷视频确认 VPN 不断线。
4. 长后台：锁屏/切走 ≥2 小时（目标一夜 8 小时），回来先看
   网关状态 uptime_sec 是否连续、日志有无新的 probe_start
   （有=扩展重启过）、VPN 是否仍连接，再发一条流式消息。
5. 汇总四数（峰值、最低可用、存活时长、流式成败）+ 重启
   次数 + VPN 是否断线，代入判定门出结论，日志留证。

## 判定标准（二选一明示）

通过（全部满足）：峰值 footprint ≤45MB（上限约 50MB 留 5MB
余量）；最低可用 ≥5MB；长后台存活 ≥2h 且扩展零重启；
流式 ≥20 次且成功率 ≥95%；验证期 VPN 不断线。
任一不满足 = 不通过，维持云端地址一键配置降级，记录数据后
再决定优化（降并发/砍路由）或放弃 iOS 本地网关。

## 已知限制（验证时一并确认）

- 网关随 VPN 隧道存活：用户关 VPN 后其他软件的本地地址
  即失效；正式启用文案必须明示「需保持 OpenHubs 联网开启」。
- 扩展上游请求走系统直连（不经自家隧道节点）；ad3011
  直连可达是前提，弱网/被墙环境下流式失败率会体现在探针里。
- cloud_key 明文存 app-group 配置文件（沙箱内、仅本 App 与
  扩展可读）；与 setup-params.json 同级风险，正式启用前评估
  是否改 Keychain 共享组。
