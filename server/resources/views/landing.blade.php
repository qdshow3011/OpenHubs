<!doctype html>
<html lang="zh-Hant">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>BestHubs — AI 應用加速</title>
<meta name="description" content="BestHubs：AI 應用加速與模型試用，按量計費。VPN 每 GB 流量只需人民幣 0.35 元（約港幣 {{ $hkdPerGb }} 元），用多少計多少，省錢又省事！">
<style>
*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI","PingFang HK","PingFang SC","Microsoft JhengHei","Microsoft YaHei",sans-serif;color:#172033;background:#f6f8fc;line-height:1.65}
a{text-decoration:none;color:inherit}.wrap{width:min(1180px,calc(100% - 40px));margin:auto}
header{position:fixed;inset:0 0 auto;z-index:20;background:rgba(8,18,38,.78);backdrop-filter:blur(16px);border-bottom:1px solid rgba(255,255,255,.12)}
.nav{height:72px;display:flex;align-items:center;gap:28px;color:#fff}.logo{font-size:27px;font-weight:900;letter-spacing:-.04em}.logo span{color:#5eead4}
.navlinks{display:flex;gap:24px;margin-left:auto;font-size:15px;color:#dbe7ff}.actions{display:flex;gap:10px}
.btn{display:inline-flex;align-items:center;justify-content:center;min-height:44px;padding:0 20px;border-radius:999px;font-weight:750;border:1px solid transparent;transition:.2s}
button.btn{font:inherit;cursor:pointer}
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
footer{padding:42px 0;background:#07142e;color:#a9bedd}.foot{display:flex;justify-content:space-between;gap:24px;flex-wrap:wrap}.foot b{color:#fff;font-size:22px}.foot a{margin-right:14px}
@media(max-width:900px){.navlinks{display:none}.stats,.platforms{grid-template-columns:1fr 1fr}.grid,.steps{grid-template-columns:1fr}.faq{grid-template-columns:1fr}.cta{padding:44px 24px}}
@media(max-width:560px){.wrap{width:calc(100% - 28px)}.nav{gap:12px}.logo{font-size:23px}.actions{margin-left:auto}.actions .btn{padding:0 13px;min-height:40px;font-size:14px}.hero{padding-top:126px}.stats,.platforms{grid-template-columns:1fr}.hero-actions .btn{width:100%}section{padding:64px 0}}
</style>
</head>
<body>
<header><div class="wrap nav">
<a class="logo" href="/">Best<span>Hubs</span></a>
<nav class="navlinks"><a href="#features" data-hant="功能" data-hans="功能">功能</a><a href="#download" data-hant="下載" data-hans="下载">下載</a><a href="#guide" data-hant="使用指南" data-hans="使用指南">使用指南</a><a href="#faq" data-hant="常見問題" data-hans="常见问题">常見問題</a></nav>
<div class="actions"><button class="btn btn-ghost" id="bh-lang" type="button">简体</button><a class="btn btn-ghost" href="/login" data-hant="登入" data-hans="登录">登入</a><a class="btn btn-primary" href="/register" data-hant="免費註冊" data-hans="免费注册">免費註冊</a></div>
</div></header>

<main>
<div class="hero"><div class="wrap">
<span class="eyebrow" data-hant="AI 應用加速 · 模型試用 · 按量計費" data-hans="AI 应用加速 · 模型试用 · 按量计费">AI 應用加速 · 模型試用 · 按量計費</span>
<h1><span data-hant="AI 應用加速器" data-hans="AI 应用加速器">AI 應用加速器</span><br><em data-hant="一鍵連接，暢行全球" data-hans="一键连接，畅行全球">一鍵連接，暢行全球</em></h1>
<p class="lead" data-hant="BestHubs 是 AI 應用加速器。精選全球最佳線路，讓 ChatGPT、Claude、Gemini 等 AI 應用更快開啟、更穩連接；精選全球最佳大模型，一個賬戶直達多個主流模型。只選場景，節點與大模型自動配好；適用於電腦桌面、手機、PAD 等各類系統。註冊即開通全部節點，餘額按量扣費，無需購買套餐、無需綁約。" data-hans="BestHubs 是 AI 应用加速器。精选全球最佳线路，让 ChatGPT、Claude、Gemini 等 AI 应用更快打开、更稳连接；精选全球最佳大模型，一个账户直达多个主流模型。只选场景，节点与大模型自动配好；适用于电脑桌面、手机、PAD 等各类系统。注册即开通全部节点，余额按量扣费，无需购买套餐、无需绑约。">BestHubs 是 AI 應用加速器。精選全球最佳線路，讓 ChatGPT、Claude、Gemini 等 AI 應用更快開啟、更穩連接；精選全球最佳大模型，一個賬戶直達多個主流模型。只選場景，節點與大模型自動配好；適用於電腦桌面、手機、PAD 等各類系統。註冊即開通全部節點，餘額按量扣費，無需購買套餐、無需綁約。</p>
<div><span class="price-banner" data-hant="VPN 每 GB 流量只需人民幣 0.35 元（約港幣 {{ $hkdPerGb }} 元），用多少計多少，省錢又省事！" data-hans="VPN 每 GB 流量只需人民币 0.35 元（约港币 {{ $hkdPerGb }} 元），用多少计多少，省钱又省事！">VPN 每 GB 流量只需人民幣 0.35 元（約港幣 {{ $hkdPerGb }} 元），用多少計多少，省錢又省事！</span></div>
<div class="hero-actions">
<a class="btn btn-primary" href="#download" data-hant="立即下載客戶端" data-hans="立即下载客户端">立即下載客戶端</a>
<a class="btn btn-light" href="/register" data-hant="免費註冊" data-hans="免费注册">免費註冊</a>
<a class="btn btn-ghost" href="/dashboard" data-hant="進入個人中心" data-hans="进入个人中心">進入個人中心</a>
</div>
<div class="hero-note" data-hant="註冊登入、餘額增值、流量與 Token 用量查詢，均可在個人中心完成。增值以港幣或美元結算，入賬即用。" data-hans="注册登录、余额充值、流量与 Token 用量查询，均可在个人中心完成。充值以港币或美元结算，入账即用。">註冊登入、餘額增值、流量與 Token 用量查詢，均可在個人中心完成。增值以港幣或美元結算，入賬即用。</div>
<div class="stats">
<div class="stat"><b data-hant="全新界面場景優選" data-hans="全新界面场景优选">全新界面場景優選</b><span data-hant="首頁 / AI應用 / 配置 / 我的" data-hans="首页 / AI应用 / 配置 / 我的">首頁 / AI應用 / 配置 / 我的</span></div>
<div class="stat"><b data-hant="AI最佳模型試用" data-hans="AI最佳模型试用">AI最佳模型試用</b><span data-hant="歷史抽屜、助手、記憶、聯網與生圖" data-hans="历史抽屉、助手、记忆、联网与生图">歷史抽屜、助手、記憶、聯網與生圖</span></div>
<div class="stat"><b data-hant="配置同步" data-hans="配置同步">配置同步</b><span data-hant="賬戶、節點與用量自動同步" data-hans="账户、节点与用量自动同步">賬戶、節點與用量自動同步</span></div>
<div class="stat"><b data-hant="餘額按量扣費" data-hans="余额按量扣费">餘額按量扣費</b><span data-hant="流量與 Token 同一餘額結算" data-hans="流量与 Token 同一余额结算">流量與 Token 同一餘額結算</span></div>
</div>
</div></div>

<section id="features"><div class="wrap">
<div class="section-head"><div class="kicker">FEATURES</div><h2 data-hant="簡單操作，完整能力" data-hans="简单操作，完整能力">簡單操作，完整能力</h2><p data-hant="全新界面場景優選：首頁、AI應用、配置、我的。把線路、節點與大模型收進一個清晰的客戶端裏，日常使用只需登入、選場景、點連接。" data-hans="全新界面场景优选：首页、AI应用、配置、我的。把线路、节点与大模型收进一个清晰的客户端里，日常使用只需登录、选场景、点连接。">全新界面場景優選：首頁、AI應用、配置、我的。把線路、節點與大模型收進一個清晰的客戶端裏，日常使用只需登入、選場景、點連接。</p></div>
<div class="grid">
<div class="card"><div class="icon">🎯</div><h3 data-hant="場景優選" data-hans="场景优选">場景優選</h3><p data-hant="普通跨境、辦公社交、AI 應用等場景一鍵切換，AI 應用再分 ChatGPT、Claude、Gemini、通用 AI。系統按延遲與連通情況挑選合適節點，手動選節點隨時可以，點選即生效。" data-hans="普通跨境、办公社交、AI 应用等场景一键切换，AI 应用再分 ChatGPT、Claude、Gemini、通用 AI。系统按延迟与连通情况挑选合适节点，手动选节点随时可以，点选即生效。">普通跨境、辦公社交、AI 應用等場景一鍵切換，AI 應用再分 ChatGPT、Claude、Gemini、通用 AI。系統按延遲與連通情況挑選合適節點，手動選節點隨時可以，點選即生效。</p></div>
<div class="card"><div class="icon">🤖</div><h3 data-hant="AI最佳模型試用" data-hans="AI最佳模型试用">AI最佳模型試用</h3><p data-hant="ChatGPT 式對話界面：左側歷史會話抽屜，精選閉源與開源主流大模型手動選擇、即選即用；聯網搜尋、圖片生成、跨會話記憶與臨時對話都在對話裏完成。" data-hans="ChatGPT 式对话界面：左侧历史会话抽屉，精选闭源与开源主流大模型手动选择、即选即用；联网搜索、图片生成、跨会话记忆与临时对话都在对话里完成。">ChatGPT 式對話界面：左側歷史會話抽屜，精選閉源與開源主流大模型手動選擇、即選即用；聯網搜尋、圖片生成、跨會話記憶與臨時對話都在對話裏完成。</p></div>
<div class="card"><div class="icon">🧭</div><h3 data-hant="智能分流" data-hans="智能分流">智能分流</h3><p data-hant="本地流量直連、跨境流量走代理，智能分流、全局代理、直連三檔自由切換，跨境網站自動走對線路。" data-hans="本地流量直连、跨境流量走代理，智能分流、全局代理、直连三档自由切换，跨境网站自动走对线路。">本地流量直連、跨境流量走代理，智能分流、全局代理、直連三檔自由切換，跨境網站自動走對線路。</p></div>
<div class="card"><div class="icon">🔄</div><h3 data-hant="配置同步與用量統計" data-hans="配置同步与用量统计">配置同步與用量統計</h3><p data-hant="配置與賬戶、節點自動同步；VPN 流量與 Token 流量分別統計，按天默認看最近五天，更多查詢可看更長範圍，用量賬單一目了然。" data-hans="配置与账户、节点自动同步；VPN 流量与 Token 流量分别统计，按天默认看最近五天，更多查询可看更长范围，用量账单一目了然。">配置與賬戶、節點自動同步；VPN 流量與 Token 流量分別統計，按天默認看最近五天，更多查詢可看更長範圍，用量賬單一目了然。</p></div>
<div class="card"><div class="icon">👤</div><h3 data-hant="賬戶與餘額" data-hans="账户与余额">賬戶與餘額</h3><p data-hant="註冊即開通全部節點，登入直達首頁；流量與 Token 同一餘額按量扣費，用多少扣多少。增值、訂單、設備統一管理，增值經境外支付通道以港幣或美元結算，入賬折算餘額。" data-hans="注册即开通全部节点，登录直达首页；流量与 Token 同一余额按量扣费，用多少扣多少。充值、订单、设备统一管理，充值经境外支付通道以港币或美元结算，入账折算余额。">註冊即開通全部節點，登入直達首頁；流量與 Token 同一餘額按量扣費，用多少扣多少。增值、訂單、設備統一管理，增值經境外支付通道以港幣或美元結算，入賬折算餘額。</p></div>
<div class="card"><div class="icon">🩺</div><h3 data-hant="節點與診斷" data-hans="节点与诊断">節點與診斷</h3><p data-hant="按延遲查看節點、倍率與在線狀態，後台自動測試重排；一鍵診斷登入、賬戶同步、DNS 與本地端口，高級功能含 TUN、自訂規則與即時日誌。" data-hans="按延迟查看节点、倍率与在线状态，后台自动测试重排；一键诊断登录、账户同步、DNS 与本地端口，高级功能含 TUN、自定义规则与实时日志。">按延遲查看節點、倍率與在線狀態，後台自動測試重排；一鍵診斷登入、賬戶同步、DNS 與本地端口，高級功能含 TUN、自訂規則與即時日誌。</p></div>
</div></div></section>

<section class="download" id="download"><div class="wrap">
<div class="section-head"><div class="kicker">DOWNLOAD</div><h2 data-hant="下載 BestHubs 客戶端" data-hans="下载 BestHubs 客户端">下載 BestHubs 客戶端</h2><p data-hant="選擇你的系統和架構，登入個人中心即可下載對應最新版本（下載連結登入後簽發，短期有效）。未有賬戶可先免費註冊，註冊即開通全部節點。" data-hans="选择你的系统和架构，登录个人中心即可下载对应最新版本（下载链接登录后签发，短期有效）。没有账户可先免费注册，注册即开通全部节点。">選擇你的系統和架構，登入個人中心即可下載對應最新版本（下載連結登入後簽發，短期有效）。未有賬戶可先免費註冊，註冊即開通全部節點。</p></div>
<div class="platforms">
<div class="platform"><h3>Windows</h3><p data-hant="安裝版或免安裝便攜版" data-hans="安装版或免安装便携版">安裝版或免安裝便攜版</p>
<a class="dl" href="/dashboard"><span data-hant="64 位安裝版" data-hans="64 位安装版">64 位安裝版</span><small>x64 · setup.exe</small></a>
<a class="dl" href="/dashboard"><span data-hant="64 位便攜版" data-hans="64 位便携版">64 位便攜版</span><small>x64 · portable.zip</small></a>
<a class="dl" href="/dashboard"><span data-hant="ARM64 安裝版" data-hans="ARM64 安装版">ARM64 安裝版</span><small>setup.exe</small></a>
<a class="dl" href="/dashboard"><span data-hant="ARM64 便攜版" data-hans="ARM64 便携版">ARM64 便攜版</span><small>portable.zip</small></a></div>
<div class="platform"><h3>macOS</h3><p data-hant="Apple 芯片與 Intel" data-hans="Apple 芯片与 Intel">Apple 芯片與 Intel</p>
<a class="dl" href="/dashboard"><span data-hant="Apple 芯片版" data-hans="Apple 芯片版">Apple 芯片版</span><small>arm64 · DMG</small></a>
<a class="dl" href="/dashboard"><span data-hant="Intel 版" data-hans="Intel 版">Intel 版</span><small>amd64 · DMG</small></a></div>
<div class="platform"><h3>Android</h3><p data-hant="APK 側載安裝" data-hans="APK 侧载安装">APK 側載安裝</p>
<a class="dl" href="/dashboard"><span data-hant="主流手機版" data-hans="主流手机版">主流手機版</span><small>arm64 · APK</small></a>
<a class="dl" href="/dashboard"><span data-hant="32 位版" data-hans="32 位版">32 位版</span><small>armv7 · APK</small></a>
<a class="dl" href="/dashboard"><span data-hant="x86_64 版" data-hans="x86_64 版">x86_64 版</span><small>amd64 · APK</small></a></div>
<div class="platform"><h3>Linux</h3><p>AppImage / deb / rpm</p>
<a class="dl" href="/dashboard">x64 AppImage<small>amd64</small></a>
<a class="dl" href="/dashboard">x64 deb<small>Debian / Ubuntu</small></a>
<a class="dl" href="/dashboard">x64 rpm<small>Fedora / RHEL</small></a>
<a class="dl" href="/dashboard">ARM64 AppImage<small>arm64</small></a>
<a class="dl" href="/dashboard">ARM64 deb<small>Debian / Ubuntu</small></a>
<a class="dl" href="/dashboard">ARM64 rpm<small>Fedora / RHEL</small></a></div>
<div class="platform"><h3>iOS</h3><p data-hant="TestFlight 測試中，邀請安裝" data-hans="TestFlight 测试中，邀请安装">TestFlight 測試中，邀請安裝</p>
<p style="margin-top:12px" data-hant="iOS 版經 TestFlight 邀請安裝，測試進行中；正式上架時間待定，官網暫不提供 iOS 直接下載。" data-hans="iOS 版经 TestFlight 邀请安装，测试进行中；正式上架时间待定，官网暂不提供 iOS 直接下载。">iOS 版經 TestFlight 邀請安裝，測試進行中；正式上架時間待定，官網暫不提供 iOS 直接下載。</p></div>
</div>
<p style="color:#64748b" data-hant="Android 為側載安裝包；下載文件登入個人中心後以短期簽名連結發放，連結過期回個人中心重新獲取即可。" data-hans="Android 为侧载安装包；下载文件登录个人中心后以短期签名链接发放，链接过期回个人中心重新获取即可。">Android 為側載安裝包；下載文件登入個人中心後以短期簽名連結發放，連結過期回個人中心重新獲取即可。</p>
</div></section>

<section id="guide"><div class="wrap">
<div class="section-head"><div class="kicker">GUIDE</div><h2 data-hant="三步開始使用" data-hans="三步开始使用">三步開始使用</h2></div>
<div class="steps">
<div class="step"><b>01</b><h3 data-hant="註冊賬戶" data-hans="注册账户">註冊賬戶</h3><p data-hant="免費註冊即開通全部節點；增值以港幣或美元結算，入賬即用，餘額按量扣費。" data-hans="免费注册即开通全部节点；充值以港币或美元结算，入账即用，余额按量扣费。">免費註冊即開通全部節點；增值以港幣或美元結算，入賬即用，餘額按量扣費。</p></div>
<div class="step"><b>02</b><h3 data-hant="下載客戶端" data-hans="下载客户端">下載客戶端</h3><p data-hant="登入個人中心，按設備系統下載安裝，用同一賬戶登入並同步。" data-hans="登录个人中心，按设备系统下载安装，用同一账户登录并同步。">登入個人中心，按設備系統下載安裝，用同一賬戶登入並同步。</p></div>
<div class="step"><b>03</b><h3 data-hant="選場景，一鍵連接" data-hans="选场景，一键连接">選場景，一鍵連接</h3><p data-hant="選一個場景，節點與大模型自動配好，點擊連接即可開始使用。" data-hans="选一个场景，节点与大模型自动配好，点击连接即可开始使用。">選一個場景，節點與大模型自動配好，點擊連接即可開始使用。</p></div>
</div></div></section>

<section id="faq" style="padding-top:0"><div class="wrap">
<div class="section-head"><div class="kicker">FAQ</div><h2 data-hant="常見問題" data-hans="常见问题">常見問題</h2></div>
<div class="faq">
<details><summary data-hant="個人中心在哪裏？" data-hans="个人中心在哪里？">個人中心在哪裏？</summary><p data-hant="點擊頁面頂部或首屏的「個人中心」，即可註冊、登入、增值餘額並查看流量與 Token 用量。" data-hans="点击页面顶部或首屏的“个人中心”，即可注册、登录、充值余额并查看流量与 Token 用量。">點擊頁面頂部或首屏的「個人中心」，即可註冊、登入、增值餘額並查看流量與 Token 用量。</p></details>
<details><summary data-hant="收費如何計算？" data-hans="收费如何计算？">收費如何計算？</summary><p data-hant="VPN 流量人民幣 0.35 元/GB × 節點倍率（約港幣 {{ $hkdPerGb }} 元/GB，港幣匯算以後台匯率為準），AI Token 按模型用量扣減同一餘額；無需購買套餐、無需綁約，用多少扣多少。增值經境外支付通道以港幣或美元結算，入賬折算餘額。" data-hans="VPN 流量人民币 0.35 元/GB × 节点倍率（约港币 {{ $hkdPerGb }} 元/GB，港币汇算以后台汇率为准），AI Token 按模型用量扣减同一余额；无需购买套餐、无需绑约，用多少扣多少。充值经境外支付通道以港币或美元结算，入账折算余额。">VPN 流量人民幣 0.35 元/GB × 節點倍率（約港幣 {{ $hkdPerGb }} 元/GB，港幣匯算以後台匯率為準），AI Token 按模型用量扣減同一餘額；無需購買套餐、無需綁約，用多少扣多少。增值經境外支付通道以港幣或美元結算，入賬折算餘額。</p></details>
<details><summary data-hant="Android 應該下載哪個？" data-hans="Android 应该下载哪个？">Android 應該下載哪個？</summary><p data-hant="絕大多數手機選 arm64 版；較舊的 32 位設備選 armv7 版。登入個人中心後即可下載。" data-hans="绝大多数手机选 arm64 版；较旧的 32 位设备选 armv7 版。登录个人中心后即可下载。">絕大多數手機選 arm64 版；較舊的 32 位設備選 armv7 版。登入個人中心後即可下載。</p></details>
<details><summary data-hant="場景優選是什麼？" data-hans="场景优选是什么？">場景優選是什麼？</summary><p data-hant="你只選場景（例如 AI 應用裏的 ChatGPT），系統按延遲與連通情況自動挑合適節點和大模型；手動改節點、改模型隨時可以，點選即生效，不被驗證攔截。" data-hans="你只选场景（例如 AI 应用里的 ChatGPT），系统按延迟与连通情况自动挑合适节点和大模型；手动改节点、改模型随时可以，点选即生效，不被验证拦截。">你只選場景（例如 AI 應用裏的 ChatGPT），系統按延遲與連通情況自動挑合適節點和大模型；手動改節點、改模型隨時可以，點選即生效，不被驗證攔截。</p></details>
<details><summary data-hant="iOS 能裝嗎？" data-hans="iOS 能装吗？">iOS 能裝嗎？</summary><p data-hant="iOS 版經 TestFlight 邀請安裝，測試進行中；正式上架時間待定，官網暫不提供 iOS 直接下載。" data-hans="iOS 版经 TestFlight 邀请安装，测试进行中；正式上架时间待定，官网暂不提供 iOS 直接下载。">iOS 版經 TestFlight 邀請安裝，測試進行中；正式上架時間待定，官網暫不提供 iOS 直接下載。</p></details>
<details><summary data-hant="連接不上怎麼辦？" data-hans="连接不上怎么办？">連接不上怎麼辦？</summary><p data-hant="先在客戶端運行一鍵診斷，確認賬戶餘額、配置同步和節點延遲，再切換節點重試。" data-hans="先在客户端运行一键诊断，确认账户余额、配置同步和节点延迟，再切换节点重试。">先在客戶端運行一鍵診斷，確認賬戶餘額、配置同步和節點延遲，再切換節點重試。</p></details>
</div></div></section>

<section style="padding-top:0"><div class="wrap"><div class="cta">
<h2 data-hant="現在開始使用 BestHubs" data-hans="现在开始使用 BestHubs">現在開始使用 BestHubs</h2><p data-hant="下載客戶端，或直接進入個人中心管理你的賬戶與餘額。" data-hans="下载客户端，或直接进入个人中心管理你的账户与余额。">下載客戶端，或直接進入個人中心管理你的賬戶與餘額。</p>
<div class="hero-actions" style="justify-content:center"><a class="btn btn-light" href="#download" data-hant="下載客戶端" data-hans="下载客户端">下載客戶端</a><a class="btn btn-ghost" href="/dashboard" data-hant="個人中心" data-hans="个人中心">個人中心</a><a class="btn btn-ghost" href="/register" data-hant="免費註冊" data-hans="免费注册">免費註冊</a></div>
</div></div></section>
</main>
<footer><div class="wrap foot">
<div><b>BestHubs</b><div data-hant="AI 應用加速器，一鍵連接暢行全球。" data-hans="AI 应用加速器，一键连接畅行全球。">AI 應用加速器，一鍵連接暢行全球。</div></div>
<div>
<a href="/legal/terms" data-hant="服務條款" data-hans="服务条款">服務條款</a>
<a href="/legal/privacy" data-hant="私隱政策" data-hans="隐私政策">私隱政策</a>
<a href="/legal/refund" data-hant="退款政策" data-hans="退款政策">退款政策</a>
<a href="/dashboard" data-hant="個人中心" data-hans="个人中心">個人中心</a>
<a href="#download" data-hant="下載" data-hans="下载">下載</a>
</div>
<div>© {{ date('Y') }} {{ $entity['display_name'] }}@if($entity['address'])<br>{{ $entity['address'] }}@endif</div>
</div></footer>
<script>
(function () {
  var lang = localStorage.getItem('bh_lang') || 'zh-Hant';
  function apply() {
    document.documentElement.lang = lang;
    document.querySelectorAll('[data-hant]').forEach(function (el) {
      el.textContent = lang === 'zh-Hans' ? el.getAttribute('data-hans') : el.getAttribute('data-hant');
    });
    document.getElementById('bh-lang').textContent = lang === 'zh-Hans' ? '繁體' : '简体';
  }
  document.getElementById('bh-lang').onclick = function () {
    lang = lang === 'zh-Hans' ? 'zh-Hant' : 'zh-Hans';
    localStorage.setItem('bh_lang', lang); apply();
  };
  apply();
})();
</script>
</body>
</html>
