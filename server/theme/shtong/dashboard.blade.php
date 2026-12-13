<!doctype html>
<html lang="zh-CN">

<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,minimum-scale=1,user-scalable=no" />
  <title>{{$title}}</title>
  <script type="module" crossorigin src="/theme/{{$theme}}/assets/umi.js"></script>
</head>

<body>

  <script>
    window.routerBase = "/";
    window.settings = {
      title: '{{$title}}',
      assets_path: '/theme/{{$theme}}/assets',
      theme: {
        color: '{{ $theme_config['theme_color'] ?? "default" }}',
      },
      version: '{{$version}}',
      background_url: '{{$theme_config['background_url']}}',
      description: '{{$description}}',
      i18n: [
        'zh-CN',
        'en-US',
        'ja-JP',
        'vi-VN',
        'ko-KR',
        'zh-TW',
        'fa-IR'
      ],
      logo: '{{$logo}}'
    }
  </script>
  <div id="app"></div>
  {!! $theme_config['custom_html'] !!}
<script>
(function(){
  // 下一版个人中心占用 /dashboard 后，旧版 SPA 迁到 /dashboard-legacy；
  // 注入页规范地址随当前入口走，两处打开都不串页。
  var BH_BASE=(window.location.pathname.indexOf('/dashboard-legacy')===0)?'/dashboard-legacy':'/dashboard';
  // “我的充值/我的余额”一级菜单：用户端为编译资产、无源码，
  // 故在壳页面注入：克隆左侧“我的订单”菜单项（样式/缩进/hover 与现有菜单一致），
  // 各自左侧换小图标；点击后页面嵌入框架右侧内容区，格式（标题层级/卡片/表格/
  // 间距/按钮/主题色）与一级菜单页面（如我的订单）对齐，两页内容各按其功能。
  var PAGES={
    recharge:{label:'我的充值',path:'/recharge'},
    balance:{label:'我的余额',path:'/balance'},
    traffic:{label:'我的流量',path:'/traffic-usage'},
    plan:{label:'购买订阅',path:'/plan'},
    'ai-overview':{label:'AI总览',path:'/ai'},
    'ai-chat':{label:'AI对话',path:'/ai/chat'},
    'ai-models':{label:'模型试用',path:'/ai/models'},
    'ai-keys':{label:'我的虚拟密钥',path:'/ai/keys'},
    'ai-usage':{label:'我的消费记录',path:'/ai/usage'},
    'ai-redeem':{label:'我的兑换码',path:'/ai/redeem'},
    'ai-stats':{label:'AI用量统计',path:'/ai/stats'},
  };
  // 最长路径优先匹配：/ai/models 不应被 /ai 抢走
  function matchPage(pathname){
    var keys=Object.keys(PAGES).sort(function(a,b){return PAGES[b].path.length-PAGES[a].path.length;});
    for(var i=0;i<keys.length;i++){
      var k=keys[i],path=PAGES[k].path;
      if(pathname===path||pathname.indexOf(path+'/')===0)return k;
    }
    return null;
  }
  // 注入页的规范地址：/dashboard#/ai、/dashboard#/recharge……
  // （原生 SPA 是 hash 路由，子路由都在 /dashboard#/xxx 下；裸路径 /ai、
  // /recharge 等只是旧兼容写法，打开后同样归一到 hash 形态。）
  function pageUrl(page){ return BH_BASE+'#'+PAGES[page].path; }
  // 从 hash 解析注入页：#/ai/models、#/recharge?trade_status=... 都要认
  // （hash 的 ? 之后是回跳参数，先剥掉再匹配）
  function matchPageFromHash(hash){
    var h=(hash||'').replace(/^#/,'').split('?')[0];
    var keys=Object.keys(PAGES).sort(function(a,b){return PAGES[b].path.length-PAGES[a].path.length;});
    for(var i=0;i<keys.length;i++){
      var k=keys[i],path=PAGES[k].path;
      if(h===path||h.indexOf(path+'/')===0)return k;
    }
    return null;
  }
  // 当前地址对应的注入页：hash 优先（/dashboard#/ai），其次旧裸路径（/ai）
  function currentPage(){
    var hp=matchPageFromHash(window.location.hash);
    if(hp)return hp;
    return matchPage(window.location.pathname);
  }
  var ICONS={
    recharge:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><circle cx="12" cy="12" r="9"/><path d="M12 8v8M8 12h8"/></svg>',
    balance:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><circle cx="9" cy="9" r="6"/><path d="M14.5 5.5A6 6 0 1 1 9 15"/><path d="M9 6.5v5M7.2 8h3.6"/></svg>',
    traffic:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M4 20V10M10 20V4M16 20v-8M21 20H3"/></svg>',
  };
  var activePage=null, pendingPage=null, container=null, pollTimer=null;
  // ---- 统一到账同步（我的充值 / 我的余额 / 商店 / AI总览共用同一套逻辑，不再各页各写一套） ----
  // 链路：KEpay 异步通知 / 回跳 / 前端轮询 → 服务端 BalanceController::check()
  // → KEpay api.php act=sync（alipay.trade.query 主动查单补记）→ BestHubs 入账写库。
  // accountVersion：任一余额/额度变动（充值到账、商店余额结算成功）即 +1，
  // AI 总览 30 秒缓存按此版本号失效，各页余额/记录/统计随之下次加载自动刷新。
  var accountVersion=0;
  function invalidateAccountCache(){
    accountVersion++;
    try{
      if(typeof aiCache!=='undefined'&&aiCache){aiCache.ov=null;aiCache.ovAt=0;aiCache.ovPromise=null;}
    }catch(e){}
  }
  // 逐单确认：调 balance/check（服务端触发 KEpay 查单补记），到账返回 true
  function confirmRecharge(tradeNo){
    return api('/api/v1/user/balance/check?trade_no='+encodeURIComponent(tradeNo))
      .then(function(rr){ return !!(rr&&rr.data===1); })
      .catch(function(){ return false; });
  }
  // 上次同步时仍待支付的单号：本次若已不在待支付列表且状态为已支付，
  // 说明异步通知已先一步写库——同样算到账（否则轮询会直接停表、页面却不刷新）
  var lastPendingTradeNos=[];
  // 同步全部待支付充值单（最新 20 条）：返回 {arrived: 任一单到账, pending: 仍有待支付单}
  function syncPendingRecharges(){
    return api('/api/v1/user/balance/recharge/orders?page=1&per_page=20').then(function(r){
      var all=(r&&r.data&&r.data.orders)||[];
      var orders=all.filter(function(o){return o.status===0;});
      var nowPending=orders.map(function(o){return o.trade_no;});
      var resolved=lastPendingTradeNos.filter(function(t){return nowPending.indexOf(t)===-1;});
      lastPendingTradeNos=nowPending;
      var arrivedFromList=resolved.some(function(t){
        return all.some(function(o){return o.trade_no===t&&o.status===1;});
      });
      if(arrivedFromList){ invalidateAccountCache(); return {arrived:true,pending:orders.length>0}; }
      if(!orders.length)return {arrived:false,pending:false};
      return Promise.all(orders.map(function(o){return confirmRecharge(o.trade_no);})).then(function(results){
        var arrived=results.some(function(x){return x;});
        if(arrived)invalidateAccountCache();
        return {arrived:arrived,pending:!arrived};
      });
    }).catch(function(){ return {arrived:false,pending:false}; });
  }
  // 全局唯一到账轮询：每 3 秒同步一次待支付单，最多约 1 分钟；到账/无待支付单/切页即停
  function startArrivalPoll(onArrived){
    stopArrivalPoll();
    var tries=0;
    function tick(){
      if(!activePage||++tries>20){stopArrivalPoll();return;}
      syncPendingRecharges().then(function(res){
        if(res.arrived){ stopArrivalPoll(); if(onArrived)onArrived(); }
        else if(!res.pending){ stopArrivalPoll(); }
      });
    }
    pollTimer=setInterval(tick,3000);
    tick();
  }
  function stopArrivalPoll(){ if(pollTimer){clearInterval(pollTimer);pollTimer=null;} }
  // 付款回跳参数（KEpay 回跳带 trade_status/out_trade_no）：落地即确认到账并明确提示。
  // 回跳地址是 /dashboard#/recharge?... 形态时参数在 hash 里，location.search 为空，
  // 故 search 与 hash 查询串都要解析（先解析 search，取不到再解析 hash 的 ? 之后部分）。
  var returnInfo=null;
  try{
    var qs=new URLSearchParams(window.location.search);
    if(!qs.get('trade_status')&&!qs.get('out_trade_no')){
      var hq=(window.location.hash||'').split('?')[1]||'';
      if(hq)qs=new URLSearchParams(hq);
    }
    if(qs.get('trade_status')||qs.get('out_trade_no')){
      returnInfo={status:qs.get('trade_status')||'',tradeNo:qs.get('out_trade_no')||''};
    }
  }catch(e){}
  var originalTitle=document.title;
  (function(){
    var hash=window.location.hash||'';
    // hash 优先：地址是 /dashboard#/ai、/dashboard#/recharge 等注入页形态时，
    // SPA 本身不认 #/ai 这类路由（会重定向到 /404），先按 hash 记下待挂载页，
    // 再把地址归一到 /dashboard，等 SPA 以仪表盘正常启动后由 schedule() 挂载注入页、
    // 用 pushState 写回 /dashboard#/xxx（pushState 不触发路由，地址保持规范形态）。
    var hp=matchPageFromHash(hash);
    if(hp){
      pendingPage=hp;
      try{window.history.replaceState(null,'',BH_BASE);}catch(e){}
      return;
    }
    if(hash.indexOf('#/')===0)return; // 原生 hash 路由（#/order、#/knowledge…），交给 SPA
    var hit=matchPage(window.location.pathname);
    if(hit){
      // 旧裸路径（/ai、/recharge、/balance、/plan）兼容：同样归一后挂载，
      // 地址最终也是 /dashboard#/xxx，不再保留裸路径
      pendingPage=hit;
      try{window.history.replaceState(null,'',BH_BASE);}catch(e){}
      return;
    }
    // 原生路径直达（如 /order、/knowledge、/login）：转成 hash 路由再启动，
    // 否则 hash 路由读不到路径、只会跳仪表盘；注入页路径不在此列
    var nativeMap={'/order':'/order','/invite':'/invite','/node':'/node','/traffic':'/traffic','/knowledge':'/knowledge','/ticket':'/ticket','/profile':'/profile','/login':'/login','/register':'/register','/forgetpassword':'/forgetpassword'};
    var p=window.location.pathname, target=nativeMap[p];
    if(!target){
      var m=p.match(/^\/(order|ticket)\/.+/);
      if(m)target=p;
    }
    if(target){
      try{window.history.replaceState(null,'',BH_BASE+'#'+target);}catch(e){}
    }
  })();
  function token(){
    // 线上 umi.js 真实登录态：localStorage 键 VUE_NAIVE_ACCESS_TOKEN
    // （prefix "Vue_Naive_" + "access_token" 后整体大写），值 JSON {value,time,expire}，
    // Authorization 头为 value 原文。旧代码按小写 access_token 子串匹配、永远找不到，
    // 导致已登录用户也被误判“请先登录”、支付方式加载不出。
    function norm(v){
      if(!v)return null;
      v=String(v).trim();
      if(!v)return null;
      if(/^bearer\s/i.test(v))return v;
      return 'Bearer '+v;
    }
    function parse(v){
      if(!v)return null;
      try{
        var j=JSON.parse(v);
        if(typeof j==='string')return norm(j);
        if(j&&j.value){
          if(j.expire&&j.expire<=Date.now())return null;
          return norm(j.value);
        }
        return null;
      }catch(e){return norm(v);}
    }
    try{
      var exact=parse(localStorage.getItem('VUE_NAIVE_ACCESS_TOKEN'));
      if(exact)return exact;
    }catch(e){}
    var stores=[localStorage,sessionStorage];
    for(var s=0;s<stores.length;s++){
      try{
        for(var i=0;i<stores[s].length;i++){
          var k=stores[s].key(i);
          if(k&&k.toLowerCase().indexOf('access_token')>-1){
            var v=parse(stores[s].getItem(k));
            if(v)return v;
          }
        }
      }catch(e){}
    }
    return null;
  }
  function api(path,opts){
    opts=opts||{}; opts.cache='no-store';
    if(!opts.method||opts.method==='GET'){path+=(path.indexOf('?')>-1?'&':'?')+'_t='+Date.now();}
    opts.headers=Object.assign({'Content-Type':'application/json','Authorization':token()||''},opts.headers||{});
    return fetch(path,opts).then(function(r){
      return r.json().catch(function(){return null;}).then(function(j){
        if(!r.ok){var err=new Error((j&&j.message)||('请求失败（'+r.status+'）'));err.status=r.status;err.body=j;throw err;}
        return j;
      });
    });
  }
  function yuan(c){return '¥'+((c||0)/100).toFixed(2);}
  function esc(t){return String(t==null?'':t).replace(/[&<>"']/g,function(c){return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c];});}
  function fmtTime(ts){
    if(!ts)return '-';
    var d=new Date(ts*1000),p=function(n){return (n<10?'0':'')+n;};
    return d.getFullYear()+'-'+p(d.getMonth()+1)+'-'+p(d.getDate())+' '+p(d.getHours())+':'+p(d.getMinutes());
  }
  function primaryColor(){
    var btn=document.querySelector('.n-button--primary-type');
    if(btn){var bg=getComputedStyle(btn).backgroundColor; if(bg&&bg!=='rgba(0, 0, 0, 0)')return bg;}
    var sel=document.querySelector('.n-menu-item-content--selected');
    if(sel){var c=getComputedStyle(sel).color; if(c)return c;}
    return '#18a058';
  }
  // 与一级菜单页面一致的格式：页面内边距、标题层级、卡片、表格、按钮、主题色
  function styleBlock(primary){
    return '<style>'
      +'.bh-page{display:block;visibility:visible;min-height:400px;height:100%;overflow-y:auto;box-sizing:border-box;padding:20px;color:var(--n-text-color,#1f2225);font-size:14px}'
      +'.bh-wrap{max-width:960px;margin:0 auto}'
      +'.bh-title{font-size:18px;font-weight:600;line-height:1.4;margin:0 0 16px}'
      +'.bh-card{background:var(--n-color,#fff);border:1px solid var(--n-border-color,#e5e7eb);border-radius:8px;padding:20px;margin-bottom:16px;box-shadow:0 1px 2px rgba(0,0,0,.04)}'
      +'.bh-card-title{font-size:15px;font-weight:600;margin:0 0 16px}'
      +'.bh-label{color:var(--n-text-color-3,#888);margin:0 0 8px}'
      +'.bh-btn{display:inline-flex;align-items:center;justify-content:center;min-height:34px;padding:0 16px;border-radius:6px;border:1px solid var(--n-border-color,#d9d9d9);background:transparent;color:inherit;cursor:pointer;font-size:14px}'
      +'.bh-btn:hover{border-color:'+primary+';color:'+primary+'}'
      +'.bh-btn-primary{background:'+primary+';border-color:'+primary+';color:#fff;width:100%;min-height:40px;font-size:15px}'
      +'.bh-btn-primary:hover{color:#fff;opacity:.9}'
      +'.bh-btn-sm{min-height:28px;padding:0 10px;font-size:13px;margin-left:8px}'
      +'.bh-amt{min-width:76px}'
      +'.bh-amt.on{border-color:'+primary+';color:'+primary+'}'
      +'.bh-input{width:100%;box-sizing:border-box;min-height:34px;padding:6px 12px;border:1px solid var(--n-border-color,#d9d9d9);border-radius:6px;background:transparent;color:inherit;font-size:14px}'
      +'.bh-table{width:100%;border-collapse:collapse;font-size:14px}'
      +'.bh-table th{text-align:left;font-weight:600;color:var(--n-text-color-2,#555);padding:10px 12px;border-bottom:1px solid var(--n-border-color,#e5e7eb);background:var(--n-table-header-color,rgba(0,0,0,.02));white-space:nowrap}'
      +'.bh-table td{padding:10px 12px;border-bottom:1px solid var(--n-border-color,#f0f0f0);vertical-align:middle}'
      +'.bh-table-wrap{overflow-x:auto}'
      +'.bh-tag{display:inline-block;padding:1px 8px;border-radius:4px;font-size:12px;border:1px solid var(--n-border-color,#d9d9d9)}'
      +'.bh-empty{color:var(--n-text-color-3,#888);text-align:center;padding:24px 0}'
      +'.bh-pager{display:flex;justify-content:flex-end;align-items:center;gap:8px;margin-top:12px;color:var(--n-text-color-3,#888)}'
      +'.bh-methods{display:flex;flex-direction:column;gap:8px}'+'.bh-method{display:flex;align-items:center;gap:10px;padding:12px 14px;border:1px solid var(--n-border-color,#d9d9d9);border-radius:6px;cursor:pointer}'+'.bh-method.on{border-color:'+primary+'}'+'.bh-method img{width:24px;height:24px;object-fit:contain}'+'.bh-qr{text-align:center;padding:8px 0}.bh-qr img{width:220px;height:220px}'+'.bh-tag-paid{color:#18a058;border-color:#18a058;font-weight:600}.bh-row-new td{background:rgba(24,160,88,.08)}.bh-notice{display:none;margin-bottom:16px;padding:10px 14px;border-radius:6px;border:1px solid '+primary+';color:'+primary+'}'
      +'</style>';
  }
  function orderItems(){
    var out=[];
    document.querySelectorAll('.n-menu-item-content').forEach(function(content){
      if(content.hasAttribute('data-bh-menu'))return;
      var text=(content.textContent||'').trim();
      if(text.indexOf('我的订单')>-1||text.indexOf('My Orders')>-1){
        out.push(content.closest('.n-menu-item')||content);
      }
    });
    return out;
  }
  function cloneItem(item,label,icon,attr,value){
    var clone=item.cloneNode(true);
    clone.querySelectorAll('[id]').forEach(function(el){el.removeAttribute('id');});
    var content=clone.classList&&clone.classList.contains('n-menu-item-content')?clone:clone.querySelector('.n-menu-item-content');
    if(!content)return null;
    content.setAttribute('data-bh-menu',attr);
    if(value)content.setAttribute('data-bh-page',value);
    content.classList.remove('n-menu-item-content--selected');
    var iconEl=content.querySelector('.n-menu-item-content__icon');
    if(!iconEl){
      iconEl=document.createElement('div');
      iconEl.className='n-menu-item-content__icon';
      iconEl.setAttribute('role','none');
      content.insertBefore(iconEl,content.firstChild);
    }
    iconEl.innerHTML=icon;
    iconEl.style.display='inline-flex';iconEl.style.alignItems='center';iconEl.style.justifyContent='center';iconEl.style.flex='none';
    // naive-ui 标题类名是 n-menu-item-content-header（单横线）；写错会导致整项 textContent 替换、图标被清掉
    var header=content.querySelector('.n-menu-item-content-header');
    if(header){
      var extra=header.querySelector('.n-menu-item-content-header__extra');
      header.textContent=label;
    }else{
      var replaced=false;
      Array.prototype.slice.call(content.childNodes).forEach(function(n){
        if(n.nodeType===3&&n.textContent.trim()&&!replaced){n.textContent=label;replaced=true;}
      });
      if(!replaced){var span=document.createElement('span');span.textContent=label;content.appendChild(span);}
    }
    content.querySelectorAll('.n-menu-item-content__arrow').forEach(function(el){el.remove();});
    return clone;
  }
  function setLabelText(el,label){
    // 标题是裸文本节点（与管理后台同款坑）：只找 span 改不到，必须替换第一个非空文本节点
    var replaced=false;
    (function walk(node){
      if(replaced)return;
      Array.prototype.slice.call(node.childNodes).forEach(function(n){
        if(replaced)return;
        if(n.nodeType===3&&n.textContent.trim()){n.textContent=label;replaced=true;}
        else if(n.nodeType===1)walk(n);
      });
    })(el);
    if(!replaced)el.textContent=label;
  }
  function setSidebarTitle(){
    // 个人中心左侧顶部标题改为“BestHubs个人中心”：只改侧边栏 h2.title-text，
    // 不改 window.settings.title（登录页标题与 document.title 不受影响）
    try{
      document.querySelectorAll('h2.title-text').forEach(function(h){
        if(h.textContent.trim()!=='BestHubs个人中心')h.textContent='BestHubs个人中心';
      });
    }catch(e){}
  }
  function findGroupByTitle(label){
    // label 可为字符串或中英标签数组（英文界面分组名不同：财务=Billing、订阅=Subscription）
    var labels=Array.isArray(label)?label:[label];
    var groups=document.querySelectorAll('.n-menu-item-group');
    for(var i=0;i<groups.length;i++){
      var g=groups[i];
      var t=g.querySelector('.n-menu-item-group-title');
      if(t&&labels.indexOf(t.textContent.trim())>-1)return g;
      var els=g.querySelectorAll('*');
      for(var j=0;j<els.length;j++){
        if(els[j].children.length===0&&labels.indexOf(els[j].textContent.trim())>-1)return g;
      }
    }
    return null;
  }
  function moveOrderItem(){
    // “我的订单”从财务栏移到订阅栏第二位：财务栏不再保留，订阅栏顺序为
    // [购买订阅，我的订单，节点状态，…]；SPA 重渲染还原时由 schedule 重新移动。
    try{
      var orderContent=null;
      document.querySelectorAll('.n-menu-item-content').forEach(function(c){
        var tx=c.textContent||'';
        if(!c.hasAttribute('data-bh-menu')&&(tx.indexOf('我的订单')>-1||tx.indexOf('My Orders')>-1))orderContent=c;
      });
      if(!orderContent)return;
      var orderItem=orderContent.closest('.n-menu-item')||orderContent;
      var subGroup=findGroupByTitle(['订阅','Subscription']);
      if(!subGroup)return;
      var items=Array.prototype.slice.call(subGroup.querySelectorAll('.n-menu-item'));
      if(items.length===0)return;
      if(items[1]===orderItem)return;
      var parent=items[0].parentNode;
      if(items.length===1)parent.appendChild(orderItem);
      else parent.insertBefore(orderItem,items[1]);
    }catch(e){}
  }
  function ensureAiGroup(){
    // “AI应用”左侧分组：克隆“财务”分组（样式/缩进与现有分组一致），
    // 标题改为 AI应用，子项换成 8 个 AI 子菜单；找不到分组容器时回退到
    // 在“我的订单”后插入自定义分组。
    try{
      if(document.querySelector('[data-bh-ai-group]'))return;
      var orderContent=null;
      document.querySelectorAll('.n-menu-item-content').forEach(function(c){
        var tx=c.textContent||'';
        if(!c.hasAttribute('data-bh-menu')&&(tx.indexOf('我的订单')>-1||tx.indexOf('My Orders')>-1))orderContent=c;
      });
      if(!orderContent)return;
      var orderItem=orderContent.closest('.n-menu-item')||orderContent;
      var group=findGroupByTitle(['财务','Billing']);
      if(group){
        var clone=group.cloneNode(true);
        clone.querySelectorAll('[id]').forEach(function(el){el.removeAttribute('id');});
        clone.setAttribute('data-bh-ai-group','1');
        var firstItem=clone.querySelector('.n-menu-item');
        var itemsParent=firstItem?firstItem.parentNode:null;
        clone.querySelectorAll('.n-menu-item').forEach(function(n){n.remove();});
        setLabelText(clone,'AI应用');
        AI_SUBS.forEach(function(sub){
          var menuItem=cloneItem(orderItem,sub.label,sub.icon,'item',sub.key);
          if(menuItem&&itemsParent)itemsParent.appendChild(menuItem);
        });
        group.parentNode.insertBefore(clone,group.nextSibling);
      }else{
        var wrap=document.createElement('div');
        wrap.setAttribute('data-bh-ai-group','1');
        wrap.className='n-menu-item-group';
        wrap.innerHTML='<div class="n-menu-item-group-title">AI应用</div>';
        var list=document.createElement('div');
        AI_SUBS.forEach(function(sub){
          var menuItem=cloneItem(orderItem,sub.label,sub.icon,'item',sub.key);
          if(menuItem)list.appendChild(menuItem);
        });
        wrap.appendChild(list);
        orderItem.parentNode.insertBefore(wrap,orderItem.nextSibling);
      }
    }catch(e){}
  }
  function inviteItems(){
    var out=[];
    document.querySelectorAll('.n-menu-item-content').forEach(function(content){
      if(content.hasAttribute('data-bh-menu'))return;
      var text=(content.textContent||'').trim();
      if(text.indexOf('我的邀请')>-1||text.indexOf('My Invitation')>-1){
        out.push(content.closest('.n-menu-item')||content);
      }
    });
    return out;
  }
  function ensureMenu(){
    try{
      setSidebarTitle();
      // “我的充值/我的余额”仍留在财务栏：锚定常驻财务栏的“我的邀请”，
      // 不再锚定会移走的“我的订单”，否则两项会被一起带进订阅栏。
      var anchors=inviteItems();
      if(!anchors.length)anchors=orderItems();
      anchors.forEach(function(item){
        if(!item.parentNode)return;
        if(item.parentNode.querySelector('[data-bh-menu="item"]'))return;
        var anchor=item;
        ['recharge','balance','traffic'].forEach(function(k){
          var menuItem=cloneItem(item,PAGES[k].label,ICONS[k],'item',k);
          if(!menuItem)return;
          anchor.parentNode.insertBefore(menuItem,anchor.nextSibling);
          anchor=menuItem;
        });
      });
      ensureAiGroup();
      moveOrderItem();
    }catch(e){}
  }
  function applyActive(){
    document.querySelectorAll('[data-bh-menu="item"]').forEach(function(content){
      content.classList.toggle('n-menu-item-content--selected',content.getAttribute('data-bh-page')===activePage);
    });
    if(activePage){
      document.querySelectorAll('.n-menu-item-content--selected:not([data-bh-menu])').forEach(function(content){
        var ctx=content.textContent||'';
        if(activePage==='plan'&&(ctx.indexOf('购买订阅')>-1||ctx.indexOf('Purchase Subscription')>-1))return;
        content.classList.remove('n-menu-item-content--selected');
      });
    }
  }
  function contentArea(){
    // 真实主题的右下内容区是 section.cus-scroll-y（路由视图所在，顶部栏
    // <header> 与它同属 <article> 的兄弟节点）。旧写法先找 .n-layout-content，
    // 该选择器在此主题里根本不存在，于是回退到 sider 的兄弟 <article>（整个
    // 右侧：顶部栏 + 内容区），mount() 便把顶部栏也 display:none 藏掉，
    // 注入页也落到了 article 下而非内容区内——与“我的订单”页不一致。
    // 修正：内容区只认路由视图容器，顶部栏不再被碰。
    var sec=document.querySelector('section.cus-scroll-y');
    if(sec)return sec;
    var area=document.querySelector('.n-layout-content');
    if(area)return area;
    return document.querySelector('main');
  }
  function notice(el,msg){
    var n=el.querySelector('.bh-notice');
    if(n){n.textContent=msg;n.style.display='block';}
  }
  function buildRecharge(){
    var el=document.createElement('div');
    el.setAttribute('data-bh-embed','recharge');
    el.className='bh-page';
    el.innerHTML=styleBlock(primaryColor())
      +'<div class="bh-wrap"><h2 class="bh-title">我的充值</h2>'
      +'<div class="bh-notice"></div>'
      +'<div class="bh-card"><h3 class="bh-card-title">账户充值</h3>'
      +'<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:16px"><span class="bh-label" style="margin:0">当前余额</span><span><span id="bh-bal" style="font-size:20px;font-weight:600">…</span><button id="bh-refresh" class="bh-btn bh-btn-sm">刷新</button></span></div>'
      +'<div style="display:flex;gap:32px;flex-wrap:wrap;margin-bottom:16px"><div><p class="bh-label">累计充值</p><div id="bh-total-recharge" style="font-size:16px;font-weight:600">…</div></div><div><p class="bh-label">累计消费</p><div id="bh-total-spend" style="font-size:16px;font-weight:600">…</div></div></div>'
      +'<p class="bh-label">充值金额</p><div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:12px">'
      +[50,100,200,500].map(function(a){return '<button class="bh-btn bh-amt" data-a="'+a+'">'+a+'元</button>';}).join('')
      +'</div><input id="bh-custom" class="bh-input" type="number" min="1" max="100000" step="0.01" placeholder="自定义金额（元，1–100000）">'
      +'<p class="bh-label" style="margin-top:16px">支付方式</p>'
      +'<div id="bh-methods" class="bh-methods"><div class="bh-empty">支付方式加载中…</div></div>'
      +'<div id="bh-qr" class="bh-qr" style="display:none"></div>'
      +'<button id="bh-pay" class="bh-btn bh-btn-primary" style="margin-top:16px">立即充值</button></div>'
      +'<div class="bh-card"><h3 class="bh-card-title">充值记录</h3><div class="bh-table-wrap"><table class="bh-table">'
      +'<thead><tr><th>创建时间</th><th>订单号</th><th>金额</th><th>支付方式</th><th>状态</th><th>支付时间</th><th style="text-align:right">操作</th></tr></thead>'
      +'<tbody id="bh-orders"><tr><td colspan="7" class="bh-empty">加载中…</td></tr></tbody></table></div>'
      +'<div class="bh-pager" id="bh-orders-pager"></div></div></div>';
    var amount=100,page=1,perPage=10,total=0;
    function mark(){
      el.querySelectorAll('.bh-amt').forEach(function(b){
        b.classList.toggle('on',+b.dataset.a===amount&&!el.querySelector('#bh-custom').value);
      });
    }
    el.querySelectorAll('.bh-amt').forEach(function(b){b.onclick=function(){amount=+b.dataset.a;el.querySelector('#bh-custom').value='';mark();};});
    el.querySelector('#bh-custom').oninput=mark; mark();
    // 商店自动充值补差额：商店先把差额写进 localStorage，充值页直接预填该金额；
    // 充值成功后由 maybeReturnToStore() 自动回商店继续完成购买
    try{
      var prefill=JSON.parse(localStorage.getItem('bh-recharge-prefill')||'null');
      if(prefill&&prefill.amount_cents>0){
        amount=prefill.amount_cents/100;
        el.querySelector('#bh-custom').value=String(amount);
        mark();
        if(prefill.note)notice(el,prefill.note+'（已预填充值金额 ¥'+amount.toFixed(2)+'）');
      }
    }catch(e){}
    if(!token()){el.querySelector('#bh-bal').textContent='请先登录';return el;}
    function loadBalance(){
      return api('/api/v1/user/balance/info').then(function(r){
        if(r&&r.data){
          el.querySelector('#bh-bal').textContent=yuan(r.data.balance);
          if(r.data.stats){
            el.querySelector('#bh-total-recharge').textContent=yuan(r.data.stats.total_recharge);
            el.querySelector('#bh-total-spend').textContent=yuan(r.data.stats.total_spend);
          }
        }else el.querySelector('#bh-bal').textContent='加载失败';
      }).catch(function(e){el.querySelector('#bh-bal').textContent='加载失败：'+((e&&e.message)||'请刷新重试');});
    }
    function loadAll(){return Promise.all([loadBalance(),loadOrders()]);}
    var statusText={0:'待支付',1:'已支付（已到账）',2:'已取消'};
    function loadOrders(){
      return api('/api/v1/user/balance/recharge/orders?page='+page+'&per_page='+perPage).then(function(r){
        var d=(r&&r.data)||{}; total=d.total||0;
        var firstPaidIdx=(d.orders||[]).findIndex(function(o){return o.status===1;});
        var rows=(d.orders||[]).map(function(o,idx){
          var ops=o.status===0
            ?'<button class="bh-btn bh-btn-sm" data-continue="'+esc(o.trade_no)+'" data-method="'+esc(o.payment_id||'')+'">继续支付</button><button class="bh-btn bh-btn-sm" data-cancel="'+esc(o.trade_no)+'">取消</button>'
            :'-';
          var isNew=o.status===1&&(idx===firstPaidIdx||(returnInfo&&returnInfo.tradeNo===o.trade_no));
          return '<tr'+(isNew?' class="bh-row-new"':'')+'><td>'+fmtTime(o.created_at)+'</td><td>'+esc(o.trade_no)+'</td><td>'+yuan(o.amount)+'</td><td>'+esc(o.payment_name||'-')+'</td><td><span class="bh-tag'+(o.status===1?' bh-tag-paid':'')+'">'+(statusText[o.status]||o.status)+'</span></td><td>'+(o.paid_at?fmtTime(o.paid_at):'-')+'</td><td style="text-align:right;white-space:nowrap">'+ops+'</td></tr>';
        }).join('');
        el.querySelector('#bh-orders').innerHTML=rows||'<tr><td colspan="7" class="bh-empty">暂无充值记录</td></tr>';
        var pages=Math.max(1,Math.ceil(total/perPage));
        el.querySelector('#bh-orders-pager').innerHTML='<span>共 '+total+' 条</span>'
          +'<button class="bh-btn bh-btn-sm" id="bh-oprev" '+(page<=1?'disabled':'')+'>上一页</button>'
          +'<span>'+page+' / '+pages+'</span>'
          +'<button class="bh-btn bh-btn-sm" id="bh-onext" '+(page>=pages?'disabled':'')+'>下一页</button>';
        var prev=el.querySelector('#bh-oprev'),next=el.querySelector('#bh-onext');
        if(prev)prev.onclick=function(){if(page>1){page--;loadOrders();}};
        if(next)next.onclick=function(){if(page<pages){page++;loadOrders();}};
        el.querySelectorAll('[data-continue]').forEach(function(b){b.onclick=function(){
          api('/api/v1/user/balance/recharge/continue',{method:'POST',body:JSON.stringify({trade_no:b.dataset.continue,method:+b.dataset.method||undefined})})
          .then(function(rr){handlePayResult(rr,b.dataset.continue);})
          .catch(function(e){alert((e&&e.message)||'继续支付失败');});
        };});
        el.querySelectorAll('[data-cancel]').forEach(function(b){b.onclick=function(){
          if(!confirm('确定取消该充值单？'))return;
          api('/api/v1/user/balance/recharge/cancel',{method:'POST',body:JSON.stringify({trade_no:b.dataset.cancel})})
          .then(function(){loadOrders();}).catch(function(){alert('取消失败');});
        };});
        // 回跳/待支付到账：走统一到账轮询（与我的余额/商店/AI总览同一套逻辑）
        var orders=d.orders||[];
        var target=returnInfo&&returnInfo.tradeNo?orders.filter(function(o){return o.trade_no===returnInfo.tradeNo;})[0]:null;
        // 回跳单不在当前页时也直接查一次该单，触发服务端 KEpay 查单补记
        if(returnInfo&&returnInfo.tradeNo&&!target){
          confirmRecharge(returnInfo.tradeNo).then(function(ok){ if(ok){loadAll();} });
        }
        if(returnInfo){
          if(target&&target.status===1){
            notice(el,'充值成功，余额已更新：'+yuan(target.amount)+' 已到账（订单 '+target.trade_no+'）。');
            returnInfo=null;
            maybeReturnToStore();
          }else if(returnInfo.status==='TRADE_SUCCESS'){
            notice(el,'正在确认到账…');
          }
        }
        if(activePage==='recharge'){
          startArrivalPoll(function(){
            notice(el,'充值成功，余额已更新。');
            loadAll();
            maybeReturnToStore();
          });
        }
      }).catch(function(){
        el.querySelector('#bh-orders').innerHTML='<tr><td colspan="7" class="bh-empty">加载失败，请刷新重试</td></tr>';
      });
    }
    loadAll();
    el.querySelector('#bh-refresh').onclick=function(){notice(el,'正在刷新最新数据…');loadAll().then(function(){notice(el,'数据已刷新。');});};
    var selectedMethod=null;
    function handlePayResult(r,tradeNo){
      if(r&&r.type===1&&r.data){location.href=r.data;return;}
      if(r&&r.type===0&&r.data){
        var qr=el.querySelector('#bh-qr');
        qr.style.display='block';
        qr.innerHTML='<p class="bh-label">请使用支付宝扫码支付</p>'
          +(r.qr_svg?'<img alt="支付二维码" src="data:image/svg+xml;base64,'+r.qr_svg+'">':'<p>'+esc(r.data)+'</p>')
          +'<p class="bh-label">支付完成后余额自动到账，可在充值记录中查看。</p>';
        qr.scrollIntoView({behavior:'smooth',block:'center'});
        loadOrders();
        return;
      }
      alert((r&&r.message)||'充值下单失败');
    }
    // 支付方式自动展示管理后台“支付配置”中启用的支付方式（名称与后台一致，后台增删/启停自动跟随）
    api('/api/v1/user/order/getPaymentMethod').then(function(r){
      var box=el.querySelector('#bh-methods');
      var methods=(r&&r.data)||[];
      if(!methods.length){box.innerHTML='<div class="bh-empty">暂无可用支付方式</div>';return;}
      box.innerHTML=methods.map(function(m,i){
        var icon=m.icon&&/^https?:\/\//.test(m.icon)?'<img src="'+esc(m.icon)+'" alt="">':'';
        var fee='';
        if(+m.handling_fee_fixed||+m.handling_fee_percent){
          fee='<span class="bh-label" style="margin:0 0 0 auto">手续费 '
            +(+m.handling_fee_percent?esc(m.handling_fee_percent)+'%':'')
            +(+m.handling_fee_fixed?' + '+yuan(m.handling_fee_fixed):'')+'</span>';
        }
        return '<label class="bh-method'+(i===0?' on':'')+'" data-id="'+esc(m.id)+'">'
          +'<input type="radio" name="bh-method" value="'+esc(m.id)+'"'+(i===0?' checked':'')+'>'
          +icon+'<span>'+esc(m.name)+'</span>'+fee+'</label>';
      }).join('');
      selectedMethod=+methods[0].id;
      box.querySelectorAll('.bh-method').forEach(function(label){
        label.onclick=function(){
          selectedMethod=+label.dataset.id;
          box.querySelectorAll('.bh-method').forEach(function(l){l.classList.toggle('on',l===label);});
          var radio=label.querySelector('input'); if(radio)radio.checked=true;
        };
      });
    }).catch(function(e){
      el.querySelector('#bh-methods').innerHTML='<div class="bh-empty">支付方式加载失败：'+esc((e&&e.message)||'请刷新重试')+'</div>';
    });
    el.querySelector('#bh-pay').onclick=function(){
      var custom=parseFloat(el.querySelector('#bh-custom').value);
      var yuanAmt=custom>0?custom:amount;
      if(!(yuanAmt>=1&&yuanAmt<=100000)){alert('充值金额须在 1–100000 元之间');return;}
      if(!selectedMethod){alert('暂无可用支付方式');return;}
      api('/api/v1/user/balance/recharge',{method:'POST',body:JSON.stringify({amount:Math.round(yuanAmt*100),method:selectedMethod})})
      .then(function(r){handlePayResult(r,r&&r.trade_no);})
      .catch(function(e){alert((e&&e.message)||'充值下单失败');});
    };
    return el;
  }
  function buildBalance(){
    var el=document.createElement('div');
    el.setAttribute('data-bh-embed','balance');
    el.className='bh-page';
    el.innerHTML=styleBlock(primaryColor())
      +'<div class="bh-wrap"><h2 class="bh-title">我的余额</h2>'
      +'<div class="bh-card"><div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px">'
      +'<div><p class="bh-label">当前余额</p><div id="bh-bal" style="font-size:28px;font-weight:600;line-height:1.2">…</div></div>'
      +'<span><button id="bh-refresh" class="bh-btn" style="min-width:80px;margin-right:8px">刷新</button><button id="bh-gorecharge" class="bh-btn" style="min-width:96px">去充值</button></span></div>'
      +'<div style="display:flex;gap:32px;flex-wrap:wrap;margin-top:16px">'
      +'<div><p class="bh-label">累计充值</p><div id="bh-total-recharge" style="font-size:16px;font-weight:600">…</div></div>'
      +'<div><p class="bh-label">累计消费</p><div id="bh-total-spend" style="font-size:16px;font-weight:600">…</div></div></div>'
      +'<p class="bh-label" style="margin:16px 0 0">余额用途：购买订阅时优先从余额扣款，余额不足时提示差额并引导充值补足。</p></div>'
      +'<div class="bh-card"><h3 class="bh-card-title">余额流水</h3><div class="bh-table-wrap"><table class="bh-table">'
      +'<thead><tr><th>时间</th><th>类型</th><th>金额</th><th>变动后余额</th><th>关联订单号</th><th>备注</th></tr></thead>'
      +'<tbody id="bh-logs"><tr><td colspan="7" class="bh-empty">加载中…</td></tr></tbody></table></div>'
      +'<div class="bh-pager" id="bh-logs-pager"></div></div></div>';
    el.querySelector('#bh-gorecharge').onclick=function(){activate('recharge',true);};
    el.querySelector('#bh-refresh').onclick=function(){if(token())load();};
    if(!token()){el.querySelector('#bh-bal').textContent='请先登录';return el;}
    var page=1,perPage=10,total=0;
    var typeText={recharge:'充值',purchase:'购买扣款',refund:'退款',adjust:'管理员调整'};
    function load(){
      api('/api/v1/user/balance/info?page='+page+'&per_page='+perPage).then(function(r){
        var d=(r&&r.data)||{}; total=d.logs_total||0;
        el.querySelector('#bh-bal').textContent=yuan(d.balance);
        if(d.stats){
          el.querySelector('#bh-total-recharge').textContent=yuan(d.stats.total_recharge);
          el.querySelector('#bh-total-spend').textContent=yuan(d.stats.total_spend);
        }
        var rows=(d.logs||[]).map(function(l,idx){
          var sign=l.amount>0?'+':'';
          var color=l.amount>0?'#18a058':(l.amount<0?'#d03050':'inherit');
          return '<tr'+(idx===0&&page===1?' class="bh-row-new"':'')+'><td>'+fmtTime(l.created_at)+'</td><td>'+esc(typeText[l.type]||l.type||'-')+'</td>'
            +'<td style="color:'+color+'">'+sign+yuan(l.amount)+'</td><td>'+yuan(l.balance_after)+'</td>'
            +'<td>'+esc(l.trade_no||'-')+'</td><td>'+esc(l.remark||'-')+'</td></tr>';
        }).join('');
        el.querySelector('#bh-logs').innerHTML=rows||'<tr><td colspan="6" class="bh-empty">暂无余额流水</td></tr>';
        var pages=Math.max(1,Math.ceil(total/perPage));
        el.querySelector('#bh-logs-pager').innerHTML='<span>共 '+total+' 条</span>'
          +'<button class="bh-btn bh-btn-sm" id="bh-lprev" '+(page<=1?'disabled':'')+'>上一页</button>'
          +'<span>'+page+' / '+pages+'</span>'
          +'<button class="bh-btn bh-btn-sm" id="bh-lnext" '+(page>=pages?'disabled':'')+'>下一页</button>';
        var prev=el.querySelector('#bh-lprev'),next=el.querySelector('#bh-lnext');
        if(prev)prev.onclick=function(){if(page>1){page--;load();}};
        if(next)next.onclick=function(){if(page<pages){page++;load();}};
      }).catch(function(){
        el.querySelector('#bh-bal').textContent='加载失败';
        el.querySelector('#bh-logs').innerHTML='<tr><td colspan="6" class="bh-empty">加载失败，请刷新重试</td></tr>';
      });
    }
    // 与我的充值同一套到账同步：先补记待支付单再拉余额/流水；有待支付单时轮询到账
    syncPendingRecharges().then(function(){ load(); });
    startArrivalPoll(function(){ notice(el,'充值成功，余额已更新。'); load(); });
    return el;
  }
  // ---- 我的流量：本账号的 VPN 用量（与 AI 的 token 用量无关） ----
  // 口径：节点流量上报写入的日汇总（v2_stat_user，record_at 为当日 0 点，
  // u/d 为该日上下行字节数）；本周期已用取账号当前 u/d，套餐总量取
  // transfer_enable（0/空 = 不限量）。日汇总自上线当天开始累计，历史分日
  // 不回补。按节点分摊来自客户端上报的 v2_stat_user_server（用户×节点×日，
  // v0.1.18 起），未上报的节点显示“暂无上报数据”，不摊派。
  function fmtBytes(b){
    b=Number(b)||0;
    if(b>=1073741824)return (b/1073741824).toFixed(2)+' GB';
    if(b>=1048576)return (b/1048576).toFixed(2)+' MB';
    if(b>=1024)return (b/1024).toFixed(2)+' KB';
    return b+' B';
  }
  function buildTraffic(){
    var el=document.createElement('div');
    el.setAttribute('data-bh-embed','traffic');
    el.className='bh-page';
    el.innerHTML=styleBlock(primaryColor())
      +'<div class="bh-wrap"><h2 class="bh-title">我的流量</h2>'
      +'<div class="bh-card"><div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px">'
      +'<div><p class="bh-label">本周期已用</p><div id="bh-t-cycle" style="font-size:28px;font-weight:600;line-height:1.2">…</div></div>'
      +'<span><button id="bh-t-refresh" class="bh-btn" style="min-width:80px;margin-right:8px">刷新</button><button id="bh-t-buy" class="bh-btn" style="min-width:96px">去购买订阅</button></span></div>'
      +'<div style="display:flex;gap:32px;flex-wrap:wrap;margin-top:16px">'
      +'<div><p class="bh-label">今日已用</p><div id="bh-t-today" style="font-size:16px;font-weight:600">…</div></div>'
      +'<div><p class="bh-label">本月已用</p><div id="bh-t-month" style="font-size:16px;font-weight:600">…</div></div>'
      +'<div><p class="bh-label">套餐总量</p><div id="bh-t-quota" style="font-size:16px;font-weight:600">…</div></div>'
      +'<div><p class="bh-label">剩余</p><div id="bh-t-remain" style="font-size:16px;font-weight:600">…</div></div>'
      +'<div><p class="bh-label">套餐</p><div id="bh-t-plan" style="font-size:16px;font-weight:600">…</div></div>'
      +'<div><p class="bh-label">到期时间</p><div id="bh-t-expire" style="font-size:16px;font-weight:600">…</div></div></div>'
      +'<p class="bh-label" style="margin:16px 0 0">口径：节点流量上报的日汇总（每日 0 点起算），与 AI 的 token 用量无关。按节点分摊来自客户端上报（v0.1.18 起，见下方“按节点用量”）：只有自建节点才有节点侧上报，上游订阅节点只能由客户端上报；旧版客户端未上报的节点显示“暂无上报数据”，不把全站流量摊派到节点上。</p></div>'
      +'<div class="bh-card"><h3 class="bh-card-title">近 30 日按日用量</h3><div id="bh-t-bars" style="display:flex;align-items:flex-end;gap:3px;height:120px"></div>'
      +'<div class="bh-table-wrap" style="margin-top:16px"><table class="bh-table">'
      +'<thead><tr><th>日期</th><th>上行</th><th>下行</th><th>合计</th></tr></thead>'
      +'<tbody id="bh-t-rows"><tr><td colspan="4" class="bh-empty">加载中…</td></tr></tbody></table></div></div>'
      +'<div class="bh-card"><h3 class="bh-card-title">按节点用量（客户端上报，近 30 日）</h3>'
      +'<p class="bh-label" style="margin:0 0 12px">需要 v0.1.18 及以上客户端才会上报；升级前或未产生流量的节点显示“暂无上报数据”。</p>'
      +'<div class="bh-table-wrap"><table class="bh-table">'
      +'<thead><tr><th>节点</th><th>上行</th><th>下行</th><th>合计</th></tr></thead>'
      +'<tbody id="bh-t-node-rows"><tr><td colspan="4" class="bh-empty">加载中…</td></tr></tbody></table></div></div></div>';
    el.querySelector('#bh-t-buy').onclick=function(){activate('plan',true);};
    el.querySelector('#bh-t-refresh').onclick=function(){if(token())load();};
    if(!token()){el.querySelector('#bh-t-cycle').textContent='请先登录';return el;}
    function load(){
      api('/api/v1/user/stat/vpnUsage').then(function(r){
        var d=(r&&r.data)||{};
        el.querySelector('#bh-t-cycle').textContent=fmtBytes(d.cycle_used);
        el.querySelector('#bh-t-today').textContent=fmtBytes(d.today);
        el.querySelector('#bh-t-month').textContent=fmtBytes(d.month);
        el.querySelector('#bh-t-quota').textContent=(d.quota===null||d.quota===undefined)?'不限量':fmtBytes(d.quota);
        el.querySelector('#bh-t-remain').textContent=(d.remaining===null||d.remaining===undefined)?'-':fmtBytes(d.remaining);
        el.querySelector('#bh-t-plan').textContent=d.plan||'-';
        el.querySelector('#bh-t-expire').textContent=d.expired_at?fmtTime(d.expired_at):'-';
        var rows=d.daily||[],max=0;
        rows.forEach(function(x){if(x.total>max)max=x.total;});
        el.querySelector('#bh-t-bars').innerHTML=rows.map(function(x){
          var h=max?Math.max(2,Math.round(x.total/max*100)):2;
          return '<div style="flex:1;min-width:4px;height:'+h+'px;background:#18a058;opacity:.75;border-radius:2px 2px 0 0" title="'+esc(x.date)+'：'+esc(fmtBytes(x.total))+'"></div>';
        }).join('');
        el.querySelector('#bh-t-rows').innerHTML=rows.slice().reverse().map(function(x){
          return '<tr><td>'+esc(x.date)+'</td><td>'+fmtBytes(x.u)+'</td><td>'+fmtBytes(x.d)+'</td><td>'+fmtBytes(x.total)+'</td></tr>';
        }).join('')||'<tr><td colspan="4" class="bh-empty">暂无按日记录（日汇总自上线当天开始累计）</td></tr>';
        api('/api/v1/user/stat/vpnUsageByNode?range=30d').then(function(r2){
          var d2=(r2&&r2.data)||{}, nodes=d2.nodes||[];
          el.querySelector('#bh-t-node-rows').innerHTML=nodes.map(function(n){
            var total=n.has_data?fmtBytes(n.total):'暂无上报数据';
            return '<tr><td>'+esc(n.name)+'</td><td>'+(n.has_data?fmtBytes(n.upload):'-')+'</td><td>'+(n.has_data?fmtBytes(n.download):'-')+'</td><td>'+total+'</td></tr>';
          }).join('')||'<tr><td colspan="4" class="bh-empty">暂无可见节点</td></tr>';
        }).catch(function(){
          el.querySelector('#bh-t-node-rows').innerHTML='<tr><td colspan="4" class="bh-empty">按节点用量加载失败，请刷新重试</td></tr>';
        });
      }).catch(function(){
        el.querySelector('#bh-t-cycle').textContent='加载失败';
        el.querySelector('#bh-t-rows').innerHTML='<tr><td colspan="4" class="bh-empty">加载失败，请刷新重试</td></tr>';
      });
    }
    load();
    return el;
  }
  function copyText(text,btn){
    function done(){if(btn){var old=btn.textContent;btn.textContent='已复制';setTimeout(function(){btn.textContent=old;},1500);}}
    if(navigator.clipboard&&navigator.clipboard.writeText){
      navigator.clipboard.writeText(text).then(done).catch(function(){fallback();});
    }else fallback();
    function fallback(){
      var ta=document.createElement('textarea');
      ta.value=text;ta.style.position='fixed';ta.style.opacity='0';
      document.body.appendChild(ta);ta.select();
      try{document.execCommand('copy');done();}catch(e){alert('复制失败，请手动复制');}
      document.body.removeChild(ta);
    }
  }
  // ---- AI应用：左侧“AI应用”分组 + 8 个子菜单 ----
  // 管理员功能（渠道管理、模型上下架定价、用户额度调整、兑换码批量生成、
  // 系统配置）只留管理后台，个人中心不做；这里只放个人用户查阅及设置。
  var AI_SUBS=[
    {key:'ai-overview',label:'AI总览',path:'/ai',icon:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/></svg>'},
    {key:'ai-chat',label:'AI对话',path:'/ai/chat',icon:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>'},
    {key:'ai-models',label:'模型试用',path:'/ai/models',icon:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="7" y="7" width="10" height="10" rx="2"/><path d="M10 7V4M14 7V4M10 20v-3M14 20v-3M7 10H4M7 14H4M20 10h-3M20 14h-3"/></svg>'},
    {key:'ai-keys',label:'我的虚拟密钥',path:'/ai/keys',icon:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="8" cy="14" r="4"/><path d="M11 11l8-8M16 6l2.5 2.5M13.5 8.5L16 11"/></svg>'},
    {key:'ai-usage',label:'我的消费记录',path:'/ai/usage',icon:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M8 6h13M8 12h13M8 18h13"/><circle cx="3.5" cy="6" r="1" fill="currentColor" stroke="none"/><circle cx="3.5" cy="12" r="1" fill="currentColor" stroke="none"/><circle cx="3.5" cy="18" r="1" fill="currentColor" stroke="none"/></svg>'},
    {key:'ai-redeem',label:'我的兑换码',path:'/ai/redeem',icon:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="8" width="18" height="4"/><path d="M5 12v8h14v-8M12 8v12M12 8s-4 0-4-2.5S12 3 12 8zm0 0s4 0 4-2.5S12 3 12 8z"/></svg>'},
    {key:'ai-stats',label:'AI用量统计',path:'/ai/stats',icon:'<svg viewBox="0 0 24 24" width="1em" height="1em" style="display:block" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M4 20V10M10 20V4M16 20v-8M21 20H3"/></svg>'}
  ];
  var aiCache={ov:null,ovAt:0,ovPromise:null};
  var aiPickedModel=null;
  function loadAiOverview(force){
    var now=Date.now();
    if(!force&&aiCache.ov&&now-aiCache.ovAt<30000&&aiCache.ovVersion===accountVersion)return Promise.resolve(aiCache.ov);
    if(aiCache.ovPromise)return aiCache.ovPromise;
    aiCache.ovPromise=api('/api/v1/user/ai/overview').then(function(r){
      aiCache.ov=(r&&r.data)||{}; aiCache.ovAt=Date.now(); aiCache.ovVersion=accountVersion; aiCache.ovPromise=null; return aiCache.ov;
    }).catch(function(e){aiCache.ovPromise=null; throw e;});
    return aiCache.ovPromise;
  }
  function aiStat(label,value){
    return '<div><p class="bh-label">'+esc(label)+'</p><div style="font-size:18px;font-weight:600">'+esc(value)+'</div></div>';
  }
  function aiModelsHtml(models,q){
    var list=(models||[]).filter(function(m){
      if(!q)return true;
      return ((m.name||'')+' '+(m.id||'')+' '+(m.provider||'')).toLowerCase().indexOf(q)>-1;
    });
    if(!list.length)return '<div class="bh-empty">暂无匹配模型</div>';
    var groups={},order=[];
    list.forEach(function(m){
      var p=m.provider||'其他';
      if(!groups[p]){groups[p]=[];order.push(p);}
      groups[p].push(m);
    });
    return order.map(function(p){
      var rows=groups[p].map(function(m){
        var caps=(m.capabilities||[]).join(' / ');
        return '<tr><td>'+esc(m.name||m.id)+'</td><td class="bh-mono">'+esc(m.id)+'</td>'
          +'<td><span class="bh-tag">'+esc(m.kind||m.category||'chat')+'</span></td>'
          +'<td>'+esc(m.context_length||'-')+'</td><td>'+esc(caps||'-')+'</td>'
          +'<td style="text-align:right;white-space:nowrap"><button class="bh-btn bh-btn-sm" data-copy-model="'+esc(m.id)+'">复制ID</button>'
          +'<button class="bh-btn bh-btn-sm" data-pick-model="'+esc(m.id)+'">选用</button></td></tr>';
      }).join('');
      return '<div style="font-size:14px;font-weight:600;margin:16px 0 8px">'+esc(p)+'</div><div class="bh-table-wrap"><table class="bh-table">'
        +'<thead><tr><th>模型</th><th>模型ID</th><th>类型</th><th>上下文</th><th>能力</th><th style="text-align:right">操作</th></tr></thead>'
        +'<tbody>'+rows+'</tbody></table></div>';
    }).join('');
  }
  function aiBindModels(el,models){
    el.querySelectorAll('[data-copy-model]').forEach(function(b){
      b.onclick=function(){copyText(b.getAttribute('data-copy-model'),b);};
    });
    el.querySelectorAll('[data-pick-model]').forEach(function(b){
      b.onclick=function(){
        aiPickedModel=b.getAttribute('data-pick-model');
        activate('ai-keys',true);
        notice(container,'已选用模型 '+aiPickedModel+'，请在下方一键配置中确认。');
      };
    });
  }
  function aiKeysRows(keys){
    return (keys||[]).map(function(k){
      var scope=(k.allowed_models&&k.allowed_models.length)?k.allowed_models.join('、'):'全部模型';
      var ops=(k.enabled
        ?'<button class="bh-btn bh-btn-sm" data-key-disable="'+esc(k.id)+'">停用</button>'
        :'<button class="bh-btn bh-btn-sm" data-key-enable="'+esc(k.id)+'">启用</button>')
        +'<button class="bh-btn bh-btn-sm" data-key-delete="'+esc(k.id)+'">删除</button>';
      return '<tr><td>'+esc(k.name)+'</td><td class="bh-mono">'+esc(k.key_prefix||'-')+'…</td>'
        +'<td>'+(k.monthly_subquota_cny_cents==null?'不限':yuan(k.monthly_subquota_cny_cents))+'</td>'
        +'<td>'+yuan(k.used_cny_cents)+'</td><td>'+esc(scope)+'</td>'
        +'<td><span class="bh-tag'+(k.enabled?' bh-tag-paid':'')+'">'+(k.enabled?'启用':'停用')+'</span></td>'
        +'<td>'+(k.last_used_at?fmtTime(k.last_used_at):'-')+'</td>'
        +'<td style="text-align:right;white-space:nowrap">'+ops+'</td></tr>';
    }).join('');
  }
  function aiBindKeys(el,onReload){
    [['disable','停用'],['enable','启用'],['delete','删除']].forEach(function(pair){
      el.querySelectorAll('[data-key-'+pair[0]+']').forEach(function(b){
        b.onclick=function(){
          if(pair[0]==='delete'&&!confirm('确定删除该密钥？删除后使用它的应用将立即失效。'))return;
          api('/api/v1/user/ai/keys/'+encodeURIComponent(b.getAttribute('data-key-'+pair[0]))+'/'+pair[0],{method:'POST'})
            .then(function(){aiCache.ov=null;onReload();})
            .catch(function(e){alert((e&&e.message)||(pair[1]+'失败'));});
        };
      });
    });
  }
  function aiSummaryHtml(s){
    var sum=s||{};
    function table(title,rows,nameKey){
      var body=(rows||[]).map(function(r){
        return '<tr><td>'+esc(r[nameKey]||'-')+'</td><td>'+esc(r.request_count||0)+'</td><td>'+yuan(r.cost_cny_cents)+'</td></tr>';
      }).join('');
      return '<div style="flex:1;min-width:260px"><p class="bh-label">'+esc(title)+'</p><div class="bh-table-wrap"><table class="bh-table">'
        +'<thead><tr><th>名称</th><th>请求数</th><th>费用</th></tr></thead><tbody>'
        +(body||'<tr><td colspan="3" class="bh-empty">本月暂无用量</td></tr>')+'</tbody></table></div></div>';
    }
    return '<div style="display:flex;gap:32px;flex-wrap:wrap;margin-bottom:16px">'
      +aiStat('本月费用',yuan(sum.month_cost_cny_cents))
      +aiStat('本月请求',String(sum.request_count||0))
      +aiStat('输入Token',String(sum.month_prompt_tokens||0))
      +aiStat('输出Token',String(sum.month_completion_tokens||0))+'</div>'
      +'<div style="display:flex;gap:24px;flex-wrap:wrap">'
      +table('按模型汇总',sum.by_model,'model')
      +table('按密钥汇总',sum.by_key,'key_name')+'</div>';
  }
  function aiConfigText(app,model,key,base){
    var b=base||'https://aaa.getbesthubs.com/v1';
    var k=key||'bh-sk-请替换为你的密钥';
    var m=model||'besthubs/balanced';
    if(app==='cherry'){
      return JSON.stringify({name:'BestHubs',type:'openai',apiKey:k,apiHost:b,models:[{id:m,name:m}]},null,2)
        +'\n\n在 Cherry Studio「设置 → 模型服务」新增 OpenAI 兼容服务商，填入以上 API 地址、密钥与模型ID。';
    }else if(app==='cursor'){
      return 'Cursor → Settings → Models\n'
        +'OpenAI API Key: '+k+'\n'
        +'Override OpenAI Base URL: '+b+'\n'
        +'Add model: '+m+'\n'
        +'保存后在模型列表中启用该模型。';
    }else if(app==='cline'){
      return JSON.stringify({apiProvider:'openai',openAiBaseUrl:b,openAiApiKey:k,openAiModelId:m},null,2)
        +'\n\n在 Cline 设置中选择 OpenAI Compatible，填入以上 Base URL、密钥与模型ID。';
    }else if(app==='continue'){
      return 'name: BestHubs\nversion: 1.0.0\nschema: v1\nmodels:\n'
        +'  - name: '+m+'\n    provider: openai\n    model: '+m+'\n'
        +'    apiBase: '+b+'\n    apiKey: '+k+'\n';
    }else if(app==='dify'){
      return 'Dify → 设置 → 模型供应商 → OpenAI-API-compatible\n'
        +'Endpoint URL: '+b+'\nAPI Key: '+k+'\nModel: '+m+'\n'
        +'保存后在应用中选择该模型。';
    }else if(app==='openwebui'){
      return 'OPENAI_API_BASE_URL='+b+'\nOPENAI_API_KEY='+k+'\n'
        +'# 在 OpenWebUI「设置 → 外部连接」填入以上地址与密钥，模型选择 '+m;
    }
    return 'OPENAI_BASE_URL='+b+'\nOPENAI_API_KEY='+k+'\nOPENAI_MODEL='+m+'\n\n'
      +'curl '+b+'/chat/completions \\\n'
      +'  -H "Authorization: Bearer '+k+'" \\\n'
      +'  -H "Content-Type: application/json" \\\n'
      +'  -d \'{"model":"'+m+'","messages":[{"role":"user","content":"你好"}]}\'';
  }
  function aiNoEntHtml(){
    return '<div class="bh-card"><h3 class="bh-card-title">尚未开通 AI 大模型权益</h3>'
      +'<p class="bh-label">开通 AI单项或组合套餐后，即可使用模型、创建应用密钥并查看用量。所有金额以人民币计价。</p>'
      +'<button class="bh-btn" data-ai-goplan style="min-width:120px">去选购套餐</button></div>';
  }
  function aiBindGoPlan(el){
    el.querySelectorAll('[data-ai-goplan]').forEach(function(b){
      b.onclick=function(){window.location.assign(BH_BASE+'#/plan');};
    });
  }
  function aiPageShell(title,inner){
    var el=document.createElement('div');
    el.setAttribute('data-bh-embed','ai');
    el.className='bh-page';
    el.innerHTML=styleBlock(primaryColor())
      +'<style>.bh-grid{display:flex;gap:32px;flex-wrap:wrap}.bh-mono{font-family:ui-monospace,Menlo,Consolas,monospace;word-break:break-all}.bh-code{width:100%;box-sizing:border-box;min-height:180px;padding:12px;border:1px solid var(--n-border-color,#d9d9d9);border-radius:6px;background:transparent;color:inherit;font-family:ui-monospace,Menlo,Consolas,monospace;font-size:13px;line-height:1.6}.bh-select{min-height:34px;padding:6px 12px;border:1px solid var(--n-border-color,#d9d9d9);border-radius:6px;background:transparent;color:inherit;font-size:14px}.bh-form-row{display:flex;gap:12px;flex-wrap:wrap;align-items:flex-end}.bh-form-row>div{flex:1;min-width:180px}.bh-secret{display:none;margin-top:16px;padding:14px;border:1px solid #d97706;border-radius:6px}.bh-secret .bh-mono{font-size:14px;margin:8px 0}</style>'
      +'<div class="bh-wrap"><h2 class="bh-title">'+esc(title)+'</h2><div class="bh-notice"></div>'+inner+'</div>';
    return el;
  }
  function buildAiOverview(){
    var el=aiPageShell('AI总览',
      '<div class="bh-card"><div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px">'
      +'<h3 class="bh-card-title" style="margin:0">AI额度总览</h3>'
      +'<button class="bh-btn" data-ai-refresh style="min-width:80px">刷新</button></div>'
      +'<div class="bh-grid" style="margin-top:16px" data-ai-overview><div class="bh-empty">加载中…</div></div>'
      +'<p class="bh-label" style="margin:16px 0 0">额度按人民币扣减；月额度按月清零，超额包保留到次月底。额度用完只停用 AI，不影响 VPN 连接。</p></div>'
      +'<div data-ai-noent></div>');
    if(!token()){el.querySelector('[data-ai-overview]').innerHTML='<div class="bh-empty">请先登录</div>';return el;}
    function render(d){
      var ent=d.entitlement;
      el.querySelector('[data-ai-noent]').innerHTML=ent?'':aiNoEntHtml();
      aiBindGoPlan(el);
      if(!ent){el.querySelector('[data-ai-overview]').innerHTML='<div class="bh-empty">暂无 AI 权益</div>';return;}
      var keyLimit=ent.key_limit==null?'不限':String(ent.key_limit);
      el.querySelector('[data-ai-overview]').innerHTML=
        aiStat('套餐',ent.plan_name||'-')
        +aiStat('剩余额度',yuan(ent.remaining_cny_cents))
        +aiStat('本月额度',yuan(ent.quota_cny_cents))
        +aiStat('已用',yuan(ent.used_cny_cents))
        +aiStat('预留',yuan(ent.reserved_cny_cents))
        +aiStat('超额包',yuan(ent.extra_quota_cny_cents))
        +aiStat('到期',ent.expires_at?fmtTime(ent.expires_at):'-')
        +aiStat('并发',ent.concurrency==null?'不限':String(ent.concurrency))
        +aiStat('RPM',ent.rpm==null?'不限':String(ent.rpm))
        +aiStat('密钥数',(d.keys||[]).length+' / '+keyLimit);
    }
    function load(force){
      loadAiOverview(force).then(render).catch(function(e){
        el.querySelector('[data-ai-overview]').innerHTML='<div class="bh-empty">加载失败：'+esc((e&&e.message)||'请刷新重试')+'</div>';
      });
    }
    el.querySelector('[data-ai-refresh]').onclick=function(){load(true);};
    load(false);
    return el;
  }
  function buildAiModels(){
    var el=aiPageShell('模型配置',
      '<div class="bh-card"><h3 class="bh-card-title">模型目录</h3>'
      +'<p class="bh-label">模型由服务后端下发，按公司分类；点“选用”可跳转到“我的虚拟密钥”页生成一键配置。</p>'
      +'<input data-ai-search class="bh-input" type="search" placeholder="搜索模型名称、模型ID或公司">'
      +'<div data-ai-models><div class="bh-empty">模型目录加载中…</div></div></div>'
      +'<div data-ai-noent></div>');
    if(!token()){el.querySelector('[data-ai-models]').innerHTML='<div class="bh-empty">请先登录</div>';return el;}
    var models=[];
    function render(){
      el.querySelector('[data-ai-models]').innerHTML=aiModelsHtml(models,el.querySelector('[data-ai-search]').value||'');
      aiBindModels(el,models);
    }
    el.querySelector('[data-ai-search]').oninput=render;
    loadAiOverview(false).then(function(d){
      models=d.models||[];
      el.querySelector('[data-ai-noent]').innerHTML=d.entitlement?'':aiNoEntHtml();
      aiBindGoPlan(el);
      render();
    }).catch(function(e){
      el.querySelector('[data-ai-models]').innerHTML='<div class="bh-empty">加载失败：'+esc((e&&e.message)||'请刷新重试')+'</div>';
    });
    return el;
  }
  function buildAiKeys(){
    var el=aiPageShell('我的虚拟密钥',
      '<div class="bh-card"><h3 class="bh-card-title">模型应用</h3>'
      +'<p class="bh-label">Base URL（OpenAI 兼容接口）</p>'
      +'<div style="display:flex;gap:8px;flex-wrap:wrap;align-items:center"><span data-ai-baseurl class="bh-mono">…</span>'
      +'<button class="bh-btn bh-btn-sm" data-ai-copybase>复制</button></div>'
      +'<div class="bh-table-wrap" style="margin-top:16px"><table class="bh-table">'
      +'<thead><tr><th>名称</th><th>密钥前缀</th><th>月子额度</th><th>本月已用</th><th>模型范围</th><th>状态</th><th>最近使用</th><th style="text-align:right">操作</th></tr></thead>'
      +'<tbody data-ai-keys><tr><td colspan="8" class="bh-empty">加载中…</td></tr></tbody></table></div>'
      +'<h3 class="bh-card-title" style="margin-top:24px">新建应用密钥</h3>'
      +'<div class="bh-form-row"><div><p class="bh-label">应用名称</p><input data-ai-keyname class="bh-input" maxlength="64" placeholder="如 Cursor / Cherry Studio"></div>'
      +'<div><p class="bh-label">月子额度（元，留空不限）</p><input data-ai-keyquota class="bh-input" type="number" min="0" step="0.01" placeholder="如 50"></div></div>'
      +'<p class="bh-label" style="margin-top:16px">模型范围（可选，不选为全部模型；按住 Ctrl/Command 多选）</p>'
      +'<select data-ai-keymodels class="bh-input" multiple size="6"></select>'
      +'<button class="bh-btn" data-ai-createkey style="min-width:140px;margin-top:16px">创建密钥</button>'
      +'<div class="bh-secret" data-ai-secret><strong>密钥只显示一次，请立即复制保存</strong>'
      +'<div class="bh-mono" data-ai-secret-text></div>'
      +'<button class="bh-btn bh-btn-sm" data-ai-copysecret style="margin-left:0">复制密钥</button></div></div>'
      +'<div class="bh-card"><h3 class="bh-card-title">一键配置</h3>'
      +'<div class="bh-form-row"><div><p class="bh-label">应用 / 软件</p><select data-ai-app class="bh-select" style="width:100%">'
      +'<option value="cherry">Cherry Studio</option><option value="cursor">Cursor</option><option value="cline">Cline</option>'
      +'<option value="continue">Continue</option><option value="dify">Dify</option><option value="openwebui">OpenWebUI</option>'
      +'<option value="generic">通用（OpenAI 兼容）</option></select></div>'
      +'<div><p class="bh-label">模型</p><select data-ai-tplmodel class="bh-select" style="width:100%"></select></div></div>'
      +'<p class="bh-label" style="margin-top:16px">配置内容（新建密钥后自动填入明文；否则请把占位符替换为你的密钥）</p>'
      +'<textarea data-ai-config class="bh-code" readonly></textarea>'
      +'<button class="bh-btn" data-ai-copyconfig style="min-width:120px;margin-top:12px">复制配置</button></div>'
      +'<div data-ai-noent></div>');
    if(!token()){el.querySelector('[data-ai-keys]').innerHTML='<tr><td colspan="8" class="bh-empty">请先登录</td></tr>';return el;}
    var models=[],keys=[],baseUrl='',plainKey='';
    function renderConfig(){
      var app=el.querySelector('[data-ai-app]').value;
      var model=el.querySelector('[data-ai-tplmodel]').value||'besthubs/balanced';
      el.querySelector('[data-ai-config]').value=aiConfigText(app,model,plainKey,baseUrl);
    }
    function render(d){
      models=d.models||[]; keys=d.keys||[]; baseUrl=d.ai_base_url||'';
      el.querySelector('[data-ai-baseurl]').textContent=baseUrl||'-';
      el.querySelector('[data-ai-noent]').innerHTML=d.entitlement?'':aiNoEntHtml();
      aiBindGoPlan(el);
      el.querySelector('[data-ai-keys]').innerHTML=aiKeysRows(keys)||'<tr><td colspan="8" class="bh-empty">暂无应用密钥</td></tr>';
      aiBindKeys(el,function(){loadAiOverview(true).then(render);});
      var keyModels=el.querySelector('[data-ai-keymodels]');
      keyModels.innerHTML=models.map(function(m){
        return '<option value="'+esc(m.id)+'">'+esc((m.provider||'')+' · '+(m.name||m.id))+'</option>';
      }).join('');
      var tpl=el.querySelector('[data-ai-tplmodel]');
      var prev=aiPickedModel||tpl.value;
      tpl.innerHTML=models.map(function(m){
        return '<option value="'+esc(m.id)+'">'+esc((m.provider||'')+' · '+(m.name||m.id))+'</option>';
      }).join('');
      if(prev&&models.some(function(m){return m.id===prev;}))tpl.value=prev;
      renderConfig();
    }
    el.querySelector('[data-ai-app]').onchange=renderConfig;
    el.querySelector('[data-ai-tplmodel]').onchange=renderConfig;
    el.querySelector('[data-ai-copybase]').onclick=function(){copyText(baseUrl,this);};
    el.querySelector('[data-ai-copyconfig]').onclick=function(){copyText(el.querySelector('[data-ai-config]').value,this);};
    el.querySelector('[data-ai-copysecret]').onclick=function(){copyText(plainKey,this);};
    el.querySelector('[data-ai-createkey]').onclick=function(){
      var name=el.querySelector('[data-ai-keyname]').value.trim();
      if(!name){alert('请填写应用名称');return;}
      var quotaRaw=el.querySelector('[data-ai-keyquota]').value;
      var body={name:name};
      if(quotaRaw!==''){
        var quota=parseFloat(quotaRaw);
        if(!(quota>=0)){alert('月子额度不能为负数');return;}
        body.monthly_subquota_cny_cents=Math.round(quota*100);
      }
      var selected=Array.prototype.slice.call(el.querySelector('[data-ai-keymodels]').selectedOptions)
        .map(function(o){return o.value;});
      if(selected.length)body.allowed_models=selected;
      api('/api/v1/user/ai/keys',{method:'POST',body:JSON.stringify(body)}).then(function(r){
        var d=(r&&r.data)||{};
        plainKey=d.api_key||d.secret||'';
        if(plainKey){
          el.querySelector('[data-ai-secret-text]').textContent=plainKey;
          el.querySelector('[data-ai-secret]').style.display='block';
          renderConfig();
        }
        el.querySelector('[data-ai-keyname]').value='';
        el.querySelector('[data-ai-keyquota]').value='';
        aiCache.ov=null;
        loadAiOverview(true).then(render);
      }).catch(function(e){alert((e&&e.message)||'创建密钥失败');});
    };
    loadAiOverview(false).then(render).catch(function(e){
      el.querySelector('[data-ai-keys]').innerHTML='<tr><td colspan="8" class="bh-empty">加载失败：'+esc((e&&e.message)||'请刷新重试')+'</td></tr>';
    });
    return el;
  }
  function buildAiUsage(){
    var el=aiPageShell('我的消费记录',
      '<div class="bh-card"><h3 class="bh-card-title">用量日志</h3>'
      +'<p class="bh-label">每次请求按实际 Token 用量与成本结算，默认不保存提示词和回答正文。</p>'
      +'<div class="bh-table-wrap"><table class="bh-table">'
      +'<thead><tr><th>时间</th><th>模型</th><th>接口</th><th>密钥ID</th><th>输入Token</th><th>输出Token</th><th>费用</th><th>状态</th></tr></thead>'
      +'<tbody data-ai-usage><tr><td colspan="8" class="bh-empty">加载中…</td></tr></tbody></table></div>'
      +'<div class="bh-pager" data-ai-usage-pager></div></div>');
    if(!token()){el.querySelector('[data-ai-usage]').innerHTML='<tr><td colspan="8" class="bh-empty">请先登录</td></tr>';return el;}
    var page=1,perPage=10,total=0;
    function load(){
      api('/api/v1/user/ai/usage?page='+page+'&per_page='+perPage).then(function(r){
        var d=(r&&r.data)||{}; total=d.total||0;
        var rows=(d.data||[]).map(function(u){
          return '<tr><td>'+fmtTime(u.created_at)+'</td><td class="bh-mono">'+esc(u.model_id||'-')+'</td>'
            +'<td>'+esc(u.endpoint||'-')+'</td><td>'+esc(u.ai_key_id||'内置')+'</td>'
            +'<td>'+esc(u.prompt_tokens||0)+'</td><td>'+esc(u.completion_tokens||0)+'</td>'
            +'<td>'+yuan(u.cost_cents)+'</td><td>'+esc(u.status||'-')+'</td></tr>';
        }).join('');
        el.querySelector('[data-ai-usage]').innerHTML=rows||'<tr><td colspan="8" class="bh-empty">暂无用量记录</td></tr>';
        var pages=Math.max(1,Math.ceil(total/perPage));
        el.querySelector('[data-ai-usage-pager]').innerHTML='<span>共 '+total+' 条</span>'
          +'<button class="bh-btn bh-btn-sm" data-ai-uprev '+(page<=1?'disabled':'')+'>上一页</button>'
          +'<span>'+page+' / '+pages+'</span>'
          +'<button class="bh-btn bh-btn-sm" data-ai-unext '+(page>=pages?'disabled':'')+'>下一页</button>';
        var prev=el.querySelector('[data-ai-uprev]'),next=el.querySelector('[data-ai-unext]');
        if(prev)prev.onclick=function(){if(page>1){page--;load();}};
        if(next)next.onclick=function(){if(page<pages){page++;load();}};
      }).catch(function(){
        el.querySelector('[data-ai-usage]').innerHTML='<tr><td colspan="8" class="bh-empty">加载失败，请刷新重试</td></tr>';
      });
    }
    load();
    return el;
  }
  function buildAiRedeem(){
    var el=aiPageShell('我的兑换码',
      '<div class="bh-card"><h3 class="bh-card-title">兑换 AI 额度</h3>'
      +'<p class="bh-label">兑换码由管理员发放，兑换后金额计入超额包额度，保留到次月底。</p>'
      +'<div class="bh-form-row"><div><p class="bh-label">兑换码</p><input data-ai-code class="bh-input" maxlength="64" placeholder="请输入兑换码"></div></div>'
      +'<button class="bh-btn" data-ai-redeem-btn style="min-width:140px;margin-top:16px">立即兑换</button>'
      +'<p class="bh-label" style="margin-top:16px">当前超额包：<span data-ai-extra>…</span></p></div>'
      +'<div class="bh-card"><h3 class="bh-card-title">我的兑换记录</h3>'
      +'<div class="bh-table-wrap"><table class="bh-table">'
      +'<thead><tr><th>兑换码</th><th>金额</th><th>兑换时间</th></tr></thead>'
      +'<tbody data-ai-redeems><tr><td colspan="3" class="bh-empty">加载中…</td></tr></tbody></table></div>'
      +'<div class="bh-pager" data-ai-redeems-pager></div></div>'
      +'<div data-ai-noent></div>');
    if(!token()){
      el.querySelector('[data-ai-redeems]').innerHTML='<tr><td colspan="3" class="bh-empty">请先登录</td></tr>';
      return el;
    }
    var page=1,perPage=10,total=0;
    function loadExtra(){
      loadAiOverview(false).then(function(d){
        var ent=d.entitlement;
        el.querySelector('[data-ai-extra]').textContent=ent?yuan(ent.extra_quota_cny_cents):'未开通 AI 权益';
        el.querySelector('[data-ai-noent]').innerHTML=ent?'':aiNoEntHtml();
        aiBindGoPlan(el);
      }).catch(function(){el.querySelector('[data-ai-extra]').textContent='加载失败';});
    }
    function loadList(){
      api('/api/v1/user/ai/redeem-codes?page='+page+'&per_page='+perPage).then(function(r){
        var d=(r&&r.data)||{}; total=d.total||0;
        var rows=(d.data||[]).map(function(c){
          return '<tr><td class="bh-mono">'+esc(c.code)+'</td><td>'+yuan(c.amount_cents)+'</td><td>'+fmtTime(c.used_at)+'</td></tr>';
        }).join('');
        el.querySelector('[data-ai-redeems]').innerHTML=rows||'<tr><td colspan="3" class="bh-empty">暂无兑换记录</td></tr>';
        var pages=Math.max(1,Math.ceil(total/perPage));
        el.querySelector('[data-ai-redeems-pager]').innerHTML='<span>共 '+total+' 条</span>'
          +'<button class="bh-btn bh-btn-sm" data-ai-rprev '+(page<=1?'disabled':'')+'>上一页</button>'
          +'<span>'+page+' / '+pages+'</span>'
          +'<button class="bh-btn bh-btn-sm" data-ai-rnext '+(page>=pages?'disabled':'')+'>下一页</button>';
        var prev=el.querySelector('[data-ai-rprev]'),next=el.querySelector('[data-ai-rnext]');
        if(prev)prev.onclick=function(){if(page>1){page--;loadList();}};
        if(next)next.onclick=function(){if(page<pages){page++;loadList();}};
      }).catch(function(){
        el.querySelector('[data-ai-redeems]').innerHTML='<tr><td colspan="3" class="bh-empty">加载失败，请刷新重试</td></tr>';
      });
    }
    el.querySelector('[data-ai-redeem-btn]').onclick=function(){
      var code=el.querySelector('[data-ai-code]').value.trim();
      if(!code){alert('请输入兑换码');return;}
      api('/api/v1/user/ai/redeem',{method:'POST',body:JSON.stringify({code:code})}).then(function(r){
        var d=(r&&r.data)||{};
        notice(el,'兑换成功，已入账 '+yuan(d.amount_cents)+' 到超额包。');
        el.querySelector('[data-ai-code]').value='';
        aiCache.ov=null; page=1;
        loadExtra(); loadList();
      }).catch(function(e){alert((e&&e.message)||'兑换失败');});
    };
    loadExtra(); loadList();
    return el;
  }
  function buildAiStats(){
    var el=aiPageShell('AI用量统计',
      '<div class="bh-card"><h3 class="bh-card-title">本月用量统计</h3>'
      +'<div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px">'
      +'<p class="bh-label" style="margin:0">近 30 天消费趋势、模型与来源占比、额度预测（人民币，已结算）。</p>'
      +'<button class="bh-btn" data-ai-refresh style="min-width:80px">刷新</button></div>'
      +'<div style="margin-top:16px" data-ai-summary><div class="bh-empty">加载中…</div></div></div>'
      +'<div data-ai-noent></div>');
    if(!token()){el.querySelector('[data-ai-summary]').innerHTML='<div class="bh-empty">请先登录</div>';return el;}
    function load(force){
      Promise.all([loadAiOverview(force),api('/api/v1/user/ai/usage-summary?days=30')]).then(function(rs){
        var d=rs[0],sum=(rs[1]&&rs[1].data)||{};
        el.querySelector('[data-ai-noent]').innerHTML=d.entitlement?'':aiNoEntHtml();
        aiBindGoPlan(el);
        el.querySelector('[data-ai-summary]').innerHTML=aiUsageChartHtml(sum);
      }).catch(function(e){
        el.querySelector('[data-ai-summary]').innerHTML='<div class="bh-empty">加载失败：'+esc((e&&e.message)||'请刷新重试')+'</div>';
      });
    }
    el.querySelector('[data-ai-refresh]').onclick=function(){load(true);};
    load(false);
    return el;
  }

  function aiUsageChartHtml(sum){
    if(!sum||!sum.daily)return '<div class="bh-empty">暂无用量数据</div>';
    var q=sum.quota||{},f=sum.forecast||{},mc=sum.month_compare||{};
    var maxCost=Math.max.apply(null,sum.daily.map(function(d){return d.cost_cents;}).concat([1]));
    var bars=sum.daily.map(function(d){
      var h=Math.max(2,Math.round(d.cost_cents/maxCost*80));
      return '<div title="'+esc(d.date)+' '+yuan(d.cost_cents)+' / '+d.requests+' 次" style="flex:1;display:flex;flex-direction:column;justify-content:flex-end;align-items:center;min-width:0">'
        +'<div style="width:70%;height:'+h+'px;background:var(--n-color-target,#18a058);border-radius:2px 2px 0 0"></div></div>';
    }).join('');
    function rows(list,labelKey){
      return (list||[]).map(function(r){
        return '<tr><td>'+esc(r[labelKey]||r.model_id||'-')+'</td><td>'+yuan(r.cost_cents)+'</td><td>'+(r.share_percent!=null?r.share_percent+'%':'-')+'</td><td>'+r.requests+'</td><td>'+(r.total_tokens||0)+'</td></tr>';
      }).join('')||'<tr><td colspan="5" class="bh-empty">暂无数据</td></tr>';
    }
    var alertNote=q.alert_level==='critical'?'（额度已用超 95%，请尽快续费或加购超额包）':q.alert_level==='warning'?'（额度已用超 80%）':'';
    return '<p class="bh-label">额度已用 '+(q.used_percent!=null?q.used_percent:0)+'%'+alertNote+'，剩余 '+yuan(q.remaining_cents)
      +'；超额包剩余 '+yuan((q.addon||{}).remaining_cents)+((q.addon||{}).expires_at?'（到期 '+fmtTime(q.addon.expires_at)+'）':'')+'</p>'
      +'<h4>近 30 天每日消费</h4><div style="display:flex;gap:2px;align-items:flex-end;height:90px;border-bottom:1px solid var(--n-border-color,#d9d9d9)">'+bars+'</div>'
      +'<p class="bh-label">'+esc(sum.from||'')+' 至 '+esc(sum.to||'')+'，合计 '+yuan((sum.totals||{}).cost_cents)+' / '+((sum.totals||{}).requests||0)+' 次</p>'
      +'<h4>按模型</h4><div class="bh-table-wrap"><table class="bh-table"><thead><tr><th>模型</th><th>消费</th><th>占比</th><th>请求</th><th>Token</th></tr></thead><tbody>'+rows(sum.by_model,'name')+'</tbody></table></div>'
      +'<h4>按来源</h4><div class="bh-table-wrap"><table class="bh-table"><thead><tr><th>来源</th><th>消费</th><th>占比</th><th>请求</th><th>Token</th></tr></thead><tbody>'+rows(sum.by_source,'label')+'</tbody></table></div>'
      +'<p class="bh-label">近 7 日均耗 '+yuan(f.avg_daily_cost_cents)+'/天'
      +(f.estimated_days!=null?'，按此速度额度预计可用 '+f.estimated_days+' 天（约 '+esc(f.estimated_exhaust_date||'')+' 用完）':'，近期无消费，暂不预测')
      +'；本月已消费 '+yuan((mc.this_month||{}).cost_cents)+'，上月同期 '+yuan((mc.last_month_same_period||{}).cost_cents)
      +(mc.change_percent!=null?'（'+(mc.change_percent>=0?'+':'')+mc.change_percent+'%）':'')+'。</p>';
  }
  function buildAiChat(){
    var el=aiPageShell('AI对话',
      '<div class="bh-card"><div style="display:flex;gap:12px;flex-wrap:wrap;align-items:center">'
      +'<select class="bh-select" data-ai-chat-model style="min-width:240px"><option value="">自动配置（默认模型）</option></select>'
      +'<span class="bh-label" data-ai-chat-status>已自动配置：默认模型</span>'
      +'<span class="bh-label" data-ai-chat-quota></span>'
      +'<label class="bh-label"><input type="checkbox" data-ai-chat-web> 联网搜索</label>'
      +'<label class="bh-label"><input type="checkbox" data-ai-chat-image> 图片生成</label>'
      +'<select class="bh-select" data-ai-chat-assistant style="min-width:180px"><option value="">不使用助手</option></select>'
      +'<label class="bh-label"><input type="checkbox" data-ai-chat-temporary> 临时对话（不保存、不使用记忆）</label></div>'
      +'<div data-ai-chat-messages style="margin:16px 0;display:flex;flex-direction:column;gap:12px;min-height:200px"></div>'
      +'<div style="display:flex;gap:12px;align-items:flex-end"><textarea class="bh-code" data-ai-chat-input style="min-height:64px;flex:1" placeholder="输入消息，Enter 发送，Shift+Enter 换行"></textarea>'
      +'<button class="bh-btn" data-ai-chat-send style="min-width:96px">发送</button></div>'
      +'<div data-ai-noent></div></div>'
      +'<div class="bh-card" style="margin-top:16px"><h3 class="bh-card-title">应用助手与记忆（与客户端同步）</h3>'
      +'<p class="bh-label">助手：预设与自建助手与客户端共用同一账号数据；对话时在上方选择助手即可应用其系统提示与默认参数。</p>'
      +'<div data-ai-assistants style="display:flex;flex-direction:column;gap:8px;margin:12px 0"></div>'
      +'<div style="display:flex;gap:8px;flex-wrap:wrap"><input class="bh-input" data-ai-asst-name placeholder="新助手名称" style="width:auto;min-width:160px">'
      +'<input class="bh-input" data-ai-asst-desc placeholder="一句话说明" style="width:auto;min-width:200px;flex:1"></div>'
      +'<textarea class="bh-code" data-ai-asst-prompt style="min-height:56px;width:100%;margin-top:8px" placeholder="系统提示词"></textarea>'
      +'<button class="bh-btn" data-ai-asst-create style="margin-top:8px">新建助手</button>'
      +'<h4 style="margin:20px 0 8px">跨会话记忆</h4>'
      +'<label class="bh-label"><input type="checkbox" data-ai-memory-enabled> 开启跨会话记忆（临时对话不使用）</label>'
      +'<div data-ai-memories style="display:flex;flex-direction:column;gap:8px;margin:12px 0"></div>'
      +'<div style="display:flex;gap:8px;flex-wrap:wrap"><input class="bh-input" data-ai-memory-input placeholder="例如：我住在青岛，偏好简洁回答" style="width:auto;flex:1;min-width:240px">'
      +'<button class="bh-btn" data-ai-memory-add>添加记忆</button>'
      +'<button class="bh-btn" data-ai-memory-clear>清除全部记忆</button></div>'
      +'<h4 style="margin:20px 0 8px">自定义指令</h4>'
      +'<textarea class="bh-code" data-ai-custom-instruction style="min-height:56px;width:100%" placeholder="例如：回答简洁，先给结论"></textarea>'
      +'<button class="bh-btn" data-ai-setting-save style="margin-top:8px">保存设置</button>'
      +'<span class="bh-label" data-ai-setting-status style="margin-left:8px"></span></div>');
    if(!token()){el.querySelector('[data-ai-chat-messages]').innerHTML='<div class="bh-empty">请先登录</div>';return el;}
    var history=[];
    var select=el.querySelector('[data-ai-chat-model]');
    var status=el.querySelector('[data-ai-chat-status]');
    loadAiOverview(false).then(function(d){
      el.querySelector('[data-ai-noent]').innerHTML=d.entitlement?'':aiNoEntHtml();
      aiBindGoPlan(el);
      if(d.entitlement)el.querySelector('[data-ai-chat-quota]').textContent='剩余额度 '+yuan(d.entitlement.remaining_cny_cents);
      var settings=d.chat_settings||{};
      (d.featured_models||[]).forEach(function(group){
        if(!group.models||!group.models.length)return;
        var og=document.createElement('optgroup');og.label=group.company;
        group.models.forEach(function(m){
          var opt=document.createElement('option');opt.value=m.id;
          opt.textContent=m.name+'（'+(m.tagline||'')+'）';
          og.appendChild(opt);
        });
        select.appendChild(og);
      });
      if(settings.default_model)status.textContent='已自动配置：'+settings.default_model;
      renderAssistants(d.assistants||[]);
      renderMemories(d.memories||[]);
      var cs=d.chat_setting||{};
      el.querySelector('[data-ai-memory-enabled]').checked=cs.memory_enabled!==false;
      el.querySelector('[data-ai-custom-instruction]').value=cs.custom_instruction||'';
      select.onchange=function(){
        status.textContent=select.value?('已选择并自动配置：'+select.value):('已自动配置：'+(settings.default_model||'默认模型'));
      };
    }).catch(function(){});
    var asstSelect=el.querySelector('[data-ai-chat-assistant]');
    function renderAssistants(list){
      var cur=asstSelect.value;
      asstSelect.innerHTML='<option value="">不使用助手</option>';
      list.forEach(function(a){
        var opt=document.createElement('option');opt.value=a.id;
        opt.textContent=a.name+(a.is_preset?'（预设）':'');
        asstSelect.appendChild(opt);
      });
      asstSelect.value=cur;
      var box=el.querySelector('[data-ai-assistants]');
      box.innerHTML=list.length?list.map(function(a){
        return '<div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap"><b>'+esc(a.name)+'</b>'
          +'<span class="bh-label">'+esc(a.description||'')+(a.is_preset?' · 预设':' · 自建')+'</span>'
          +(a.is_preset?'':'<button class="bh-btn" data-ai-asst-delete="'+esc(String(a.id).replace('user:',''))+'">删除</button>')
          +'</div>';
      }).join(''):'<div class="bh-empty">暂无助手</div>';
      box.querySelectorAll('[data-ai-asst-delete]').forEach(function(b){
        b.onclick=function(){
          if(!confirm('确定删除这个助手吗？'))return;
          api('/api/v1/user/ai/assistants/'+encodeURIComponent(b.getAttribute('data-ai-asst-delete'))+'/delete',{method:'POST'})
            .then(function(){return loadAiOverview(true);})
            .then(function(d){renderAssistants(d.assistants||[]);})
            .catch(function(e){alert(e.message||'删除失败');});
        };
      });
    }
    function renderMemories(list){
      var box=el.querySelector('[data-ai-memories]');
      box.innerHTML=list.length?list.map(function(m){
        return '<div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap"><span style="flex:1">'+esc(m.content)+'</span>'
          +'<button class="bh-btn" data-ai-memory-delete="'+esc(m.id)+'">删除</button></div>';
      }).join(''):'<div class="bh-empty">还没有记忆条目</div>';
      box.querySelectorAll('[data-ai-memory-delete]').forEach(function(b){
        b.onclick=function(){
          api('/api/v1/user/ai/memories/'+encodeURIComponent(b.getAttribute('data-ai-memory-delete'))+'/delete',{method:'POST'})
            .then(function(){return loadAiOverview(true);})
            .then(function(d){renderMemories(d.memories||[]);})
            .catch(function(e){alert(e.message||'删除失败');});
        };
      });
    }
    el.querySelector('[data-ai-asst-create]').onclick=function(){
      var name=el.querySelector('[data-ai-asst-name]').value.trim();
      var prompt=el.querySelector('[data-ai-asst-prompt]').value.trim();
      if(!name||!prompt){alert('请填写助手名称与系统提示词');return;}
      api('/api/v1/user/ai/assistants',{method:'POST',body:JSON.stringify({name:name,description:el.querySelector('[data-ai-asst-desc]').value.trim()||null,system_prompt:prompt})})
        .then(function(){return loadAiOverview(true);})
        .then(function(d){renderAssistants(d.assistants||[]);el.querySelector('[data-ai-asst-name]').value='';el.querySelector('[data-ai-asst-desc]').value='';el.querySelector('[data-ai-asst-prompt]').value='';})
        .catch(function(e){alert(e.message||'创建失败');});
    };
    el.querySelector('[data-ai-memory-add]').onclick=function(){
      var input=el.querySelector('[data-ai-memory-input]');
      var content=input.value.trim();
      if(!content)return;
      api('/api/v1/user/ai/memories',{method:'POST',body:JSON.stringify({content:content})})
        .then(function(){input.value='';return loadAiOverview(true);})
        .then(function(d){renderMemories(d.memories||[]);})
        .catch(function(e){alert(e.message||'添加失败');});
    };
    el.querySelector('[data-ai-memory-clear]').onclick=function(){
      if(!confirm('确定清除全部记忆吗？'))return;
      api('/api/v1/user/ai/memories/clear',{method:'POST'})
        .then(function(){return loadAiOverview(true);})
        .then(function(d){renderMemories(d.memories||[]);})
        .catch(function(e){alert(e.message||'清除失败');});
    };
    el.querySelector('[data-ai-setting-save]').onclick=function(){
      var st=el.querySelector('[data-ai-setting-status]');
      api('/api/v1/user/ai/chat-settings',{method:'POST',body:JSON.stringify({memory_enabled:el.querySelector('[data-ai-memory-enabled]').checked,custom_instruction:el.querySelector('[data-ai-custom-instruction]').value.trim()||null})})
        .then(function(){st.textContent='已保存';return loadAiOverview(true);})
        .catch(function(e){st.textContent='保存失败：'+(e.message||'请重试');});
    };
    function bubble(role,text){
      var div=document.createElement('div');
      div.style.cssText='max-width:85%;padding:10px 14px;border-radius:10px;white-space:pre-wrap;word-break:break-word;'
        +(role==='user'?'align-self:flex-end;background:var(--n-color-target,#18a058);color:#fff':'align-self:flex-start;background:var(--n-color-embedded,rgba(128,128,128,.12))');
      div.textContent=text;
      el.querySelector('[data-ai-chat-messages]').appendChild(div);
      return div;
    }
    function send(){
      var input=el.querySelector('[data-ai-chat-input]');
      var text=input.value.trim();
      if(!text)return;
      input.value='';
      bubble('user',text);
      history.push({role:'user',content:text});
      var reply=bubble('assistant','…');
      var btn=el.querySelector('[data-ai-chat-send]');
      btn.disabled=true;
      if(el.querySelector('[data-ai-chat-image]').checked){
        fetch('/api/v1/user/ai/images',{method:'POST',headers:{'Content-Type':'application/json','Authorization':token()||''},body:JSON.stringify({prompt:text})})
          .then(function(r){return r.json();})
          .then(function(j){
            var d=j&&j.data;
            if(!d||!d.images||!d.images.length)throw new Error((j&&j.message)||'图片生成失败');
            reply.textContent=d.text||'';
            d.images.forEach(function(src){var img=document.createElement('img');img.src=src;img.style.cssText='max-width:100%;border-radius:8px;display:block;margin-top:8px';reply.appendChild(img);});
            history.push({role:'assistant',content:'[图片生成] '+text});
          })
          .catch(function(e){reply.textContent='图片生成失败：'+((e&&e.message)||'请重试');history.pop();})
          .then(function(){btn.disabled=false;});
        return;
      }
      var body={messages:history,stream:true};
      if(select.value)body.model=select.value;
      if(el.querySelector('[data-ai-chat-web]').checked)body.web_search=true;
      if(asstSelect.value)body.assistant_id=asstSelect.value;
      if(el.querySelector('[data-ai-chat-temporary]').checked)body.temporary=true;
      fetch('/api/v1/user/ai/chat',{method:'POST',headers:{'Content-Type':'application/json','Authorization':token()||''},body:JSON.stringify(body)})
        .then(function(r){
          if(!r.ok)return r.text().then(function(t){throw new Error(t||('请求失败（'+r.status+'）'));});
          if(!r.body||!r.body.getReader)return r.text().then(function(t){return t;});
          var reader=r.body.getReader(),decoder=new TextDecoder(),buf='',full='';
          function pump(){
            return reader.read().then(function(res){
              if(res.done)return full;
              buf+=decoder.decode(res.value,{stream:true});
              var lines=buf.split('\n');buf=lines.pop();
              lines.forEach(function(line){
                line=line.trim();
                if(line.indexOf('data:')!==0)return;
                var payload=line.slice(5).trim();
                if(payload==='[DONE]')return;
                try{
                  var j=JSON.parse(payload);
                  var delta=j.choices&&j.choices[0]&&(j.choices[0].delta||j.choices[0].message);
                  if(delta&&delta.content){full+=delta.content;reply.textContent=full;}
                }catch(e){}
              });
              return pump();
            });
          }
          return pump();
        })
        .then(function(full){
          if(typeof full==='string'&&full&&reply.textContent==='…'){
            try{var j=JSON.parse(full);full=(j.choices&&j.choices[0]&&j.choices[0].message&&j.choices[0].message.content)||full;}catch(e){}
            reply.textContent=full;
          }
          if(reply.textContent==='…')reply.textContent='（无回复内容）';
          history.push({role:'assistant',content:reply.textContent});
        })
        .catch(function(e){reply.textContent='发送失败：'+((e&&e.message)||'请重试');history.pop();})
        .then(function(){btn.disabled=false;});
    }
    el.querySelector('[data-ai-chat-send]').onclick=send;
    el.querySelector('[data-ai-chat-input]').addEventListener('keydown',function(e){
      if(e.key==='Enter'&&!e.shiftKey){e.preventDefault();send();}
    });
    return el;
  }
  function buildAiPage(key){
    switch(key){
      case 'ai-chat': return buildAiChat();
      case 'ai-models': return buildAiModels();
      case 'ai-keys': return buildAiKeys();
      case 'ai-usage': return buildAiUsage();
      case 'ai-redeem': return buildAiRedeem();
      case 'ai-stats': return buildAiStats();
      default: return buildAiOverview();
    }
  }

  // ---- 小型商店：购买订阅（/dashboard#/plan） ----
  // 全部可购商品来自 /api/v1/user/plan/fetch（后端 show+sell 且容量充足）；
  // 购买先用余额支付，余额不足自动引导充值补差额，充值成功后自动回商店继续完成购买。
  var STORE_PERIODS=[
    {key:'monthly',label:'月付',field:'month_price'},
    {key:'quarterly',label:'季付',field:'quarter_price'},
    {key:'half_yearly',label:'半年付',field:'half_year_price'},
    {key:'yearly',label:'年付',field:'year_price'},
    {key:'two_yearly',label:'两年付',field:'two_year_price'},
    {key:'three_yearly',label:'三年付',field:'three_year_price'},
    {key:'onetime',label:'一次性',field:'onetime_price'}
  ];
  var STORE_CATS={vpn:'VPN单项',ai:'AI单项',combo:'组合套餐',ai_addon:'AI超额包',traffic_addon:'流量超额包'};
  function storePending(){
    try{return JSON.parse(localStorage.getItem('bh-pending-purchase')||'null');}catch(e){return null;}
  }
  function storeSetPending(p){
    try{if(p)localStorage.setItem('bh-pending-purchase',JSON.stringify(p));else localStorage.removeItem('bh-pending-purchase');}catch(e){}
  }
  function maybeReturnToStore(){
    // 充值成功后自动回商店继续完成购买：仅当商店留了待完成订单时
    if(!storePending())return;
    try{sessionStorage.setItem('bh-autoresume','1');}catch(e){}
    try{localStorage.removeItem('bh-recharge-prefill');}catch(e){}
    setTimeout(function(){activate('plan',true);},1200);
  }
  function storePrice(plan,periodKey){
    var f=null;
    STORE_PERIODS.forEach(function(p){if(p.key===periodKey)f=p.field;});
    if(!f)return null;
    var v=plan[f];
    if(v===null||v===undefined||v==='')return null;
    var n=Math.round(+v);
    return n>0?n:null;
  }
  function storePeriods(plan){
    return STORE_PERIODS.filter(function(p){return storePrice(plan,p.key)!==null;});
  }
  function storeCatLabel(plan){
    return STORE_CATS[plan.product_type]||'其他产品';
  }
  function storeSpecs(plan){
    var lines=[];
    if(plan.transfer_enable>0)lines.push('流量 '+plan.transfer_enable+'GB/月');
    if(plan.ai_quota_cents>0)lines.push('AI额度 ¥'+(plan.ai_quota_cents/100).toFixed(2)+'/月');
    if(plan.device_limit!==null&&plan.device_limit!==undefined)lines.push('设备 '+plan.device_limit+' 台'); else lines.push('设备不限');
    if(plan.ai_key_limit!==null&&plan.ai_key_limit!==undefined)lines.push('密钥 '+plan.ai_key_limit+' 个');
    if(plan.ai_concurrency!==null&&plan.ai_concurrency!==undefined)lines.push('并发 '+plan.ai_concurrency);
    if(plan.ai_rpm!==null&&plan.ai_rpm!==undefined)lines.push('RPM '+plan.ai_rpm);
    if(plan.addon_traffic_gb>0)lines.push('加流量 '+plan.addon_traffic_gb+'GB（保留到次月底）');
    if(plan.speed_limit!==null&&plan.speed_limit!==undefined)lines.push('限速 '+plan.speed_limit+'Mbps'); else lines.push('不限速');
    if(plan.content&&plan.content!==plan.name)lines.push(plan.content);
    return lines;
  }
  function buildStore(){
    var el=document.createElement('div');
    el.setAttribute('data-bh-embed','plan');
    el.className='bh-page';
    el.innerHTML=styleBlock(primaryColor())
      +'<style>.bh-grid2{display:grid;grid-template-columns:repeat(auto-fill,minmax(260px,1fr));gap:16px}.bh-card2{background:var(--n-color,#fff);border:1px solid var(--n-border-color,#e5e7eb);border-radius:8px;padding:16px;display:flex;flex-direction:column;gap:8px}.bh-price{font-size:22px;font-weight:700}.bh-spec{color:var(--n-text-color-2,#555);font-size:13px;line-height:1.7;margin:0}.bh-tabs{display:flex;gap:8px;flex-wrap:wrap;margin-bottom:16px}.bh-tab{padding:6px 14px;border:1px solid var(--n-border-color,#d9d9d9);border-radius:20px;cursor:pointer;font-size:13px}.bh-tab.on{border-color:'+primaryColor()+';color:'+primaryColor()+';font-weight:600}.bh-period{padding:2px 8px;border:1px solid var(--n-border-color,#d9d9d9);border-radius:4px;cursor:pointer;font-size:12px;background:transparent;color:inherit}.bh-period.on{border-color:'+primaryColor()+';color:'+primaryColor()+';font-weight:600}.bh-pending{margin-bottom:16px;padding:12px 14px;border:1px solid #d97706;border-radius:6px;background:rgba(217,119,6,.06)}</style>'
      +'<div class="bh-wrap"><h2 class="bh-title">购买订阅</h2>'
      +'<div class="bh-notice"></div>'
      +'<div data-store-pending></div>'
      +'<div class="bh-card"><div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px">'
      +'<div><p class="bh-label">当前余额</p><div style="font-size:22px;font-weight:600" data-store-balance>…</div></div>'
      +'<span><button class="bh-btn" data-store-refresh style="min-width:80px;margin-right:8px">刷新</button><button class="bh-btn" data-store-gorecharge style="min-width:96px">去充值</button></span></div>'
      +'<p class="bh-label" style="margin:16px 0 0">购买先用余额支付；余额不足时自动引导充值补差额，充值成功后回到本页自动完成购买，无需重新选商品。</p></div>'
      +'<div class="bh-tabs" data-store-tabs></div>'
      +'<div class="bh-grid2" data-store-grid><div class="bh-empty">商品加载中…</div></div></div>';
    if(!token()){el.querySelector('[data-store-grid]').innerHTML='<div class="bh-empty">请先登录</div>';return el;}
    var plans=[],userInfo=null,balanceCents=0,category='全部',selPeriod={},serverPending=[],buying=false;
    function selPeriodOf(plan){
      var avail=storePeriods(plan);
      if(!avail.length)return null;
      if(selPeriod[plan.id]&&avail.some(function(p){return p.key===selPeriod[plan.id];}))return selPeriod[plan.id];
      var monthly=avail.filter(function(p){return p.key==='monthly';})[0];
      return monthly?monthly.key:avail[0].key;
    }
    function renderBalance(){
      el.querySelector('[data-store-balance]').textContent=yuan(balanceCents);
    }
    function renderTabs(){
      var cats=['全部'];
      plans.forEach(function(p){var c=storeCatLabel(p); if(cats.indexOf(c)<0)cats.push(c);});
      el.querySelector('[data-store-tabs]').innerHTML=cats.map(function(c){
        return '<span class="bh-tab'+(c===category?' on':'')+'" data-cat="'+esc(c)+'">'+esc(c)+'</span>';
      }).join('');
      el.querySelectorAll('[data-cat]').forEach(function(t){
        t.onclick=function(){category=t.getAttribute('data-cat');renderTabs();renderGrid();};
      });
    }
    function renderGrid(){
      var list=plans.filter(function(p){return category==='全部'||storeCatLabel(p)===category;});
      if(!list.length){el.querySelector('[data-store-grid]').innerHTML='<div class="bh-empty">该分类下暂无可购商品</div>';return;}
      el.querySelector('[data-store-grid]').innerHTML=list.map(function(p){
        var avail=storePeriods(p);
        var pk=selPeriodOf(p);
        var price=pk?storePrice(p,pk):null;
        var isCurrent=userInfo&&userInfo.plan_id===p.id;
        var periodBtns=avail.map(function(per){
          return '<button class="bh-period'+(per.key===pk?' on':'')+'" data-plan="'+p.id+'" data-period="'+per.key+'">'+esc(per.label)+' ¥'+(storePrice(p,per.key)/100).toFixed(2)+'</button>';
        }).join(' ');
        var specs=storeSpecs(p).map(function(s){return '<p class="bh-spec">'+esc(s)+'</p>';}).join('');
        var buyLabel=pk==='onetime'?'购买':'订阅';
        var periodLabel='';
        if(pk&&pk!=='onetime'){
          STORE_PERIODS.forEach(function(x){if(x.key===pk)periodLabel=x.label;});
        }
        return '<div class="bh-card2"><div style="display:flex;justify-content:space-between;align-items:flex-start;gap:8px">'
          +'<div style="font-size:16px;font-weight:600">'+esc(p.name)+'</div>'
          +'<span class="bh-tag">'+esc(storeCatLabel(p))+'</span></div>'
          +(isCurrent?'<div><span class="bh-tag bh-tag-paid">当前套餐'+(userInfo.expired_at?' · 到期 '+fmtTime(userInfo.expired_at):'')+'</span></div>':'')
          +'<div><span class="bh-price">'+(price===null?'-':yuan(price))+'</span>'
          +(periodLabel?'<span class="bh-label"> / '+esc(periodLabel)+'</span>':'')+'</div>'
          +'<div>'+periodBtns+'</div>'
          +specs
          +'<button class="bh-btn bh-btn-primary" style="margin-top:auto" data-buy="'+p.id+'">'+buyLabel+'</button></div>';
      }).join('');
      el.querySelectorAll('[data-period]').forEach(function(b){
        b.onclick=function(){
          selPeriod[+b.getAttribute('data-plan')]=b.getAttribute('data-period');
          renderGrid();
        };
      });
      el.querySelectorAll('[data-buy]').forEach(function(b){
        b.onclick=function(){
          var p=null;
          plans.forEach(function(x){if(x.id===+b.getAttribute('data-buy'))p=x;});
          if(p)buyPlan(p);
        };
      });
    }
    function renderPending(){
      var box=el.querySelector('[data-store-pending]');
      var items=[];
      var lp=storePending();
      if(lp)items.push({trade_no:lp.trade_no,plan_name:lp.plan_name,amount:lp.shortfall_cents,shortfall:lp.shortfall_cents});
      serverPending.forEach(function(o){
        if(items.some(function(i){return i.trade_no===o.trade_no;}))return;
        items.push({trade_no:o.trade_no,plan_name:(o.plan&&o.plan.name)||('订单 '+o.trade_no),amount:o.total_amount,shortfall:o.total_amount,plan_id:o.plan_id});
      });
      if(!items.length){box.innerHTML='';return;}
      box.innerHTML=items.map(function(it){
        return '<div class="bh-pending"><strong>待完成购买：'+esc(it.plan_name)+'（订单 '+esc(it.trade_no)+'）</strong>'
          +'<span class="bh-label"> 待付 '+(it.amount==null?'-':yuan(it.amount))+'</span>'
          +'<div style="margin-top:8px"><button class="bh-btn" data-resume="'+esc(it.trade_no)+'" style="margin-right:8px">继续完成购买</button>'
          +'<button class="bh-btn" data-topup="'+esc(it.trade_no)+'" data-amount="'+(it.shortfall||0)+'" data-name="'+esc(it.plan_name)+'" style="margin-right:8px">去充值补差额 '+(it.shortfall==null?'-':yuan(it.shortfall))+'</button>'
          +'<button class="bh-btn" data-cancel-order="'+esc(it.trade_no)+'">取消订单</button></div></div>';
      }).join('');
      box.querySelectorAll('[data-resume]').forEach(function(b){
        b.onclick=function(){resumePurchase(b.getAttribute('data-resume'));};
      });
      box.querySelectorAll('[data-topup]').forEach(function(b){
        b.onclick=function(){
          var amt=+b.getAttribute('data-amount');
          if(!(amt>0)){alert('该订单无需补差额，可直接点“继续完成购买”。');return;}
          try{localStorage.setItem('bh-recharge-prefill',JSON.stringify({amount_cents:amt,note:'为完成购买「'+b.getAttribute('data-name')+'」补差额'}));}catch(e){}
          activate('recharge',true);
        };
      });
      box.querySelectorAll('[data-cancel-order]').forEach(function(b){
        b.onclick=function(){
          if(!confirm('确定取消该订单？已扣的余额将退回账户。'))return;
          api('/api/v1/user/order/cancel',{method:'POST',body:JSON.stringify({trade_no:b.getAttribute('data-cancel-order')})})
            .then(function(){storeSetPending(null);notice(el,'订单已取消。');loadAll();})
            .catch(function(e){alert((e&&e.message)||'取消失败');});
        };
      });
    }
    function checkoutTrade(tradeNo,plan){
      return api('/api/v1/user/order/checkout',{method:'POST',body:JSON.stringify({trade_no:tradeNo,method:0})})
        .then(function(r){
          if(r&&r.type===-1){
            storeSetPending(null);
            invalidateAccountCache(); // 余额/额度已变：AI总览等页下次加载不再用旧缓存
            notice(el,'购买成功，已生效：'+(plan?plan.name:tradeNo)+'。');
            return loadAll();
          }
          if(r&&r.type===2){
            var shortfall=(r.data&&r.data.shortfall)||0;
            var pend={trade_no:tradeNo,plan_id:plan?plan.id:null,plan_name:plan?plan.name:'',price_cents:plan?(storePrice(plan,selPeriodOf(plan))||0):0,shortfall_cents:shortfall,created_at:Date.now()};
            storeSetPending(pend);
            renderPending();
            notice(el,'余额不足，还差 '+yuan(shortfall)+'，请点“去充值补差额”，充值成功后将自动返回本页完成购买。');
            return 'shortfall';
          }
          throw new Error((r&&r.message)||'支付失败，请重试');
        });
    }
    function resumePurchase(tradeNo){
      if(buying)return;
      buying=true;
      notice(el,'正在用余额完成购买…');
      var plan=null;
      var lp=storePending();
      if(lp&&lp.plan_id)plans.forEach(function(x){if(x.id===lp.plan_id)plan=x;});
      checkoutTrade(tradeNo,plan).catch(function(e){
        alert((e&&e.message)||'完成购买失败');
      }).finally(function(){buying=false;});
    }
    function buyPlan(plan){
      if(buying)return;
      var pk=selPeriodOf(plan);
      if(!pk){alert('该商品暂无可购周期');return;}
      buying=true;
      notice(el,'正在下单：'+plan.name+'…');
      api('/api/v1/user/order/save',{method:'POST',body:JSON.stringify({plan_id:plan.id,period:pk})})
        .then(function(r){
          var tradeNo=(typeof r.data==='string'?r.data:(r.data&&r.data.trade_no));
          if(!tradeNo)throw new Error('下单失败：未返回订单号');
          return checkoutTrade(tradeNo,plan);
        })
        .catch(function(e){
          alert((e&&e.message)||'购买失败');
          loadAll();
        })
        .finally(function(){buying=false;});
    }
    el.querySelector('[data-store-refresh]').onclick=function(){loadAll();};
    el.querySelector('[data-store-gorecharge]').onclick=function(){activate('recharge',true);};
    function loadAll(){
      // 与我的充值同一套到账同步：先补记待支付充值单，再拉商品/余额/待完成订单
      return syncPendingRecharges().then(function(){
        return Promise.all([
          api('/api/v1/user/plan/fetch'),
          api('/api/v1/user/info'),
          api('/api/v1/user/balance/info'),
          api('/api/v1/user/order/fetch?status=0').catch(function(){return null;})
        ]);
      }).then(function(rs){
        plans=((rs[0]&&rs[0].data)||[]);
        userInfo=(rs[1]&&rs[1].data)||null;
        balanceCents=(rs[2]&&rs[2].data&&rs[2].data.balance)||0;
        serverPending=((rs[3]&&rs[3].data)||[]).filter(function(o){return o.status===0;});
        renderBalance(); renderTabs(); renderGrid(); renderPending();
        var auto=false;
        try{auto=sessionStorage.getItem('bh-autoresume')==='1';sessionStorage.removeItem('bh-autoresume');}catch(e){}
        var lp=storePending();
        if(auto&&lp){
          notice(el,'充值成功，正在用余额完成购买：'+lp.plan_name+'…');
          resumePurchase(lp.trade_no);
        }else if(storePending()||serverPending.length){
          // 有待完成购买时启动统一到账轮询：充值到账后余额刷新，够付即自动续买
          startArrivalPoll(function(){
            notice(el,'充值成功，余额已更新。');
            loadAll().then(function(){
              var lp2=storePending();
              if(lp2&&balanceCents>=(lp2.shortfall_cents||0)){ resumePurchase(lp2.trade_no); }
            });
          });
        }
      }).catch(function(e){
        el.querySelector('[data-store-grid]').innerHTML='<div class="bh-empty">商品加载失败：'+esc((e&&e.message)||'请刷新重试')+'</div>';
      });
    }
    loadAll();
    return el;
  }

  function mount(){
    var area=contentArea();
    if(!area)return false;
    Array.prototype.slice.call(area.children).forEach(function(child){
      if(child===container)return;
      if(!child.hasAttribute('data-bh-hidden')){
        child.setAttribute('data-bh-hidden',child.style.display||'');
        child.style.display='none';
      }
    });
    if(container&&container.parentNode!==area)area.appendChild(container);
    return true;
  }
  function activate(page,push){
    if(!PAGES[page]||!contentArea())return false;
    if(pollTimer){clearInterval(pollTimer);pollTimer=null;}
    activePage=page; pendingPage=null;
    if(container&&container.parentNode)container.parentNode.removeChild(container);
    container=page==='recharge'?buildRecharge():(page==='balance'?buildBalance():(page==='traffic'?buildTraffic():(page==='plan'?buildStore():buildAiPage(page))));
    if(!mount()){activePage=null;return false;}
    applyActive();
    document.title=PAGES[page].label+' - '+((window.settings&&window.settings.title)||originalTitle);
    if(push){
      var u=pageUrl(page);
      if(window.location.pathname+window.location.hash!==u){
        try{window.history.pushState(null,'',u);}catch(e){}
      }
    }
    return true;
  }
  function deactivate(){
    if(pollTimer){clearInterval(pollTimer);pollTimer=null;}
    if(!activePage&&!container)return;
    activePage=null;
    if(container&&container.parentNode)container.parentNode.removeChild(container);
    container=null;
    document.querySelectorAll('[data-bh-hidden]').forEach(function(el){
      el.style.display=el.getAttribute('data-bh-hidden')||'';
      el.removeAttribute('data-bh-hidden');
    });
    document.title=originalTitle;
    applyActive();
  }
  // 链接归一：SPA 是 hash 路由（base "/#"），RouterLink 的 href 是裸 "#/xxx"，
  // router.push 也是相对 pushState("#/xxx")。注入页地址已统一为 /dashboard#/xxx
  // 形态，pathname 恒为 /dashboard，原生导航相对 push 不会再拼错；此处保留
  // 归一作为旧地址（/balance#/dashboard 等）进入时的兜底。
  function normalizePathForRouter(){
    try{
      if(window.location.pathname!==BH_BASE){
        window.history.replaceState(null,'',BH_BASE);
      }
    }catch(e){}
  }
  document.addEventListener('click',function(event){
    var t=event.target;
    if(!t||!t.closest)return;
    // 原生 RouterLink（面包屑、详情页“查看订单”等 <a href="#/xxx">）：不在
    // /dashboard 路径下时转成绝对地址 /dashboard#/xxx 再整页打开；菜单项
    // 由下面的菜单逻辑接管（不经过这里，避免重复跳转）
    var anchor=t.closest('a[href^="#/"]');
    if(anchor&&!anchor.closest('.n-menu-item-content')&&window.location.pathname!==BH_BASE){
      event.preventDefault(); event.stopPropagation();
      window.location.assign(BH_BASE+anchor.getAttribute('href'));
      return;
    }
    // 头像下拉“个人中心/登出”也是 router.push：先卸掉注入页再归一路径，
    // 否则注入页仍盖着 SPA 内容、地址栏也可能被 schedule() 纠回；其他下拉
    // （如语言切换）不导航，不动地址栏
    var dropOpt=t.closest('.n-dropdown-option');
    if(dropOpt){
      var dt=(dropOpt.textContent||'');
      if(dt.indexOf('个人中心')>-1||dt.indexOf('登出')>-1||dt.indexOf('退出')>-1){
        if(activePage)deactivate();
        normalizePathForRouter();
      }
      return;
    }
    var content=t.closest('.n-menu-item-content');
    if(!content)return;
    var kind=content.getAttribute('data-bh-menu');
    if(kind==='item'){
      event.preventDefault(); event.stopPropagation();
      if(activate(content.getAttribute('data-bh-page'),true)){
        var mask=document.querySelector('.n-drawer-mask');
        if(mask&&window.innerWidth<1024)mask.click();
      }
      return;
    }
    // 原生菜单：购买订阅走注入商店（与直接打开 /dashboard#/plan 一致），不要进原生套餐页
    var label=(content.textContent||'').trim();
    if(label.indexOf('购买订阅')>-1||label.indexOf('Purchase Subscription')>-1||label==='Plan'){
      event.preventDefault(); event.stopPropagation();
      if(!activate('plan',true))window.location.assign(BH_BASE+'#/plan');
      var mask2=document.querySelector('.n-drawer-mask');
      if(mask2&&window.innerWidth<1024)mask2.click();
      return;
    }
    normalizePathForRouter();
    if(activePage)deactivate();
  },true);
  window.addEventListener('pageshow',function(event){
    if(event.persisted){
      // 浏览器前进/后退缓存恢复时脚本不重跑，必须重新拉取最新数据；
      // 按当前地址（hash 优先）决定挂注入页还是原生页
      var page=currentPage();
      if(page)activate(page,false); else deactivate();
    }
  });
  window.addEventListener('hashchange',function(){
    // 已在 dashboard 内手动改 hash：注入页直接挂载，原生路由卸掉注入页。
    // （SPA 自行 pushState 不触发 hashchange，不与原生导航冲突。）
    var page=currentPage();
    if(page){ if(page!==activePage)activate(page,false); }
    else if(activePage)deactivate();
  });
  window.addEventListener('popstate',function(){
    // 前进/后退只看当前地址：hash 是注入页就挂注入页，是原生路由就卸掉注入页
    var page=currentPage();
    if(page)activate(page,false); else deactivate();
  });
  var scheduled=false;
  function schedule(){
    if(scheduled)return;
    scheduled=true;
    requestAnimationFrame(function(){
      scheduled=false;
      setSidebarTitle();
      ensureMenu();
      // 注入页激活期间地址栏必须保持 /dashboard#/xxx：SPA 不认 #/ai 这类
      // 路由，前进/后退到注入页时它会把 hash 重定向到 /404；发现被改写
      // 就地用 replaceState 纠回（不触发路由、不产生新历史记录）。
      // 原生导航已在点击处理里先 deactivate()，不会与这里冲突。
      // 手动改 hash 到任一注入页（#/ai、#/plan、#/recharge…）都要能激活：
      // 当前地址是注入页且与正在显示的不同，切过去；是当前页才纠回地址。
      var hashPage=currentPage();
      if(hashPage&&hashPage!==activePage&&!pendingPage){
        pendingPage=hashPage;
      }else if(activePage){
        var u=pageUrl(activePage);
        if(window.location.pathname+window.location.hash!==u){
          try{window.history.replaceState(null,'',u);}catch(e){}
        }
      }
      if(pendingPage){
        if(document.querySelector('[data-bh-menu="item"]')&&contentArea())activate(pendingPage,true);
      }else if(activePage){
        mount(); applyActive();
      }
    });
  }
  ensureMenu();
  document.addEventListener('DOMContentLoaded',schedule);
  if(window.MutationObserver){
    new MutationObserver(schedule).observe(document.documentElement,{childList:true,subtree:true});
  }
})();
</script>
</body>

</html>