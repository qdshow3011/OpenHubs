<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex,nofollow">
<title>BestHubs</title>
<style>
*{box-sizing:border-box}body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI","PingFang SC","Microsoft YaHei",sans-serif;color:#172033;background:radial-gradient(circle at 82% 18%,rgba(45,212,191,.35),transparent 34%),radial-gradient(circle at 12% 82%,rgba(37,99,235,.45),transparent 38%),linear-gradient(135deg,#07142e,#0b2d5c 58%,#073b4c)}
a{text-decoration:none}
.login-shell{text-align:center;color:#fff;padding:24px}
.logo{font-size:40px;font-weight:900;letter-spacing:-.04em;margin:0 0 28px}.logo span{color:#5eead4}
.btn{display:inline-flex;align-items:center;justify-content:center;min-height:52px;padding:0 44px;border-radius:999px;font-weight:750;font-size:16px;background:linear-gradient(135deg,#14b8a6,#2563eb);color:#fff}
.note{margin:18px 0 0;color:#fca5a5;font-size:14px}
.loading{color:#d7e5ff;font-size:15px}
#bh-landing-content{width:100%;align-self:stretch}
</style>
</head>
<body>
{{-- 未登录只见登录入口（2026-12-14 口径）：本页不含任何介绍内容，
     登录态在 localStorage，JS 检测到令牌后才向带鉴权接口加载内容；
     无令牌不发请求、不展示内容。 --}}
<div class="login-shell" id="bh-login-shell">
<p class="logo">Best<span>Hubs</span></p>
<a class="btn" href="/login">登录</a>
<p class="note" id="bh-login-note" hidden></p>
</div>
<div id="bh-landing-content" hidden></div>
<script>
(function () {
  // 与个人中心共用同一 localStorage 登录键（见 personal-center.js token()）。
  function token() {
    try {
      var raw = localStorage.getItem('VUE_NAIVE_ACCESS_TOKEN');
      if (!raw) return null;
      var j = JSON.parse(raw);
      if (j && j.value) {
        if (j.expire && j.expire <= Date.now()) return null;
        return /^bearer\s/i.test(j.value) ? j.value : 'Bearer ' + j.value;
      }
      return null;
    } catch (e) { return null; }
  }
  var auth = token();
  if (!auth) return; // 未登录：只留登录入口，不请求任何内容。
  var shell = document.getElementById('bh-login-shell');
  var box = document.getElementById('bh-landing-content');
  shell.innerHTML = '<p class="loading">正在打开…</p>';
  fetch('/user/landing', {
    headers: { 'Authorization': auth, 'Accept': 'text/html' },
    cache: 'no-store'
  }).then(function (r) {
    if (!r.ok) throw new Error('unauthorized');
    return r.text();
  }).then(function (html) {
    box.innerHTML = html;
    // innerHTML 插入的 script 不自动执行，逐个重建以绑定内容区交互。
    box.querySelectorAll('script').forEach(function (old) {
      var s = document.createElement('script');
      s.textContent = old.textContent;
      old.replaceWith(s);
    });
    shell.hidden = true;
    box.hidden = false;
    document.body.style.display = 'block';
  }).catch(function () {
    // 令牌失效/被拒：回到登录入口，不展示任何内容。
    shell.innerHTML = '<p class="logo">Best<span>Hubs</span></p>'
      + '<a class="btn" href="/login">登录</a>'
      + '<p class="note">登录已失效，请重新登录。</p>';
    shell.hidden = false;
    box.hidden = true;
    box.innerHTML = '';
  });
})();
</script>
</body>
</html>
