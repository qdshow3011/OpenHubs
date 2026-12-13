<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>BestHubs - AI 应用加速器，一键连接畅行全球</title>
<meta name="description" content="BestHubs 是 AI 应用加速器：线路加速让 ChatGPT、Claude、Gemini 等 AI 应用更快打开、更稳连接；模型直达一个账号直达约 20 个主流大模型，人民币计价、统一接口。">
<style>
*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI","PingFang SC","Microsoft YaHei",sans-serif;color:#172033;background:#f6f8fc;line-height:1.65}
a{text-decoration:none;color:inherit}.wrap{width:min(1180px,calc(100% - 40px));margin:auto}
header{position:fixed;inset:0 0 auto;z-index:20;background:rgba(8,18,38,.78);backdrop-filter:blur(16px);border-bottom:1px solid rgba(255,255,255,.12)}
.nav{height:72px;display:flex;align-items:center;gap:28px;color:#fff}.logo{font-size:27px;font-weight:900;letter-spacing:-.04em}.logo span{color:#5eead4}
.navlinks{display:flex;gap:24px;margin-left:auto;font-size:15px;color:#dbe7ff}.actions{display:flex;gap:10px}
.btn{display:inline-flex;align-items:center;justify-content:center;min-height:44px;padding:0 20px;border-radius:999px;font-weight:750;border:1px solid transparent;transition:.2s}
.btn:hover{transform:translateY(-1px)}.btn-primary{background:linear-gradient(135deg,#14b8a6,#2563eb);color:#fff;box-shadow:0 12px 30px rgba(20,184,166,.28)}
.btn-ghost{color:#fff;border-color:rgba(255,255,255,.35);background:rgba(255,255,255,.08)}.btn-light{background:#fff;color:#0f2b57}
.hero{padding:158px 0 92px;color:#fff;background:radial-gradient(circle at 82% 18%,rgba(45,212,191,.42),transparent 34%),radial-gradient(circle at 12% 82%,rgba(37,99,235,.5),transparent 38%),linear-gradient(135deg,#07142e,#0b2d5c 58%,#073b4c)}
.eyebrow{display:inline-block;padding:6px 13px;border:1px solid rgba(94,234,212,.45);border-radius:999px;color:#99f6e4;background:rgba(20,184,166,.12);font-size:14px;font-weight:700}
h1{font-size:clamp(44px,7vw,82px);line-height:1.05;letter-spacing:-.055em;margin:24px 0 20px;max-width:850px}h1 em{font-style:normal;color:#5eead4}
.lead{font-size:clamp(17px,2.3vw,22px);color:#d7e5ff;max-width:760px;margin:0 0 22px}
.price-banner{display:inline-block;margin:0 0 30px;padding:12px 22px;border-radius:999px;background:linear-gradient(135deg,rgba(94,234,212,.22),rgba(37,99,235,.25));border:1px solid rgba(94,234,212,.55);color:#ccfbf1;font-size:clamp(16px,2.2vw,21px);font-weight:800;letter-spacing:.01em}.price-banner b{color:#5eead4;font-size:1.25em}.hero-actions{display:flex;flex-wrap:wrap;gap:14px}.hero-actions .btn{min-height:54px;padding:0 28px;font-size:17px}
.hero-note{margin-top:18px;color:#a9bedd;font-size:14px}.stats{display:grid;grid-template-columns:repeat(4,1fr);gap:16px;margin-top:58px}
.stat{padding:22px;border:1px solid rgba(255,255,255,.14);border-radius:20px;background:rgba(255,255,255,.07)}.stat b{display:block;font-size:24px}.stat span{color:#b9cbe8;font-size:14px}
section{padding:88px 0}.section-head{max-width:760px;margin-bottom:42px}.kicker{color:#0f766e;font-weight:850;letter-spacing:.12em;font-size:13px}h2{font-size:clamp(32px,4.5vw,50px);line-height:1.15;letter-spacing:-.04em;margin:10px 0 14px}.section-head p{color:#5b6b82;font-size:18px;margin:0}
.grid{display:grid;grid-template-columns:repeat(3,1fr);gap:20px}.card{background:#fff;border:1px solid #e3eaf4;border-radius:24px;padding:30px;box-shadow:0 14px 38px rgba(15,43,87,.06)}
.icon{width:52px;height:52px;border-radius:16px;display:grid;place-items:center;font-size:25px;background:linear-gradient(135deg,#ccfbf1,#dbeafe);margin-bottom:18px}.card h3{margin:0 0 9px;font-size:21px}.card p{margin:0;color:#5b6b82}
.download{background:linear-gradient(180deg,#eef6ff,#f8fbff)}.platforms{display:grid;grid-template-columns:repeat(5,1fr);gap:18px}.platform{background:#fff;border:1px solid #dfe9f5;border-radius:24px;padding:26px;display:flex;flex-direction:column;box-shadow:0 16px 40px rgba(15,43,87,.07)}
.platform h3{font-size:24px;margin:0 0 6px}.platform p{color:#64748b;margin:0 0 20px;font-size:14px}.dl{display:block;padding:11px 13px;margin-top:9px;border-radius:13px;background:#f1f6fd;color:#174a8b;font-weight:700;font-size:14px}.dl:hover{background:#e0edff}.dl small{display:block;color:#71829a;font-weight:500}
.steps{display:grid;grid-template-columns:repeat(3,1fr);gap:20px}.step{padding:28px;border-radius:24px;background:#0b2347;color:#fff}.step b{font-size:38px;color:#5eead4}.step h3{margin:8px 0}.step p{color:#c4d5ef;margin:0}
.faq{display:grid;grid-template-columns:1fr 1fr;gap:18px}details{background:#fff;border:1px solid #e3eaf4;border-radius:18px;padding:20px 22px}summary{font-weight:800;cursor:pointer}details p{color:#5b6b82;margin:10px 0 0}
.cta{padding:70px;border-radius:32px;text-align:center;color:#fff;background:linear-gradient(135deg,#0b2d5c,#0f766e)}.cta h2{margin-top:0}.cta p{color:#d7e5ff}
footer{padding:42px 0;background:#07142e;color:#a9bedd}.foot{display:flex;justify-content:space-between;gap:24px;flex-wrap:wrap}.foot b{color:#fff;font-size:22px}
@media(max-width:900px){.navlinks{display:none}.stats,.platforms{grid-template-columns:1fr 1fr}.grid,.steps{grid-template-columns:1fr}.faq{grid-template-columns:1fr}.cta{padding:44px 24px}}
@media(max-width:560px){.wrap{width:calc(100% - 28px)}.nav{gap:12px}.logo{font-size:23px}.actions{margin-left:auto}.actions .btn{padding:0 13px;min-height:40px;font-size:14px}.hero{padding-top:126px}.stats,.platforms{grid-template-columns:1fr}.hero-actions .btn{width:100%}section{padding:64px 0}}
</style>
</head>
<body>
<header><div class="wrap nav">
<a class="logo" href="/">Best<span>Hubs</span></a>
<nav class="navlinks"><a href="#features">功能</a><a href="#download">下载</a><a href="#guide">使用指南</a><a href="#faq">常见问题</a></nav>
<div class="actions"><a class="btn btn-ghost" href="/dashboard">个人中心</a><a class="btn btn-primary" href="/{{ $admin_path }}">管理后台</a></div>
</div></header>

<main>
<div class="hero"><div class="wrap">
<span class="eyebrow">BestHubs v0.2.1 现已发布</span>
<h1>AI 应用加速器<br><em>一键连接，畅行全球</em></h1>
<p class="lead">BestHubs 是 AI 应用加速器。精选全球最佳线路，让 ChatGPT、Claude、Gemini 等 AI 应用更快打开、更稳连接；精选全球最佳大模型，一个账号直达约 20 个主流模型。只选场景，节点与大模型自动配好并验证连通；适用于电脑桌面、手机、PAD 等各类系统。</p>
<div><span class="price-banner">VPN每G流量只需人民币<b>0.35</b>元，用多少计多少，省钱又省事！</span></div>
<div class="hero-actions">
<a class="btn btn-primary" href="#download">立即下载客户端</a>
<a class="btn btn-light" href="/dashboard">进入个人中心</a>
<a class="btn btn-ghost" href="/{{ $admin_path }}">管理后台</a>
</div>
<div class="hero-note">注册登录即开通全部节点，无套餐、无商店：VPN 每 G 流量 0.35 元、AI Token 按量扣费，余额与账单均可在个人中心查看。</div>
<div class="stats">
<div class="stat"><b>全新界面一键优选</b><span>首页 / AI应用 / 配置 / 我的</span></div>
<div class="stat"><b>AI最佳模型试用</b><span>历史抽屉、助手、记忆、联网与生图</span></div>
<div class="stat"><b>配置同步</b><span>账号、余额、节点与用量自动同步</span></div>
<div class="stat"><b>v0.2.1</b><span>最新发行版本</span></div>
</div>
</div></div>

<section id="features"><div class="wrap">
<div class="section-head"><div class="kicker">FEATURES</div><h2>简单操作，完整能力</h2><p>全新界面一键优选：首页、AI应用、配置、我的。把线路、节点与大模型收进一个清晰的客户端里，日常使用只需登录、选场景、点连接。</p></div>
<div class="grid">
<div class="card"><div class="icon">🎯</div><h3>场景一键优选</h3><p>通用出境、流媒体、社交通讯、开发办公、AI 应用五大场景，AI 应用再分 ChatGPT、Claude、Muse、Gemini、通用 AI。选定节点前先用该场景的真实域名验证连通，通了才切换。</p></div>
<div class="card"><div class="icon">🤖</div><h3>AI最佳模型试用</h3><p>ChatGPT 式对话界面：左侧历史会话抽屉，底部设置分模型试用、应用助手、工具调用、记忆、数据、接入、外观七组；联网搜索、图片生成、跨会话记忆与临时对话都在对话里完成。</p></div>
<div class="card"><div class="icon">🧭</div><h3>智能分流</h3><p>国内直连、境外走代理，智能分流、全局代理、手动选择自由切换，出境网站自动走对线路。</p></div>
<div class="card"><div class="icon">🔄</div><h3>配置同步与用量统计</h3><p>配置与节点、余额自动同步，注册登录即开通全部节点；VPN 流量与 Token 流量分别统计，按天默认看最近五天，更多查询可看 30 天或自定义范围并导出。</p></div>
<div class="card"><div class="icon">👤</div><h3>账号与余额</h3><p>启动即检测：未登录跳注册/登录，登录直达首页并开通全部节点；VPN 流量 0.35 元/G、AI Token 按量从同一余额扣费，最低充值 100 元，余额、账单、设备与兑换码统一管理。</p></div>
<div class="card"><div class="icon">🩺</div><h3>节点与诊断</h3><p>按地区查看节点、倍率、延迟与在线状态；一键诊断登录、节点同步、DNS 与本地端口，高级功能含 TUN、自定义规则与实时日志。</p></div>
</div></div></section>

<section class="download" id="download"><div class="wrap">
<div class="section-head"><div class="kicker">DOWNLOAD</div><h2>下载 BestHubs v0.2.1</h2><p>选择你的系统和架构直接下载。全部发行文件与校验和见 <a href="https://github.com/qdshow3011/shtong/releases/tag/v0.2.1" style="color:#2563eb;font-weight:750">GitHub Release</a>。</p></div>
<div class="platforms">
<div class="platform"><h3>Windows</h3><p>安装版或免安装便携版</p>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-windows-amd64-setup.exe">64 位安装版<small>x64 · setup.exe</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-windows-amd64-portable.zip">64 位便携版<small>x64 · portable.zip</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-windows-arm64-setup.exe">ARM64 安装版<small>setup.exe</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-windows-arm64-portable.zip">ARM64 便携版<small>portable.zip</small></a></div>
<div class="platform"><h3>macOS</h3><p>Apple 芯片与 Intel</p>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-macos-arm64.dmg">Apple 芯片版<small>arm64 · DMG</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-macos-amd64.dmg">Intel 版<small>amd64 · DMG</small></a></div>
<div class="platform"><h3>Android</h3><p>APK 侧载安装</p>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-android-arm64.apk">主流手机版<small>arm64 · APK（推荐）</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-android-armv7.apk">32 位版<small>armv7 · APK</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-android-amd64.apk">x86_64 版<small>amd64 · APK</small></a></div>
<div class="platform"><h3>Linux</h3><p>AppImage / deb / rpm</p>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-linux-amd64.AppImage">x64 AppImage<small>amd64</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-linux-amd64.deb">x64 deb<small>Debian / Ubuntu</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-linux-amd64.rpm">x64 rpm<small>Fedora / RHEL</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-linux-arm64.AppImage">ARM64 AppImage<small>arm64</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-linux-arm64.deb">ARM64 deb<small>Debian / Ubuntu</small></a>
<a class="dl" href="/downloads/v0.2.1/shtong-0.2.1-linux-arm64.rpm">ARM64 rpm<small>Fedora / RHEL</small></a></div>
<div class="platform"><h3>iOS</h3><p>TestFlight 测试中，邀请安装</p>
<p style="margin-top:12px">iOS 版已上传 TestFlight，内部测试进行中；外部测试已提交苹果 Beta 审核，通过后可通过邀请安装。App Store 正式版上架时间待定。</p></div>
</div>
<p style="color:#64748b">文件校验：<a href="/downloads/v0.2.1/shtong-0.2.1-SHA256SUMS" style="color:#2563eb;font-weight:700">SHA256SUMS</a>。Android 为未签名 APK，需侧载安装；iOS 版通过 TestFlight 邀请安装，暂不在官网提供直接下载。</p>
</div></section>

<section id="guide"><div class="wrap">
<div class="section-head"><div class="kicker">GUIDE</div><h2>三步开始使用</h2></div>
<div class="steps">
<div class="step"><b>01</b><h3>注册账号</h3><p>进入个人中心注册或登录，注册登录即开通全部节点；充值最低 100 元，余额按量扣费。</p></div>
<div class="step"><b>02</b><h3>下载客户端</h3><p>按设备系统下载安装，用同一账号登录并同步。</p></div>
<div class="step"><b>03</b><h3>选场景，一键连接</h3><p>选一个场景，节点与大模型自动配好并验证连通，点击连接即可开始使用。</p></div>
</div></div></section>

<section id="faq" style="padding-top:0"><div class="wrap">
<div class="section-head"><div class="kicker">FAQ</div><h2>常见问题</h2></div>
<div class="faq">
<details><summary>个人中心在哪里？</summary><p>点击页面顶部或首屏的“个人中心”，即可注册、登录、充值并查看余额与用量。</p></details>
<details><summary>管理后台在哪里？</summary><p>点击页面顶部或首屏的“管理后台”，使用管理员账号登录。</p></details>
<details><summary>Android 应该下载哪个？</summary><p>绝大多数手机选 arm64 版；较老的 32 位设备选 armv7 版。</p></details>
<details><summary>场景一键优选是什么？</summary><p>你只选场景（例如 AI 应用里的 ChatGPT），系统自动挑最优节点和大模型，并在切换前用该场景的真实域名验证节点连通，验证通过才生效；手动改节点、改模型仍然保留。</p></details>
<details><summary>iOS 能装吗？</summary><p>iOS 版已进入 TestFlight 测试：内部测试进行中，外部测试已提交苹果 Beta 审核，通过后可通过邀请在 TestFlight 安装。App Store 正式版上架时间待定，官网暂不提供 iOS 直接下载。</p></details>
<details><summary>连接不上怎么办？</summary><p>先在客户端运行一键诊断，确认账号余额、节点同步和节点延迟，再切换节点重试。</p></details>
</div></div></section>

<section style="padding-top:0"><div class="wrap"><div class="cta">
<h2>现在开始使用 BestHubs</h2><p>下载客户端，或直接进入个人中心管理你的账号与余额。</p>
<div class="hero-actions" style="justify-content:center"><a class="btn btn-light" href="#download">下载客户端</a><a class="btn btn-ghost" href="/dashboard">个人中心</a><a class="btn btn-ghost" href="/{{ $admin_path }}">管理后台</a></div>
</div></div></section>
</main>
<footer><div class="wrap foot"><div><b>BestHubs</b><div>AI 应用加速器，一键连接畅行全球。</div></div><div><a href="/dashboard">个人中心</a>　<a href="/{{ $admin_path }}">管理后台</a>　<a href="#download">下载</a></div><div>© {{ date('Y') }} BestHubs</div></div></footer>
</body>
</html>
