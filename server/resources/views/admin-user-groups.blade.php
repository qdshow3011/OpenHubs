{{-- 用户管理页权限组多选注入：管理前端为编译产物、无源码，故在壳页面以 DOM 注入方式
     给 #/user/manage 顶部加「权限组多选」面板：逐用户列出全部权限组复选框（当前选择
     打勾、多组并集下发），改完点保存走既有 POST /user/update {id, group_ids}。
     数据取 /user/fetch（已含 group_ids/groups）与 /server/group/fetch，与 SPA 同源同 token。
     SPA 重渲染会清掉注入节点，MutationObserver 负责补回；面板自身交互不触发重建。 --}}
<style>
  .shtong-ug-panel { border:1px solid hsl(var(--border,214.3 31.8% 91.4%)); border-radius:var(--radius,.5rem); padding:14px 16px; margin-bottom:16px; background:hsl(var(--card,0 0% 100%)); color:inherit; font-size:14px; }
  .shtong-ug-panel h3 { margin:0 0 4px; font-size:15px; }
  .shtong-ug-panel .muted { color:hsl(var(--muted-foreground,215.4 16.3% 46.9%)); font-size:13px; margin-bottom:10px; }
  .shtong-ug-row { display:flex; flex-wrap:wrap; gap:8px 16px; align-items:center; padding:8px 0; border-top:1px solid hsl(var(--border,214.3 31.8% 91.4%)); }
  .shtong-ug-row .email { min-width:220px; font-weight:600; word-break:break-all; }
  .shtong-ug-row label { display:inline-flex; gap:5px; align-items:center; cursor:pointer; }
  .shtong-ug-badge { display:inline-block; padding:1px 8px; border-radius:999px; font-size:12px; background:hsl(var(--secondary,210 40% 96.1%)); }
  .shtong-ug-save { border:1px solid hsl(var(--input,214.3 31.8% 91.4%)); border-radius:var(--radius,.5rem); background:hsl(var(--background,0 0% 100%)); color:inherit; padding:4px 14px; font:inherit; font-size:13px; cursor:pointer; }
  .shtong-ug-save:disabled { opacity:.5; cursor:default; }
  .shtong-ug-msg { font-size:13px; color:hsl(var(--muted-foreground,215.4 16.3% 46.9%)); }
