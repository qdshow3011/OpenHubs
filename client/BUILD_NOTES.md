# OpenHubs client — build notes

Client half of the OpenHubs monorepo (repository still named shtong;
the same backend also serves the pure-VPN BestHubs app). Based on FlClash v0.9.5
(commit `deba70d80d2a`, GPL-3.0, Flutter 3.50.1, mihomo core v1.19.34),
rebranded and extended. See `README.md` for the user-facing description.

## Source and vendoring

- Source: upstream FlClash tree, copied with `cp -a`, all `.git` directories
  removed. No `.gitmodules` remains.
- Two submodules were empty in the shallow clone and were fetched via HTTPS
  as **vendored snapshots** (nested `.git` removed, not submodules):

  | Path | Upstream | Commit |
  | --- | --- | --- |
  | `core/Clash.Meta` | `github.com/chen08209/Clash.Meta`, branch `FlClash` | `fea29264f541cba170bb8b7dda84697aa1dbcc3b` (2026-11-21) |
  | `plugins/prism_ui` | `github.com/chen08209/prism_ui`, branch `main` | `ace24eedff50bcf66c0d052076e6f490629f80a5` (2026-11-28) |

  Both are used as-is, unmodified. To update, re-clone the same branches and
  replace the directories.

## Rebrand: FlClash → BestHubs → OpenHubs

- Package/bundle id `com.follow.clash` → `io.shtong.app` (Android, macOS,
  Windows, Linux, iOS); Dart package `fl_clash` → `shtong`
  (`package:shtong/…`, pubspec `name: shtong`).
- Display name → OpenHubs everywhere (`appDisplayName = 'OpenHubs'`; internal
  `appName = 'Shtong'` kept for autostart/WebDAV/user-agent compatibility);
  binary names → `OpenHubs` / `OpenHubs.exe`; core binary kept as
  `ShtongCore`; helper kept as `ShtongHelperService`; release files prefixed
  `shtong-` (`releaseFilePrefix = 'shtong'`).
- Repository `chen08209/FlClash` → `qdshow3011/shtong` (release condition in
  `.github/workflows/build.yaml`, update-checker URLs, release template).
- Tasker actions `com.follow.clash.action.*` → `io.shtong.app.action.*`.
- Deleted: `site/` (upstream website), `.github/workflows/pages.yaml`,
  `.github/homebrew_cask_template.rb`, `tool/build_site.sh`,
  `tool/render_site.mjs`; Homebrew, F-Droid and Telegram steps removed from CI
  and from the release contract (`tool/src/package/release_contract.dart`
  now covers only the release-notes template, the in-app updater and
  checksums; `test/tool/release_contract_test.dart` updated to match).
- New app icon (teal rounded square, three wave bars, dot):
  `assets/images/icon.png` (1024px) and `assets_source/images/icon/glyph.svg`
  plus `status_1/2/3.svg`; Android launcher foreground vectors rewritten.
  **Not yet regenerated**: macOS `AppIcon.appiconset` PNGs,
  `windows/runner/resources/app_icon.ico`, tray PNGs/ICOs — run
  `dart tool/generate_status_icons.dart` on a dev machine (needs
  `rsvg-convert`).

### Deliberately kept

- `FLCLASH_*` environment variables verbatim (compatibility):
  `FLCLASH_ACCEPT_DISCLAIMER`, `FLCLASH_CORE_DEBUG`, `FLCLASH_ROOT_STAGE` /
  `_GRANTED`, `FLCLASH_HELPER_OWNER_UID` / `_GID`, `FLCLASH_REAP_HELPER_SLEEP`,
  `FLCLASH_HOST_ARCH_*`.
- `flclash` deep-link scheme kept alongside `shtong`:
  `protocolSchemes = ['clash', 'clashmeta', 'shtong', 'besthubs', 'openhubs']`
  (AndroidManifest, macOS/iOS Info.plist, Linux packaging mime types).
- `flclash` in the Xboard subscription User-Agent (`shtong flclash`) — the
  keyword is what makes Xboard panels return Mihomo YAML.
- Upstream provenance: `chen08209/Clash.Meta` branch URL in
  `lib/views/about.dart`, fork pins (`chen08209/prism_ui`,
  `chen08209/code_forge`, `chen08209/window_manager`,
  `chen08209/launch_at_startup`, `chen08209/yaml_writer`,
  `chen08209/Clash.Meta`) and the fork sentence in `.agents/project.md`,
  the `v0.5.1-flclash.3` tag name there, and the historical
  `CHANGELOG.md` / `changelog.json` (kept as a record, not renamed).

## Xboard integration (`lib/features/xboard/`)

New module, ~2,900 lines, following the existing Riverpod + widget patterns.
Entry: Tools → Xboard (`lib/views/tools.dart`, `_XboardItem`).

| File | Contents |
| --- | --- |
| `models.dart` | Plans, subscribe/user info, nodes, payment methods, orders, tickets, invites, traffic logs, app config; `formatCents` (API prices are fen) / `formatBytes` |
| `api_client.dart` | Dio client, panel base-URL normalisation, `Authorization: <auth_data>` header, `{status,message,data}` envelope, ETag/304 `serverFetch`, subscription fetch with the `flclash` UA and `subscription-userinfo` header parsing |
| `state.dart` | Keep-alive `Xboard` notifier: login/register/forget, refresh user/subscribe/plans/servers/orders/payment methods/tickets/invite/traffic/app config, order create/checkout/check/cancel, ticket save/reply/close, invite generate, subscription reset, one-tap subscription import via the existing URL-profile path |
| `generated/xboard.g.dart` | **Hand-written** Riverpod generated file (mirrors the existing `lib/providers/generated/*.g.dart` pattern); overwritten by `dart run build_runner build` on a dev machine |
| `view.dart` | Auth form (login/register/forget) + account dashboard (traffic bar, expiry, reset day, limits, traffic log, import/reset subscription, logout) |
| `plans_view.dart` | Plans + order flow (payment methods, handling fees, payment URL/QR, order-status polling) |
| `nodes_view.dart` | Node list (meta info only) |
| `orders_view.dart` | Order list + detail (check status, cancel while pending) |
| `tickets_view.dart` | Ticket list, detail with reply/close, new-ticket form (level 0/1/2) |
| `invite_view.dart` | Invite stats, codes (tap to copy), generate |
| `xboard.dart` | Barrel; exported from `lib/features/features.dart` |

