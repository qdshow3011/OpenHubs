{{-- 登录后落地内容（2026-12-14 口径）：仅经带鉴权的 /user/landing 下发，
     未登录拿不到本片段。含介绍与客户端下载入口（下载走签名链接）。 --}}
<style>
.bh-landing *{box-sizing:border-box}
.bh-landing{font-family:-apple-system,BlinkMacSystemFont,"Segoe UI","PingFang SC","Microsoft YaHei",sans-serif;color:#172033;background:#f6f8fc;line-height:1.65;min-height:100vh}
.bh-landing a{text-decoration:none;color:inherit}
.bh-landing .wrap{width:min(1080px,calc(100% - 40px));margin:auto}
.bh-landing header{background:rgba(8,18,38,.92);color:#fff}
.bh-landing .nav{height:68px;display:flex;align-items:center;gap:16px}
.bh-landing .logo{font-size:26px;font-weight:900;letter-spacing:-.04em}.bh-landing .logo span{color:#5eead4}
.bh-landing .actions{margin-left:auto;display:flex;gap:10px}
.bh-landing .btn{display:inline-flex;align-items:center;justify-content:center;min-height:44px;padding:0 22px;border-radius:999px;font-weight:750;border:1px solid transparent;cursor:pointer;font-size:15px}
.bh-landing .btn-primary{background:linear-gradient(135deg,#14b8a6,#2563eb);color:#fff}
.bh-landing .btn-ghost{color:#fff;border-color:rgba(255,255,255,.35);background:rgba(255,255,255,.08)}
.bh-landing .btn[disabled]{opacity:.55;cursor:default}
.bh-landing .hero{padding:110px 0 84px;color:#fff;background:radial-gradient(circle at 82% 18%,rgba(45,212,191,.42),transparent 34%),radial-gradient(circle at 12% 82%,rgba(37,99,235,.5),transparent 38%),linear-gradient(135deg,#07142e,#0b2d5c 58%,#073b4c)}
.bh-landing .eyebrow{display:inline-block;padding:6px 13px;border:1px solid rgba(94,234,212,.45);border-radius:999px;color:#99f6e4;background:rgba(20,184,166,.12);font-size:14px;font-weight:700}
.bh-landing h1{font-size:clamp(40px,6.5vw,72px);line-height:1.08;letter-spacing:-.05em;margin:24px 0 20px;max-width:820px}
.bh-landing h1 em{font-style:normal;color:#5eead4}
.bh-landing .lead{font-size:clamp(17px,2.3vw,21px);color:#d7e5ff;max-width:720px;margin:0 0 32px}
.bh-landing .hero-actions{display:flex;flex-wrap:wrap;gap:14px}.bh-landing .hero-actions .btn{min-height:52px;padding:0 28px;font-size:16px}
.bh-landing section{padding:76px 0}
.bh-landing .grid{display:grid;grid-template-columns:repeat(3,1fr);gap:20px}
.bh-landing .card{background:#fff;border:1px solid #e3eaf4;border-radius:24px;padding:30px;box-shadow:0 14px 38px rgba(15,43,87,.06)}
.bh-landing .card h3{margin:0 0 9px;font-size:20px}.bh-landing .card p{margin:0;color:#5b6b82}
.bh-landing .download{padding-top:0}
.bh-landing .download .card h2{margin:0 0 9px;font-size:26px}
.bh-landing .muted{color:#5b6b82}
.bh-landing .dl-files{display:flex;flex-wrap:wrap;gap:10px;margin-top:16px}
.bh-landing .dl-file{background:#eef4ff;color:#17457e;border:1px solid #cfdef5}
.bh-landing footer{padding:36px 0;background:#07142e;color:#a9bedd}
.bh-landing .foot{display:flex;justify-content:space-between;gap:24px;flex-wrap:wrap}.bh-landing .foot b{color:#fff;font-size:20px}
@media(max-width:900px){.bh-landing .grid{grid-template-columns:1fr}.bh-landing .hero{padding-top:80px}}
@media(max-width:560px){.bh-landing .wrap{width:calc(100% - 28px)}.bh-landing .hero-actions .btn{width:100%}}
</style>
<div class="bh-landing">
<header><div class="wrap nav">
<a class="logo" href="/">Best<span>Hubs</span></a>
<div class="actions"><a class="btn btn-ghost" href="#bh-download">客户端下载</a><a class="btn btn-primary" href="/dashboard">进入个人中心</a></div>
</div></header>

<main>
<div class="hero"><div class="wrap">
<span class="eyebrow">AI 应用加速 · 模型试用</span>
<h1>一个账号<br><em>对话主流大模型</em></h1>
<p class="lead">BestHubs 提供 AI 应用加速与 AI最佳模型试用：精选主流大模型，一个账号即可开始对话，联网搜索、图片生成与跨会话记忆都在对话里完成。</p>
<div class="hero-actions">
<a class="btn btn-primary" href="/dashboard">进入个人中心</a>
<a class="btn btn-ghost" href="#bh-download">下载客户端</a>
</div>
</div></div>

<section><div class="wrap"><div class="grid">
<div class="card"><h3>AI最佳模型试用</h3><p>精选主流大模型，对话式界面直接试用，按任务挑选合适的模型。</p></div>
<div class="card"><h3>联网与生图</h3><p>对话中可联网搜索获取最新信息，也可生成图片，助手与工具调用一并支持。</p></div>
<div class="card"><h3>记忆与历史</h3><p>历史会话随时回看，跨会话记忆让对话延续上下文，也可开启临时对话。</p></div>
<div class="card"><h3>AI 应用加速</h3><p>为常用 AI 应用提供加速访问，打开更快、连接更稳。</p></div>
<div class="card"><h3>统一接口</h3><p>一个账号、一套密钥，统一接口接入所选模型，供其他应用调用。</p></div>
<div class="card"><h3>用量一目了然</h3><p>在个人中心查看模型用量与账号状态，管理自己的密钥。</p></div>
</div></div></section>

<section class="download" id="bh-download"><div class="wrap">
<div class="card">
<h2>客户端下载</h2>
<p class="muted">按你的系统选择文件，点击即生成短期有效的下载链接，过期重新点击即可。</p>
<div id="bh-dl-box"><button class="btn btn-primary" id="bh-dl-load" type="button">查看可下载文件</button></div>
</div>
</div></section>
</main>

<footer><div class="wrap foot"><div><b>BestHubs</b><div>AI 应用加速与模型试用。</div></div><div><a href="/dashboard">个人中心</a></div><div>© {{ date('Y') }} BestHubs</div></div></footer>
</div>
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
  function esc(s) {
    return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }
  function fmtBytes(n) {
    n = Number(n) || 0;
    if (n >= 1073741824) return (n / 1073741824).toFixed(2) + ' GB';
    if (n >= 1048576) return (n / 1048576).toFixed(1) + ' MB';
    if (n >= 1024) return (n / 1024).toFixed(1) + ' KB';
    return n + ' B';
  }
  function api(path) {
    return fetch(path, {
      headers: { 'Authorization': token() || '', 'Accept': 'application/json' },
      cache: 'no-store'
    }).then(function (r) {
      return r.json().catch(function () { return null; }).then(function (j) {
        if (!r.ok) throw new Error((j && j.message) || ('请求失败（' + r.status + '）'));
        return (j && j.data !== undefined) ? j.data : j;
      });
    });
  }
  var loadBtn = document.getElementById('bh-dl-load');
  var box = document.getElementById('bh-dl-box');
  if (!loadBtn || !box || loadBtn.dataset.bound) return;
  loadBtn.dataset.bound = '1';
  loadBtn.onclick = function () {
    loadBtn.disabled = true; loadBtn.textContent = '加载中…';
    api('/user/downloads').then(function (d) {
      var files = (d && d.files) || [];
      if (!d || !d.version || !files.length) {
        box.innerHTML = '<span class="muted">暂无可下载文件，请稍后再试。</span>';
        return;
      }
      box.innerHTML = '<p class="muted">版本 ' + esc(d.version) + '，按你的系统选择：</p>'
        + '<div class="dl-files">'
        + files.map(function (f) {
            return '<button class="btn dl-file" type="button" data-dl-file="' + esc(f.name) + '">'
              + esc(f.name) + (f.size ? '（' + fmtBytes(f.size) + '）' : '') + '</button>';
          }).join('')
        + '</div>';
      box.querySelectorAll('[data-dl-file]').forEach(function (b) {
        b.onclick = function () {
          var name = b.getAttribute('data-dl-file');
          b.disabled = true;
          api('/user/downloads/' + encodeURIComponent(d.version) + '/' + encodeURIComponent(name) + '/link')
            .then(function (r) {
              if (r && r.url) { window.location.href = r.url; }
              else { box.insertAdjacentHTML('beforeend', '<p class="muted">下载链接生成失败，请重试。</p>'); }
            })
            .catch(function (e) {
              box.insertAdjacentHTML('beforeend', '<p class="muted">' + esc(e.message || '下载链接生成失败') + '</p>');
            })
            .then(function () { b.disabled = false; });
        };
      });
    }).catch(function (e) {
      box.innerHTML = '<span class="muted">' + esc(e.message || '加载失败') + '</span>';
    });
  };
})();
</script>
