<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>{{ $title ?? 'BestHubs' }} · 个人中心</title>
<meta name="description" content="BestHubs 个人中心：AI最佳模型试用、余额与账单、虚拟密钥、邀请、公告、使用文档与 VPN 状态。">
<link rel="stylesheet" href="/assets/personal-center.css?v={{ $version ?? 'next-web-1' }}">
</head>
<body>
<div id="bh-pc-root" data-app-name="{{ $title ?? 'BestHubs' }}">
  <noscript>BestHubs 个人中心需要启用 JavaScript 才能使用 AI 对话与账号功能。</noscript>
  <div class="bh-pc-boot">正在打开 BestHubs 个人中心…</div>
</div>
<script src="/assets/personal-center.js?v={{ $version ?? 'next-web-1' }}" defer></script>
</body>
</html>
