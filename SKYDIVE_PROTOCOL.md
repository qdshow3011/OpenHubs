# Skydive 连接与代理协议（方案一第 13 项）

## 现状与根因（2026-12-17 研究结论）

旧版无法使用的原因不在模型，而在客户端与契约：

1. 没有「连接哪台电脑」的概念：隐式控制本机，用户打开后不知道会动哪台机器，
   也无法选择/配置目标。
2. 坐标系错位：服务端规划坐标归一到 0–1000，客户端却把 x/y 当绝对像素执行，
   点击全部落在屏幕左上角约 1000px 的方框内，几乎必然点错。
3. `confirm_needed` 动作客户端未实现：高风险计划确认后执行返回失败，任务中断；
   服务端把原始动作类型改写成 `confirm_needed` 后类型信息丢失。
4. `wait` 动作客户端未实现，直接判失败停任务。
5. `key` 动作服务端把按键放在 `text` 字段，客户端只读 `key` 字段，按了个空。
6. 演练（Dry-run）默认开启且提示弱，用户下指令后电脑不动，像是坏了。
7. 权限（屏幕录制/辅助功能）不预检，失败只有一句笼统提示，无修复路径。

客户端已修 1–7（目标选择/配置持久化、坐标换算、动作类型恢复、wait/key/scroll
补齐、演练默认关、打开即检测权限并给人话原因与系统设置入口）。

## 参照对象核实

OpenAI Skydive 真实存在：2026-12-14 在 ChatGPT macOS 桌面应用内推出，
语音/文字实时控制**本机**（不能远程控制另一台 Mac，也不能被手机控制），
需屏幕录制 + 辅助功能授权，敏感动作暂停待用户审查，用户动鼠标/键盘即接管，
Stop 或双击 Esc 立即停止，屏幕视频与麦克风音频不留存。
本实现参照其交互原则：目标明确（本机具名展示）、权限前置检测、状态可见、
随时停止、高风险强制确认不可关闭；在此之上按方案要求增加多电脑目标
选择/配置（OpenAI 版没有远程目标，本产品的增量）。

## 客户端与服务端的现有契约（已在用）

`POST aiRunInternalApp(app=skydive, options)`，options 新增字段
（服务端可忽略未知字段，向后兼容）：

- `action: "plan"`（旧客户端只发 `mode`，服务端默认 plan 兜底）
- `coordinate_space: "normalized_0_1000"`，`screen: {width, height}`
  为目标屏幕在驱动坐标系下的尺寸，客户端负责换算回像素/点
- `target: {id, name, local, platform}`，本次将控制的电脑
- 其余不变：`screenshot`（data URI）、`dry_run`、`step`、`platform`、`history`

服务端返回 `extra.actions[]`，每项
`{type, action_type, confirm, x, y, text, app, reason, risk}`，坐标 0–1000。

### 服务端已修（2026-12-17 部署现网，代码不在本分支，只在现网）

`AiInternalAppRunner::normalizeSkydiveAction` 原把高风险动作的 `type`
改写为 `confirm_needed`（规划提示词亦如此要求模型），原始类型丢失。
现网已改为：保留原始 `type` 并另加 `confirm: true` 与 `action_type`
（= 原始 type）；高风险关键词只升级 `risk=high` + `confirm=true`，
不再改写 type；提示词同步要求模型保留真实 type、confirm 标高风险。
旧形态 `type: confirm_needed` 仍作兼容输入（confirm=true，客户端
残留字段猜测恢复逻辑保留）。客户端凭 risk=high / confirm 触发
强制确认，无需再改。部署前后路由均为 475 条且清单一致。

## 远程电脑代理协议（代理与客户端均已实现，待真机实测）

桌面代理已实现于 `tools/skydive-agent/`（单文件 Python 标准库，
macOS/Windows/Linux，含配对、HMAC 鉴权、截图/动作执行、安全门、
健康检查与测试，部署见该目录 README）。客户端已接入
（`ai_skydive_remote.dart` + Skydive 页）：添加/编辑电脑时填配对码
即完成配对、令牌存本地偏好（与目标列表分开、删电脑一并删）；
「测试」走 `GET /health` 确认代理身份与配对状态；选远程目标执行时
与本机共用规划循环，截图经代理回传、动作逐个下发、高风险逐项
确认后带 `confirmed:true`（代理回 `confirm_required` 时再确认重发）、
禁止清单不下发、断连/stop 即停且绝不转而控制本机。协议细节
（challenge/pair/health/confirmed 等扩展字段）以代理 README 为准：

- 代理监听 TCP 8765（客户端默认端口，可改），仅局域网/本机回环，
  不得裸奔公网；跨网走 VPN 组网后填组网地址。
- 配对：代理首次启动生成一次性配对码，用户在客户端添加电脑时输入；
  配对后双方保存长期令牌，后续连接用令牌做 HMAC 挑战应答，
  令牌不进聊天、不进仓库。
- 通道：WebSocket（`ws://address:port/skydive`），JSON 消息：
  - 连接后代理先发 `{kind:"challenge", nonce, paired}`（挑战应答的
    nonce 来源）；首次配对客户端发 `{kind:"pair", code}`，代理回
    `{kind:"paired", token}`，客户端保存令牌（配对码单次使用、
    10 分钟过期、连错 5 次作废）。
  - 客户端 → 代理：`{kind:"hello", token_proof}`（`token_proof` 为
    `HMAC_SHA256(令牌, nonce)` 十六进制）、`{kind:"screenshot"}`、
    `{kind:"action", action:{...}}`、`{kind:"stop"}`
  - 代理 → 客户端：`{kind:"ready", name, platform, screen:{width,height},
    permissions:{screen, control}}`、
    `{kind:"screenshot", png_base64}`、
    `{kind:"action_result", ok, error}`、`{kind:"stopped"}`，
    协议层错误为 `{kind:"error", error}`。
  - 动作坐标默认 0–1000 归一化，代理按本机屏幕换算像素；高风险动作
    客户端逐项确认后须带 `confirmed:true` 下发，否则代理回
    `action_result{ok:false, code:"confirm_required"}`。
  - 健康检查：`GET http://address:port/health` 返回
    `{ok, service, version, name, platform, paired, dry_run}`，
    供连通测试升级为代理身份确认（不含令牌/配对码）。
- 安全门在**执行端**（代理）同样强制：禁止清单直接拒绝，高风险动作
  必须经用户在客户端逐项确认后才下发，代理侧不接受「免确认」开关；
  代理本机有物理停止手段（托盘菜单/快捷键），断连即停。
- 截图只用于当步规划，代理与客户端均不落盘、不进历史同步。