</style>
<script>
(function () {
  var HASH = '#/user/manage';
  var groups = null, users = null, loading = false, dirty = {};
  function securePath() { return (window.settings && window.settings.secure_path) || ''; }
  function withBearer(v) { v = (v || '').trim(); return v && v.indexOf('Bearer ') !== 0 ? 'Bearer ' + v : v; }
  function token() {
    var keys = ['Xboard_access_token', 'XBOARD_ACCESS_TOKEN', 'xboard_access_token', 'access_token'];
    var stores = [sessionStorage, localStorage];
    for (var i = 0; i < stores.length; i++) for (var j = 0; j < keys.length; j++) {
      try {
        var raw = stores[i].getItem(keys[j]); if (!raw) continue;
        try {
          var p = JSON.parse(raw);
          if (p && p.expire) { var e = Number(p.expire); if (e) { if (e < 1e12) e *= 1000; if (e <= Date.now()) continue; } }
          var v = p && (p.value || p.auth_data || p.token);
          if (v) return withBearer(v);
          if (typeof p === 'string' && p) return withBearer(p);
        } catch (err) { return withBearer(raw); }
      } catch (err) {}
    }
    return '';
  }
  function api(path, opts) {
    opts = opts || {};
    opts.headers = Object.assign({ 'Content-Type': 'application/json', 'Authorization': token() }, opts.headers || {});
    return fetch('/api/v2/' + securePath() + path, opts).then(function (r) {
      return r.text().then(function (t) {
        var d = null; try { d = JSON.parse(t); } catch (e) {}
        if (r.ok && d) return d;
        return { status: 'fail', message: (d && (d.message || d.error)) || t || ('HTTP ' + r.status) };
      });
    });
  }
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function onPage() { var h = location.hash || ''; return h === HASH || h.indexOf(HASH + '?') === 0 || h.indexOf(HASH + '/') === 0; }

  function load() {
    if (loading || !token()) return;
    loading = true;
    Promise.all([
      api('/server/group/fetch'),
      api('/user/fetch?current=1&pageSize=200')
    ]).then(function (rs) {
      loading = false;
      if (rs[0].status === 'fail' || rs[1].status === 'fail') return;
      groups = (rs[0].data || []).slice().sort(function (a, b) { return a.id - b.id; });
      users = rs[1].data || [];
      render();
    }).catch(function () { loading = false; });
  }

  function render() {
    if (!onPage() || !groups || !users) return;
    var main = document.getElementById('content');
    if (!main) return;
    var panel = document.getElementById('shtong-ug-panel');
    if (!panel) {
      panel = document.createElement('div');
      panel.id = 'shtong-ug-panel';
      panel.className = 'shtong-ug-panel';
      main.insertBefore(panel, main.firstChild);
    }
    // 有未保存勾选时不重绘，避免 SPA 重渲染/定时刷新冲掉正在编辑的选择
    if (Object.keys(dirty).length && panel.dataset.rendered) return;
    panel.dataset.rendered = '1';
    var html = '<h3>权限组多选</h3><div class="muted">勾选多个组即按并集下发节点；一个都不勾 = 该用户无节点。保存后立即生效，客户端刷新订阅可见。</div>';
    users.forEach(function (u) {
      var sel = (u.group_ids || []).map(Number);
      html += '<div class="shtong-ug-row" data-user="' + u.id + '"><span class="email">' + esc(u.email) + '</span>';
      groups.forEach(function (g) {
        html += '<label><input type="checkbox" data-group="' + g.id + '"' + (sel.indexOf(Number(g.id)) >= 0 ? ' checked' : '') + '> ' + esc(g.name) + '</label>';
      });
      html += '<span>' + (u.groups || []).map(function (g) { return '<span class="shtong-ug-badge">' + esc(g.name) + '</span>'; }).join(' ') + '</span>';
      html += '<button class="shtong-ug-save" data-save="' + u.id + '">保存</button><span class="shtong-ug-msg" data-msg="' + u.id + '"></span></div>';
    });
    panel.innerHTML = html || '<h3>权限组多选</h3><div class="muted">暂无用户</div>';
    panel.querySelectorAll('input[type=checkbox]').forEach(function (cb) {
      cb.onchange = function () { dirty[cb.closest('[data-user]').dataset.user] = true; };
    });
    panel.querySelectorAll('[data-save]').forEach(function (btn) {
      btn.onclick = function () { save(Number(btn.dataset.save), btn); };
    });
  }

  function save(userId, btn) {
    var row = document.querySelector('[data-user="' + userId + '"]');
    var ids = [];
    row.querySelectorAll('input[type=checkbox]:checked').forEach(function (cb) { ids.push(Number(cb.dataset.group)); });
    var msg = row.querySelector('[data-msg]');
    btn.disabled = true; msg.textContent = '保存中…';
    api('/user/update', { method: 'POST', body: JSON.stringify({ id: userId, group_ids: ids }) }).then(function (r) {
      btn.disabled = false;
      if (r.status === 'fail') { msg.textContent = '保存失败：' + (r.message || '未知错误'); return; }
      delete dirty[userId];
      msg.textContent = '已保存（' + (ids.length ? ids.length + ' 个组并集' : '未选任何组，无节点') + '）';
      users = null; groups = null; load();
    }).catch(function () { btn.disabled = false; msg.textContent = '保存失败：网络错误'; });
  }

  var timer = null;
  function tick() {
    if (!onPage()) return;
    if (!document.getElementById('shtong-ug-panel')) {
      if (groups && users) render(); else load();
    }
  }
  new MutationObserver(function () {
    if (timer) return;
    timer = setTimeout(function () { timer = null; tick(); }, 300);
  }).observe(document.body, { childList: true, subtree: true });
  window.addEventListener('hashchange', function () { dirty = {}; users = null; groups = null; setTimeout(tick, 300); });
  setTimeout(tick, 800);
})();
</script>
