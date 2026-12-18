# OpenHubs

**一键连接，畅通全球。**

OpenHubs 是 AI 应用加速器：精选全球最佳线路与最佳大模型，一个账号、同一余额，
打开即连、选模型即用。客户端与面板后端同仓开发（monorepo）：

- **客户端**（`client/`）：Flutter 多平台应用，基于 [FlClash](https://github.com/chen08209/FlClash)
  v0.9.5 衍生，内置 mihomo（Clash.Meta）内核；支持 Windows / macOS / Linux /
  Android，iOS 经 TestFlight 分发。
- **服务端**（`server/`）：面板后端，基于 [Xboard](https://github.com/cedar2025/Xboard)
  衍生，Laravel 12，负责账号、余额计费、节点与权限组、AI 模型网关，
  并向客户端下发订阅与模型目录。

官网：[getopenhubs.com](https://getopenhubs.com)

## 功能

底部四页：**首页 / 应用 / 联网 / 我的**。

### AI 应用

- **首页对话**：打开 App 即进入 AI 对话，流式答复；支持联网检索（自动检索、
  带出处引用，费用分列）、图片与附件、语音输入、历史会话（可导出/导入）、
  记忆与参数设置。
- **应用列表与应用仓库**：内部应用统一上架应用仓库，可安装/卸载、搜索，
  按使用频次排序；后台发布的新应用同步到客户端。
- **内置应用**：

  | 应用 | 说明 |
  | --- | --- |
  | 图像生成 | 一句话生成图片，也可上传参考图改图；比例/张数可选，保存与分享 |
  | 翻译助手 | 文本、图片、语音翻译，自动检测语种，支持语气与术语 |
  | 拍照识题 | 拍下题目，识别题干后分步讲解 |
  | PPT 助手 | 给主题、大纲或文档生成演示文稿，可导出 |
  | 数据分析助手 | 上传表格自然语言提问，图表与结论可核查、可导出 |
  | Skydive | 电脑操作 Agent（桌面端专属），开口吩咐、电脑干活；高风险动作强制确认 |
  | 英语背单词 | 词书选择后下载，试用词包打开即背 |

- **模型**：三类精选、每日同步——**顶级模型**（美国顶级模型 4 个）、
  **开源模型**（中美开源模型 3 个）、**免费模型**（随时提供的免费模型 3 个）。
  模型选择只显示名称；各应用页的模型选择与首页保持同步。
- **模型接入**：一个账号直达全部精选模型，OpenAI 兼容接口
  （Chat Completions / Responses / Anthropic Messages / Embeddings），
  虚拟 API Key 可自助创建、限额与停用，供其他软件接入。

### 联网（全自动）

- **打开自动连接**：启动即自动选当前最佳节点连通，无需手工操作；
  首页右上角 VPN 开关图标随时启停，状态以真实隧道状态为准。
- **场景与路由双维度**：场景（AI 应用 / 办公社交等）决定自动选哪类节点，
  路由规则（智能分流 / 全局代理 / 直连）决定流量怎么走，两者独立切换；
  选定节点即时成为唯一焦点，节点按延迟排序、后台自动测速重排。
- **权限组**：注册登录即开通全部节点；可按权限组、组内节点级勾选同步。
- 需要联网的模型或应用会自动选有效节点连接；手工选定节点后按手工节点走。

### 收费

余额制，按量扣费，用多少计多少：

- VPN 流量 **¥0.35/GB**（乘节点倍率）；
- AI Token 按模型单价按量扣减同一余额；
- 注册即开通全部节点，充值入账后 AI 功能同步开通。

## 双站说明

同一后台、同一账号与余额，两个站点与两个 App：

| 站点 | 产品 |
| --- | --- |
| [getopenhubs.com](https://getopenhubs.com) | OpenHubs 全功能版（AI 应用 + 联网，本仓库客户端） |
| [getbesthubs.com](https://getbesthubs.com) | BestHubs 纯 VPN 版（只做联网） |

两边账号、余额、权限组共享，任一站点注册均可在两个 App 登录使用。

## 平台与下载

- **官网下载**：[getopenhubs.com](https://getopenhubs.com) 登录后下载
  Windows / macOS / Linux / Android 客户端（下载链接登录后签发）。
- **iOS**：经 TestFlight 分发，邀请链接见官网。
- 注册只需邮箱与密码；登录后服务地址自动配置，无需手工填写订阅。

## 技术栈

| 层 | 技术 |
| --- | --- |
| 客户端 | Flutter 3.50.1（Dart）、Riverpod、mihomo（Clash.Meta）内核、Go 核心桥 |
| iOS 隧道 | Network Extension（PacketTunnel）+ App Group |
| 服务端 | Laravel 12（PHP）、MySQL、Redis、Horizon 队列 |
| AI 网关 | OpenRouter 供应 Token，服务端统一路由与计费 |
| 构建 | `dart tool/package.dart`（见下）、GitHub Actions CI、TestFlight 流水线 |

仓库结构：

```
shtong/
├── README.md                  # 本文件
├── DEPLOY.md                  # 服务端部署与客户端打包完整指南
├── OPENHUBS_RENAME_AUDIT.md   # 品牌更名审计与保留项边界
├── .github/workflows/         # 客户端构建 / iOS TestFlight CI
├── client/                    # Flutter 客户端，包名 io.shtong.app
└── server/                    # Laravel 面板后端 + 前端
```

## 构建客户端

前置要求：Flutter 3.50.1、Go 1.27.1、Rust（stable）、Android NDK r28c、
JDK 17；macOS 构建需 Xcode，Windows 构建需 MinGW-w64 与 Inno Setup 6，
Linux 构建需 ninja、libgtk-3-dev、libsecret-1-dev。完整清单见
[DEPLOY.md](DEPLOY.md)。

```bash
git clone --recursive https://github.com/qdshow3011/shtong.git
cd shtong/client
flutter pub get

dart tool/package.dart android        # Android：三个 ABI 的 APK
dart tool/package.dart windows        # 本机 Windows：exe + zip
dart tool/package.dart macos          # 本机 macOS：dmg
dart tool/package.dart linux          # 本机 Linux：deb + rpm + AppImage
```

产物输出到 `client/dist/`，命名为 `shtong-<版本>-<系统>-<架构>[-<形式>].<扩展>`，
并附 `manifest.json` 与 SHA256 校验文件。桌面端只能在对应系统上构建本机架构；
Android 可在任意系统构建。不要直接用 `dart run` 调用打包脚本（会先跑 build
hook），入口就是 `dart tool/package.dart`。

推送 `v*` 标签到 `qdshow3011/shtong` 后，GitHub Actions 构建全部平台并创建
Release； iOS TestFlight 流水线见 `.github/workflows/ios-testflight.yaml`
与 [client/ios/README.md](client/ios/README.md)。

## 部署服务端

完整步骤见 **[DEPLOY.md](DEPLOY.md)**：裸机部署（PHP-FPM + Nginx，
不用 Octane）、MySQL 5.7+、Redis、Horizon 队列、`.env` 配置、
HTTPS、首次建管理员账号与节点同步。注册不需要邮箱验证码；
SMTP 仅用于找回密码与通知邮件。

## 许可证与署名

- **客户端**基于 FlClash，遵循 **GPL-3.0**；OpenHubs 客户端作为衍生作品
  同样以 GPL-3.0 发布。分发二进制时须提供完整对应源码，保留原版权与
  许可证声明，对修改过的文件标注改动与日期，不得改为闭源或更宽松的许可证。
- **服务端**基于 Xboard，遵循 **MIT**（Copyright (c) 2019 Tokumeikoi）。
  复用代码时须保留版权与许可声明。
- 节点后端如使用 Xboard-Node，其许可证为 **MPL-2.0**。
- 上游项目：[FlClash](https://github.com/chen08209/FlClash)（GPL-3.0）、
  [Xboard](https://github.com/cedar2025/Xboard)（MIT）、
  [Xboard-Node](https://github.com/cedar2025/Xboard-Node)（MPL-2.0）。
- 包名仍为 `io.shtong.app`。代理类软件在不同司法辖区与应用商店的合规
  要求不同，发布前请自行评估目标市场的法律与商店政策。

---

## English summary

OpenHubs is an AI application accelerator: curated global routes plus
curated large models under one account and one balance. The Flutter
client (derived from FlClash, GPL-3.0, mihomo/Clash.Meta core) opens
straight into AI chat, auto-connects to the best node, and ships an
app shelf (image generation, translation, photo problem-solving, PPT,
data analysis, Skydive desktop agent, vocabulary) with three synced
model tiers — top US models (4), Chinese/US open models (3) and free
models (3). Networking is fully automatic: scene and routing are
independent dimensions, and the VPN toggle reflects the real tunnel
state. Billing is balance-based and pay-as-you-go: VPN traffic at
¥0.35/GB and AI tokens metered against the same balance. The Laravel
panel (derived from Xboard, MIT) handles accounts, billing, nodes,
permission groups and the AI gateway. Downloads and registration:
[getopenhubs.com](https://getopenhubs.com); iOS via TestFlight.
See [DEPLOY.md](DEPLOY.md) for build and deployment details.
