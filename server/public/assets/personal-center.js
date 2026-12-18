/* BestHubs 个人中心（下一版）：以 AI最佳模型试用 对话为核心，
   参照 ChatGPT / LibreChat / LobeChat 的会话组织；余额、账单、密钥、
   邀请、公告、文档、VPN 状态收纳于侧栏。与客户端同账号同数据：
   登录态沿用 VUE_NAIVE_ACCESS_TOKEN，与旧版个人中心互通。
   会话历史暂存本机浏览器（服务端尚无会话接口），助手/记忆/额度走服务端。 */
(function () {
  'use strict';
  var root = document.getElementById('bh-pc-root');
  var state = {
    user: null, overview: null, balance: null, section: 'chat',
    convs: [], convId: null, model: '', assistant: '', temporary: false,
    webSearch: false, imageGen: false, attach: null, sending: false,
    scene: localStorage.getItem('bh_pc_scene') || 'ai', sideOpen: false
  };
  var NAV = [
    ['chat', 'AI最佳模型试用'], ['balance', '余额与充值'], ['bills', '统一账单'],
    ['keys', '虚拟密钥与模型配置'], ['invite', '邀请好友'], ['notice', '公告'],
    ['docs', '使用文档'], ['vpn', 'VPN 状态与流量'], ['account', '账号设置']
  ];
  var SCENES = [
    ['cross', '普通跨境', '日常浏览、流媒体、下载，速度优先'],
    ['office', '办公社交', '办公协作、社交通讯，稳定低延迟优先'],
    ['ai', 'AI应用', '大模型应用与接口，地区合规优先（排除港澳/大陆/未知）']
  ];
  function esc(t) { return String(t == null ? '' : t).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function yuan(c) { return '¥' + ((Number(c) || 0) / 100).toFixed(2); }
  function fmtTime(ts) {
    if (!ts) return '-';
    var d = new Date(Number(ts) > 1e12 ? Number(ts) : Number(ts) * 1000);
    if (isNaN(d)) return String(ts);
    var p = function (n) { return (n < 10 ? '0' : '') + n; };
    return d.getFullYear() + '-' + p(d.getMonth() + 1) + '-' + p(d.getDate()) + ' ' + p(d.getHours()) + ':' + p(d.getMinutes());
  }
  function fmtBytes(n) {
    n = Number(n) || 0;
    if (n >= 1073741824) return (n / 1073741824).toFixed(2) + ' GB';
    if (n >= 1048576) return (n / 1048576).toFixed(1) + ' MB';
    if (n >= 1024) return (n / 1024).toFixed(1) + ' KB';
    return n + ' B';
  }
  function toast(msg) {
    var old = document.querySelector('.toast'); if (old) old.remove();
    var el = document.createElement('div'); el.className = 'toast'; el.textContent = msg;
    document.body.appendChild(el); setTimeout(function () { el.remove(); }, 3400);
  }
  function copyText(text, okMsg) {
    function done() { toast(okMsg || '已复制'); }
    if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(text).then(done, function () { fallback(); });
    else fallback();
    function fallback() {
      var ta = document.createElement('textarea'); ta.value = text; document.body.appendChild(ta);
      ta.select(); try { document.execCommand('copy'); done(); } catch (e) { toast('复制失败，请手动复制'); }
      ta.remove();
    }
  }
  /* ---------- 登录态：与旧版 SPA 共用同一 localStorage 键 ---------- */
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
  function saveToken(authData) {
    localStorage.setItem('VUE_NAIVE_ACCESS_TOKEN', JSON.stringify({
      value: authData, time: Date.now(), expire: Date.now() + 365 * 24 * 3600 * 1000
    }));
  }
  function clearToken() { localStorage.removeItem('VUE_NAIVE_ACCESS_TOKEN'); }
  function api(path, opts) {
    opts = opts || {};
    var headers = Object.assign({ 'Content-Type': 'application/json', 'Authorization': token() || '' }, opts.headers || {});
    return fetch(path, Object.assign({}, opts, { headers: headers, cache: 'no-store' })).then(function (r) {
      return r.json().catch(function () { return null; }).then(function (j) {
        if (!r.ok || (j && j.status === 'fail')) {
          var err = new Error((j && (j.message || (j.error && j.error.message))) || ('请求失败（' + r.status + '）'));
          err.status = r.status; throw err;
        }
        return j;
      });
    });
  }
  function dataOf(j) { return (j && j.data !== undefined) ? j.data : j; }
  /* ---------- 试用锁定：权益为空或服务端标记试用时锁定 AI ---------- */
  function aiLocked() {
    var ov = state.overview || {};
    if (ov.trial && (ov.trial.active || ov.trial.is_trial)) return true;
    if (state.user && state.user.trial && state.user.trial.active) return true;
    return !ov.entitlement;
  }
  function lockReason() {
    var ov = state.overview || {};
    if ((ov.trial && ov.trial.active) || (state.user && state.user.trial && state.user.trial.active)) {
      return '试用期仅 VPN，AI 对话与模型试用暂未开通。充值后开通 AI。';
    }
    return '尚未开通 AI 大模型权益。试用期仅 VPN，充值并开通后即可使用 AI最佳模型试用。';
  }
  /* ---------- 会话（本机持久化，切换模型不丢上下文） ---------- */
  function convKey() { return 'bh_pc_convs_' + ((state.user && state.user.email) || 'guest'); }
  function loadConvs() {
    try { state.convs = JSON.parse(localStorage.getItem(convKey()) || '[]'); } catch (e) { state.convs = []; }
    if (!Array.isArray(state.convs)) state.convs = [];
    state.convId = state.convs.length ? state.convs[0].id : null;
  }
  function saveConvs() {
    if (state.temporary) return;
    try { localStorage.setItem(convKey(), JSON.stringify(state.convs.slice(0, 100))); } catch (e) {}
  }
  function curConv() { return state.convs.find(function (c) { return c.id === state.convId; }) || null; }
  function newConv() {
    var c = { id: 'c' + Date.now(), title: '新对话', model: state.model || '', messages: [], updated: Date.now() };
    state.convs.unshift(c); state.convId = c.id; saveConvs(); return c;
  }
  /* ---------- 极简 Markdown（先转义，再渲染代码块/粗体/链接/列表） ---------- */
  function md(text) {
    var blocks = String(text || '').split(/```/);
    return blocks.map(function (b, i) {
      if (i % 2 === 1) {
        var nl = b.indexOf('\n');
        var code = nl >= 0 ? b.slice(nl + 1) : b;
        return '<pre><code>' + esc(code.replace(/\n$/, '')) + '</code></pre>';
      }
      return esc(b)
        .replace(/`([^`]+)`/g, '<code>$1</code>')
        .replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>')
        .replace(/\[([^\]]+)\]\((https?:[^)\s]+)\)/g, '<a href="$2" target="_blank" rel="noopener">$1</a>')
        .replace(/^#{1,4}\s+(.+)$/gm, '<strong>$1</strong>')
        .replace(/^[-*]\s+(.+)$/gm, '• $1')
        .replace(/\n/g, '<br>');
    }).join('');
  }
  function sanitizeHtml(html) {
    var doc = new DOMParser().parseFromString(String(html || ''), 'text/html');
    doc.querySelectorAll('script,iframe,object,embed,form').forEach(function (n) { n.remove(); });
    doc.querySelectorAll('*').forEach(function (n) {
      Array.prototype.slice.call(n.attributes).forEach(function (a) {
        if (/^on/i.test(a.name) || ((a.name === 'href' || a.name === 'src') && /^\s*javascript:/i.test(a.value))) n.removeAttribute(a.name);
      });
    });
    return doc.body.innerHTML;
  }
  /* ---------- 路由：hash 段 + 旧裸路径/旧 hash 兼容 ---------- */
  var HASH_MAP = {
    '': 'chat', '/': 'chat', '/dashboard': 'chat', '/ai': 'chat', '/ai/chat': 'chat',
    '/ai/models': 'chat', '/recharge': 'balance', '/balance': 'balance', '/plan': 'balance',
    '/ai/keys': 'keys', '/ai/usage': 'bills', '/ai/stats': 'bills', '/ai/redeem': 'keys',
    '/invite': 'invite', '/knowledge': 'docs', '/node': 'vpn', '/traffic': 'vpn',
    '/traffic-usage': 'vpn', '/profile': 'account', '/order': 'bills', '/ticket': 'account'
  };
  var PATH_MAP = {
    '/dashboard': 'chat', '/center': 'chat', '/ai': 'chat', '/recharge': 'balance',
    '/balance': 'balance', '/plan': 'balance', '/invite': 'invite', '/knowledge': 'docs',
    '/node': 'vpn', '/traffic': 'vpn', '/profile': 'account', '/order': 'bills', '/ticket': 'account'
  };
  function sectionFromLocation() {
    var h = (location.hash || '').replace(/^#/, '').split('?')[0];
    if (h && HASH_MAP[h]) return HASH_MAP[h];
    if (PATH_MAP[location.pathname]) return PATH_MAP[location.pathname];
    return 'chat';
  }
  function go(section) {
    state.section = section; state.sideOpen = false;
    var target = '#/' + section;
    if (location.hash !== target) history.replaceState(null, '', location.pathname + target);
    render();
  }
  /* ---------- 顶栏模型选择 ---------- */
  function modelOptions() {
    var ov = state.overview || {}, out = [], seen = {};
    (ov.featured_models || []).forEach(function (g) {
      (g.models || []).forEach(function (m) { if (!seen[m.id]) { seen[m.id] = 1; out.push({ group: g.company, m: m }); } });
    });
    (ov.models || []).forEach(function (m) {
      if (m.kind && m.kind !== 'chat') return;
      if (!seen[m.id]) { seen[m.id] = 1; out.push({ group: m.company || m.provider || '其他模型', m: m }); }
    });
    return out;
  }
  function modelLabel(m) {
    var price = '';
    if (m.prompt_price_cny_per_1m != null) price = ' · 输入 ¥' + m.prompt_price_cny_per_1m + '/百万Token';
    return (m.name || m.id) + (m.tagline ? '（' + m.tagline + '）' : '') + price;
  }
  function topbarHtml() {
    var ov = state.overview || {};
    var opts = modelOptions(), groups = {}, order = [];
    opts.forEach(function (o) { if (!groups[o.group]) { groups[o.group] = []; order.push(o.group); } groups[o.group].push(o.m); });
    var def = (ov.chat_settings && ov.chat_settings.default_model) || '';
    var sel = '<select id="pc-model" aria-label="选择模型"' + (aiLocked() ? ' disabled' : '') + '>'
      + '<option value="">自动配置' + (def ? '（' + esc(def) + '）' : '（默认模型）') + '</option>'
      + order.map(function (g) {
        return '<optgroup label="' + esc(g) + '">' + groups[g].map(function (m) {
          return '<option value="' + esc(m.id) + '"' + (state.model === m.id ? ' selected' : '') + '>' + esc(modelLabel(m)) + '</option>';
        }).join('') + '</optgroup>';
      }).join('') + '</select>';
    var assts = ov.assistants || [];
    var asel = assts.length ? '<select id="pc-assistant" aria-label="选择助手"><option value="">不使用助手</option>'
      + assts.map(function (a) { return '<option value="' + esc(a.id) + '"' + (String(state.assistant) === String(a.id) ? ' selected' : '') + '>' + esc(a.name) + '</option>'; }).join('') + '</select>' : '';
    var quota = ov.entitlement ? 'AI剩余额度 ' + yuan(ov.entitlement.remaining_cny_cents) : 'AI未开通';
    var bal = state.balance ? ' · 余额 ' + yuan(state.balance.balance) : '';
    return '<div class="topbar"><button class="iconbtn menu-btn" id="pc-menu" aria-label="打开菜单">☰</button>'
      + sel + asel + '<span class="sp"></span><span class="quota">' + esc(quota + bal) + '</span>'
      + '<button class="iconbtn" id="pc-top-recharge">充值</button></div>';
  }
  function sidebarHtml() {
    var q = (state._convSearch || '').toLowerCase();
    var convs = state.convs.filter(function (c) { return !q || c.title.toLowerCase().indexOf(q) >= 0; });
    return '<aside class="side' + (state.sideOpen ? ' open' : '') + '">'
      + '<div class="side-head"><a class="logo" href="/">Best<span>Hubs</span></a></div>'
      + '<button class="newchat" id="pc-new">＋ 新对话</button>'
      + '<input class="search" id="pc-conv-search" placeholder="搜索会话" value="' + esc(state._convSearch || '') + '">'
      + '<div class="convs">' + (convs.length ? convs.map(function (c) {
        return '<div class="conv' + (c.id === state.convId && state.section === 'chat' ? ' on' : '') + '" data-conv="' + esc(c.id) + '">'
          + '<span class="t" title="' + esc(c.title) + '">' + esc(c.title) + '</span>'
          + '<button data-conv-rename="' + esc(c.id) + '" title="重命名">✎</button>'
          + '<button data-conv-del="' + esc(c.id) + '" title="删除">×</button></div>';
      }).join('') : '<div class="conv"><span class="t">暂无会话</span></div>') + '</div>'
      + '<nav class="side-nav">' + NAV.map(function (n) {
        return '<button data-nav="' + n[0] + '"' + (state.section === n[0] ? ' class="on"' : '') + '>' + esc(n[1]) + '</button>';
      }).join('')
      + '<button data-nav-legacy="1">旧版个人中心（订单/工单等）</button></nav>'
      + '<div class="side-user"><b>' + esc((state.user && state.user.email) || '') + '</b>'
      + (aiLocked() ? '<span class="badge lock">试用锁定 · 仅VPN</span>' : '<span class="badge">AI已开通</span>')
      + '<div style="margin-top:8px"><button class="chip" id="pc-logout">退出登录</button></div></div></aside>'
      + (state.sideOpen ? '<div class="scrim" id="pc-scrim"></div>' : '');
  }
  function shellHtml(mainHtml) {
    return '<div class="pc">' + sidebarHtml() + '<main class="main">' + topbarHtml()
      + '<div class="view" id="pc-view">' + mainHtml + '</div>'
      + (state.section === 'chat' ? composerHtml() : '') + '</main></div>';
  }
  function composerHtml() {
    var ov = state.overview || {}, tools = ov.tools || {};
    var locked = aiLocked();
    return '<div class="composer-zone">'
      + (locked ? '<div class="lockbar"><span>' + esc(lockReason()) + '</span><button class="btn primary" data-go-balance="1">去充值开通</button></div>' : '')
      + '<div class="composer"><textarea id="pc-input" rows="1" placeholder="' + (locked ? '试用期仅 VPN，充值后开通 AI 对话' : '给 BestHubs 发消息，Enter 发送，Shift+Enter 换行') + '"' + (locked ? ' disabled' : '') + '></textarea>'
      + '<div class="composer-bar">'
      + '<button class="chip" id="pc-attach" title="附件图片">＋ 附件</button><input type="file" id="pc-file" accept="image/*" hidden>'
      + '<button class="chip" id="pc-voice" title="语音输入">语音</button>'
      + (tools.web_search_enabled !== false ? '<button class="chip' + (state.webSearch ? ' on' : '') + '" id="pc-web">联网搜索</button>' : '')
      + (tools.image_generation_enabled !== false ? '<button class="chip' + (state.imageGen ? ' on' : '') + '" id="pc-image">图片生成</button>' : '')
      + '<button class="chip' + (state.temporary ? ' on' : '') + '" id="pc-temp" title="临时对话不保存、不使用记忆">临时对话</button>'
      + (state.attach ? '<span class="muted">已附图片 <button class="chip" id="pc-attach-clear">移除</button></span>' : '')
      + '<button class="send" id="pc-send" aria-label="发送"' + (locked || state.sending ? ' disabled' : '') + '>↑</button>'
      + '</div></div><div class="hint">AI最佳模型试用 · 切换模型不丢上下文 · 消耗计入同一账号额度，价格以系统实际显示为准</div></div>';
  }
  /* ---------- 对话视图与发送（流式） ---------- */
  function chatHtml() {
    var c = curConv();
    if (!c || !c.messages.length) {
      var sug = ['用一句话解释什么是大模型', '帮我写一封简洁的商务邮件', '比较两个主流模型的优缺点', '给我一个本周学习计划'];
      return '<div class="chat-wrap"><div class="empty"><h1>今天想试哪个最佳模型？</h1>'
        + '<p>顶部选择模型即可自动配置，直接输入开始对话；余额、账单、密钥、邀请、公告、文档与 VPN 状态都在左侧栏。</p>'
        + '<div class="suggest">' + sug.map(function (s) { return '<button data-suggest="' + esc(s) + '">' + esc(s) + '</button>'; }).join('') + '</div></div></div>';
    }
    return '<div class="chat-wrap">' + c.messages.map(function (m) {
      var body = m.role === 'user' ? esc(m.content).replace(/\n/g, '<br>') : md(m.content);
      if (m.images && m.images.length) body += m.images.map(function (src) { return '<div><img src="' + esc(src) + '" alt="生成图片"></div>'; }).join('');
      return '<div class="msg ' + m.role + '"><div class="avatar">' + (m.role === 'user' ? '我' : 'AI') + '</div>'
        + '<div class="bubble">' + body + (m.model ? '<div class="msg-meta">' + esc(m.model) + '</div>' : '') + '</div></div>';
    }).join('') + '</div>';
  }
  function scrollChat() { var v = document.getElementById('pc-view'); if (v) v.scrollTop = v.scrollHeight; }
  function sendChat(text) {
    if (aiLocked()) { toast(lockReason()); return; }
    text = String(text || '').trim();
    if (!text || state.sending) return;
    var c = curConv() || newConv();
    if (!c.messages.length) c.title = text.slice(0, 28);
    c.model = state.model || c.model || '';
    c.messages.push({ role: 'user', content: text });
    c.updated = Date.now(); saveConvs(); render(); scrollChat();
    state.sending = true;
    var reply = { role: 'assistant', content: '…', model: state.model || '自动配置' };
    c.messages.push(reply); render(); scrollChat();
    function finish(err) {
      state.sending = false;
      if (err) { reply.content = '发送失败：' + err.message + '。可检查余额/额度后重试。'; }
      if (reply.content === '…') reply.content = '（无回复内容）';
      c.updated = Date.now(); saveConvs(); render(); scrollChat();
      refreshOverview();
    }
    if (state.imageGen) {
      api('/api/v1/user/ai/images', { method: 'POST', body: JSON.stringify({ prompt: text }) })
        .then(function (j) {
          var d = dataOf(j) || {};
          if (!d.images || !d.images.length) throw new Error('图片生成失败');
          reply.content = d.text || '已生成图片'; reply.images = d.images; finish();
        }).catch(finish);
      return;
    }
    var history = c.messages.slice(0, -1).map(function (m, i, arr) {
      if (i === arr.length - 1 && state.attach) {
        return { role: m.role, content: [{ type: 'text', text: m.content }, { type: 'image_url', image_url: { url: state.attach } }] };
      }
      return { role: m.role, content: m.content };
    });
    var body = { messages: history, stream: true };
    if (state.model) body.model = state.model;
    if (state.assistant) body.assistant_id = state.assistant;
    if (state.webSearch) body.web_search = true;
    if (state.temporary) body.temporary = true;
    state.attach = null;
    fetch('/api/v1/user/ai/chat', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': token() || '' },
      body: JSON.stringify(body)
    }).then(function (r) {
      if (!r.ok) return r.text().then(function (t) {
        var msg = t; try { var j = JSON.parse(t); msg = (j.error && j.error.message) || j.message || t; } catch (e) {}
        throw new Error(msg || ('请求失败（' + r.status + '）'));
      });
      if (!r.body || !r.body.getReader) return r.text().then(function (t) {
        try { var j = JSON.parse(t); reply.content = (j.choices && j.choices[0] && j.choices[0].message.content) || t; }
        catch (e) { reply.content = t; }
      });
      var reader = r.body.getReader(), decoder = new TextDecoder(), buf = '', full = '';
      function pump() {
        return reader.read().then(function (res) {
          if (res.done) { if (full) reply.content = full; return; }
          buf += decoder.decode(res.value, { stream: true });
          var lines = buf.split('\n'); buf = lines.pop();
          lines.forEach(function (line) {
            line = line.trim();
            if (line.indexOf('data:') !== 0) return;
            var payload = line.slice(5).trim();
            if (payload === '[DONE]') return;
            try {
              var j = JSON.parse(payload);
              var delta = j.choices && j.choices[0] && (j.choices[0].delta || j.choices[0].message);
              if (delta && delta.content) {
                full += delta.content; reply.content = full;
                var bubbles = document.querySelectorAll('.msg.assistant .bubble');
                if (bubbles.length) bubbles[bubbles.length - 1].innerHTML = md(full);
                scrollChat();
              }
            } catch (e) {}
          });
          return pump();
        });
      }
      return pump();
    }).then(function () { finish(); }).catch(finish);
  }
  /* ---------- 侧栏功能面板 ---------- */
  function panelShell(title, sub, inner) {
    return '<div class="panel"><h1>' + esc(title) + '</h1><p class="sub">' + esc(sub) + '</p>' + inner + '</div>';
  }
  function loadingPanel(title, sub) { return panelShell(title, sub, '<div class="card muted">加载中…</div>'); }
  function errCard(e) { return '<div class="card">加载失败：' + esc(e.message || '请重试') + ' <button class="btn" onclick="location.reload()">刷新</button></div>'; }
  function setView(html) { var v = document.getElementById('pc-view'); if (v) v.innerHTML = html; }

  function viewBalance() {
    setView(loadingPanel('余额与充值', '余额、充值与 AI 额度同一账号；充值到账后自动刷新。'));
    Promise.all([
      api('/api/v1/user/balance/info?page=1&per_page=10').then(dataOf),
      api('/api/v1/user/balance/payment-methods').then(dataOf).catch(function () { return []; })
    ]).then(function (res) {
      var info = res[0] || {}, pm = res[1] || {};
      var methods = Array.isArray(pm) ? pm : (pm.methods || []);
      var channels = (pm.channels || info.channels || []).filter(function (c) { return c.code !== 'kepay'; });
      var pricing = pm.pricing || info.pricing || {};
      var hkdPerGb = pricing.traffic_price_hkd_per_gb || 0.38;
      state.balance = info;
      var ov = state.overview || {};
      var amounts = [100, 200, 500, 1000];
      setView(panelShell('余额与充值', '余额充值制，按量扣费：VPN 每 GB 流量只需人民币 0.35 元（约港币 ' + hkdPerGb + ' 元）×节点倍率，AI Token 按量扣余额；最低充值 100 元，港币/美元经境外通道结算入账。',
        '<div class="cards">'
        + '<div class="card"><div class="muted">当前余额</div><div class="big">' + yuan(info.balance) + '</div>'
        + '<div class="muted">累计充值 ' + yuan(info.stats && info.stats.total_recharge) + ' · 累计消费 ' + yuan(info.stats && info.stats.total_spend) + '</div></div>'
        + '<div class="card"><div class="muted">AI 剩余额度</div><div class="big">' + (ov.entitlement ? yuan(ov.entitlement.remaining_cny_cents) : '未开通') + '</div>'
        + '<div class="muted">' + (aiLocked() ? esc(lockReason()) : '对话与虚拟密钥共用同一额度池') + '</div></div></div>'
        + '<div class="card"><h3>充值</h3><div class="row" id="pc-amounts">'
        + amounts.map(function (a) { return '<button class="chip' + (a === 100 ? ' on' : '') + '" data-amount="' + a + '">¥' + a + '</button>'; }).join('')
        + '</div><div class="field"><label>自定义金额（元，最低 100 元）</label><input id="pc-amount" type="number" min="100" step="1" value="100"></div>'
        + '<div class="field"><label>支付方式</label><select id="pc-method">'
        + channels.map(function (c) { return c.currencies.map(function (cur) { return '<option value="channel:' + esc(c.code) + ':' + esc(cur) + '">' + esc(c.name) + '（' + esc(cur) + (c.live ? '' : '，测试模式未实付') + '）</option>'; }).join(''); }).join('')
        + methods.map(function (m) { return '<option value="' + esc(m.id) + '">' + esc(m.name) + '</option>'; }).join('')
        + ((!channels.length && !methods.length) ? '<option value="">暂无可用支付方式</option>' : '')
        + '</select></div><button class="btn primary" id="pc-recharge">立即充值</button>'
        + '<div id="pc-pay-result" style="margin-top:14px"></div></div>'
        + '<div class="card"><h3>最近余额流水</h3>' + balanceLogsTable(info.logs || [])
        + '<div style="margin-top:10px"><button class="btn" data-go="bills">查看统一账单</button> '
        + '</div></div>'));
      bindPanelCommon();
      var amountInput = document.getElementById('pc-amount');
      document.querySelectorAll('[data-amount]').forEach(function (b) {
        b.onclick = function () {
          document.querySelectorAll('[data-amount]').forEach(function (x) { x.classList.remove('on'); });
          b.classList.add('on'); amountInput.value = b.getAttribute('data-amount');
        };
      });
      document.getElementById('pc-recharge').onclick = function () {
        var cents = Math.round(Number(amountInput.value) * 100);
        var method = document.getElementById('pc-method').value;
        if (!cents || cents < 10000) { toast('最低充值 100 元'); return; }
        if (!method) { toast('暂无可用支付方式'); return; }
        var btn = this; btn.disabled = true;
        var payload = { amount: cents };
        if (String(method).indexOf('channel:') === 0) { var parts = String(method).split(':'); payload.channel = parts[1]; payload.currency = parts[2]; }
        else payload.method = Number(method);
        api('/api/v1/user/balance/recharge', { method: 'POST', body: JSON.stringify(payload) })
          .then(function (j) { showPayResult(j); pollRecharge(j && j.trade_no); })
          .catch(function (e) { toast(e.message || '充值下单失败'); })
          .then(function () { btn.disabled = false; });
      };
    }).catch(function (e) { setView(panelShell('余额与充值', '', errCard(e))); });
  }
  function showPayResult(j) {
    var box = document.getElementById('pc-pay-result'); if (!box || !j) return;
    if (j.qr_svg) {
      box.innerHTML = '<p class="muted">请扫码支付，支付后本页自动确认到账。</p><img alt="支付二维码" style="width:220px;height:220px" src="data:image/svg+xml;base64,' + esc(j.qr_svg) + '">';
    } else if (j.type === 1 && typeof j.data === 'string') {
      box.innerHTML = '<a class="btn primary" href="' + esc(j.data) + '">前往收银台支付</a><p class="muted">'
        + (j.simulated ? esc(j.notice || '测试模式，未实付') : '支付完成后返回本页，余额自动刷新。') + '</p>';
    } else if (typeof j.data === 'string') {
      box.innerHTML = '<p class="muted">支付链接：</p><a href="' + esc(j.data) + '" target="_blank" rel="noopener">' + esc(j.data) + '</a>';
    }
  }
  function pollRecharge(tradeNo) {
    if (!tradeNo) return;
    var tries = 0;
    var timer = setInterval(function () {
      tries++;
      api('/api/v1/user/balance/check?trade_no=' + encodeURIComponent(tradeNo)).then(function (j) {
        if (dataOf(j) === 1) { clearInterval(timer); toast('充值已到账'); refreshAll().then(function () { if (state.section === 'balance') viewBalance(); }); }
        else if (tries > 40) clearInterval(timer);
      }).catch(function () { if (tries > 40) clearInterval(timer); });
    }, 3000);
  }
  function balanceLogsTable(logs) {
    if (!logs.length) return '<div class="muted">暂无流水</div>';
    return '<div class="tblwrap"><table><thead><tr><th>时间</th><th>类型</th><th>金额</th><th>余额</th><th>备注</th></tr></thead><tbody>'
      + logs.map(function (l) {
        return '<tr><td>' + fmtTime(l.created_at) + '</td><td>' + esc(l.type_label || l.source_label || l.type || '-') + '</td><td>' + yuan(l.amount) + '</td><td>' + yuan(l.balance_after) + '</td><td>' + esc(l.remark || l.trade_no || '-') + '</td></tr>';
      }).join('') + '</tbody></table></div>';
  }
  function viewBills(tab) {
    tab = tab || state._billTab || 'balance'; state._billTab = tab;
    var tabs = [['balance', '余额流水'], ['recharge', '充值订单'], ['ai', 'AI消费'], ['traffic', 'VPN流量']];
    setView(panelShell('统一账单', '流量、Token、充值同一账号账单，按类型查看。',
      '<div class="tabs">' + tabs.map(function (t) { return '<button class="chip' + (tab === t[0] ? ' on' : '') + '" data-bill-tab="' + t[0] + '">' + t[1] + '</button>'; }).join('') + '</div>'
      + '<div class="card" id="pc-bill-body"><span class="muted">加载中…</span></div>'));
    document.querySelectorAll('[data-bill-tab]').forEach(function (b) { b.onclick = function () { viewBills(b.getAttribute('data-bill-tab')); }; });
    var body = document.getElementById('pc-bill-body');
    var done = function (html) { if (document.getElementById('pc-bill-body')) body.innerHTML = html; };
    if (tab === 'balance') {
      api('/api/v1/user/balance/info?page=1&per_page=50').then(dataOf)
        .then(function (info) { done('<h3>余额流水（当前余额 ' + yuan(info.balance) + '）</h3>' + balanceLogsTable(info.logs || [])); })
        .catch(function (e) { done(errCard(e)); });
    } else if (tab === 'recharge') {
      api('/api/v1/user/balance/recharge/orders?page=1&per_page=30').then(dataOf).then(function (d) {
        var orders = (d && d.orders) || [];
        done(orders.length ? '<div class="tblwrap"><table><thead><tr><th>时间</th><th>订单号</th><th>金额</th><th>状态</th><th>支付方式</th></tr></thead><tbody>'
          + orders.map(function (o) {
            var st = o.status === 1 ? '已支付（已到账）' : (o.status === 2 ? '已取消' : '待支付');
            return '<tr><td>' + fmtTime(o.created_at) + '</td><td>' + esc(o.trade_no) + '</td><td>' + yuan(o.amount) + '</td><td>' + st + '</td><td>' + esc(o.payment_name || '-') + '</td></tr>';
          }).join('') + '</tbody></table></div>' : '<div class="muted">暂无充值订单</div>');
      }).catch(function (e) { done(errCard(e)); });
    } else if (tab === 'ai') {
      api('/api/v1/user/ai/usage?page=1&per_page=30').then(dataOf).then(function (d) {
        var rows = (d && d.data) || [];
        done(rows.length ? '<div class="tblwrap"><table><thead><tr><th>时间</th><th>模型</th><th>输入/输出 Token</th><th>费用</th><th>状态</th></tr></thead><tbody>'
          + rows.map(function (u) {
            return '<tr><td>' + fmtTime(u.created_at) + '</td><td>' + esc(u.model_id || u.model || '-') + '</td><td>'
              + (u.prompt_tokens || 0) + ' / ' + (u.completion_tokens || 0) + '</td><td>' + yuan(u.cost_cents) + '</td><td>' + esc(u.status || '-') + '</td></tr>';
          }).join('') + '</tbody></table></div>' : '<div class="muted">暂无 AI 消费记录</div>');
      }).catch(function (e) { done(errCard(e)); });
    } else {
      api('/api/v1/user/stat/vpnUsage').then(dataOf).then(function (d) {
        d = d || {};
        done('<div class="cards"><div class="card"><div class="muted">今日流量</div><div class="big">' + fmtBytes(d.today) + '</div></div>'
          + '<div class="card"><div class="muted">本月流量</div><div class="big">' + fmtBytes(d.month) + '</div></div>'
          + '<div class="card"><div class="muted">本周期已用 / 总量</div><div class="big">' + fmtBytes(d.cycle_used) + '</div><div class="muted">总量 ' + (d.quota == null ? '不限量' : fmtBytes(d.quota)) + (d.remaining != null ? ' · 剩余 ' + fmtBytes(d.remaining) : '') + '</div></div></div>');
      }).catch(function (e) { done(errCard(e)); });
    }
  }
  function viewKeys() {
    var ov = state.overview || {}, keys = ov.keys || [];
    var base = ov.ai_base_url || (location.origin + '/v1');
    setView(panelShell('虚拟密钥与模型配置', '密钥供其他 App 使用；完整密钥随时可查看复制。',
      (aiLocked() ? '<div class="lockbar"><span>' + esc(lockReason()) + '</span><button class="btn primary" data-go-balance="1">去充值开通</button></div>' : '')
      + '<div class="card"><h3>接入信息（AI模型配置）</h3>'
      + '<div class="field"><label>Base URL（OpenAI 兼容）</label><div class="row"><input class="grow" readonly value="' + esc(base) + '" id="pc-base"><button class="btn" id="pc-copy-base">复制</button></div></div>'
      + '<p class="muted">支持 /chat/completions、/responses、/messages、/embeddings、/models。模型 ID 在顶部模型选择中查看，点选即自动配置对话。</p>'
      + '<div class="row"><button class="btn" data-go="chat">去 AI最佳模型试用</button></div></div>'
      + '<div class="card"><h3>新建虚拟密钥</h3><div class="row"><input class="grow" id="pc-key-name" placeholder="应用名称，如 Cherry Studio">'
      + '<button class="btn primary" id="pc-key-create"' + (aiLocked() ? ' disabled' : '') + '>创建密钥</button></div>'
      + '<div id="pc-key-new" style="margin-top:12px"></div></div>'
      + '<div class="card"><h3>我的虚拟密钥</h3>'
      + (keys.length ? '<div class="tblwrap"><table><thead><tr><th>名称</th><th>密钥</th><th>可用模型</th><th>创建时间</th><th>操作</th></tr></thead><tbody>'
        + keys.map(function (k) {
          var full = k.api_key || k.secret || '';
          return '<tr><td>' + esc(k.name) + '</td><td>' + (full
              ? '<code style="word-break:break-all">' + esc(full) + '</code> <button class="btn" data-copy="' + esc(full) + '">复制</button>'
              : '<span class="muted">' + esc(k.key_prefix || '') + '…（旧密钥无法还原，请新建密钥）</span>') + '</td>'
            + '<td>' + esc((k.allowed_models && k.allowed_models.length) ? k.allowed_models.join('、') : '全部模型') + '</td>'
            + '<td>' + (k.created_at ? fmtTime(k.created_at) : '-') + '</td>'
            + '<td><button class="btn" data-key-toggle="' + esc(k.id) + '" data-enabled="' + (k.enabled ? '1' : '0') + '">' + (k.enabled ? '停用' : '启用') + '</button> '
            + '<button class="btn danger" data-key-del="' + esc(k.id) + '">删除</button></td></tr>';
        }).join('') + '</tbody></table></div>' : '<div class="muted">暂无密钥</div>')
      + '</div>'));
    bindPanelCommon();
    document.querySelectorAll('[data-copy]').forEach(function (b) { b.onclick = function () { copyText(b.getAttribute('data-copy'), '密钥已复制'); }; });
    var cb = document.getElementById('pc-copy-base');
    if (cb) cb.onclick = function () { copyText(base, 'Base URL 已复制'); };
    var create = document.getElementById('pc-key-create');
    if (create) create.onclick = function () {
      var name = document.getElementById('pc-key-name').value.trim();
      if (!name) { toast('请填写应用名称'); return; }
      create.disabled = true;
      api('/api/v1/user/ai/keys', { method: 'POST', body: JSON.stringify({ name: name }) }).then(function (j) {
        var d = dataOf(j) || {};
        var plain = d.api_key || d.secret || '';
        document.getElementById('pc-key-new').innerHTML = plain
          ? '<p><strong>密钥已创建，清单中随时可查看复制：</strong></p><div class="row"><input class="grow" readonly value="' + esc(plain) + '" id="pc-key-plain"><button class="btn primary" id="pc-key-copy">复制密钥</button></div>'
          : '<p class="muted">密钥已创建。</p>';
        var cp = document.getElementById('pc-key-copy');
        if (cp) cp.onclick = function () { copyText(plain, '密钥已复制'); };
        refreshOverview();
      }).catch(function (e) { toast(e.message || '创建失败'); }).then(function () { create.disabled = false; });
    };
    document.querySelectorAll('[data-key-toggle]').forEach(function (b) {
      b.onclick = function () {
        var action = b.getAttribute('data-enabled') === '1' ? 'disable' : 'enable';
        api('/api/v1/user/ai/keys/' + encodeURIComponent(b.getAttribute('data-key-toggle')) + '/' + action, { method: 'POST' })
          .then(function () { return refreshOverview(); }).then(viewKeys)
          .catch(function (e) { toast(e.message || '操作失败'); });
      };
    });
    document.querySelectorAll('[data-key-del]').forEach(function (b) {
      b.onclick = function () {
        if (!confirm('确定删除这把密钥吗？删除后立即失效。')) return;
        api('/api/v1/user/ai/keys/' + encodeURIComponent(b.getAttribute('data-key-del')) + '/delete', { method: 'POST' })
          .then(function () { return refreshOverview(); }).then(viewKeys)
          .catch(function (e) { toast(e.message || '删除失败'); });
      };
    });
  }
  function viewInvite() {
    setView(loadingPanel('邀请好友', '分享邀请链接或邀请码，好友注册时填写。'));
    api('/api/v1/user/invite/fetch').then(dataOf).then(function (d) {
      d = d || {};
      var stat = d.stat || [], records = d.commission_records || d.reward_records || [];
      var rate = d.commission_rate_percent != null ? d.commission_rate_percent : '-';
      var total = d.total_commission_cents != null ? d.total_commission_cents : 0;
      var code = d.invite_code || '';
      var link = d.invite_link || (location.origin + '/register?invite_code=' + encodeURIComponent(code));
      setView(panelShell('邀请好友', '好友通过邀请链接注册后，每笔充值到账按 ' + rate + '% 给你返佣入余额，不设上限；比例以当前显示为准。',
        '<div class="cards"><div class="card"><div class="muted">当前返佣比例</div><div class="big">' + esc(rate) + '%</div><div class="muted">被邀请人每笔充值返佣</div></div>'
        + '<div class="card"><div class="muted">累计返佣</div><div class="big">' + yuan(total) + '</div><div class="muted">已邀请注册 ' + (stat[0] || 0) + ' 人</div></div></div>'
        + '<div class="card"><h3>我的邀请码与链接</h3>'
        + '<div class="row" style="margin-bottom:10px"><code class="grow">' + esc(code) + '</code>'
        + '<button class="btn" data-copy="' + esc(code) + '">复制邀请码</button>'
        + '<button class="btn primary" data-copy="' + esc(link) + '">复制邀请链接</button></div></div>'
        + '<div class="card"><h3>返佣记录</h3>'
        + (records.length ? '<div class="tblwrap"><table><thead><tr><th>时间</th><th>被邀请人</th><th>充值金额</th><th>比例</th><th>返佣金额</th><th>状态</th></tr></thead><tbody>'
          + records.map(function (r) {
            var st = { paid: '已入账', clawed_back: '已扣回', rejected: '不返佣', frozen: '已冻结' }[r.status] || r.status || '-';
            return '<tr><td>' + fmtTime(r.paid_at || r.created_at) + '</td><td>' + esc(r.invitee_email || '-') + '</td><td>' + yuan(r.recharge_cents) + '</td><td>' + esc(r.rate_percent) + '%</td><td>' + yuan(r.commission_cents != null ? r.commission_cents : r.reward_cents) + '</td><td>' + esc(st) + (r.reason ? '（' + esc(r.reason) + '）' : '') + '</td></tr>';
          }).join('') + '</tbody></table></div>' : '<div class="muted">暂无返佣记录</div>') + '</div>'));
      bindPanelCommon();
      document.querySelectorAll('[data-copy]').forEach(function (b) { b.onclick = function () { copyText(b.getAttribute('data-copy')); }; });
    }).catch(function (e) { setView(panelShell('邀请好友', '', errCard(e))); });
  }
  function viewNotice() {
    setView(loadingPanel('公告', '新模型、价格与系统公告与客户端同源。'));
    api('/api/v1/user/notice/fetch?current=1&page_size=50').then(dataOf).then(function (d) {
      var rows = (d && d.data) || d || [];
      setView(panelShell('公告', '点击标题查看全文。',
        rows.length ? rows.map(function (n) {
          return '<div class="notice-item"><div class="row"><button class="btn grow" style="text-align:left" data-notice-id="' + esc(n.id) + '">'
            + (n.is_read ? '' : '<span style="color:#e33">● </span>') + esc(n.title || '公告') + '</button>'
            + '<span class="muted">' + fmtTime(n.created_at) + '</span></div></div>';
        }).join('') : '<div class="card muted">暂无公告</div>'));
      document.querySelectorAll('[data-notice-id]').forEach(function (b) {
        b.onclick = function () { viewNoticeDetail(b.getAttribute('data-notice-id')); };
      });
    }).catch(function (e) { setView(panelShell('公告', '', errCard(e))); });
  }
  function viewNoticeDetail(id) {
    setView(loadingPanel('公告', ''));
    api('/api/v1/user/notice/detail?id=' + encodeURIComponent(id)).then(dataOf).then(function (n) {
      n = n || {};
      setView(panelShell(n.title || '公告', fmtTime(n.created_at),
        '<div class="card"><div class="doc-body">' + sanitizeHtml(n.content || '') + '</div>'
        + '<div class="row" style="margin-top:12px"><button class="btn" id="pc-notice-back">返回公告列表</button></div></div>'));
      document.getElementById('pc-notice-back').onclick = viewNotice;
    }).catch(function (e) { setView(panelShell('公告', '', errCard(e))); });
  }
  function viewDocs() {
    setView(loadingPanel('使用文档', '客户端、个人中心、管理后台三本手册与知识库同源。'));
    api('/api/v1/user/knowledge/fetch?language=zh-CN').then(dataOf).then(function (d) {
      var groups = d || {}, html = '';
      Object.keys(groups).forEach(function (cat) {
        html += '<h2>' + esc(cat) + '</h2>' + (groups[cat] || []).map(function (doc, i) {
          return '<div class="doc-item"><div class="row"><strong class="grow">' + esc(doc.title) + '</strong>'
            + '<button class="btn" data-doc-toggle="' + esc(cat + '-' + i) + '">展开</button></div>'
            + '<div class="doc-body" id="doc-' + esc(cat + '-' + i) + '" hidden>' + sanitizeHtml(doc.body || '') + '</div></div>';
        }).join('');
      });
      setView(panelShell('使用文档', '客户端、个人中心、管理后台三本手册与知识库同源，改一处两处同步。',
        html || '<div class="card muted">暂无文档</div>'));
      document.querySelectorAll('[data-doc-toggle]').forEach(function (b) {
        b.onclick = function () {
          var el = document.getElementById('doc-' + b.getAttribute('data-doc-toggle'));
          if (el) { el.hidden = !el.hidden; b.textContent = el.hidden ? '展开' : '收起'; }
        };
      });
    }).catch(function (e) { setView(panelShell('使用文档', '', errCard(e))); });
  }
  function nodeRegionHint(n) {
    var s = ((n.name || '') + ' ' + ((n.tags || []).join(' '))).toLowerCase();
    if (/香港|hong ?kong|\bhk\b|澳门|macao|\bmo\b/.test(s)) return '港澳';
    if (/中国|大陆|china|\bcn\b|北京|上海|广州|深圳/.test(s)) return '大陆';
    if (/region:[a-z]{2}/.test(s) || /日本|japan|美国|usa|新加坡|singapore|韩国|korea|台湾|taiwan|德国|英国|法国|加拿大|澳大利亚/.test(s)) return '境外';
    return '未知';
  }
  /* ---------- 客户端下载：登录后换短期签名链接（方案四第17项） ---------- */
  function bindClientDownloads() {
    var loadBtn = document.getElementById('pc-dl-load');
    var box = document.getElementById('pc-dl-box');
    if (!loadBtn || !box) return;
    loadBtn.onclick = function () {
      loadBtn.disabled = true; loadBtn.textContent = '加载中…';
      api('/user/downloads').then(dataOf).then(function (d) {
        var files = (d && d.files) || [];
        if (!d || !d.version || !files.length) {
          box.innerHTML = '<span class="muted">暂无可下载文件，请稍后再试。</span>';
          return;
        }
        box.innerHTML = '<p class="muted">版本 ' + esc(d.version) + '，按你的系统选择：</p>'
          + '<div class="row" style="flex-wrap:wrap;gap:8px">'
          + files.map(function (f) {
              return '<button class="btn" data-dl-file="' + esc(f.name) + '">' + esc(f.name)
                + (f.size ? '（' + fmtBytes(f.size) + '）' : '') + '</button>';
            }).join('')
          + '</div>';
        box.querySelectorAll('[data-dl-file]').forEach(function (b) {
          b.onclick = function () {
            var name = b.getAttribute('data-dl-file');
            b.disabled = true;
            api('/user/downloads/' + encodeURIComponent(d.version) + '/' + encodeURIComponent(name) + '/link')
              .then(dataOf).then(function (r) {
                if (r && r.url) { window.location.href = r.url; }
                else { toast('下载链接生成失败，请重试'); }
              }).catch(function (e) { toast(e.message || '下载链接生成失败'); })
              .then(function () { b.disabled = false; });
          };
        });
      }).catch(function (e) {
        box.innerHTML = '<span class="muted">' + esc(e.message || '加载失败') + '</span>';
      });
    };
  }
  function viewVpn() {
    setView(loadingPanel('VPN 状态与流量', '网页端可查节点、场景与流量；建立隧道请打开客户端。'));
    Promise.all([
      api('/api/v1/user/server/fetch').then(dataOf).catch(function () { return []; }),
      api('/api/v1/user/stat/vpnUsage').then(dataOf).catch(function () { return {}; }),
      api('/api/v1/user/getSubscribe').then(dataOf).catch(function () { return {}; }),
      api('/api/v1/user/stat/vpnUsageByNode?range=30d').then(dataOf).catch(function () { return {}; })
    ]).then(function (res) {
      var nodes = res[0] || [], usage = res[1] || {}, sub = res[2] || {}, byNode = res[3] || {};
      var online = nodes.filter(function (n) { return n.is_online; }).length;
      var eligible = nodes.filter(function (n) {
        return state.scene !== 'ai' || nodeRegionHint(n) === '境外';
      });
      setView(panelShell('VPN 状态与流量', '网页端不建立隧道：选好场景后打开客户端一键连接，状态与客户端同账号同步。',
        '<div class="cards">'
        + '<div class="card"><div class="muted">账户余额（按量扣费）</div><div class="big" style="font-size:22px">' + yuan(sub.balance) + '</div>'
        + '<div class="muted">' + esc((sub.account && sub.account.message) || '登录即拥有全部节点')
        + ((sub.group_name || usage.group_name) ? ' · 权限组 ' + esc(sub.group_name || usage.group_name) : '')
        + ' · 设备上限 ' + esc(sub.device_limit || '-') + '</div></div>'
        + '<div class="card"><div class="muted">今日 / 本月流量</div><div class="big">' + fmtBytes(usage.today) + '</div><div class="muted">本月 ' + fmtBytes(usage.month) + ' · 本周期已用 ' + fmtBytes(usage.cycle_used) + (usage.remaining != null ? ' · 剩余 ' + fmtBytes(usage.remaining) : '') + '</div></div>'
        + '<div class="card"><div class="muted">可用节点</div><div class="big">' + online + ' / ' + nodes.length + '</div><div class="muted">在线 / 全部（当前场景合格 ' + eligible.length + ' 个）</div></div></div>'
        + '<div class="card"><h3>三场景选择</h3><div class="tabs">'
        + SCENES.map(function (s) { return '<button class="chip' + (state.scene === s[0] ? ' on' : '') + '" data-scene="' + s[0] + '">' + s[1] + '</button>'; }).join('')
        + '</div><p class="muted">' + esc((SCENES.find(function (s) { return s[0] === state.scene; }) || [])[2] || '')
        + '。全新界面一键优选在客户端完成连通验证后切换；网页端保存场景偏好。</p>'
        + '<div class="row"><button class="btn" data-go="bills">查看流量账单</button></div></div>'
        + '<div class="card"><h3>客户端下载</h3><p class="muted">登录后定向下载：点文件即生成短期有效的下载链接，过期重新点击即可。</p>'
        + '<div id="pc-dl-box"><button class="btn primary" id="pc-dl-load">查看可下载文件</button></div></div>'
        + '<div class="card"><h3>节点状态' + (state.scene === 'ai' ? '（AI应用场景仅列地区合规节点）' : '') + '</h3>'
        + (eligible.length ? '<div class="tblwrap"><table><thead><tr><th>节点</th><th>地区</th><th>倍率</th><th>状态</th><th>近30天流量</th></tr></thead><tbody>'
          + eligible.slice(0, 80).map(function (n) {
            var t = ((byNode.nodes || []).find(function (x) { return x.id === n.id; }) || {});
            return '<tr><td>' + esc(n.name) + '</td><td>' + nodeRegionHint(n) + '</td><td>' + esc(n.rate != null ? n.rate + 'x' : '-') + '</td>'
              + '<td>' + (n.is_online ? '在线' : '离线') + '</td><td>' + (t.has_data ? fmtBytes(t.total) : '暂无上报数据') + '</td></tr>';
          }).join('') + '</tbody></table></div>' : '<div class="muted">当前场景暂无合格节点，请在客户端同步节点或手工选节点。</div>')
        + '</div>'));
      bindPanelCommon();
      bindClientDownloads();
      document.querySelectorAll('[data-scene]').forEach(function (b) {
        b.onclick = function () {
          state.scene = b.getAttribute('data-scene');
          localStorage.setItem('bh_pc_scene', state.scene);
          toast('场景已保存：' + b.textContent + '，打开客户端一键优选连接');
          viewVpn();
        };
      });
    }).catch(function (e) { setView(panelShell('VPN 状态与流量', '', errCard(e))); });
  }
  function viewAccount() {
    var u = state.user || {};
    setView(panelShell('账号设置', '账号、提醒与安全设置；工单在旧版个人中心。',
      '<div class="card"><h3>账号</h3><table><tbody>'
      + '<tr><th>邮箱</th><td>' + esc(u.email || '-') + '</td></tr>'
      + '<tr><th>注册时间</th><td>' + fmtTime(u.created_at) + '</td></tr>'
      + '<tr><th>上次登录</th><td>' + fmtTime(u.last_login_at) + '</td></tr>'
      + '<tr><th>余额</th><td>' + yuan(u.balance) + '</td></tr></tbody></table>'
      + '<div class="row" style="margin-top:12px"><button class="btn" data-go="bills">账单明细</button>'
      + '<a class="btn" href="/dashboard-legacy#/ticket">我的工单（旧版）</a>'
      + '<a class="btn" href="/dashboard-legacy#/profile">旧版账号页</a></div></div>'
      + '<div class="card"><h3>修改密码</h3>'
      + '<div class="field"><label>当前密码</label><input type="password" id="pc-old-pw" autocomplete="current-password"></div>'
      + '<div class="field"><label>新密码（至少 8 位）</label><input type="password" id="pc-new-pw" autocomplete="new-password"></div>'
      + '<button class="btn primary" id="pc-pw-save">保存新密码</button></div>'
      + '<div class="card"><h3>提醒</h3><label><input type="checkbox" id="pc-remind-expire"' + (u.remind_expire ? ' checked' : '') + '> 到期提醒</label> '
      + '<label><input type="checkbox" id="pc-remind-traffic"' + (u.remind_traffic ? ' checked' : '') + '> 流量提醒</label> '
      + '<button class="btn" id="pc-remind-save">保存提醒设置</button></div>'));
    document.getElementById('pc-pw-save').onclick = function () {
      api('/api/v1/user/changePassword', {
        method: 'POST',
        body: JSON.stringify({ old_password: document.getElementById('pc-old-pw').value, new_password: document.getElementById('pc-new-pw').value })
      }).then(function () { toast('密码已修改'); }).catch(function (e) { toast(e.message || '修改失败'); });
    };
    document.getElementById('pc-remind-save').onclick = function () {
      api('/api/v1/user/update', {
        method: 'POST',
        body: JSON.stringify({
          remind_expire: document.getElementById('pc-remind-expire').checked ? 1 : 0,
          remind_traffic: document.getElementById('pc-remind-traffic').checked ? 1 : 0
        })
      }).then(function () { toast('提醒设置已保存'); }).catch(function (e) { toast(e.message || '保存失败'); });
    };
  }
  function bindPanelCommon() {
    document.querySelectorAll('[data-go]').forEach(function (b) { b.onclick = function () { go(b.getAttribute('data-go')); }; });
    document.querySelectorAll('[data-go-balance]').forEach(function (b) { b.onclick = function () { go('balance'); }; });
  }
  /* ---------- 登录 / 注册（含邀请码，登录后直达对话主界面） ---------- */
  function renderAuth(mode) {
    mode = mode || (location.pathname === '/register' ? 'register' : 'login');
    var params = new URLSearchParams(location.search);
    var invite = params.get('invite_code') || params.get('code') || params.get('invite') || '';
    root.innerHTML = '<div class="auth"><div class="auth-card">'
      + '<a class="logo" href="/">Best<span>Hubs</span></a>'
      + '<h1>' + (mode === 'register' ? '注册 BestHubs' : '登录 BestHubs') + '</h1>'
      + '<p class="muted">AI最佳模型试用与 VPN 同一账号。' + (mode === 'register' ? '注册后自动开通试用（试用期仅 VPN，充值后开通 AI）。' : '') + '</p>'
      + '<div class="field"><label>邮箱</label><input id="auth-email" type="email" autocomplete="email" placeholder="you@example.com"></div>'
      + '<div class="field"><label>密码（至少 8 位）</label><input id="auth-pw" type="password" autocomplete="' + (mode === 'register' ? 'new-password' : 'current-password') + '"></div>'
      + (mode === 'register' ? '<div class="field"><label>邀请码（可选）</label><input id="auth-invite" value="' + esc(invite) + '" placeholder="通过邀请链接打开会自动填入"></div>' : '')
      + '<button class="btn primary" id="auth-submit" style="width:100%">' + (mode === 'register' ? '注册并进入个人中心' : '登录并进入个人中心') + '</button>'
      + '<p class="muted" style="text-align:center;margin-top:16px">'
      + (mode === 'register' ? '已有账号？<a href="/login">去登录</a>' : '还没有账号？<a href="/register' + (invite ? '?invite_code=' + encodeURIComponent(invite) : '') + '">去注册</a>')
      + ' · <a href="/">返回首页</a></p></div></div>';
    function submit() {
      var email = document.getElementById('auth-email').value.trim();
      var password = document.getElementById('auth-pw').value;
      if (!email || password.length < 8) { toast('请填写邮箱与至少 8 位密码'); return; }
      var btn = document.getElementById('auth-submit'); btn.disabled = true;
      var payload = { email: email, password: password };
      if (mode === 'register') {
        var code = document.getElementById('auth-invite').value.trim();
        if (code) payload.invite_code = code;
      }
      api('/api/v1/passport/auth/' + mode, { method: 'POST', body: JSON.stringify(payload) })
        .then(function (j) {
          var d = dataOf(j) || {};
          if (!d.auth_data) throw new Error('登录失败，请重试');
          saveToken(d.auth_data);
          history.replaceState(null, '', '/dashboard#/chat');
          return boot();
        })
        .catch(function (e) { toast(e.message || '操作失败，请重试'); btn.disabled = false; });
    }
    document.getElementById('auth-submit').onclick = submit;
    root.querySelectorAll('input').forEach(function (i) {
      i.addEventListener('keydown', function (e) { if (e.key === 'Enter') submit(); });
    });
  }
  /* ---------- 渲染与事件绑定 ---------- */
  function render() {
    var main;
    if (state.section === 'chat') main = chatHtml();
    else main = '<div class="panel"><div class="card muted">加载中…</div></div>';
    root.innerHTML = shellHtml(main);
    bindShell();
    if (state.section === 'balance') viewBalance();
    else if (state.section === 'bills') viewBills();
    else if (state.section === 'keys') viewKeys();
    else if (state.section === 'invite') viewInvite();
    else if (state.section === 'notice') viewNotice();
    else if (state.section === 'docs') viewDocs();
    else if (state.section === 'vpn') viewVpn();
    else if (state.section === 'account') viewAccount();
    else scrollChat();
  }
  function bindShell() {
    var menu = document.getElementById('pc-menu');
    if (menu) menu.onclick = function () { state.sideOpen = true; render(); };
    var scrim = document.getElementById('pc-scrim');
    if (scrim) scrim.onclick = function () { state.sideOpen = false; render(); };
    document.querySelectorAll('[data-nav]').forEach(function (b) {
      b.onclick = function () { go(b.getAttribute('data-nav')); };
    });
    document.querySelectorAll('[data-nav-legacy]').forEach(function (b) {
      b.onclick = function () { location.href = '/dashboard-legacy'; };
    });
    var nw = document.getElementById('pc-new');
    if (nw) nw.onclick = function () { newConv(); go('chat'); };
    var search = document.getElementById('pc-conv-search');
    if (search) search.oninput = function () {
      state._convSearch = search.value;
      var pos = search.selectionStart; render();
      var s2 = document.getElementById('pc-conv-search');
      if (s2) { s2.focus(); s2.setSelectionRange(pos, pos); }
    };
    document.querySelectorAll('[data-conv]').forEach(function (el) {
      el.onclick = function (e) {
        if (e.target.closest('button')) return;
        state.convId = el.getAttribute('data-conv');
        var c = curConv(); if (c && c.model) state.model = c.model;
        go('chat');
      };
    });
    document.querySelectorAll('[data-conv-del]').forEach(function (b) {
      b.onclick = function () {
        state.convs = state.convs.filter(function (c) { return c.id !== b.getAttribute('data-conv-del'); });
        if (!curConv()) state.convId = state.convs.length ? state.convs[0].id : null;
        saveConvs(); render();
      };
    });
    document.querySelectorAll('[data-conv-rename]').forEach(function (b) {
      b.onclick = function () {
        var c = state.convs.find(function (x) { return x.id === b.getAttribute('data-conv-rename'); });
        if (!c) return;
        var title = prompt('重命名会话', c.title);
        if (title && title.trim()) { c.title = title.trim().slice(0, 60); saveConvs(); render(); }
      };
    });
    var logout = document.getElementById('pc-logout');
    if (logout) logout.onclick = function () { clearToken(); state.user = null; renderAuth('login'); };
    var model = document.getElementById('pc-model');
    if (model) model.onchange = function () {
      state.model = model.value;
      var c = curConv(); if (c) { c.model = state.model; saveConvs(); }
      toast(state.model ? '已自动配置模型：' + state.model + '（上下文保留）' : '已自动配置默认模型');
    };
    var asst = document.getElementById('pc-assistant');
    if (asst) asst.onchange = function () { state.assistant = asst.value; };
    var topRecharge = document.getElementById('pc-top-recharge');
    if (topRecharge) topRecharge.onclick = function () { go('balance'); };
    document.querySelectorAll('[data-suggest]').forEach(function (b) {
      b.onclick = function () { sendChat(b.getAttribute('data-suggest')); };
    });
    bindPanelCommon();
    /* composer */
    var input = document.getElementById('pc-input');
    if (input) {
      input.addEventListener('keydown', function (e) {
        if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); sendChat(input.value); }
      });
      input.addEventListener('input', function () {
        input.style.height = 'auto'; input.style.height = Math.min(input.scrollHeight, 180) + 'px';
      });
    }
    var send = document.getElementById('pc-send');
    if (send) send.onclick = function () { sendChat(input ? input.value : ''); };
    var web = document.getElementById('pc-web');
    if (web) web.onclick = function () { state.webSearch = !state.webSearch; render(); };
    var img = document.getElementById('pc-image');
    if (img) img.onclick = function () { state.imageGen = !state.imageGen; render(); };
    var temp = document.getElementById('pc-temp');
    if (temp) temp.onclick = function () {
      state.temporary = !state.temporary;
      if (state.temporary) { var c = newConv(); c.title = '临时对话'; }
      render(); toast(state.temporary ? '临时对话：不保存、不使用记忆' : '已退出临时对话');
    };
    var attachBtn = document.getElementById('pc-attach');
    var file = document.getElementById('pc-file');
    if (attachBtn && file) {
      attachBtn.onclick = function () { file.click(); };
      file.onchange = function () {
        var f = file.files && file.files[0]; if (!f) return;
        if (f.size > 4 * 1024 * 1024) { toast('图片请小于 4MB'); return; }
        var reader = new FileReader();
        reader.onload = function () { state.attach = String(reader.result); render(); toast('图片已附加，发送时一并提交'); };
        reader.readAsDataURL(f);
      };
    }
    var attachClear = document.getElementById('pc-attach-clear');
    if (attachClear) attachClear.onclick = function () { state.attach = null; render(); };
    var voice = document.getElementById('pc-voice');
    if (voice) voice.onclick = function () {
      var Rec = window.SpeechRecognition || window.webkitSpeechRecognition;
      if (!Rec) { toast('当前浏览器不支持语音输入，请用客户端语音'); return; }
      var rec = new Rec(); rec.lang = 'zh-CN'; rec.interimResults = false;
      rec.onresult = function (e) {
        var text = e.results[0][0].transcript;
        var inp = document.getElementById('pc-input');
        if (inp) { inp.value = (inp.value + text).trim(); inp.focus(); }
      };
      rec.onerror = function () { toast('语音识别失败，请重试'); };
      rec.start(); toast('正在聆听…');
    };
  }
  function refreshOverview() {
    return api('/api/v1/user/ai/overview').then(dataOf).then(function (d) { state.overview = d || {}; return d; })
      .catch(function () { return state.overview; });
  }
  function refreshAll() {
    return Promise.all([
      api('/api/v1/user/info').then(dataOf),
      refreshOverview(),
      api('/api/v1/user/balance/info?page=1&per_page=1').then(dataOf).catch(function () { return null; })
    ]).then(function (res) {
      state.user = res[0]; state.balance = res[2];
    });
  }
  function boot() {
    if (!token()) { renderAuth(); return Promise.resolve(); }
    root.innerHTML = '<div class="bh-pc-boot">正在打开 BestHubs 个人中心…</div>';
    return refreshAll().then(function () {
      loadConvs();
      state.section = sectionFromLocation();
      /* 充值回跳：/dashboard#/recharge?out_trade_no=... 落在账单并确认到账 */
      var hash = location.hash || '';
      var m = hash.match(/[?&](?:out_trade_no|trade_no)=([^&]+)/);
      render();
      if (m) { go('balance'); pollRecharge(decodeURIComponent(m[1])); }
    }).catch(function (e) {
      if (e.status === 401 || e.status === 403) { clearToken(); renderAuth('login'); toast('登录已过期，请重新登录'); }
      else { root.innerHTML = '<div class="bh-pc-boot">加载失败：' + esc(e.message) + ' <button class="btn" onclick="location.reload()">刷新</button></div>'; }
    });
  }
  window.addEventListener('hashchange', function () {
    if (!state.user) return;
    var s = sectionFromLocation();
    if (s !== state.section) { state.section = s; render(); }
  });
  boot();
})();
