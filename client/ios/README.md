# BestHubs 纯 VPN iOS / TestFlight 路线说明

> 双 App 分工：本分支（feature/dual-besthubs）是新建的 BestHubs 纯 VPN，
> 新包名 `com.getbesthubs.vpn`（隧道 `com.getbesthubs.vpn.PacketTunnel`，
> App Group `group.com.getbesthubs.vpn`），菜单只有「连接 / 我的」，无 AI 入口。
> 现 App 改名 OpenHubs 后保留原包名与 App Store Connect 记录，两线隔离。
> 同一账号、同一余额、同一权限组与节点双端共享，设备上限按账号计；
> 同一时刻系统只能运行一个 VPN，启动本 App 连接会接管并断开 OpenHubs 的连接。
>
> **Apple 后台卡点（CI 做不了、须人工在门户完成）**：App Store Connect API
> 不能创建 App 记录，也不能把 App Group 指派给 App ID。CI 会自动创建两个
> Bundle ID 并启用 Network Extensions / Personal VPN / App Groups 能力，
> 但以下两步须在门户完成，完成后重跑 ios-testflight 工作流即可上传：
> 1. Developer 门户：建 App Group `group.com.getbesthubs.vpn`，并指派给
>    `com.getbesthubs.vpn` 与 `com.getbesthubs.vpn.PacketTunnel` 两个 App ID。
> 2. App Store Connect：新建 App（iOS，名称 BestHubs，Bundle ID
>    `com.getbesthubs.vpn`，SKU 建议同 Bundle ID）。
> 在此之前 CI 仍产出签名 IPA artifact，上传步会明确跳过并报告卡点。
> 营销版本 0.2.1，构建号沿用全局递增序列（首包 2026110455，本包 2026110461），与 OpenHubs
> 记录互不冲突。

本文档是BestHubs iOS 版走 **TestFlight** 分发的完整操作手册：架构、Apple 侧准备、
GitHub Secrets、CI 触发、测试员与真机验证清单。

> **现状（务必先读）**：原包名 iOS 已在 TestFlight 出包并真机验证连接；
> 本纯 VPN 新包名尚未出包，须先完成上方 Apple 后台两步（或先跑 CI 出签名
> IPA artifact），真机验证清单打勾前不要对外承诺可用。
>
> **密钥红线**：`.p8` 私钥、证书（`.p12`）及其密码、Apple ID 密码、App 专用密码
> **不要发到聊天里，不要提交进仓库，不要写进文档**。它们只应存在于你的本地
> 安全存储和 GitHub Secrets 里。谁在聊天里向你要这些，都不要给。

## 1. 架构

| 组件 | 说明 |
|---|---|
| 主 App `Runner` | Flutter 应用，产品名 BestHubs，显示名「BestHubs」，bundle id `com.getbesthubs.vpn`，iOS 15.0+，Swift 5 |
| 网络扩展 `PacketTunnel` | `NEPacketTunnelProvider` 扩展，bundle id `com.getbesthubs.vpn.PacketTunnel`，真正跑代理隧道的进程 |
| Go 内核 `Mobile.xcframework` | mihomo 内核经 gomobile 打成的 XCFramework，预期产物路径 `client/ios/Frameworks/Mobile.xcframework`，由 `client/tool/build_ios_core.sh` 在 CI 里现构建（不提交进仓库） |
| App Group | `group.com.getbesthubs.vpn`，主 App 与扩展共享配置/状态的通道（两个 entitlements 都已声明） |
| 平台通道 | Dart 与原生之间经 `com.getbesthubs.vpn/core` 通道通信（Dart/Swift 侧实现由对应代码负责，本文档不展开） |

签名相关现状：

- `DEVELOPMENT_TEAM` 在仓库里是空的，`CODE_SIGN_STYLE = Automatic`。
  CI 签名构建时只在**临时 checkout** 里注入 Team ID，不回写仓库。
  首选**云端自动签名**：只要 Team ID + App Store Connect API key，
  `xcodebuild -allowProvisioningUpdates` 让苹果云端自动创建/刷新分发
  证书与两个 provisioning profile，不需要本地导出 `.p12`、不需要手动
  建 profile。旧的手动签名路线（`.p12` + 两个 profile）保留为备选，
  两套 secrets 都齐时优先走云端。
