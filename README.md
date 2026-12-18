# OpenHubs

OpenHubs 是一款 **AI 应用加速器**：一键连接，畅通全球。打开即自动连接最佳节点，AI 应用开箱即用——对话、生图、翻译、拍照识题等常用 AI 能力集成在一个 App 里，不需要为每个应用单独配置网络和账号。

本仓库是客户端 + 服务端后端的单体仓库（monorepo）：

- **客户端**（`client/`）：Flutter 编写，内置 mihomo（Clash.Meta）内核，支持 iOS / Android / Windows / macOS / Linux。
- **服务端**（`server/`）：Laravel 面板后端，管理账号、余额、权限组与节点，向客户端下发订阅与 AI 模型配置。

## 功能

### AI 应用

- **AI 对话**：内置流式对话，支持联网检索（自动带引用出处）、记忆、图片生成与附件；模型按顶级 / 开源 / 免费三类精选，客户端一键切换。
- **应用列表**：图像生成、翻译助手、拍照识题、PPT 助手、数据分析助手、Skydive（桌面端远程操作）、英语背单词，均为内置应用，点开即用。
- **模型配置**：生成专属 API Key 与 Base URL，可接入其他 AI 应用使用；密钥可随时新增、停用。
- **用量统计**：Token 用量按日统计，费用透明可查。

### 网络连接

- **一键连接**：打开 App 自动测速并连接最佳节点；AI 应用需要网络时自动选有效节点连接。
- **场景优选**：AI 应用、办公、社交等场景一键切换，自动匹配适合的节点。
- **路由规则**：智能分流 / 全局代理 / 直连三种模式，境外走代理、国内直连互不干扰。
- **节点管理**：节点按延迟排序、每 10 分钟后台自动测速重排；权限组内可勾选节点，登录后自动同步。
- **流量统计**：客户端统计为单一事实源，与后台、个人中心数据一致。

### 账号与计费

- 注册登录即开通，余额充值后按量扣费：VPN 流量 ¥0.35/GB（约港币 0.38 元），用多少计多少；Token 按模型用量计费。
- 支持邀请返佣；一账号多设备（上限 8 台）。

## 平台

| 平台 | 状态 |
|---|---|
| iOS | TestFlight 测试中 |
| Android | APK 分发 |
| Windows / macOS / Linux | 桌面版分发 |

## 仓库结构

```
OpenHubs/
├── README.md                  # 本文件
├── DEPLOY.md                  # 服务端部署与客户端打包指南
├── .github/workflows/         # 客户端构建 CI（打 v* 标签后发布）
├── client/                    # Flutter 客户端
├── server/                    # Laravel 面板后端 + 前端
└── docs/                      # 其他文档
```

## 构建客户端

前置要求：Flutter、Go、Rust（stable）；Android 需 NDK 与 JDK 17；macOS 构建需 Xcode；Windows 构建需 MinGW-w64 与 Inno Setup 6。完整清单见 [DEPLOY.md](DEPLOY.md)。

```bash
git clone --recursive https://github.com/qdshow3011/OpenHubs.git
cd OpenHubs/client
flutter pub get

dart tool/package.dart android        # Android：三个 ABI 的 APK
dart tool/package.dart windows        # Windows：exe + zip
dart tool/package.dart macos          # macOS：dmg
dart tool/package.dart linux          # Linux：deb + rpm + AppImage
```

也可以推送 `v*` 标签（如 `v0.9.7`），由 GitHub Actions 构建全部平台并创建 Release。

## 部署服务端

完整步骤见 **[DEPLOY.md](DEPLOY.md)**：PHP-FPM + Nginx、MySQL、Redis、队列、HTTPS 证书、管理员账号与节点同步。

## 许可证与署名

- **客户端**基于 [FlClash](https://github.com/chen08209/FlClash) 衍生，遵循 **GPL-3.0**；分发二进制时须提供完整对应源码，保留原版权与许可证声明。
- **服务端**基于 [Xboard](https://github.com/cedar2025/Xboard) 衍生，遵循 **MIT**（Copyright (c) 2019 Tokumeikoi）。
- 节点后端如使用 Xboard-Node，遵循 **MPL-2.0**。
