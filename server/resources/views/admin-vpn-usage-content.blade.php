{{-- VPN 用量统计界面（共享 partial）：独立页直接渲染，后台框架内由 admin.blade.php
     克隆 <template> 后调用 window.__shtongUsageInit 嵌入右侧内容区。
     样式作用域在 .usage-admin 下并使用后台主题 CSS 变量，与同级页面一致。
     口径（方案八）：单一事实源=客户端上报 v2_stat_user_server（用户×节点×日，
     北京时间日切分）；总览/按日/按节点/按用户与个人中心、扣费同源同区间，
     合计恒等。节点侧上报（仅自建节点）只作审计对照列，不计入合计。套餐总量
     取 transfer_enable（0/空 = 不限量）。与 AI token 用量完全无关。 --}}
@unless($script_only ?? false)
<style>
  .usage-admin { color: hsl(var(--foreground, 222.2 84% 4.9%)); font-family: inherit; }
  .usage-admin * { box-sizing: border-box; }
  .usage-admin .lat-head { display: flex; align-items: flex-start; justify-content: space-between; gap: 16px; margin-bottom: 16px; }
  .usage-admin h1 { font-size: 24px; font-weight: 700; letter-spacing: -0.02em; margin: 0 0 4px; }
  .usage-admin .muted { color: hsl(var(--muted-foreground, 215.4 16.3% 46.9%)); font-size: 14px; line-height: 1.6; }
  .usage-admin .card { background: hsl(var(--card, 0 0% 100%)); color: hsl(var(--card-foreground, 222.2 84% 4.9%)); border: 1px solid hsl(var(--border, 214.3 31.8% 91.4%)); border-radius: calc(var(--radius, 0.5rem) + 4px); padding: 20px; margin-bottom: 16px; box-shadow: 0 1px 2px rgba(16,24,40,.04); }
  .usage-admin .stat-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(140px, 1fr)); gap: 12px; margin-top: 14px; }
  .usage-admin .stat-cell { border: 1px solid hsl(var(--border, 214.3 31.8% 91.4%)); border-radius: var(--radius, 0.5rem); padding: 12px 14px; }
  .usage-admin .stat-cell .v { font-size: 20px; font-weight: 700; line-height: 1.3; }
  .usage-admin .stat-cell .k { font-size: 12px; color: hsl(var(--muted-foreground, 215.4 16.3% 46.9%)); margin-top: 2px; }
  .usage-admin .toolbar { display: flex; gap: 10px; flex-wrap: wrap; margin-top: 14px; align-items: center; }
  .usage-admin label { font-size: 13px; font-weight: 600; }
  .usage-admin select, .usage-admin input[type=text] { border: 1px solid hsl(var(--input, 214.3 31.8% 91.4%)); border-radius: var(--radius, 0.5rem); padding: 9px 12px; font: inherit; font-size: 14px; background: hsl(var(--background, 0 0% 100%)); color: inherit; }
  .usage-admin button, .usage-admin .back { border: 0; border-radius: var(--radius, 0.5rem); padding: 9px 16px; font: inherit; font-size: 14px; font-weight: 600; cursor: pointer; text-decoration: none; }
  .usage-admin button.primary { background: hsl(var(--primary, 222.2 47.4% 11.2%)); color: hsl(var(--primary-foreground, 210 40% 98%)); }
  .usage-admin button.secondary, .usage-admin .back { background: hsl(var(--secondary, 210 40% 96.1%)); color: hsl(var(--secondary-foreground, 222.2 47.4% 11.2%)); }
  .usage-admin button:disabled { opacity: .5; cursor: default; }
  .usage-admin .table-wrap { overflow-x: auto; margin-top: 14px; }
  .usage-admin table { width: 100%; border-collapse: collapse; font-size: 14px; }
  .usage-admin th, .usage-admin td { text-align: left; padding: 10px 9px; border-bottom: 1px solid hsl(var(--border, 214.3 31.8% 91.4%)); vertical-align: middle; white-space: nowrap; }
  .usage-admin th { color: hsl(var(--muted-foreground, 215.4 16.3% 46.9%)); background: hsl(var(--muted, 210 40% 96.1%) / .5); font-weight: 600; }
  .usage-admin .empty { color: hsl(var(--muted-foreground, 215.4 16.3% 46.9%)); padding: 16px 0 4px; font-size: 14px; }
  .usage-admin .badge { display: inline-block; padding: 2px 8px; border-radius: 999px; font-size: 12px; font-weight: 600; background: hsl(var(--secondary, 210 40% 96.1%)); }
  .usage-admin .badge.good { background: hsl(142 76% 36% / .15); color: hsl(142 76% 36%); }
  .usage-admin .badge.bad { background: hsl(var(--destructive, 0 84.2% 60.2%) / .15); color: hsl(var(--destructive, 0 84.2% 60.2%)); }
  .usage-admin .bars { display: flex; align-items: flex-end; gap: 3px; height: 120px; margin-top: 14px; }
  .usage-admin .bars .bar { flex: 1; min-width: 4px; background: hsl(var(--primary, 222.2 47.4% 11.2%) / .75); border-radius: 2px 2px 0 0; }
  .usage-admin .note { margin-top: 10px; font-size: 13px; }
