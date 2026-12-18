# OpenHubs 改名审计（shtong 仓库，基线 eced20a，分支 feature/openhub-rename）

基线 `git grep -i besthubs`：433 处 / 135 文件。客户端显示名此前已是 OpenHubs
（appDisplayName、iOS/Android/macOS 显示名、arb 文案），残留集中在桌面打包名、
CI 标识、协议/兼容标识与共享服务端品牌。

## 分类与处置

### ① OpenHubs 客户端用户可见文案/标识 —— 已改
- client/android/app/src/debug/AndroidManifest.xml：调试版标签 BestHubs Debug → OpenHubs Debug
- client/android/app/src/main/assets/mitm_ca/module.prop：name/author/description → OpenHubs
- client/lib/common/mitm_trust.dart：证书文件名 BestHubs CA.crt → OpenHubs CA.crt；
  NSS nickname BestHubs MITM CA → OpenHubs MITM CA，旧名与更早的四海通 MITM CA
  一并保留在 nicknames 识别列表（旧安装仍可检查/移除）
- client/lib/features/xboard/ai_ppt_data_view.dart：导出文件名 besthubs-* → openhubs-*
- client/lib/features/xboard/ai_chat_store.dart：历史导出包 'app': 'besthubs' → 'openhubs'
  （导入端不校验该字段，旧导出包仍可导入）
- URL scheme 新增 openhubs://、保留 besthubs://（旧链接兼容）：
  AndroidManifest.xml、ios/Runner/Info.plist、macos/Runner/Info.plist、
  lib/common/protocol.dart protocolSchemes（桌面此前未注册 besthubs，一并补齐）、
  linux 三种打包 supported_mime_type、inno_setup.iss 清理列表
- client/ios/PacketTunnel/PacketTunnelProvider.swift:5 纯注释 → OpenHubs（合并注意行号）
- client/core/geo_ruleset.go:15 纯注释 → OpenHubs（镜像域名保留，见④）

### ② 构建/打包/CI 标识 —— 已改（注册标识不动，见保留项）
- Windows：CMake project/BINARY_NAME、runner 窗口标题、inno make_config
  app_name/display_name/executable_name → OpenHubs / OpenHubs.exe
  （app_id GUID 不变，升级走原安装目录；inno 新增 [InstallDelete] 清旧 BestHubs.exe，
  KillProcesses 名单新增 OpenHubs 且保留 BestHubs/Shtong 等旧名）
- Linux：CMake BINARY_NAME → OpenHubs；deb/rpm/appimage display_name/generic_name/keywords → OpenHubs
  （package_name: shtong 不变，dpkg/rpm 升级清理旧文件）
- macOS：dmg title/path → OpenHubs / OpenHubs.app（PRODUCT_NAME 此前已是 OpenHubs，
  原 BestHubs.app 路径为陈旧配置）
- CI：build.yaml 注释与 Release 标题 → OpenHubs；ios-testflight.yaml artifact 名
  besthubs-ios-* → openhubs-ios-*、xcarchive 名 → OpenHubs.xcarchive
- client/ios/ci_asc_signing.py：证书 CN/O 与 profile 名 → OpenHubs CI*，
  并继续删除旧名 BestHubs CI App/Tunnel profile 防孤儿累积
- sync-gitee-releases.yaml：User-Agent → openhubs-gitee-sync（GITEE_REPO 保留，见保留项）

### ⑤ 历史文档/注释 —— 已改（客户端与仓库级文档，按现状订正）
- README.md、client/README.md、client/README_zh_CN.md、client/BUILD_NOTES.md、
  client/ios/README.md、DEPLOY.md：当前品牌改为 OpenHubs 并注明双 App 共用后台；
  发布文件前缀订正为现状 shtong-（releaseFilePrefix 此前已改，文档陈旧）；
  历史更名链 FlClash → BestHubs → OpenHubs 如实保留
- DEPLOY.md 中 APP_NAME=BestHubs 示例保留（共享服务端设置，见③）并加注

