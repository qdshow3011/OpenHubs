<div align="center">

<img src="assets/images/icon.png" alt="BestHubs" width="88">

# BestHubs

A multi-platform proxy client based on ClashMeta. Simple to use, open source and ad-free.

**English** · [简体中文](README_zh_CN.md)

[![Release](https://img.shields.io/github/v/release/qdshow3011/OpenHubs?style=flat-square&label=release)](https://github.com/qdshow3011/OpenHubs/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/qdshow3011/OpenHubs/total?style=flat-square&logo=github)](https://github.com/qdshow3011/OpenHubs/releases)
[![License](https://img.shields.io/github/license/qdshow3011/OpenHubs?style=flat-square)](LICENSE)

[Download](#download) · [Changelog](CHANGELOG.md) · [Build from source](#build-from-source)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="BestHubs dashboard on a MacBook and a phone" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## Based on FlClash

BestHubs is based on [FlClash](https://github.com/chen08209/FlClash) v0.9.5
by [chen08209](https://github.com/chen08209)/concord-net, with the
[mihomo (Clash.Meta)](https://github.com/MetaCubeX/mihomo) core, and is released
under the [GPL-3.0 license](LICENSE). Changes from upstream:

- **Rebrand**: FlClash → BestHubs; package/bundle id `io.shtong.app`;
  release files prefixed `besthubs-`; new app icon.
- **Xboard integration**: a built-in Xboard panel client (account, plans,
  orders, nodes, tickets, invites) with one-tap subscription import. See
  [Xboard](#xboard) below.
- **iOS scaffold**: a new `ios/` directory with a Runner target and a Network
  Extension target. It is **unverified** — the mihomo core is not integrated
  on iOS yet. See [ios/README.md](ios/README.md).
- **Removed**: the upstream website (`site/`), the Homebrew cask, the F-Droid
  repository and the Telegram release notifications. Releases are published
  only on GitHub.

The upstream project is developed at
[github.com/chen08209/FlClash](https://github.com/chen08209/FlClash); bugs in
the shared client behaviour may already be fixed there.

## Features

- **One app for Android, Windows, macOS and Linux**, with x64 and ARM64 builds on the desktop.
- **mihomo (Clash.Meta) core** with rule routing, proxy groups, latency tests, system proxy and TUN mode.
- **Profiles** from a subscription link or a file, with a built-in editor, override scripts, and custom rules,
  proxies and proxy groups.
- **Xboard panel support**: log in to an Xboard panel from Tools → Xboard, view traffic and expiry, buy plans,
  check orders, browse nodes, open tickets and manage invites — and import the panel subscription as a profile
  in one tap.
- **Live views** of connections, requests, DNS queries and logs.
- **Material You design with Apple-style interaction**: dynamic color, light and dark themes, continuous corners,
  sheets that snap between heights, and layouts that adapt from phones to desktops.
- **Backup and restore** through WebDAV or a local file.
- **Platform touches**: a Quick Settings tile, per-app proxy and Android TV support on Android; a tray menu and
  global hotkeys on the desktop.
- **Open source and ad-free**, licensed under GPL-3.0.

## Download

Get the latest build from [GitHub Releases](https://github.com/qdshow3011/OpenHubs/releases/latest).

| Platform | Packages | Notes |
| --- | --- | --- |
| Android | APK for `arm64` (arm64-v8a), `armv7` (armeabi-v7a) and `amd64` (x86_64) | Most phones use `arm64`. |
| Windows 10 and later | Installer (`.exe`) or portable `.zip`, for x64 and ARM64 | Pick ARM64 on Snapdragon and other ARM laptops. |
| macOS 12 and later | DMG for Apple Silicon and Intel | See the first-launch note below. |
| Linux | `.deb`, `.rpm` and AppImage, for x64 and ARM64 | See the tray note below. |
| iOS | Not available | Scaffold only, core not integrated. See [ios/README.md](ios/README.md). |

<p>
  <a href="https://github.com/qdshow3011/OpenHubs/releases/latest"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**macOS first launch**

The app is not notarized, so macOS refuses to open it the first time. After dragging it to Applications, run
`xattr -dr com.apple.quarantine /Applications/BestHubs*.app`, or choose Open Anyway under System Settings > Privacy &
Security. Later updates install from inside the app.

**Linux tray icon**

The tray icon is a StatusNotifierItem. KDE Plasma, XFCE and most panels show it as is; GNOME needs the
AppIndicator and KStatusNotifierItem Support extension.

**Unattended desktop**

BestHubs starts the core only after the disclaimer is accepted. Where nobody can click it, such as a container, set
`FLCLASH_ACCEPT_DISCLAIMER=1` in the app's environment to accept it on first launch.

## Usage

**Import a profile from a link.** Opening a link in this form imports the subscription into BestHubs. The `clashmeta://`
and `shtong://` schemes work the same way.

```text
clash://install-config?url=<URL-encoded subscription link>
```

**Automate on Android.** Tasker, MacroDroid and similar apps can start, stop or toggle the proxy by starting an
activity with one of these actions:

```text
io.shtong.app.action.START
io.shtong.app.action.STOP
io.shtong.app.action.TOGGLE
```

From a computer, the same works over adb:

```bash
adb shell am start -a io.shtong.app.action.TOGGLE
```

## Xboard

Open **Tools → Xboard** and enter the panel URL, email and password to log in
(register and password reset are on the same page). Once logged in, the account
page shows traffic used/remaining, expiry, reset day and device/speed limits,
and links to plans, nodes, orders, tickets and invites.

- **Plans**: browse guest or account plans, pick a billing period, pay in the
  app (payment URL/QR code, then poll the order status), or buy from the
  panel's website.
- **Subscription import**: on the account page, "Import subscription" creates
  a URL profile from the panel's subscription link, with a User-Agent the
  panel recognises as a Mihomo client, so the panel returns Mihomo YAML.
  Traffic from the `subscription-userinfo` response header is shown on the
  account page. The panel login token and the subscription token are stored
  separately in app settings.
- **Nodes**: the panel's node list is shown for reference only (name, type,
  tags, rate, online/offline). Node selection still happens through the
  imported profile's proxy groups.
- **Tickets / invites**: open, reply to and close support tickets; view invite
  codes and commission stats, and generate new invite codes.

The Xboard code lives in `lib/features/xboard/` (`api_client.dart`, `models.dart`,
`state.dart`, `view.dart`, `plans_view.dart`, `nodes_view.dart`, `orders_view.dart`,
`tickets_view.dart`, `invite_view.dart`).

## Build from source

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 (release builds use 3.50.1),
[Go](https://go.dev/dl/) 1.27 and [Rust](https://rustup.rs/) installed through rustup. Each platform builds on its own
host, except Android, which builds anywhere.

```bash
git clone https://github.com/qdshow3011/OpenHubs.git
cd shtong/client
flutter pub get
dart run tool/package.dart android   # or windows, macos, linux
```

Packages land in `dist/`. The Go core and the Rust libraries are compiled as part of the Flutter build.

| Platform | Also needed |
| --- | --- |
| Android | Android SDK with the NDK. Add `--arch arm64` to build a single ABI. |
| Windows | GCC (MinGW-w64) for the core and [Inno Setup](https://jrsoftware.org/isinfo.php) 6 for the installer. |
| macOS | Xcode and Node.js. The script installs `appdmg` through npm. |
| Linux | Debian or Ubuntu. The script installs the build packages with apt and downloads `appimagetool`. |

Run `dart run tool/package.dart --help` for the remaining options, such as `--targets` to build only some package formats or `--dry-run` to list the files a run would write.

After changing models, providers or the database schema, run the code generation
(`dart run build_runner build` and `flutter gen-l10n`) before building; the
generated files in the tree are checked-in snapshots and are overwritten by it.

### Vendored dependencies

Two upstream repositories are vendored as snapshots (not git submodules) because
the original clone was shallow:

| Path | Upstream | Commit |
| --- | --- | --- |
| `core/Clash.Meta` | [github.com/chen08209/Clash.Meta](https://github.com/chen08209/Clash.Meta) (branch `FlClash`) | `fea29264f541cba170bb8b7dda84697aa1dbcc3b` (2026-11-21) |
| `plugins/prism_ui` | [github.com/chen08209/prism_ui](https://github.com/chen08209/prism_ui) (branch `main`) | `ace24eedff50bcf66c0d052076e6f490629f80a5` (2026-11-28) |

Both are used as-is, unmodified. To update them, re-clone the same branches and
replace the directories (and remove any nested `.git`).

### App icon

The app icon is a new mark (teal rounded square, three wave bars and a dot),
drawn from `assets_source/images/icon/glyph.svg` (source) and
`assets/images/icon.png` (1024px). The generated macOS icon set, the Windows
`.ico` and the tray icons still carry the old upstream glyph: regenerate them
on a dev machine with `dart tool/generate_status_icons.dart` (needs
`rsvg-convert`).

## Support

Starring the repository is the easiest way to support the project. Bugs and
feature requests go to [GitHub Issues](https://github.com/qdshow3011/OpenHubs/issues).

<a href="https://star-history.com/#qdshow3011/OpenHubs&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=qdshow3011/OpenHubs&type=Date&theme=dark">
    <img alt="Star history" src="https://api.star-history.com/svg?repos=qdshow3011/OpenHubs&type=Date" width="640">
  </picture>
</a>

## License

BestHubs is released under the [GPL-3.0 license](LICENSE).