- `Runner/Runner.entitlements`：VPN API（`allow-vpn`）+ App Group。
- `PacketTunnel/PacketTunnel.entitlements`：`packet-tunnel-provider` + App Group。
- AppIcon 已生成：`Runner/Assets.xcassets/AppIcon.appiconset/` 内含
  iPhone/iPad 全尺寸 + 1024 marketing 图标（无 alpha 通道）。
  换图标后重跑 `python3 client/tool/generate_ios_icons.py`（需 Pillow，
  源图默认 `client/assets/images/icon.png`）。

## 2. Apple Developer 准备（一次性）

前置：**付费** Apple Developer Program 账号（99 美元/年）。免费账号用不了
Network Extension，也上不了 TestFlight，这条路走不通。

按顺序做：

1. **记下 Team ID**：developer.apple.com → Membership，10 位字母数字。
   这是 secret `APPLE_TEAM_ID`。
2. **建 App Group**：Certificates, Identifiers & Profiles → Identifiers →
   App Groups，新建 `group.com.getbesthubs.vpn`。
3. **建两个 App ID**（Identifiers → App IDs → App，Explicit）：
   - `com.getbesthubs.vpn`（主 App）：勾选 **Network Extensions**、
     **Personal VPN**（对应 entitlements 里的 `allow-vpn`）、
     **App Groups** 并关联 `group.com.getbesthubs.vpn`。
   - `com.getbesthubs.vpn.PacketTunnel`（扩展）：勾选 **Network Extensions**、
     **App Groups** 并关联同一 App Group。
   - 能力勾选与 entitlements 对不上，签名或安装时会直接报错；改了能力要
     重新生成 provisioning profile。
4. **建 App Store Connect App 记录**：appstoreconnect.apple.com → 我的 App →
   新建 App，平台 iOS，bundle id 选 `com.getbesthubs.vpn`，名称与 SKU 自定
   （名称全店唯一，被占就换）。没有这条记录，IPA 传不上去。
5. **建分发证书（仅手动签名备选路线需要，云端路线跳过 5/6 两步）**：
   Certificates → 新建 **Apple Distribution** 证书。
   在 Mac 上用钥匙串访问生成 CSR 上传，下载 `.cer` 后导入钥匙串，
   再把证书**连同私钥**导出为 `.p12` 并设密码。
   （没有 Mac 时可用 openssl 生成 CSR 与私钥再拼 `.p12`，流程更绕，
   且第一次构建本来就需要 Mac 排障，建议借/买一台 Mac 或用云 Mac。）
6. **建两个 provisioning profile**：Profiles → 新建 **App Store Connect**
   类型（旧名 App Store），分别选：
   - App ID `com.getbesthubs.vpn` + 上面的 Apple Distribution 证书；
   - App ID `com.getbesthubs.vpn.PacketTunnel` + 同一证书。
   下载两个 `.mobileprovision` 文件。注意别选成 Ad Hoc / Development。
7. **建 App Store Connect API key**：App Store Connect → 用户和访问 →
   集成 → App Store Connect API → 生成密钥。云端自动签名要让 Xcode
   代建证书与 profile，角色请选 **Admin**（App Manager 只能上传构建、
   建不了证书，云端路线会失败）。下载 `.p8` 文件——**只能下载一次**，
   丢了只能吊销重建。记下 **Key ID** 和页面顶部的 **Issuer ID**。

## 3. GitHub Secrets 清单

仓库 Settings → Secrets and variables → Actions → New repository secret，
逐个添加。**云端路线只需要 4 个**：`APPLE_TEAM_ID` +
`APP_STORE_CONNECT_KEY_ID` / `APP_STORE_CONNECT_ISSUER_ID` /
`APP_STORE_CONNECT_PRIVATE_KEY`。下表 8 个里中间 4 个（`.p12`、密码、
两个 profile）是手动签名备选路线才需要的。