### ③ 共享服务端 BestHubs 品牌 —— 保留（改动会波及 BestHubs 纯 VPN 现网/双站）
本基线服务端无按域名分品牌逻辑（grep getopenhubs 为零），双站文案在现网快照侧维护；
以下均为双 App 共用面，须待服务端双站分品牌方案统一处理，不在本分支盲改：
- 落地页/个人中心/管理后台/主题：server/resources/views/{landing,personal-center,admin*,
  legal}.blade.php、server/public/assets/personal-center.js、server/theme/shtong/*
- app_name 默认回退 'BestHubs'（约 25 处：Protocols/*、MailService、ConfigController、
  CommController、KnowledgeController、TicketService、MailLinkService、routes/web.php 等）：
  现网以 DB 设置为准；且 Protocols 中该值即订阅 proxy-group 名，改回退值在设置缺失时
  会改组名、断客户端已选节点映射
- 法务/主体：config/besthubs.php（文件名与 BESTHUBS_* 环境变量）、EntityService、
  LegalTextService、.env.example、composer.json、config/mail.php
- 知识库与手册：database/seeders/KnowledgeDocsSeeder.php、server/docs/manuals/*
  （双 App 用户共用同一知识库）
- 支付：PaymentChannelService 的 Stripe product/descriptor 'BestHubs'（共享商户面，
  改名涉及对账单识别，须与支付主体方案一并定）、WechatPay 插件
- AI 网关对外标识：AiGatewayService X-Title/owned_by、AiInternalAppService company、
  NoticeService 公告文案、admin-ai-manage 别名标签（别名本身见协议保留项）

### ④ 现网服务域名 getbesthubs.com / aaa.getbesthubs.com —— 保留
仓库内无 getopenhubs.com 的 API/证书/订阅证据（grep 为零）；已下发订阅 URL、
客户端 defaultPanelBaseUrl、DIRECT 直连规则（task.dart/http.dart）、ruleset 镜像、
AI base_url 默认值、发信域名均指向现网。切换前须先在服务端核实
aaa.getopenhubs.com 的 DNS/证书/API 与订阅兼容，再单独立项迁移：
- client/lib/features/xboard/api_client.dart:32、client/lib/core/ios.dart:712
- client/lib/common/task.dart:161,177-178、client/lib/common/http.dart:60-61（纯域名规则，未改）
- client/core/geo_ruleset.go:22、server/app/Services/GeoRuleSetConverter.php:16
- server/config/{ai,services,mail}.php、server/scripts/sync-ruleset-mirror.sh（服务器路径）
- 相关测试 fixture 同步保留

### 协议/兼容标识 —— 保留（改名即断兼容）
- 模型别名 besthubs/fast|balanced|coding|flagship：用户配置与 API 可见的模型 ID
  （server/config/ai.php、AiController ALIAS_KEYS、admin 模板、客户端/服务端测试）
- SSE 帧 event: besthubs 与 JSON 键 'besthubs'：服务端契约
  （api_client.dart、ai_web_chat.dart 及测试）
- 本地存储键 besthubs.*（announcements/autoConnect/ai.*）：改名须迁移，
  保留原键零风险；如需改名另立迁移项
- Artisan 命令 besthubs:* 与 Kernel 调度：现网 cron/运维脚本按名调用
- 订阅 proxy-group 名 'BestHubs' 的测试 fixture：代表服务端下发组名
- home_view.dart:572「若 BestHubs 正在联网，点按开关将由 OpenHubs 接管」：
  指另一个 App（纯 VPN 版），文案正确，保留
- CoreChannel.swift:203 localizedDescription == "BestHubs"：旧 VPN 配置迁移判断，保留
- 注册标识 io.shtong.app / PacketTunnel bundle id / App Group：ASC 已注册，
  改动断 TestFlight 与隧道（本就非 BestHubs 字样，仅记录边界）
- GITEE_REPO: BestHubs：Gitee 实际仓库名
- inno KillProcesses 中的 BestHubs、RemoveUserRegistrations 中的 besthubs scheme：
  旧安装清理，保留

## 合并冲突提示
- 与并行 VPN 修复分支：本分支仅动 PacketTunnelProvider.swift:5 注释一行；
  未触碰 task.dart、server/resources/rules/default.clash.yaml、ClashMeta.php
  （后两者 BestHubs 字样属③保留）。
