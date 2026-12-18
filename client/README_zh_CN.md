<div align="center">

<img src="assets/images/icon.png" alt="BestHubs" width="88">

# BestHubs

基于 ClashMeta 的多平台代理客户端，简单易用，开源无广告。

[English](README.md) · **简体中文**

[![Release](https://img.shields.io/github/v/release/qdshow3011/OpenHubs?style=flat-square&label=release)](https://github.com/qdshow3011/OpenHubs/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/qdshow3011/OpenHubs/total?style=flat-square&logo=github)](https://github.com/qdshow3011/OpenHubs/releases)
[![License](https://img.shields.io/github/license/qdshow3011/OpenHubs?style=flat-square)](LICENSE)

[下载](#下载) · [更新日志](CHANGELOG.md) · [从源码构建](#从源码构建)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="BestHubs dashboard on a MacBook and a phone" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## 基于 FlClash

BestHubs基于 [FlClash](https://github.com/chen08209/FlClash) v0.9.5
（作者 [chen08209](https://github.com/chen08209)/concord-net），使用
[mihomo (Clash.Meta)](https://github.com/MetaCubeX/mihomo) 内核，遵循
[GPL-3.0 许可证](LICENSE)。相对上游的改动：

- **品牌更名**：FlClash → BestHubs；包名/ Bundle ID 为 `io.shtong.app`；
  发布文件以 `besthubs-` 开头；更换了应用图标。
- **Xboard 集成**：内置 Xboard 面板客户端（账号、套餐、订单、节点、工单、
  邀请），支持一键导入订阅。见下文 [Xboard](#xboard)。
- **iOS 脚手架**：新增 `ios/` 目录，包含 Runner 目标与 Network Extension
  目标。**未经验证**——iOS 端尚未集成 mihomo 内核。见 [ios/README.md](ios/README.md)。
- **已移除**：上游官网（`site/`）、Homebrew cask、F-Droid 仓库与 Telegram
  发布通知。发布仅通过 GitHub Releases。

上游项目在 [github.com/chen08209/FlClash](https://github.com/chen08209/FlClash)；
共享客户端行为的问题可能已在上游修复。

## 功能

- **一个应用覆盖 Android、Windows、macOS 与 Linux**，桌面端提供 x64 与 ARM64 构建。
- **mihomo (Clash.Meta) 内核**，支持规则分流、代理组、延迟测试、系统代理与 TUN 模式。
- **订阅配置**：可从订阅链接或文件导入，内置编辑器、覆写脚本、自定义规则、代理与代理组。
- **Xboard 面板支持**：在「工具 → Xboard」登录 Xboard 面板，查看流量与到期时间、购买套餐、
  查询订单、浏览节点、提交工单、管理邀请，并可一键把面板订阅导入为配置。
- **实时视图**：连接、请求、DNS 查询与日志。
- **Material You 设计与苹果风格交互**：动态取色、浅色与深色主题、连续圆角、可在高度间吸附的
  底部表单，以及随手机到桌面自适应的布局。
- **备份与恢复**：通过 WebDAV 或本地文件。
- **平台特性**：Android 快捷设置磁贴、应用分流与 Android TV 支持；桌面端托盘菜单与全局快捷键。
- **开源无广告**，遵循 GPL-3.0 许可证。

## 下载

最新构建请前往 [GitHub Releases](https://github.com/qdshow3011/OpenHubs/releases/latest)。

| 平台 | 安装包 | 说明 |
| --- | --- | --- |
| Android | `arm64`（arm64-v8a）、`armv7`（armeabi-v7a）与 `amd64`（x86_64）的 APK | 大多数手机用 `arm64`。 |
| Windows 10 及以上 | 安装版（`.exe`）或便携版（`.zip`），x64 与 ARM64 | 骁龙等 ARM 笔记本选 ARM64。 |
| macOS 12 及以上 | Apple Silicon 与 Intel 的 DMG | 见下方首次启动说明。 |
| Linux | `.deb`、`.rpm` 与 AppImage，x64 与 ARM64 | 见下方托盘说明。 |
| iOS | 暂不提供 | 仅脚手架，内核未集成。见 [ios/README.md](ios/README.md)。 |

<p>
  <a href="https://github.com/qdshow3011/OpenHubs/releases/latest"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**macOS 首次启动**

应用未经过公证，macOS 首次会拒绝打开。拖入「应用程序」后执行
`xattr -dr com.apple.quarantine /Applications/BestHubs*.app`，或在「系统设置 → 隐私与安全性」
中选择「仍要打开」。后续更新在应用内完成。

**Linux 托盘图标**

托盘图标是 StatusNotifierItem。KDE Plasma、XFCE 及大多数面板可直接显示；GNOME 需要安装
AppIndicator 与 KStatusNotifierItem Support 扩展。

**无人值守桌面端**

BestHubs仅在接受免责声明后启动内核。在无人点击的环境（如容器）中，可在应用环境变量中设置
`FLCLASH_ACCEPT_DISCLAIMER=1`，首次启动即自动接受。

## 使用

**从链接导入配置**。以下形式的链接会在BestHubs中导入订阅。`clashmeta://` 与 `shtong://`
协议同样可用。

```text
clash://install-config?url=<URL 编码后的订阅链接>
```

**在 Android 上自动化**。Tasker、MacroDroid 等应用可通过启动 Activity 执行以下操作来
启动、停止或切换代理：

```text
io.shtong.app.action.START
io.shtong.app.action.STOP
io.shtong.app.action.TOGGLE
```

在电脑上，同样可用 adb 实现：

```bash
adb shell am start -a io.shtong.app.action.TOGGLE
```

## Xboard

打开**工具 → Xboard 账号**，输入面板地址、邮箱与密码登录（注册与找回密码在同一页）。
登录后，账号页显示已用/剩余流量、到期时间、重置日与设备数/速率限制，并可进入套餐、
节点、订单、工单与邀请页。

- **套餐**：浏览游客或账号套餐，选择计费周期，在应用内支付（支付链接/二维码，
  随后轮询订单状态），也可前往面板网站购买。
- **订阅导入**：在账号页点「导入订阅」，即按面板订阅链接创建一个 URL 配置，
  并使用面板可识别为 Mihomo 客户端的 User-Agent，使面板返回 Mihomo YAML。
  `subscription-userinfo` 响应头中的流量信息会显示在账号页。面板登录 token 与
  订阅 token 分开保存在应用设置中。
- **节点**：面板节点列表仅供参考（名称、类型、标签、倍率、在线/离线）。节点选择
  仍通过导入的配置中的代理组完成。
- **工单/邀请**：提交、回复与关闭工单；查看邀请码与佣金统计，生成新的邀请码。

Xboard 代码在 `lib/features/xboard/`（`api_client.dart`、`models.dart`、`state.dart`、
`view.dart`、`plans_view.dart`、`nodes_view.dart`、`orders_view.dart`、
`tickets_view.dart`、`invite_view.dart`）。

## 从源码构建

需要 [Flutter](https://docs.flutter.dev/get-started/install) 3.50（发布构建使用 3.50.1）、
[Go](https://go.dev/dl/) 1.27 与通过 rustup 安装的 [Rust](https://rustup.rs/)。各平台需在
对应宿主机上构建，Android 除外，可在任意平台构建。

```bash
git clone https://github.com/qdshow3011/OpenHubs.git
cd shtong/client
flutter pub get
dart run tool/package.dart android   # 或 windows、macos、linux
```

安装包输出到 `dist/`。Go 内核与 Rust 库在 Flutter 构建过程中一并编译。

| 平台 | 还需要 |
| --- | --- |
| Android | 含 NDK 的 Android SDK。加 `--arch arm64` 可只构建单一 ABI。 |
| Windows | 用于编译内核的 GCC（MinGW-w64），以及制作安装包的 [Inno Setup](https://jrsoftware.org/isinfo.php) 6。 |
| macOS | Xcode 与 Node.js，脚本会通过 npm 安装 `appdmg`。 |
| Linux | Debian 或 Ubuntu，脚本会通过 apt 安装构建依赖并下载 `appimagetool`。 |

其余选项见 `dart run tool/package.dart --help`，例如用 `--targets` 只构建部分包格式，
或用 `--dry-run` 列出一次运行会写出的文件。

修改模型、Provider 或数据库结构后，构建前请先运行代码生成
（`dart run build_runner build` 与 `flutter gen-l10n`）；树中已签入的生成文件
会被其覆盖。

### 内置的依赖

以下两个上游仓库以快照形式内置（非 git 子模块），因为原始克隆是浅克隆：

| 路径 | 上游 | 提交 |
| --- | --- | --- |
| `core/Clash.Meta` | [github.com/chen08209/Clash.Meta](https://github.com/chen08209/Clash.Meta)（分支 `FlClash`） | `fea29264f541cba170bb8b7dda84697aa1dbcc3b`（2026-11-21） |
| `plugins/prism_ui` | [github.com/chen08209/prism_ui](https://github.com/chen08209/prism_ui)（分支 `main`） | `ace24eedff50bcf66c0d052076e6f490629f80a5`（2026-11-28） |

两者均原样使用、未作修改。更新时请重新克隆对应分支并替换整个目录
（同时删除其中嵌套的 `.git`）。

### 应用图标

应用图标是新设计的标记（青色圆角方块、三条波形与一个圆点），源文件为
`assets_source/images/icon/glyph.svg`，1024px 成品为 `assets/images/icon.png`。
已生成的 macOS 图标集、Windows `.ico` 与托盘图标仍是旧的上游图形：
请在开发机上用 `dart tool/generate_status_icons.dart` 重新生成（需要
`rsvg-convert`）。

## 支持

为仓库点 Star 是最简单的支持方式。Bug 与功能请求请提交到
[GitHub Issues](https://github.com/qdshow3011/OpenHubs/issues)。

<a href="https://star-history.com/#qdshow3011/OpenHubs&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=qdshow3011/OpenHubs&type=Date&theme=dark">
    <img alt="Star history" src="https://api.star-history.com/svg?repos=qdshow3011/OpenHubs&type=Date" width="640">
  </picture>
</a>

## 许可证

Shtong 遵循 [GPL-3.0 许可证](LICENSE)。
