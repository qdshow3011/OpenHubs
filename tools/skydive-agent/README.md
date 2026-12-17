# Skydive 桌面代理（skydive-agent）

常驻在**被控制的那台电脑**上的小程序。OpenHubs 客户端选远程目标时，
通过它截图、执行点击/输入等动作。协议见仓库根目录 `SKYDIVE_PROTOCOL.md`。

- 单文件 Python 3.8+，只用标准库，不用装任何包。
- 支持 macOS / Windows / Linux（X11）。Wayland 下键鼠控制不可用（xdotool 限制），
  代理会如实报告 `control: false`。
- 截图只在内存里传给客户端，不落盘、不进日志；输入的文字不进日志。

## 在目标电脑上部署（5 分钟）

1. 把本目录（或只要 `skydive_agent.py`）拷到目标电脑，确认有 Python 3：
   `python3 --version`（Windows 用 `py --version`）。
2. 启动：
   - macOS / Linux：`./start.sh`（默认只监听本机；局域网可达用 `./start.sh --lan`）
   - Windows：双击 `start.bat`（默认带 `--lan`，因为远程控制必然跨机）
   - 手工：`python3 skydive_agent.py --lan`
3. 首次启动窗口会打印**一次性配对码**（如 `123-456`，10 分钟有效）。
   在 OpenHubs 客户端「添加电脑」时填这台电脑的局域网 IP、端口 8765 和配对码。
   配对成功后双方保存长期令牌（代理侧在 `~/.skydive-agent/config.json`，
   权限 0600），以后连接自动用 HMAC 挑战应答，不再需要配对码。
4. 平台权限（不授权动作会失败，代理 `ready` 里会报告哪项没过）：
   - macOS：系统设置 > 隐私与安全性 > **屏幕录制** 与 **辅助功能**，
     允许运行代理的终端/Python。授权后重启代理。
   - Windows：一般无需授权；但代理与被控程序须同权限级别
     （管理员窗口需要代理也以管理员运行）。
   - Linux：装 `xdotool`（键鼠）和 `scrot` / `gnome-screenshot` /
     ImageMagick 之一（截图）。
5. 验证：浏览器打开 `http://<目标电脑IP>:8765/health`，
   应返回 `{"ok": true, "service": "skydive-agent", ...}`。

## 常用参数

| 参数 | 作用 |
|---|---|
| `--lan` | 监听所有网卡（局域网/VPN 可达）。不带则只监听 127.0.0.1 |
| `--host IP --port N` | 指定监听地址/端口（默认 127.0.0.1:8765） |
| `--name 名字` | 客户端里显示的电脑名（默认主机名） |
| `--dry-run` | 演练：校验动作但绝不执行，截图也禁用 |
| `--reset-pairing` | 吊销旧令牌、发新配对码（换客户端/怀疑泄露时用） |
| `--stop-file 路径` | 该文件出现时代理自动停止（脚本/托盘停止手段） |
| `--config 路径` | 令牌文件位置（默认 `~/.skydive-agent/config.json`） |

## 安全注意（必读）

- **只在可信网络用**：同一局域网或 VPN 组网内。**绝不要**把 8765 端口
  做路由器端口转发暴露到公网；代理默认拒绝绑定公网 IP，`--lan` 也只应
  出现在可信局域网。跨网请先组 VPN，再填组网地址。
- 配对码等于钥匙：只当面/私下给自己的客户端输入，不要发到聊天群或仓库；
  10 分钟过期、单次使用、连错 5 次自动作废换新码。
- 令牌文件 `~/.skydive-agent/config.json` 不要拷贝分享；泄露后用
  `--reset-pairing` 吊销重配。
- 高风险动作（付款/删除/发送/输密码/安装/系统设置等）必须由用户在客户端
  逐项确认后才下发，代理侧强制校验、**不接受任何免确认开关**；
  禁止清单（绕过验证码、批量注册、盗取等）代理直接拒绝。
- 本机物理停止：代理窗口按 `Ctrl+C` 或直接关窗口；客户端断开连接时代理
  自动停止当前动作。同时只允许一个客户端控制。
- 代理没有托盘图标/全局快捷键（标准库做不到跨平台）；需要常驻后台时
  用系统自带方式（macOS launchd / Windows 任务计划 / Linux systemd user），
  并保留 `--stop-file` 作为停止手段。

## 协议速览（与 SKYDIVE_PROTOCOL.md 一致）

WebSocket `ws://地址:8765/skydive`，JSON 消息。连接后代理先发
`{kind:"challenge", nonce, paired}`；首次配对发 `{kind:"pair", code}`，
回 `{kind:"paired", token}`（客户端保存令牌）；以后发
`{kind:"hello", token_proof}`，其中
`token_proof = HMAC_SHA256(令牌, nonce)` 的十六进制，代理回
`{kind:"ready", name, platform, screen:{width,height},
permissions:{screen,control}}`。之后 `{kind:"screenshot"}` →
`{kind:"screenshot", png_base64}`；`{kind:"action", action:{...}}` →
`{kind:"action_result", ok, error}`；`{kind:"stop"}` → `{kind:"stopped"}`。

动作 `type`：`click` / `double_click` / `type` / `key` / `scroll` /
`open_app` / `wait` / `done`，以及服务端改写的 `confirm_needed`
（代理按残留字段恢复原类型并强制确认）。坐标默认 0–1000 归一化
（`coordinate_space:"normalized_0_1000"`），代理按本机屏幕换算像素；
也可传 `coordinate_space:"pixel"`。高风险动作须带 `confirmed:true`
（用户已在客户端逐项确认），否则回 `code:"confirm_required"`。
`wait` 用 `seconds`（默认 2、上限 30，可被 stop 打断）；
`key` 读 `key` 字段、缺失时读 `text`（兼容服务端旧字段）；
`scroll` 方向读 `text` 里的 up/上 或 `delta_y` 符号，`amount` 为格数。

## 开发与测试

```sh
python3 -m unittest -v   # 单元 + 本机 WebSocket 冒烟（假驱动，不动真鼠标）
python3 skydive_agent.py --dry-run --port 18765   # 本机演练启动
curl http://127.0.0.1:18765/health
```

未做：打包成签名安装包（.app/.exe）、托盘图标与全局停止快捷键、
TLS（`wss://`，靠可信网络/VPN 兜底）、多显示器选择（只控主屏）。