</style>
<div class="usage-admin" data-secure-path="{{ $secure_path }}"@unless($embedded ?? false) data-shtong-usage-auto-init="1"@endunless>
  <div class="lat-head">
    <div>
      <h1>用量统计</h1>
      <div class="muted">节点与用户 VPN 流量统计。流量以客户端统计为源（北京时间每日 0 点起算），按日期/按节点/按用户与个人中心同源一致，与 AI 的 token 用量无关；在线用户数取自节点心跳缓存，无心跳时为 0。</div>
    </div>
    @unless($embedded ?? false)
    <a class="back" href="/{{ $secure_path }}">返回后台</a>
    @endunless
  </div>

  <section class="card">
    <div class="stat-grid" data-role="overview"><div class="stat-cell"><div class="v">…</div><div class="k">加载中</div></div></div>
    <div class="note muted" data-role="overview-note"></div>
  </section>

  <section class="card">
    <h1 style="font-size:18px">全站按日流量（近 30 日）</h1>
    <div class="bars" data-role="daily-bars"></div>
    <div class="muted" data-role="daily-note" style="font-size:13px;margin-top:8px"></div>
  </section>

  <section class="card">
    <h1 style="font-size:18px">按节点统计</h1>
    <div class="toolbar">
      <label>时间范围</label>
      <select data-role="node-range">
        <option value="today">今日</option>
        <option value="7d" selected>近 7 日</option>
        <option value="30d">近 30 日</option>
        <option value="all">全部</option>
      </select>
      <label>搜索节点</label>
      <input type="text" data-role="node-search" placeholder="节点名">
      <button class="primary" data-role="node-reload">查询</button>
      <button class="secondary" data-role="node-export">导出 CSV</button>
      <span class="muted" data-role="node-summary"></span>
    </div>
    <div class="note muted" data-role="node-message"></div>
    <div class="table-wrap">
      <table>
        <thead><tr><th>节点</th><th>类型</th><th>状态</th><th>在线用户</th><th>区间流量（客户端上报）</th><th>今日</th><th>近 7 日</th><th>近 30 日</th><th>累计</th><th>节点侧上报（审计对照）</th><th>来源</th></tr></thead>
        <tbody data-role="node-rows"><tr><td colspan="11" class="empty">加载中</td></tr></tbody>
      </table>
    </div>
    <div class="muted" style="font-size:13px;margin-top:8px">“区间流量 / 今日 / 近 7 日 / 近 30 日 / 累计”列是节点侧上报（只有自建节点有，如大阪-01）；“客户端上报”列是客户端（v0.1.18 起）上报的用户×节点×日汇总。上游订阅节点没有节点侧通道，客户端未上报时该列显示“暂无上报数据”，不把全站流量摊派到节点上。</div>
      </table>
    </div>
    <div class="toolbar">
      <button class="secondary" data-role="node-prev">上一页</button>
      <button class="secondary" data-role="node-next">下一页</button>
      <span class="muted" data-role="node-page"></span>
    </div>
  </section>

  <section class="card">
    <h1 style="font-size:18px">按用户统计</h1>
    <div class="toolbar">
      <label>时间范围</label>
      <select data-role="user-range">
        <option value="today">今日</option>
        <option value="7d" selected>近 7 日</option>
        <option value="30d">近 30 日</option>
        <option value="all">全部</option>
      </select>
      <label>搜索用户</label>
      <input type="text" data-role="user-search" placeholder="邮箱">
      <button class="primary" data-role="user-reload">查询</button>
      <button class="secondary" data-role="user-export">导出 CSV</button>
      <span class="muted" data-role="user-summary"></span>
    </div>
    <div class="note muted" data-role="user-message"></div>
    <div class="table-wrap">
      <table>
        <thead><tr><th>用户</th><th>历史套餐（已取消）</th><th>区间流量</th><th>本周期已用</th><th>历史流量包</th><th>剩余</th><th>历史到期</th></tr></thead>
        <tbody data-role="user-rows"><tr><td colspan="7" class="empty">加载中</td></tr></tbody>
      </table>
    </div>
    <div class="toolbar">
      <button class="secondary" data-role="user-prev">上一页</button>
      <button class="secondary" data-role="user-next">下一页</button>
      <span class="muted" data-role="user-page"></span>
    </div>
  </section>