| Secret | 内容 | 形式 |
|---|---|---|
| `APPLE_TEAM_ID` | Team ID（10 位） | 明文 |
| `IOS_DISTRIBUTION_CERTIFICATE_P12` | Apple Distribution 证书+私钥的 `.p12` | **base64** |
| `IOS_DISTRIBUTION_CERTIFICATE_PASSWORD` | 导出 `.p12` 时设的密码 | 明文 |
| `IOS_PROVISIONING_PROFILE` | 主 App 的 `.mobileprovision` | **base64** |
| `IOS_PACKET_TUNNEL_PROVISIONING_PROFILE` | PacketTunnel 的 `.mobileprovision` | **base64** |
| `APP_STORE_CONNECT_KEY_ID` | API key 的 Key ID | 明文 |
| `APP_STORE_CONNECT_ISSUER_ID` | API 的 Issuer ID | 明文 |
| `APP_STORE_CONNECT_PRIVATE_KEY` | `.p8` 私钥文件 | **base64**（原始 PEM 文本也接受） |

base64 编码方法（在放有证书文件的**本地机器**上执行，输出整段粘进 secret，
不要经过聊天中转）：

```bash
# macOS / Linux
base64 -i distribution.p12 | pbcopy        # macOS：直接进剪贴板
base64 -w0 distribution.p12                # Linux：-w0 保证单行
base64 -w0 Shtong_AppStore.mobileprovision
base64 -w0 Shtong_PacketTunnel_AppStore.mobileprovision
base64 -w0 AuthKey_XXXXXXXXXX.p8
```

```powershell
# Windows PowerShell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("distribution.p12")) | Set-Clipboard
```

注意：

- 工作流第一步自检：8 个 secret 逐个报 present/MISSING（只报名字、
  不报值），然后按 **云端（Team ID + 3 个 ASC）→ 手动（Team ID +
  `.p12`/密码/两个 profile）→ 未签名（一个都没有）** 的顺序选模式；
  两套都齐优先云端。只配一部分会直接报错并列出两条路线各缺哪个，
  不会悄悄降级，也不会跑到一半才失败。
- 手动路线勾选上传 TestFlight 时仍需 3 个 ASC secret；云端路线自带。
- 云端路线证书/profile 由苹果自动续期，无需维护；手动路线证书/profile
  过期（一般 1 年）后重做第 2 节 5/6 步并更新 secret。API key
  不过期但可吊销。

## 4. CI 触发方式

工作流 `.github/workflows/ios-testflight.yaml`，**仅手动触发**
（Actions → ios-testflight → Run workflow），不会随 tag 或 push 自动跑。
两个输入：

| 输入 | 默认 | 说明 |
|---|---|---|
| `upload_testflight` | `false` | 是否把签名 IPA 上传到 TestFlight |
| `build_number` | 空 | 可选构建号覆盖（纯数字）；空 = 用 `client/pubspec.yaml` 的构建号 |

运行模式由 secrets 自动决定：

- **无签名 secrets**：`flutter build ipa --no-codesign`，产物作为名为
  `shtong-ios-UNSIGNED-not-installable` 的 artifact 上传。
  **未签名 IPA 不能安装、不能上 TestFlight**，它只证明代码能在 Mac
  runner 上编译链接。先用这个模式把编译问题排干净，再配签名。
- **云端自动签名（首选，Team ID + 3 个 ASC secret）**：注入 Team ID
  （保持 Automatic）→ `xcodebuild archive` + `exportArchive` 带
  `-allowProvisioningUpdates` 与 ASC API key 认证参数，苹果云端自动
  创建/刷新分发证书与两个 profile → 签名 IPA 作为
  `besthubs-ios-signed-ipa` artifact 上传；`upload_testflight=true`
  时再用同一把 API key 经 `xcrun altool` 上传 TestFlight。
  （`notarytool` 是 macOS 公证工具，不适用于 iOS 上传，不要用。）
- **手动签名（备选，5 个签名 secret）**：导入证书与两个 profile 到
  临时 keychain → 注入 Team ID 与手动签名 → 同上 archive/export/上传。
- 临时 keychain、证书、profile、`.p8` 在 job 结束时统一删除；
  日志不打印任何 secret 内容。

流水线固定版本：Flutter 3.50.1、Go 1.27.1、Xcode 26.3/26.2（与
`build.yaml` 一致），macos runner，checkout 带子模块，依次跑
`client/tool/build_ios_core.sh`（产出 `Mobile.xcframework`）、
`flutter pub get`、`pod install`，然后按模式构建。

构建号纪律：TestFlight 要求同一版本号下构建号**单调递增且不重复**。
重复上传同一构建号会被 App Store Connect 拒绝；每次上传前要么改
pubspec 构建号，要么在触发时填一个更大的 `build_number`。

