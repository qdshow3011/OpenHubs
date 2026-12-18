# BestHubs

BestHubs是一个代理客户端 + 面板后端的单体仓库（monorepo）：

- **客户端**（`client/`）：多平台代理客户端，基于 [FlClash](https://github.com/chen08209/FlClash) v0.9.5 衍生，Flutter 编写，内置 mihomo（Clash.Meta）内核，支持 Windows / macOS / Linux / Android；iOS 为新增目标（脚手架已建立，未验证），见下文状态说明。
- **服务端**（`server/`）：订阅面板后端，基于 [Xboard](https://github.com/cedar2025/Xboard) 衍生，Laravel 12 + Octane，管理用户、套餐、订单、支付与节点，并向客户端下发订阅。

客户端与面板通过标准的 Xboard API 与订阅链接协作：客户端登录面板账号后拉取订阅（Mihomo YAML），面板负责计费与节点管理，客户端只负责本地代理。

注册不需要邮箱验证码（只填邮箱、密码、确认密码与可选邀请码），SMTP 未配置也可注册；SMTP 仅用于找回密码与通知邮件，找回密码仍须邮箱验证码。

## 仓库结构

```
shtong/
├── README.md                  # 本文件
├── DEPLOY.md                  # 服务端部署与客户端打包完整指南
├── .github/workflows/         # 客户端构建 CI（打 v* 标签后发布）
├── client/                    # FlClash 衍生客户端（Flutter 3.50.1），包名 io.shtong.app
├── server/                    # Xboard 衍生面板后端（Laravel 12）+ 前端
└── docs/                      # 其他文档
```

## 许可证与署名

- **客户端**基于 FlClash，遵循 **GPL-3.0**。BestHubs客户端作为衍生作品同样以 GPL-3.0 发布；分发二进制时须提供完整对应源码；须保留原版权与许可证声明，对修改过的文件标注改动与日期；不得改为闭源或更宽松的许可证。
- **服务端**基于 Xboard，遵循 **MIT**（Copyright (c) 2019 Tokumeikoi）。复用代码时须保留版权与许可声明。
- 节点后端如使用 Xboard-Node，其许可证为 **MPL-2.0**，修改其文件须遵守 MPL-2.0 要求。
- 上游项目与作者：
  - FlClash：https://github.com/chen08209/FlClash（GPL-3.0）
  - Xboard：https://github.com/cedar2025/Xboard（MIT）
  - Xboard-Node：https://github.com/cedar2025/Xboard-Node（MPL-2.0）
- “BestHubs”是新的品牌名，包名仍为 `io.shtong.app`，不继续使用 FlClash 的品牌标识。代理类软件在不同司法辖区与应用商店的合规要求不同，发布前请自行评估目标市场的法律与商店政策。

## 构建客户端

前置要求：Flutter 3.50.1、Go 1.27.1、Rust（stable）、Android NDK r28c、JDK 17；macOS 构建需 Xcode，Windows 构建需 MinGW-w64 与 Inno Setup 6，Linux 构建需 ninja、libgtk-3-dev、libsecret-1-dev。完整清单见 [DEPLOY.md](DEPLOY.md)。

```bash
git clone --recursive https://github.com/qdshow3011/OpenHubs.git
cd shtong/client
flutter pub get

dart tool/package.dart android        # Android：三个 ABI 的 APK
dart tool/package.dart windows        # 本机 Windows：exe + zip
dart tool/package.dart macos          # 本机 macOS：dmg
dart tool/package.dart linux          # 本机 Linux：deb + rpm + AppImage
```

产物输出到 `client/dist/`，命名为 `besthubs-<版本>-<系统>-<架构>[-<形式>].<扩展>`，并附 `manifest.json` 与 SHA256 校验文件。桌面端只能在对应系统上构建本机架构；Android 可在任意系统构建。不要直接用 `dart run` 调用打包脚本（会先跑 build hook），入口就是 `dart tool/package.dart`。

也可以打标签后让 CI 出包：推送 `v*` 标签（如 `v0.9.6`）到 `qdshow3011/OpenHubs`，GitHub Actions 会构建全部平台并创建 Release。详见 `.github/workflows/build.yaml` 开头的注释。

## 部署服务端

完整步骤见 **[DEPLOY.md](DEPLOY.md)**，包括：

- Docker Compose 一键部署（上游方式，本机不推荐）与裸机部署（**本机主流程：PHP-FPM + Nginx，不用 Octane**，MySQL 5.7+、Redis、Horizon 队列）
- `.env` 配置、Nginx 配置草图、HTTPS（certbot）
- 首次建管理员账号、节点同步（Xboard-Node）
- 部署目标主机：甲骨文大阪 AMD 实例（140.83.49.209，1 核 1 GB），须与机上已有的微信公众号直连线路共存；AWS 日本区免费服务器只作备选

## 当前状态（实话）

- **iOS：脚手架已建立、未验证。** 上游 FlClash 没有 iOS 目标，`client/ios/` 脚手架已建立（Runner + Network Extension 目标），但**没有 Mac 机器验证过**，mihomo 内核也尚未接入 iOS。iOS 需要 Apple Developer Program 账号（$99/年）与 Network Extension 授权，不要把它当作已能工作的平台。CI 里的 iOS 任务是实验性的、允许失败的，只出未签名 IPA。
- **Windows / macOS 构建未签名。** Windows 安装包无代码签名（SmartScreen 会警告）；macOS 未签名、未公证，首次打开会被系统拒绝，需 `xattr -dr com.apple.quarantine` 或在“隐私与安全性”里点“仍要打开”。正式分发需另购证书并改造打包流程。
- **Android 需要自备 keystore。** CI 签名用的四个 Secrets（`KEYSTORE` / `KEY_ALIAS` / `STORE_PASSWORD` / `KEY_PASSWORD`）须自行配置；没有这些 Secrets 时 CI 只出未签名的 debug 构建，绝不要把 keystore 提交进仓库。
- **服务端部署暂缓。** 部署文档已写好（目标机：甲骨文大阪 AMD 实例 140.83.49.209，PHP-FPM + Nginx，不用 Octane），但按用户决定，实际部署尚未开始，等源码 ready 后再动手。