</div>
@endunless
@unless($markup_only ?? false)
<script>
  window.__shtongUsageInit = function (root) {
    if (!root || root.dataset.shtongUsageReady) return;
    root.dataset.shtongUsageReady = '1';
    var securePath = root.dataset.securePath || (window.settings && window.settings.secure_path) || '';
    function withBearer(val) {
      val = (val || '').trim();
      if (val && val.indexOf('Bearer ') !== 0) val = 'Bearer ' + val;
      return val;
    }
    function token() {
      // 与 AI/余额/订单/延迟页同一逻辑：管理端 token 在 localStorage，键
      // XBOARD_ACCESS_TOKEN，值是 JSON {"value":"Bearer <hash>",...}；
      // 轮询全部可能键名与两种 storage，解析 .value 并保证带 Bearer 前缀。
      var keys = ['Xboard_access_token', 'XBOARD_ACCESS_TOKEN', 'xboard_access_token', 'access_token'];
      var stores = [sessionStorage, localStorage];
      for (var i = 0; i < stores.length; i++) {
        for (var j = 0; j < keys.length; j++) {
          try {
            var raw = stores[i].getItem(keys[j]);
            if (!raw) continue;
            try {
              var parsed = JSON.parse(raw);
              if (parsed && parsed.expire) {
                var exp = Number(parsed.expire);
                if (exp) { if (exp < 1e12) exp *= 1000; if (exp <= Date.now()) continue; }
              }
              var value = parsed && (parsed.value || parsed.auth_data || parsed.token);
              if (value) return withBearer(value);
              if (typeof parsed === 'string' && parsed) return withBearer(parsed);
            } catch (e) {
              return withBearer(raw);
            }
          } catch (e) {}
        }
      }
      return '';
    }
    function api(path, opts) {
      opts = opts || {};
      opts.headers = Object.assign({ 'Content-Type': 'application/json', 'Accept': 'application/json', 'Authorization': token() }, opts.headers || {});
      return fetch('/api/v2/' + securePath + path, opts).then(function (r) {
        return r.text().then(function (text) {
          var data = null;
          try { data = JSON.parse(text); } catch (e) {}
          if (r.ok && data) return data;
          var reason = (data && (data.message || data.error)) || text || ('HTTP ' + r.status);
          if (r.status === 401 || r.status === 403) reason = '未登录或登录已过期，请重新登录管理后台（HTTP ' + r.status + '）';
          return { status: 'fail', message: reason };
        });
      });
    }
    function esc(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
    function fmtBytes(b) {
      b = Number(b) || 0;
      if (b >= 1073741824) return (b / 1073741824).toFixed(2) + ' GB';
      if (b >= 1048576) return (b / 1048576).toFixed(2) + ' MB';
      if (b >= 1024) return (b / 1024).toFixed(2) + ' KB';
      return b + ' B';
    }
    function fmtTime(t) { return t ? new Date(t * 1000).toLocaleString() : '-'; }
    function el(role) { return root.querySelector('[data-role="' + role + '"]'); }
    function statCell(v, k) { return '<div class="stat-cell"><div class="v">' + esc(v) + '</div><div class="k">' + esc(k) + '</div></div>'; }

    function loadOverview() {
      api('/stat/vpnUsageOverview').then(function (r) {
        if (!r || r.status === 'fail') { el('overview-note').textContent = (r && r.message) || '加载失败'; return; }
        var d = r.data || {};
        el('overview').innerHTML =
          statCell(fmtBytes(d.today && d.today.total), '今日流量') +
          statCell(fmtBytes(d.last7d && d.last7d.total), '近 7 日流量') +
          statCell(fmtBytes(d.last30d && d.last30d.total), '近 30 日流量') +
          statCell(fmtBytes(d.month && d.month.total), '本月流量') +
          statCell(fmtBytes(d.total && d.total.total), '累计流量') +
          statCell(d.online_nodes + ' / ' + d.total_nodes, '在线节点 / 全部节点') +
          statCell(d.online_users + ' / ' + d.total_users, '在线用户 / 全部用户');
        el('overview-note').textContent = '口径：客户端上报单一事实源，与个人中心同源；自 ' + (d.stat_since ? new Date(d.stat_since * 1000).toLocaleDateString() : '—') + ' 起累计，历史分日不回补。';
      });
    }
    function loadDaily() {
      api('/stat/vpnUsageDaily?days=30').then(function (r) {
        if (!r || r.status === 'fail') return;
        var rows = (r.data || []);
        var max = 0;
        rows.forEach(function (x) { if (x.total > max) max = x.total; });
        el('daily-bars').innerHTML = rows.map(function (x) {
          var h = max ? Math.max(2, Math.round(x.total / max * 100)) : 2;
          return '<div class="bar" style="height:' + h + 'px" title="' + esc(x.date) + '：' + esc(fmtBytes(x.total)) + '"></div>';
        }).join('');
        el('daily-note').textContent = rows.length ? rows[0].date + ' 至 ' + rows[rows.length - 1].date + '，合计 ' + fmtBytes(rows.reduce(function (a, x) { return a + x.total; }, 0)) : '';
      });
    }
    var nodePage = 1, nodePages = 1, userPage = 1, userPages = 1;
    function loadNodes() {
      var range = el('node-range').value, q = el('node-search').value.trim();
      var url = '/stat/vpnUsageNodes?range=' + encodeURIComponent(range) + '&page=' + nodePage + '&pageSize=20' + (q ? '&search=' + encodeURIComponent(q) : '');
      api(url).then(function (r) {
        if (!r || r.status === 'fail') { el('node-message').textContent = (r && r.message) || '加载失败'; return; }
        el('node-message').textContent = '';
        var rows = r.data || [];
        nodePages = r.last_page || 1;
        el('node-summary').textContent = '共 ' + (r.total || 0) + ' 个节点';
        el('node-page').textContent = (r.current_page || 1) + ' / ' + nodePages;
        el('node-rows').innerHTML = rows.map(function (row) {
          var badge = row.is_online ? '<span class="badge good">在线</span>' : '<span class="badge bad">离线</span>';
          var sourceLabel = { client: '客户端上报', node_only_legacy: '仅节点侧（未计入）', none: '暂无数据' }[row.source || 'none'] || '暂无数据';
          var clientCell = (row.node_report_range_total > 0) ? fmtBytes(row.node_report_range_total) : '<span class="muted">无节点侧上报</span>';
          return '<tr><td>' + esc(row.name) + '<div class="muted">' + esc(row.host) + ':' + esc(row.port) + '</div></td>'
            + '<td>' + esc(row.type || '-') + '</td><td>' + badge + '</td><td>' + row.online_users + '</td>'
            + '<td>' + fmtBytes(row.range_total) + '</td><td>' + fmtBytes(row.today) + '</td><td>' + fmtBytes(row.last7d) + '</td><td>' + fmtBytes(row.last30d) + '</td><td>' + fmtBytes(row.cumulative) + '</td><td>' + clientCell + '</td><td>' + esc(sourceLabel) + '</td></tr>';
        }).join('') || '<tr><td colspan="11" class="empty">暂无节点</td></tr>';
      });
    }
    function loadUsers() {
      var range = el('user-range').value, q = el('user-search').value.trim();
      var url = '/stat/vpnUsageUsers?range=' + encodeURIComponent(range) + '&page=' + userPage + '&pageSize=20' + (q ? '&search=' + encodeURIComponent(q) : '');
      api(url).then(function (r) {
        if (!r || r.status === 'fail') { el('user-message').textContent = (r && r.message) || '加载失败'; return; }
        el('user-message').textContent = '';
        var rows = r.data || [];
        userPages = r.last_page || 1;
        el('user-summary').textContent = '共 ' + (r.total || 0) + ' 个用户';
        el('user-page').textContent = (r.current_page || 1) + ' / ' + userPages;
        el('user-rows').innerHTML = rows.map(function (row) {
          return '<tr><td>' + esc(row.email) + '</td><td>' + esc(row.plan || '-') + '</td>'
            + '<td>' + fmtBytes(row.range_total) + '</td><td>' + fmtBytes(row.cycle_used) + '</td>'
            + '<td>' + (row.quota === null ? '不限量' : fmtBytes(row.quota)) + '</td>'
            + '<td>' + (row.remaining === null ? '-' : fmtBytes(row.remaining)) + '</td>'
            + '<td>' + fmtTime(row.expired_at) + '</td></tr>';
        }).join('') || '<tr><td colspan="7" class="empty">暂无用户</td></tr>';
      });
    }
    function exportCsv(type) {
      // 直链 <a> 无法带 Authorization，管理后台 API 会 403；改用 fetch + blob 下载。
      var range = type === 'node' ? el('node-range').value : el('user-range').value;
      var msg = type === 'node' ? el('node-message') : el('user-message');
      fetch('/api/v2/' + securePath + '/stat/vpnUsageExport?type=' + type + '&range=' + encodeURIComponent(range), {
        headers: { 'Authorization': token(), 'Accept': 'text/csv' }
      }).then(function (r) {
        if (!r.ok) throw new Error('HTTP ' + r.status);
        return r.blob();
      }).then(function (blob) {
        var url = URL.createObjectURL(blob);
        var a = document.createElement('a');
        a.href = url;
        a.download = 'vpn-usage-' + type + '-' + range + '.csv';
        document.body.appendChild(a);
        a.click();
        a.remove();
        setTimeout(function () { URL.revokeObjectURL(url); }, 1000);
      }).catch(function (e) { msg.textContent = '导出失败：' + e.message + '（请确认已登录管理后台）'; });
    }
    el('node-reload').onclick = function () { nodePage = 1; loadNodes(); };
    el('user-reload').onclick = function () { userPage = 1; loadUsers(); };
    el('node-prev').onclick = function () { if (nodePage > 1) { nodePage--; loadNodes(); } };
    el('node-next').onclick = function () { if (nodePage < nodePages) { nodePage++; loadNodes(); } };
    el('user-prev').onclick = function () { if (userPage > 1) { userPage--; loadUsers(); } };
    el('user-next').onclick = function () { if (userPage < userPages) { userPage++; loadUsers(); } };
    el('node-export').onclick = function () { exportCsv('node'); };
    el('user-export').onclick = function () { exportCsv('user'); };
    loadOverview();
    loadDaily();
    loadNodes();
    loadUsers();
    if (root.dataset.shtongUsageAutoInit) {
      // 独立页：脚本在 markup 之后执行，init 需手动触发一次
      // （框架嵌入时由 admin.blade.php 调用；独立页无调用方时此处兜底）
    }
  };
  (function () {
    var roots = document.querySelectorAll('[data-shtong-usage-auto-init]');
    roots.forEach(function (root) { if (window.__shtongUsageInit) window.__shtongUsageInit(root); });
  })();
</script>
@endunless