与 `build.yaml` 里 tag 触发的 `ios-experimental` job 的关系：那个 job
保持原样（未签名、允许失败、不阻塞发布）；正式 TestFlight 构建只走
本工作流。

## 5. TestFlight 测试员

IPA 上传成功后，App Store Connect 需要一段时间处理（几分钟到几十分钟），
期间在 TestFlight 页签看不到构建，属正常。

- **内部测试员**（自己团队成员，App Store Connect 用户）：处理完即可测，
  不需要 Beta 审核。先加自己。
- **外部测试员**（邮箱邀请或公开链接）：**首个构建要过 Beta App 审核**
  （通常 1 天左右），需要填测试信息、反馈邮箱、隐私政策 URL 等；
  VPN 类应用审核会问用途，提前准备说明。后续构建一般免审或快速过。
- 测试员在 iPhone 上装 TestFlight App，接受邀请后安装BestHubs；
  构建有效期 90 天，过期要传新构建。
- 出口合规：上传后可能被问加密使用问题（`ITSAppUsesNonExemptEncryption`）。
  Info.plist 已预置该键为 `false`（声称只用豁免加密）；代理/VPN 应用
  是否适用豁免须在首次上传前如实确认，不适用就改键并走申报流程。

## 6. 真机验证清单

第一次拿到 TestFlight 构建后，在真机上逐项验证（模拟器验不了隧道）：

- [ ] TestFlight 能安装、能打开，图标与名称（BestHubs）正确。
- [ ] 导入订阅/配置成功，节点列表正常显示。
- [ ] 点连接：系统弹出 VPN 配置授权，允许后状态栏出现 VPN 图标。
- [ ] 隧道真通：浏览器打开境外站点、测速有流量；分流规则生效。
- [ ] 断开连接后网络恢复正常，无残留 DNS/路由问题。
- [ ] 切 Wi-Fi/蜂窝、锁屏再解锁、杀掉 App 后隧道行为符合预期
      （扩展进程独立存活或按设计重连）。
- [ ] 主 App 与扩展经 App Group 共享的配置一致：改配置后重连生效。
- [ ] 长时间运行（数小时）无扩展被系统杀掉、无异常耗电/发热。
- [ ] 卸载重装、覆盖升级（新构建号）后配置与授权状态正常。

## 7. 已知未验证风险

- **从未在 Xcode 打开/构建过**：工程文件、scheme、entitlements、
  扩展嵌入（Embed App Extensions）都可能需要修；`pod install` 从未跑过
  （PacketTunnel 故意不在 Podfile 里，只链 Mobile.xcframework，
  其 base configuration 是 PacketTunnel/PacketTunnel.xcconfig）。
- **`build_ios_core.sh` 与 `Mobile.xcframework` 的接口未对齐验证**：
  CI 假设脚本在仓库根目录以 `bash client/tool/build_ios_core.sh` 运行、
  产物在 `client/ios/Frameworks/Mobile.xcframework`；脚本或产物缺失时
  CI 直接报错——第一次跑请盯紧这一步日志。
- **签名注入是 CI 临时改工程**：按 target 写 `DEVELOPMENT_TEAM` /
  手动签名 / profile 名的逻辑已在本地对当前 pbxproj 模拟验证
  （6 个配置、两 target 各 3 个），但真实 archive/export 未跑过；
  Pods target 的签名行为未验证。
- **未签名 IPA 产物形态未验证**：假设 `flutter build ipa --no-codesign`
  产出 `client/build/ios/ipa/*.ipa`；若只产出 xcarchive，artifact 步骤
  会报错，届时改上传路径。
- **altool 上传未验证**：命令按 App Store Connect API key 的标准用法写；
  若 altool 在新 Xcode 中被移除，改用 Transporter 或
  `xcrun altool` 的替代上传方式。
- **审核与政策风险**：VPN/代理类应用上 TestFlight 外部测试与 App Store
  都有被拒可能；本路线只保证「能构建、能上传」，不保证过审。
- **内存限制**：Network Extension 进程有严格内存上限（约 50 MB 量级），
  mihomo 内核在扩展里的内存占用未实测，超限会被系统杀掉。
- **出口合规**（见第 5 节）：键已预置 `false`，豁免适用性未确认。