Design decisions (no toolchains on the build VM):

- **Tokens**: no `flutter_secure_storage` dependency exists, so the panel auth
  token and the subscription token are stored separately in the existing
  `Preferences` (SharedPreferences) layer (`lib/common/preferences.dart`:
  `get/saveXboardBaseUrl`, `get/saveXboardEmail`, `get/saveXboardAuthData`,
  `get/saveXboardSubscribeToken`, `clearXboardAuth`). Changing the panel URL
  clears auth.
- **Models**: plain Dart classes with manual `fromJson` (no freezed /
  json_serializable codegen available here). Price unit verified against the
  Xboard backend: DB prices are yuan, the API multiplies by 100 → API values
  are fen, displayed as raw/100. Ticket `level` is 0/1/2 (Low/Medium/High).
- **l10n**: 100 `xboard*` keys added to `arb/intl_en.arb` +
  `arb/intl_zh.arb`, the abstract class in `lib/l10n/l10n.dart`, and all 7
  generated locale files (non-zh locales use the English text, exactly what
  `flutter gen-l10n` would emit). The generated files were **hand-edited**;
  re-run `flutter gen-l10n` on a dev machine.
- Existing subscription/file/custom profile flows are untouched; the
  one-tap import reuses `profilesActionProvider.addProfileFromLink`.

## iOS scaffold (`ios/`, UNVERIFIED)

New: Runner target (`Shtong`, `io.shtong.app`, iOS 13.0+) plus a Network
Extension target `PacketTunnel` (`io.shtong.app.PacketTunnel`) with
entitlements (packet-tunnel-provider, VPN API, shared app group
`group.io.shtong.app`). `PacketTunnelProvider.startTunnel` fails closed —
the mihomo core is **not** integrated on iOS. `lib/core/ios_core_stub.dart`
is a Dart-side stub that only documents the gap (throws
`UnimplementedError`); it is not wired into `lib/core/controller.dart`.
See `ios/README.md` for the remaining work (core build, signing with an
Apple Developer account, first `pod install` + Xcode build, CI job).
The iOS app-icon set is intentionally empty in the scaffold — generate it
from `assets_source/images/icon/glyph.svg` on a Mac.

## Verification done on this VM (no Flutter/Dart/Go/Rust toolchains)

- Grep: zero remaining `FlClash`, `fl_clash`, `com.follow.clash` outside the
  intentional leftovers listed above; zero `FlClash-` prefixes; no Homebrew /
  F-Droid / Telegram references in `.github/workflows/build.yaml`,
  `tool/src/package/release_contract.dart` or its test; `site/` absent;
  no `.git` / `.gitmodules` anywhere in the tree.
- YAML: all 22 `*.yaml`/`*.yml` files (excluding vendored) parse with
  `yaml.safe_load`.
- Dart: brace/paren/bracket balance checked on all new/edited Dart files
  (xboard module, `tools.dart`, `features.dart`, `preferences.dart`,
  `ios_core_stub.dart`, l10n files) — balanced. Whole-`lib/` balance scan
  flags 10 upstream files; 6 are byte-identical to the source tree and the
  other 4 differ only in rebrand substitutions (imports/strings), so the
  imbalance comes from brackets inside string literals/regexes, not from
  edits. Every `xboard*` l10n key used in code exists in the abstract
  `AppLocalizations` class (89 used, 0 missing; 10 declared keys unused).
- iOS: `project.pbxproj` — 48 object IDs, all 24 chars, every reference
  resolves, braces balanced; scheme target IDs match; all 5 plists parse as
  XML; both asset-catalog JSON files parse.
- Counts: 1,528 files in the client tree excluding vendored snapshots
  (967 Dart files), 1,283 vendored files (`core/Clash.Meta` +
  `plugins/prism_ui`), 18 files under `ios/`, 11 files under
  `lib/features/xboard/` (+1 generated).

## NOT verified — needs a dev machine

- `flutter analyze`, `flutter test`, `flutter build` (any platform),
  `dart run build_runner build`, `flutter gen-l10n`, Go core build, Rust
  builds, `pod install` / Xcode open of `ios/`.
- The Xboard API client has never run against a live panel; endpoint paths
  follow the Xboard inventory (`research/xboard-inventory.md` §5) but no
  live call was made from this VM.
- Runtime behaviour of the rebrand (app launch, profile import, updater,
  release packaging) is unverified.

## Open items / decisions for the owner

- `AGENTS.md` says never write a personal email into the repo, but the
  rebrand set the deb/rpm packager email to `qdshow@gmail.com`
  (`linux/packaging/deb/make_config.yaml`,
  `linux/packaging/rpm/make_config.yaml`). Decide whether packaging
  metadata is exempt or should use a placeholder.
- Generated icons still carry the old glyph (see Rebrand above).
- No GitHub repo was created, nothing pushed or deployed, no secrets in the
  tree.
