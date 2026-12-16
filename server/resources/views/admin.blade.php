<!DOCTYPE html>
<html lang="en">

<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>{{ $title }}</title>
  <script>
    window.settings = {
      base_url: "/",
      title: "{{ $title }}",
      version: "{{ $version }}",
      logo: "{{ $logo }}",
      secure_path: "{{ $secure_path }}",
    };
  </script>
  @php
    $manifestPath = public_path('assets/admin/manifest.json');
    $manifest = file_exists($manifestPath) ? json_decode(file_get_contents($manifestPath), true) : null;
    $entry = is_array($manifest) ? ($manifest['index.html'] ?? null) : null;
    $scripts = [];
    $styles = [];
    $locales = [];

    if (is_array($entry)) {
      $visited = [];
      $collectAssets = function ($chunkName) use (&$collectAssets, &$manifest, &$visited, &$scripts, &$styles) {
        if (isset($visited[$chunkName]) || !isset($manifest[$chunkName]) || !is_array($manifest[$chunkName])) {
          return;
        }

        $visited[$chunkName] = true;
        $chunk = $manifest[$chunkName];

        if (!empty($chunk['css']) && is_array($chunk['css'])) {
          foreach ($chunk['css'] as $cssFile) {
            $styles[$cssFile] = $cssFile;
          }
        }

        if (!empty($chunk['imports']) && is_array($chunk['imports'])) {
          foreach ($chunk['imports'] as $import) {
            $collectAssets($import);
          }
        }

        if (!empty($chunk['isEntry']) && !empty($chunk['file'])) {
          $scripts[$chunk['file']] = $chunk['file'];
        }
      };

      $collectAssets('index.html');
    }

    foreach (glob(public_path('assets/admin/locales/*.js')) ?: [] as $localeFile) {
      $locales[] = 'locales/' . basename($localeFile);
    }
    sort($locales);
  @endphp

  @if($entry && count($scripts) > 0)
    @foreach($styles as $css)
      <link rel="stylesheet" crossorigin href="/assets/admin/{{ $css }}" />
    @endforeach
    @foreach($locales as $locale)
      <script src="/assets/admin/{{ $locale }}"></script>
    @endforeach
    @foreach($scripts as $js)
      <script type="module" crossorigin src="/assets/admin/{{ $js }}"></script>
    @endforeach
  @else
    <!-- Fallback: hardcoded paths for backward compatibility -->
    <script type="module" crossorigin src="/assets/admin/assets/index.js"></script>
    <link rel="stylesheet" crossorigin href="/assets/admin/assets/index.css" />
    <link rel="stylesheet" crossorigin href="/assets/admin/assets/vendor.css">
    <script src="/assets/admin/locales/en-US.js"></script>
    <script src="/assets/admin/locales/zh-CN.js"></script>
    <script src="/assets/admin/locales/ko-KR.js"></script>
  @endif
</head>

<body>
  <div id="root"></div>
  <!-- 上游订阅导入嵌入模板：点击左侧子菜单后克隆进框架右侧内容区（main#content），
       左侧菜单与顶部栏保留，不整页跳转。独立页仅作直达兜底。 -->
  <template id="shtong-upstream-template">
    @include('admin-upstream-subscription-content', ['secure_path' => $secure_path, 'embedded' => true, 'markup_only' => true])
  </template>
  @include('admin-upstream-subscription-content', ['secure_path' => $secure_path, 'embedded' => true, 'script_only' => true])
  <template id="shtong-balance-template">
    @include('admin-balance-content', ['secure_path' => $secure_path, 'embedded' => true, 'markup_only' => true])
  </template>
  @include('admin-balance-content', ['secure_path' => $secure_path, 'embedded' => true, 'script_only' => true])
  <template id="shtong-ai-manage-template">
    @include('admin-ai-manage-content', ['secure_path' => $secure_path, 'embedded' => true, 'markup_only' => true])
  </template>
  @include('admin-ai-manage-content', ['secure_path' => $secure_path, 'embedded' => true, 'script_only' => true])
  <template id="shtong-latency-template">
    @include('admin-latency-content', ['secure_path' => $secure_path, 'embedded' => true, 'markup_only' => true])
  </template>
  @include('admin-latency-content', ['secure_path' => $secure_path, 'embedded' => true, 'script_only' => true])
  @include('admin-manage-latency')
  @include('admin-user-groups')
  <template id="shtong-usage-template">
    @include('admin-vpn-usage-content', ['secure_path' => $secure_path, 'embedded' => true, 'markup_only' => true])
  </template>
  @include('admin-vpn-usage-content', ['secure_path' => $secure_path, 'embedded' => true, 'script_only' => true])
  <script>
    // “上游订阅导入”入口与嵌入：管理前端为编译资产、无源码，故在壳页面以 DOM 注入方式
    // 把入口挂到左侧“节点管理”子菜单（克隆同级项保持样式/缩进/hover 一致，以
    // /server/manage 链接定位、与界面语言无关），点击后拦截跳转，把导入界面渲染进
    // 框架右侧内容区 main#content 的 LayoutBody 位置，左侧菜单与顶部栏（LayoutHeader）
    // 保留，视觉与节点管理页一致。URL 使用 #/server/upstream-subscription（pushState，
    // 不触发 SPA 未知路由的 404 页）；前进/后退由 popstate 处理，刷新时先落到
    // #/server/manage 待框架挂载后再嵌入。点其他菜单离开并恢复 SPA 内容。
    (function () {
      var LABEL = '上游订阅导入';
      var HASH = '#/server/upstream-subscription';
      var embedActive = false;
      var pendingEmbed = false;
      var container = null;
      var originalTitle = document.title;

      // 刷新/直达上游 hash 时 SPA 会渲染框架外 404 页；先改落节点管理页，
      // 待框架挂载后由 MutationObserver 嵌入并恢复上游 hash。
      if (window.location.hash === HASH) {
        pendingEmbed = true;
        try { window.history.replaceState(null, '', window.location.pathname + window.location.search + '#/server/manage'); } catch (e) {}
      }

      function standaloneUrl() {
        var securePath = (window.settings && window.settings.secure_path) || '';
        return '/' + String(securePath).replace(/^\/+|\/+$/g, '') + '/upstream-subscription';
      }

      function normalizeAnchor(anchor) {
        anchor.setAttribute('href', HASH);
        anchor.removeAttribute('aria-current');
        anchor.setAttribute('data-shtong-upstream-menu', '1');
        var classes = (anchor.getAttribute('class') || '').split(/\s+/).filter(Boolean).filter(function (name) {
          return ['bg-secondary', 'text-secondary-foreground', 'shadow-sm', 'hover:bg-secondary/80'].indexOf(name) === -1;
        });
        ['hover:bg-accent', 'hover:text-accent-foreground'].forEach(function (name) {
          if (classes.indexOf(name) === -1) classes.push(name);
        });
        anchor.setAttribute('class', classes.join(' '));
        var icon = null;
        var span = null;
        Array.prototype.slice.call(anchor.childNodes).forEach(function (node) {
          if (node.nodeType === 1 && !icon && (node.tagName === 'DIV' || node.tagName.toLowerCase() === 'svg')) {
            icon = node;
            return;
          }
          if (node.nodeType === 1 && node.tagName === 'SPAN' && !span) {
            span = node;
            return;
          }
          anchor.removeChild(node);
        });
        if (span) {
          span.textContent = LABEL;
          anchor.appendChild(span);
        } else {
          anchor.appendChild(document.createTextNode(LABEL));
        }
      }

      function insertAfter(reference, node) {
        reference.parentNode.insertBefore(node, reference.nextSibling);
      }

      function ensureMenuItem() {
        try {
          document.querySelectorAll('a[href*="/server/manage"]').forEach(function (anchor) {
            if (anchor.hasAttribute('data-shtong-upstream-menu')) return;
            var item = anchor.closest('li');
            if (item && item.parentNode && anchor.closest('aside')) {
              if (item.parentNode.querySelector('[data-shtong-upstream-menu]')) return;
              var clone = item.cloneNode(true);
              var link = clone.querySelector('a');
              if (!link) return;
              normalizeAnchor(link);
              insertAfter(item, clone);
              return;
            }
            var menu = anchor.closest('[role="menu"]');
            if (menu) {
              if (menu.querySelector('[data-shtong-upstream-menu]')) return;
              var menuItem = anchor.cloneNode(true);
              normalizeAnchor(menuItem);
              insertAfter(anchor, menuItem);
            }
          });
        } catch (e) {
          // 菜单结构变化时静默跳过，不影响后台本身
        }
      }

      function findLayout() {
        var main = document.getElementById('content');
        if (!main) return null;
        var layout = main.firstElementChild;
        if (!layout || layout === container) return null;
        var header = null;
        var body = null;
        Array.prototype.slice.call(layout.children).forEach(function (child) {
          if (child === container) return;
          var cls = child.getAttribute('class') || '';
          if (!header && cls.indexOf('--header-height') !== -1) header = child;
          else if (!body && cls.indexOf('flex-1') !== -1) body = child;
        });
        if (!body) return null;
        return { main: main, layout: layout, header: header, body: body };
      }

      function applyActiveMenu() {
        document.querySelectorAll('[data-shtong-upstream-menu]').forEach(function (anchor) {
          if (embedActive) {
            if (!anchor.classList.contains('bg-secondary')) anchor.classList.add('bg-secondary');
            if (anchor.getAttribute('aria-current') !== 'page') anchor.setAttribute('aria-current', 'page');
          } else {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
            if (anchor.hasAttribute('aria-current')) anchor.removeAttribute('aria-current');
          }
        });
        if (embedActive) {
          document.querySelectorAll('aside a[href^="#/"]:not([data-shtong-upstream-menu])').forEach(function (anchor) {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
          });
        }
      }

      function mount() {
        var parts = findLayout();
        if (!parts) return false;
        if (!parts.body.hasAttribute('data-shtong-upstream-hidden')) {
          parts.body.setAttribute('data-shtong-upstream-hidden', parts.body.style.display || '');
          parts.body.style.display = 'none';
        }
        if (!container) {
          var template = document.getElementById('shtong-upstream-template');
          if (!template || !template.content) return false;
          container = document.createElement('div');
          container.setAttribute('data-shtong-upstream-embed', '1');
          container.className = 'flex-1 overflow-y-auto bg-background px-4 py-6 md:px-8';
          container.style.minHeight = '0';
          container.appendChild(template.content.cloneNode(true));
          var root = container.querySelector('.upstream-import');
          if (root && window.__shtongUpstreamInit) window.__shtongUpstreamInit(root);
        }
        if (container.parentNode !== parts.layout) {
          if (parts.header && parts.header.nextSibling) parts.layout.insertBefore(container, parts.header.nextSibling);
          else parts.layout.appendChild(container);
        }
        return true;
      }

      function activate(push) {
        if (!findLayout()) return false;
        embedActive = true;
        pendingEmbed = false;
        if (!mount()) { embedActive = false; return false; }
        applyActiveMenu();
        document.title = LABEL + ' - ' + ((window.settings && window.settings.title) || originalTitle);
        if (push && window.location.hash !== HASH) {
          try { window.history.pushState(null, '', window.location.pathname + window.location.search + HASH); } catch (e) {}
        }
        return true;
      }

      function deactivate() {
        if (!embedActive && !container) return;
        embedActive = false;
        if (container && container.parentNode) container.parentNode.removeChild(container);
        container = null; // 丢弃 DOM，订阅链接不残留
        document.querySelectorAll('[data-shtong-upstream-hidden]').forEach(function (el) {
          el.style.display = el.getAttribute('data-shtong-upstream-hidden') || '';
          el.removeAttribute('data-shtong-upstream-hidden');
        });
        document.title = originalTitle;
        applyActiveMenu();
      }

      function closeMobileDrawer() {
        var toggle = document.querySelector('button[aria-controls="sidebar-menu"][aria-expanded="true"]');
        if (toggle && window.innerWidth < 768) toggle.click();
      }

      document.addEventListener('click', function (event) {
        var anchor = event.target && event.target.closest ? event.target.closest('a') : null;
        if (!anchor) return;
        if (anchor.hasAttribute('data-shtong-upstream-menu')) {
          event.preventDefault();
          event.stopPropagation();
          var inDropdown = !!anchor.closest('[role="menu"]');
          if (!activate(true)) {
            window.location.href = standaloneUrl(); // 框架未挂载时兜底独立页
            return;
          }
          closeMobileDrawer();
          if (inDropdown) {
            document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
          }
          return;
        }
        if (embedActive && anchor.closest('aside') && (anchor.getAttribute('href') || '').indexOf('#/') === 0) {
          deactivate(); // 点其他菜单：恢复 SPA 内容，随后由 SPA 正常导航
        }
      }, true);

      window.addEventListener('popstate', function (event) {
        if (window.location.hash === HASH) {
          if (findLayout()) {
            event.stopImmediatePropagation(); // 阻止 SPA 把未知路由渲染成框架外 404
            activate(false);
          } else {
            pendingEmbed = true;
            window.location.hash = '#/server/manage';
          }
        } else {
          deactivate();
        }
      });

      window.addEventListener('hashchange', function (event) {
        if (window.location.hash === HASH) {
          if (findLayout()) {
            event.stopImmediatePropagation();
            activate(false);
          } else if (!pendingEmbed) {
            pendingEmbed = true;
            window.location.hash = '#/server/manage';
          }
        } else if (window.location.hash.indexOf('#/sign-in') === 0) {
          pendingEmbed = false;
          deactivate();
        } else {
          deactivate();
        }
      });

      var scheduled = false;
      function schedule() {
        if (scheduled) return;
        scheduled = true;
        requestAnimationFrame(function () {
          scheduled = false;
          ensureMenuItem();
          if (pendingEmbed) {
            if (window.location.hash.indexOf('#/sign-in') === 0) {
              pendingEmbed = false;
            } else if (document.querySelector('aside') && findLayout()) {
              activate(true);
            }
          } else if (embedActive) {
            mount(); // SPA 重渲染后补挂同一容器，不重复挂载
            applyActiveMenu();
          }
        });
      }

      ensureMenuItem();
      document.addEventListener('DOMContentLoaded', schedule);
      if (window.MutationObserver) {
        new MutationObserver(schedule).observe(document.documentElement, { childList: true, subtree: true });
      }
    })();
  </script>

  <script>
    // “余额管理”入口与嵌入：挂到左侧“订阅管理”子菜单（克隆“订单管理”同级项，
    // 以 /finance/order 链接定位），点击后渲染进框架右侧内容区 main#content，
    // 左侧菜单与顶部栏保留。URL 使用 #/finance/balance（pushState）；
    // 刷新时先落到 #/finance/order 待框架挂载后再嵌入。点其他菜单离开并恢复。
    (function () {
      var LABEL = '余额管理';
      var HASH = '#/finance/balance';
      var embedActive = false;
      var pendingEmbed = false;
      var container = null;
      var originalTitle = document.title;
      if (window.location.hash === HASH) {
        pendingEmbed = true;
        try { window.history.replaceState(null, '', window.location.pathname + window.location.search + '#/finance/order'); } catch (e) {}
      }
      function standaloneUrl() {
        var securePath = (window.settings && window.settings.secure_path) || '';
        return '/' + String(securePath).replace(/^\/+|\/+$/g, '') + '/balance-management';
      }
      function normalizeAnchor(anchor) {
        anchor.setAttribute('href', HASH);
        anchor.removeAttribute('aria-current');
        anchor.setAttribute('data-shtong-balance-menu', '1');
        var classes = (anchor.getAttribute('class') || '').split(/\s+/).filter(Boolean).filter(function (name) {
          return ['bg-secondary', 'text-secondary-foreground', 'shadow-sm', 'hover:bg-secondary/80'].indexOf(name) === -1;
        });
        ['hover:bg-accent', 'hover:text-accent-foreground'].forEach(function (name) {
          if (classes.indexOf(name) === -1) classes.push(name);
        });
        anchor.setAttribute('class', classes.join(' '));
        var icon = null;
        var span = null;
        Array.prototype.slice.call(anchor.childNodes).forEach(function (node) {
          if (node.nodeType === 1 && !icon && (node.tagName === 'DIV' || node.tagName.toLowerCase() === 'svg')) { icon = node; return; }
          if (node.nodeType === 1 && node.tagName === 'SPAN' && !span) { span = node; return; }
          anchor.removeChild(node);
        });
        if (span) { span.textContent = LABEL; anchor.appendChild(span); }
        else { anchor.appendChild(document.createTextNode(LABEL)); }
      }
      function insertAfter(reference, node) { reference.parentNode.insertBefore(node, reference.nextSibling); }
      function ensureMenuItem() {
        try {
          document.querySelectorAll('a[href*="/finance/order"]').forEach(function (anchor) {
            if (anchor.hasAttribute('data-shtong-balance-menu')) return;
            var item = anchor.closest('li');
            if (item && item.parentNode && anchor.closest('aside')) {
              if (item.parentNode.querySelector('[data-shtong-balance-menu]')) return;
              var clone = item.cloneNode(true);
              var link = clone.querySelector('a');
              if (!link) return;
              normalizeAnchor(link);
              insertAfter(item, clone);
              return;
            }
            var menu = anchor.closest('[role="menu"]');
            if (menu) {
              if (menu.querySelector('[data-shtong-balance-menu]')) return;
              var menuItem = anchor.cloneNode(true);
              normalizeAnchor(menuItem);
              insertAfter(anchor, menuItem);
            }
          });
        } catch (e) {}
      }
      function findLayout() {
        var main = document.getElementById('content');
        if (!main) return null;
        var layout = main.firstElementChild;
        if (!layout || layout === container) return null;
        var header = null;
        var body = null;
        Array.prototype.slice.call(layout.children).forEach(function (child) {
          if (child === container) return;
          var cls = child.getAttribute('class') || '';
          if (!header && cls.indexOf('--header-height') !== -1) header = child;
          else if (!body && cls.indexOf('flex-1') !== -1) body = child;
        });
        if (!body) return null;
        return { main: main, layout: layout, header: header, body: body };
      }
      function applyActiveMenu() {
        document.querySelectorAll('[data-shtong-balance-menu]').forEach(function (anchor) {
          if (embedActive) {
            if (!anchor.classList.contains('bg-secondary')) anchor.classList.add('bg-secondary');
            if (anchor.getAttribute('aria-current') !== 'page') anchor.setAttribute('aria-current', 'page');
          } else {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
            if (anchor.hasAttribute('aria-current')) anchor.removeAttribute('aria-current');
          }
        });
        if (embedActive) {
          document.querySelectorAll('aside a[href^="#/"]:not([data-shtong-balance-menu])').forEach(function (anchor) {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
          });
        }
      }
      function mount() {
        var parts = findLayout();
        if (!parts) return false;
        if (!parts.body.hasAttribute('data-shtong-balance-hidden')) {
          parts.body.setAttribute('data-shtong-balance-hidden', parts.body.style.display || '');
          parts.body.style.display = 'none';
        }
        if (!container) {
          var template = document.getElementById('shtong-balance-template');
          if (!template || !template.content) return false;
          container = document.createElement('div');
          container.setAttribute('data-shtong-balance-embed', '1');
          container.className = 'flex-1 overflow-y-auto bg-background px-4 py-6 md:px-8';
          container.style.minHeight = '0';
          container.appendChild(template.content.cloneNode(true));
          var root = container.querySelector('.balance-admin');
          if (root && window.__shtongBalanceInit) window.__shtongBalanceInit(root);
        }
        if (container.parentNode !== parts.layout) {
          if (parts.header && parts.header.nextSibling) parts.layout.insertBefore(container, parts.header.nextSibling);
          else parts.layout.appendChild(container);
        }
        return true;
      }
      function activate(push) {
        if (!findLayout()) return false;
        embedActive = true;
        pendingEmbed = false;
        if (!mount()) { embedActive = false; return false; }
        applyActiveMenu();
        document.title = LABEL + ' - ' + ((window.settings && window.settings.title) || originalTitle);
        if (push && window.location.hash !== HASH) {
          try { window.history.pushState(null, '', window.location.pathname + window.location.search + HASH); } catch (e) {}
        }
        return true;
      }
      function deactivate() {
        if (!embedActive && !container) return;
        embedActive = false;
        if (container && container.parentNode) container.parentNode.removeChild(container);
        container = null;
        document.querySelectorAll('[data-shtong-balance-hidden]').forEach(function (el) {
          el.style.display = el.getAttribute('data-shtong-balance-hidden') || '';
          el.removeAttribute('data-shtong-balance-hidden');
        });
        document.title = originalTitle;
        applyActiveMenu();
      }
      function closeMobileDrawer() {
        var toggle = document.querySelector('button[aria-controls="sidebar-menu"][aria-expanded="true"]');
        if (toggle && window.innerWidth < 768) toggle.click();
      }
      document.addEventListener('click', function (event) {
        var anchor = event.target && event.target.closest ? event.target.closest('a') : null;
        if (!anchor) return;
        if (anchor.hasAttribute('data-shtong-balance-menu')) {
          event.preventDefault();
          event.stopPropagation();
          var inDropdown = !!anchor.closest('[role="menu"]');
          if (!activate(true)) { window.location.href = standaloneUrl(); return; }
          closeMobileDrawer();
          if (inDropdown) document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
          return;
        }
        if (embedActive && anchor.closest('aside') && (anchor.getAttribute('href') || '').indexOf('#/') === 0) {
          deactivate();
        }
      }, true);
      window.addEventListener('popstate', function (event) {
        if (window.location.hash === HASH) {
          if (findLayout()) { event.stopImmediatePropagation(); activate(false); }
          else { pendingEmbed = true; window.location.hash = '#/finance/order'; }
        } else { deactivate(); }
      });
      window.addEventListener('hashchange', function (event) {
        if (window.location.hash === HASH) {
          if (findLayout()) { event.stopImmediatePropagation(); activate(false); }
          else if (!pendingEmbed) { pendingEmbed = true; window.location.hash = '#/finance/order'; }
        } else if (window.location.hash.indexOf('#/sign-in') === 0) {
          pendingEmbed = false; deactivate();
        } else { deactivate(); }
      });
      var scheduled = false;
      function schedule() {
        if (scheduled) return;
        scheduled = true;
        requestAnimationFrame(function () {
          scheduled = false;
          ensureMenuItem();
          if (pendingEmbed) {
            if (window.location.hash.indexOf('#/sign-in') === 0) { pendingEmbed = false; }
            else if (document.querySelector('aside') && findLayout()) { activate(true); }
          } else if (embedActive) { mount(); applyActiveMenu(); }
        });
      }
      ensureMenuItem();
      document.addEventListener('DOMContentLoaded', schedule);
      if (window.MutationObserver) {
        new MutationObserver(schedule).observe(document.documentElement, { childList: true, subtree: true });
      }
    })();
  </script>

  <script>
    // “AI管理”一级分组与嵌入：管理前端为编译资产、无源码，故在壳页面以 DOM 注入方式
    // 在左侧“节点管理”分组之后新增一级分组“AI管理”（克隆节点管理分组保持样式/缩进/
    // hover 一致，展开/收起由本脚本自行控制），其下 9 个子菜单各对应一个 AI 管理区块，
    // 点击后拦截跳转，把管理界面渲染进框架右侧内容区 main#content 的 LayoutBody 位置，
    // 左侧菜单与顶部栏（LayoutHeader）保留。URL 使用 #/ai/<section>（pushState，
    // 不触发 SPA 未知路由的 404 页）；前进/后退由 popstate 处理，刷新时先落到
    // #/server/manage 待框架挂载后再嵌入。点其他菜单离开并恢复 SPA 内容。
    // 原“订阅管理”下的“AI系统配置”入口已移除，改为本分组下的子菜单，避免双入口。
    (function () {
      var LABEL = 'AI管理';
      var FALLBACK_HASH = '#/server/manage';
      var SECTIONS = [
        { key: 'channels', label: 'AI渠道管理' },
        { key: 'models', label: 'AI模型目录' },
        { key: 'apps', label: '应用推荐管理' },
        { key: 'keys', label: 'AI虚拟密钥' },
        { key: 'quotas', label: 'AI用户额度' },
        { key: 'logs', label: 'AI消费日志' },
        { key: 'stats', label: 'AI统计' },
        { key: 'redeem', label: 'AI兑换码' },
        { key: 'config', label: 'AI系统配置' },
      ];
      var embedActive = false;
      var activeSection = null;
      var pendingSection = null;
      var container = null;
      var groupExpanded = false;
      var originalTitle = document.title;

      function hashFor(key) { return '#/ai/' + key; }
      function sectionFromHash() {
        var h = window.location.hash || '';
        for (var i = 0; i < SECTIONS.length; i++) {
          if (h === hashFor(SECTIONS[i].key)) return SECTIONS[i].key;
        }
        return null;
      }
      function labelFor(key) {
        for (var i = 0; i < SECTIONS.length; i++) {
          if (SECTIONS[i].key === key) return SECTIONS[i].label;
        }
        return LABEL;
      }

      // 刷新/直达 AI hash 时 SPA 会渲染框架外 404 页；先改落节点管理页，
      // 待框架挂载后由 MutationObserver 嵌入并恢复 AI hash。
      if (sectionFromHash()) {
        pendingSection = sectionFromHash();
        groupExpanded = true;
        try { window.history.replaceState(null, '', window.location.pathname + window.location.search + FALLBACK_HASH); } catch (e) {}
      }

      function standaloneUrl() {
        var securePath = (window.settings && window.settings.secure_path) || '';
        return '/' + String(securePath).replace(/^\/+|\/+$/g, '') + '/ai-management';
      }

      function findNodeGroupRoot() {
        var anchors = document.querySelectorAll('a[href*="/server/manage"]');
        for (var i = 0; i < anchors.length; i++) {
          var anchor = anchors[i];
          if (!anchor.closest('aside')) continue;
          var node = anchor;
          while (node && node.parentNode) {
            var parent = node.parentNode;
            if (parent && parent.tagName === 'NAV') return node;
            node = parent;
          }
        }
        return null;
      }

      function applyGroupState(group) {
        if (!group) return;
        var state = groupExpanded ? 'open' : 'closed';
        group.setAttribute('data-state', state);
        var trigger = group.querySelector('[data-shtong-ai-group-toggle]');
        if (trigger) {
          trigger.setAttribute('data-state', state);
          trigger.setAttribute('aria-expanded', groupExpanded ? 'true' : 'false');
        }
        var list = group.querySelector('ul');
        if (list) {
          list.setAttribute('data-state', state);
          list.removeAttribute('hidden');
          list.style.display = groupExpanded ? '' : 'none';
        }
      }

      // 编译版侧栏的菜单标题是裸文本节点（Ylt 直接返回翻译字符串，未包 <span>）：
      // 链接子节点为 [div.mr-2 图标, 文本标题, div.ml-2 徽标?]，组按钮子节点为
      // [div.mr-2 图标, 文本标题, div.ml-2 徽标?, span.ml-auto 箭头]。旧代码只找 <span>
      // 改标题，结果组标题永远改不掉（只找到 ml-auto 箭头，被过滤），子菜单则把新
      // 文字追加在原文字后面（样板取自分组第一子项“服务器管理”，遂成“服务器管理AI…”）。
      // 故直接替换第一个非空文本节点；找不到时才追加。
      function setLabelText(el, label) {
        var nodes = el.childNodes;
        for (var i = 0; i < nodes.length; i++) {
          if (nodes[i].nodeType === 3 && nodes[i].nodeValue && nodes[i].nodeValue.trim() !== '') {
            nodes[i].nodeValue = label;
            return true;
          }
        }
        el.appendChild(document.createTextNode(label));
        return false;
      }

      function normalizeSubLink(link, section) {
        link.setAttribute('href', hashFor(section.key));
        link.removeAttribute('aria-current');
        link.setAttribute('data-shtong-ai-manage-menu', '1');
        link.setAttribute('data-ai-section', section.key);
        var classes = (link.getAttribute('class') || '').split(/\s+/).filter(Boolean).filter(function (name) {
          return ['bg-secondary', 'text-secondary-foreground', 'shadow-sm', 'hover:bg-secondary/80'].indexOf(name) === -1;
        });
        ['hover:bg-accent', 'hover:text-accent-foreground'].forEach(function (name) {
          if (classes.indexOf(name) === -1) classes.push(name);
        });
        link.setAttribute('class', classes.join(' '));
        setLabelText(link, section.label);
      }

      function buildGroup(nodeRoot) {
        var group = nodeRoot.cloneNode(true);
        group.setAttribute('data-shtong-ai-group', '1');
        group.removeAttribute('id');
        var trigger = group.querySelector('button');
        if (trigger) {
          trigger.setAttribute('data-shtong-ai-group-toggle', '1');
          setLabelText(trigger, LABEL);
        }
        var list = group.querySelector('ul');
        if (list) {
          var sampleLi = list.querySelector('li');
          list.innerHTML = '';
          if (sampleLi) {
            SECTIONS.forEach(function (section) {
              var li = sampleLi.cloneNode(true);
              var link = li.querySelector('a');
              if (!link) return;
              normalizeSubLink(link, section);
              list.appendChild(li);
            });
          }
        }
        applyGroupState(group);
        return group;
      }

      function ensureMenuItem() {
        try {
          var collapsed = !!document.querySelector('div[data-collapsed="true"]');
          var existing = document.querySelector('[data-shtong-ai-group]');
          if (existing) {
            existing.style.display = collapsed ? 'none' : '';
            applyGroupState(existing);
            return;
          }
          if (collapsed) return; // 折叠侧栏（仅图标模式）不插入分组
          var nodeRoot = findNodeGroupRoot();
          if (!nodeRoot || !nodeRoot.parentNode) return;
          var group = buildGroup(nodeRoot);
          nodeRoot.parentNode.insertBefore(group, nodeRoot.nextSibling);
        } catch (e) {
          // 菜单结构变化时静默跳过，不影响后台本身
        }
      }

      function findLayout() {
        var main = document.getElementById('content');
        if (!main) return null;
        var layout = main.firstElementChild;
        if (!layout || layout === container) return null;
        var header = null;
        var body = null;
        Array.prototype.slice.call(layout.children).forEach(function (child) {
          if (child === container) return;
          var cls = child.getAttribute('class') || '';
          if (!header && cls.indexOf('--header-height') !== -1) header = child;
          else if (!body && cls.indexOf('flex-1') !== -1) body = child;
        });
        if (!body) return null;
        return { main: main, layout: layout, header: header, body: body };
      }

      function applyActiveMenu() {
        document.querySelectorAll('[data-shtong-ai-manage-menu]').forEach(function (anchor) {
          var isActive = embedActive && anchor.getAttribute('data-ai-section') === activeSection;
          if (isActive) {
            if (!anchor.classList.contains('bg-secondary')) anchor.classList.add('bg-secondary');
            if (anchor.getAttribute('aria-current') !== 'page') anchor.setAttribute('aria-current', 'page');
          } else {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
            if (anchor.hasAttribute('aria-current')) anchor.removeAttribute('aria-current');
          }
        });
        var trigger = document.querySelector('[data-shtong-ai-group-toggle]');
        if (trigger) {
          if (embedActive) {
            if (!trigger.classList.contains('bg-secondary')) trigger.classList.add('bg-secondary');
          } else {
            if (trigger.classList.contains('bg-secondary')) trigger.classList.remove('bg-secondary');
          }
        }
        if (embedActive) {
          document.querySelectorAll('aside a[href^="#/"]:not([data-shtong-ai-manage-menu])').forEach(function (anchor) {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
          });
        }
      }

      function mount(section) {
        var parts = findLayout();
        if (!parts) return false;
        if (!parts.body.hasAttribute('data-shtong-ai-manage-hidden')) {
          parts.body.setAttribute('data-shtong-ai-manage-hidden', parts.body.style.display || '');
          parts.body.style.display = 'none';
        }
        if (!container) {
          var template = document.getElementById('shtong-ai-manage-template');
          if (!template || !template.content) return false;
          container = document.createElement('div');
          container.setAttribute('data-shtong-ai-manage-embed', '1');
          container.className = 'flex-1 overflow-y-auto bg-background px-4 py-6 md:px-8';
          container.style.minHeight = '0';
          container.appendChild(template.content.cloneNode(true));
          var root = container.querySelector('.ai-admin');
          if (root && window.__shtongAiManageInit) window.__shtongAiManageInit(root, section);
        } else if (window.__shtongAiManageShow) {
          window.__shtongAiManageShow(section);
        }
        if (container.parentNode !== parts.layout) {
          if (parts.header && parts.header.nextSibling) parts.layout.insertBefore(container, parts.header.nextSibling);
          else parts.layout.appendChild(container);
        }
        return true;
      }

      function activate(section, push) {
        if (!findLayout()) return false;
        embedActive = true;
        activeSection = section;
        pendingSection = null;
        groupExpanded = true;
        if (!mount(section)) { embedActive = false; return false; }
        var group = document.querySelector('[data-shtong-ai-group]');
        applyGroupState(group);
        applyActiveMenu();
        document.title = labelFor(section) + ' - ' + ((window.settings && window.settings.title) || originalTitle);
        if (push && window.location.hash !== hashFor(section)) {
          try { window.history.pushState(null, '', window.location.pathname + window.location.search + hashFor(section)); } catch (e) {}
        }
        return true;
      }

      function deactivate() {
        if (!embedActive && !container) return;
        embedActive = false;
        activeSection = null;
        if (container && container.parentNode) container.parentNode.removeChild(container);
        container = null; // 丢弃 DOM，不残留
        document.querySelectorAll('[data-shtong-ai-manage-hidden]').forEach(function (el) {
          el.style.display = el.getAttribute('data-shtong-ai-manage-hidden') || '';
          el.removeAttribute('data-shtong-ai-manage-hidden');
        });
        document.title = originalTitle;
        applyActiveMenu();
      }

      function closeMobileDrawer() {
        var toggle = document.querySelector('button[aria-controls="sidebar-menu"][aria-expanded="true"]');
        if (toggle && window.innerWidth < 768) toggle.click();
      }

      document.addEventListener('click', function (event) {
        var target = event.target && event.target.closest ? event.target.closest('[data-shtong-ai-group-toggle]') : null;
        if (target) {
          event.preventDefault();
          event.stopPropagation();
          groupExpanded = !groupExpanded;
          applyGroupState(document.querySelector('[data-shtong-ai-group]'));
          return;
        }
        var anchor = event.target && event.target.closest ? event.target.closest('a') : null;
        if (!anchor) return;
        if (anchor.hasAttribute('data-shtong-ai-manage-menu')) {
          event.preventDefault();
          event.stopPropagation();
          if (!activate(anchor.getAttribute('data-ai-section'), true)) {
            window.location.href = standaloneUrl(); // 框架未挂载时兜底独立页
            return;
          }
          closeMobileDrawer();
          return;
        }
        if (embedActive && anchor.closest('aside') && (anchor.getAttribute('href') || '').indexOf('#/') === 0) {
          deactivate(); // 点其他菜单：恢复 SPA 内容，随后由 SPA 正常导航
        }
      }, true);

      window.addEventListener('popstate', function (event) {
        var section = sectionFromHash();
        if (section) {
          if (findLayout()) {
            event.stopImmediatePropagation(); // 阻止 SPA 把未知路由渲染成框架外 404
            activate(section, false);
          } else {
            pendingSection = section;
            groupExpanded = true;
            window.location.hash = FALLBACK_HASH;
          }
        } else {
          deactivate();
        }
      });

      window.addEventListener('hashchange', function (event) {
        var section = sectionFromHash();
        if (section) {
          if (findLayout()) {
            event.stopImmediatePropagation();
            activate(section, false);
          } else if (!pendingSection) {
            pendingSection = section;
            groupExpanded = true;
            window.location.hash = FALLBACK_HASH;
          }
        } else if (window.location.hash.indexOf('#/sign-in') === 0) {
          pendingSection = null;
          deactivate();
        } else {
          deactivate();
        }
      });

      var scheduled = false;
      function schedule() {
        if (scheduled) return;
        scheduled = true;
        requestAnimationFrame(function () {
          scheduled = false;
          ensureMenuItem();
          if (pendingSection) {
            if (window.location.hash.indexOf('#/sign-in') === 0) {
              pendingSection = null;
            } else if (document.querySelector('aside') && findLayout()) {
              activate(pendingSection, true);
            }
          } else if (embedActive) {
            // 顶部子菜单切换后，内容区异步加载（innerHTML）会触发 MutationObserver
            // 走到这里；若仍用左侧菜单的旧 activeSection 补挂，会把顶部切换打回旧页。
            // 故先按容器中当前可见的 section 同步 activeSection，再补挂。
            var vis = container && container.querySelector('[data-ai-section]:not([hidden])');
            if (vis) activeSection = vis.getAttribute('data-ai-section');
            mount(activeSection); // SPA 重渲染后补挂同一容器，不重复挂载
            applyActiveMenu();
            document.title = labelFor(activeSection) + ' - ' + ((window.settings && window.settings.title) || originalTitle);
            if (window.location.hash !== hashFor(activeSection)) {
              try { window.history.replaceState(null, '', window.location.pathname + window.location.search + hashFor(activeSection)); } catch (e) {}
            }
          }
        });
      }

      ensureMenuItem();
      document.addEventListener('DOMContentLoaded', schedule);
      if (window.MutationObserver) {
        new MutationObserver(schedule).observe(document.documentElement, { childList: true, subtree: true });
      }
    })();
  </script>
  @include('admin-order-delete')

  <script>
    // “节点延迟”入口与嵌入：挂到左侧“节点管理”子菜单（克隆“节点管理”同级项，
    // 插在“上游订阅导入”之后），点击后渲染进框架右侧内容区 main#content，
    // 左侧菜单与顶部栏保留。URL 使用 #/server/latency（pushState）；
    // 刷新时先落到 #/server/manage 待框架挂载后再嵌入。点其他菜单离开并恢复。
    (function () {
      var LABEL = '节点延迟';
      var HASH = '#/server/latency';
      var embedActive = false;
      var pendingEmbed = false;
      var container = null;
      var originalTitle = document.title;
      if (window.location.hash === HASH) {
        pendingEmbed = true;
        try { window.history.replaceState(null, '', window.location.pathname + window.location.search + '#/server/manage'); } catch (e) {}
      }
      function standaloneUrl() {
        var securePath = (window.settings && window.settings.secure_path) || '';
        return '/' + String(securePath).replace(/^\/+|\/+$/g, '') + '/latency-management';
      }
      function normalizeAnchor(anchor) {
        anchor.setAttribute('href', HASH);
        anchor.removeAttribute('aria-current');
        anchor.setAttribute('data-shtong-latency-menu', '1');
        var classes = (anchor.getAttribute('class') || '').split(/\s+/).filter(Boolean).filter(function (name) {
          return ['bg-secondary', 'text-secondary-foreground', 'shadow-sm', 'hover:bg-secondary/80'].indexOf(name) === -1;
        });
        ['hover:bg-accent', 'hover:text-accent-foreground'].forEach(function (name) {
          if (classes.indexOf(name) === -1) classes.push(name);
        });
        anchor.setAttribute('class', classes.join(' '));
        var icon = null;
        var span = null;
        Array.prototype.slice.call(anchor.childNodes).forEach(function (node) {
          if (node.nodeType === 1 && !icon && (node.tagName === 'DIV' || node.tagName.toLowerCase() === 'svg')) { icon = node; return; }
          if (node.nodeType === 1 && node.tagName === 'SPAN' && !span) { span = node; return; }
          anchor.removeChild(node);
        });
        if (span) { span.textContent = LABEL; anchor.appendChild(span); }
        else { anchor.appendChild(document.createTextNode(LABEL)); }
      }
      function insertAfter(reference, node) { reference.parentNode.insertBefore(node, reference.nextSibling); }
      function ensureMenuItem() {
        try {
          var upstreamItem = document.querySelector('[data-shtong-upstream-menu]');
          document.querySelectorAll('a[href*="/server/manage"]').forEach(function (anchor) {
            if (anchor.hasAttribute('data-shtong-latency-menu')) return;
            var item = anchor.closest('li');
            if (item && item.parentNode && anchor.closest('aside')) {
              if (item.parentNode.querySelector('[data-shtong-latency-menu]')) return;
              var clone = item.cloneNode(true);
              var link = clone.querySelector('a');
              if (!link) return;
              normalizeAnchor(link);
              var after = upstreamItem ? upstreamItem.closest('li') : item;
              insertAfter(after && after.parentNode ? after : item, clone);
              return;
            }
            var menu = anchor.closest('[role="menu"]');
            if (menu) {
              if (menu.querySelector('[data-shtong-latency-menu]')) return;
              var menuItem = anchor.cloneNode(true);
              normalizeAnchor(menuItem);
              insertAfter(anchor, menuItem);
            }
          });
        } catch (e) {}
      }
      function findLayout() {
        var main = document.getElementById('content');
        if (!main) return null;
        var layout = main.firstElementChild;
        if (!layout || layout === container) return null;
        var header = null;
        var body = null;
        Array.prototype.slice.call(layout.children).forEach(function (child) {
          if (child === container) return;
          var cls = child.getAttribute('class') || '';
          if (!header && cls.indexOf('--header-height') !== -1) header = child;
          else if (!body && cls.indexOf('flex-1') !== -1) body = child;
        });
        if (!body) return null;
        return { main: main, layout: layout, header: header, body: body };
      }
      function applyActiveMenu() {
        document.querySelectorAll('[data-shtong-latency-menu]').forEach(function (anchor) {
          if (embedActive) {
            if (!anchor.classList.contains('bg-secondary')) anchor.classList.add('bg-secondary');
            if (anchor.getAttribute('aria-current') !== 'page') anchor.setAttribute('aria-current', 'page');
          } else {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
            if (anchor.hasAttribute('aria-current')) anchor.removeAttribute('aria-current');
          }
        });
        if (embedActive) {
          document.querySelectorAll('aside a[href^="#/"]:not([data-shtong-latency-menu])').forEach(function (anchor) {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
          });
        }
      }
      function mount() {
        var parts = findLayout();
        if (!parts) return false;
        if (!parts.body.hasAttribute('data-shtong-latency-hidden')) {
          parts.body.setAttribute('data-shtong-latency-hidden', parts.body.style.display || '');
          parts.body.style.display = 'none';
        }
        if (!container) {
          var template = document.getElementById('shtong-latency-template');
          if (!template || !template.content) return false;
          container = document.createElement('div');
          container.setAttribute('data-shtong-latency-embed', '1');
          container.className = 'flex-1 overflow-y-auto bg-background px-4 py-6 md:px-8';
          container.style.minHeight = '0';
          container.appendChild(template.content.cloneNode(true));
          var root = container.querySelector('.latency-admin');
          if (root && window.__shtongLatencyInit) window.__shtongLatencyInit(root);
        }
        if (container.parentNode !== parts.layout) {
          if (parts.header && parts.header.nextSibling) parts.layout.insertBefore(container, parts.header.nextSibling);
          else parts.layout.appendChild(container);
        }
        return true;
      }
      function activate(push) {
        if (!findLayout()) return false;
        embedActive = true;
        pendingEmbed = false;
        if (!mount()) { embedActive = false; return false; }
        applyActiveMenu();
        document.title = LABEL + ' - ' + ((window.settings && window.settings.title) || originalTitle);
        if (push && window.location.hash !== HASH) {
          try { window.history.pushState(null, '', window.location.pathname + window.location.search + HASH); } catch (e) {}
        }
        return true;
      }
      function deactivate() {
        if (!embedActive && !container) return;
        embedActive = false;
        if (container && container.parentNode) container.parentNode.removeChild(container);
        container = null;
        document.querySelectorAll('[data-shtong-latency-hidden]').forEach(function (el) {
          el.style.display = el.getAttribute('data-shtong-latency-hidden') || '';
          el.removeAttribute('data-shtong-latency-hidden');
        });
        document.title = originalTitle;
        applyActiveMenu();
      }
      function closeMobileDrawer() {
        var toggle = document.querySelector('button[aria-controls="sidebar-menu"][aria-expanded="true"]');
        if (toggle && window.innerWidth < 768) toggle.click();
      }
      document.addEventListener('click', function (event) {
        var anchor = event.target && event.target.closest ? event.target.closest('a') : null;
        if (!anchor) return;
        if (anchor.hasAttribute('data-shtong-latency-menu')) {
          event.preventDefault();
          event.stopPropagation();
          var inDropdown = !!anchor.closest('[role="menu"]');
          if (!activate(true)) {
            window.location.href = standaloneUrl();
            return;
          }
          closeMobileDrawer();
          if (inDropdown) {
            document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
          }
          return;
        }
        if (embedActive && anchor.closest('aside') && (anchor.getAttribute('href') || '').indexOf('#/') === 0) {
          deactivate();
        }
      }, true);
      window.addEventListener('popstate', function (event) {
        if (window.location.hash === HASH) {
          if (findLayout()) {
            event.stopImmediatePropagation();
            activate(false);
          } else {
            pendingEmbed = true;
            window.location.hash = '#/server/manage';
          }
        } else {
          deactivate();
        }
      });
      window.addEventListener('hashchange', function (event) {
        if (window.location.hash === HASH) {
          if (findLayout()) { event.stopImmediatePropagation(); activate(false); }
          else if (!pendingEmbed) { pendingEmbed = true; window.location.hash = '#/server/manage'; }
        } else if (window.location.hash.indexOf('#/sign-in') === 0) {
          pendingEmbed = false; deactivate();
        } else { deactivate(); }
      });
      var scheduled = false;
      function schedule() {
        if (scheduled) return;
        scheduled = true;
        requestAnimationFrame(function () {
          scheduled = false;
          ensureMenuItem();
          if (pendingEmbed) {
            if (window.location.hash.indexOf('#/sign-in') === 0) { pendingEmbed = false; }
            else if (document.querySelector('aside') && findLayout()) { activate(true); }
          } else if (embedActive) { mount(); applyActiveMenu(); }
        });
      }
      ensureMenuItem();
      document.addEventListener('DOMContentLoaded', schedule);
      if (window.MutationObserver) {
        new MutationObserver(schedule).observe(document.documentElement, { childList: true, subtree: true });
      }
    })();
  </script>
<script>
    // “用量统计”入口与嵌入：挂到左侧“节点管理”子菜单（克隆“节点管理”同级项，
    // 插在“上游订阅导入”之后），点击后渲染进框架右侧内容区 main#content，
    // 左侧菜单与顶部栏保留。URL 使用 #/server/usage（pushState）；
    // 刷新时先落到 #/server/manage 待框架挂载后再嵌入。点其他菜单离开并恢复。
    (function () {
      var LABEL = '用量统计';
      var HASH = '#/server/usage';
      var embedActive = false;
      var pendingEmbed = false;
      var container = null;
      var originalTitle = document.title;
      if (window.location.hash === HASH) {
        pendingEmbed = true;
        try { window.history.replaceState(null, '', window.location.pathname + window.location.search + '#/server/manage'); } catch (e) {}
      }
      function standaloneUrl() {
        var securePath = (window.settings && window.settings.secure_path) || '';
        return '/' + String(securePath).replace(/^\/+|\/+$/g, '') + '/usage-management';
      }
      function normalizeAnchor(anchor) {
        anchor.setAttribute('href', HASH);
        anchor.removeAttribute('aria-current');
        anchor.setAttribute('data-shtong-usage-menu', '1');
        var classes = (anchor.getAttribute('class') || '').split(/\s+/).filter(Boolean).filter(function (name) {
          return ['bg-secondary', 'text-secondary-foreground', 'shadow-sm', 'hover:bg-secondary/80'].indexOf(name) === -1;
        });
        ['hover:bg-accent', 'hover:text-accent-foreground'].forEach(function (name) {
          if (classes.indexOf(name) === -1) classes.push(name);
        });
        anchor.setAttribute('class', classes.join(' '));
        var icon = null;
        var span = null;
        Array.prototype.slice.call(anchor.childNodes).forEach(function (node) {
          if (node.nodeType === 1 && !icon && (node.tagName === 'DIV' || node.tagName.toLowerCase() === 'svg')) { icon = node; return; }
          if (node.nodeType === 1 && node.tagName === 'SPAN' && !span) { span = node; return; }
          anchor.removeChild(node);
        });
        if (span) { span.textContent = LABEL; anchor.appendChild(span); }
        else { anchor.appendChild(document.createTextNode(LABEL)); }
      }
      function insertAfter(reference, node) { reference.parentNode.insertBefore(node, reference.nextSibling); }
      function ensureMenuItem() {
        try {
          var upstreamItem = document.querySelector('[data-shtong-latency-menu]') || document.querySelector('[data-shtong-upstream-menu]');
          document.querySelectorAll('a[href*="/server/manage"]').forEach(function (anchor) {
            if (anchor.hasAttribute('data-shtong-usage-menu')) return;
            var item = anchor.closest('li');
            if (item && item.parentNode && anchor.closest('aside')) {
              if (item.parentNode.querySelector('[data-shtong-usage-menu]')) return;
              var clone = item.cloneNode(true);
              var link = clone.querySelector('a');
              if (!link) return;
              normalizeAnchor(link);
              var after = upstreamItem ? upstreamItem.closest('li') : item;
              insertAfter(after && after.parentNode ? after : item, clone);
              return;
            }
            var menu = anchor.closest('[role="menu"]');
            if (menu) {
              if (menu.querySelector('[data-shtong-usage-menu]')) return;
              var menuItem = anchor.cloneNode(true);
              normalizeAnchor(menuItem);
              insertAfter(anchor, menuItem);
            }
          });
        } catch (e) {}
      }
      function findLayout() {
        var main = document.getElementById('content');
        if (!main) return null;
        var layout = main.firstElementChild;
        if (!layout || layout === container) return null;
        var header = null;
        var body = null;
        Array.prototype.slice.call(layout.children).forEach(function (child) {
          if (child === container) return;
          var cls = child.getAttribute('class') || '';
          if (!header && cls.indexOf('--header-height') !== -1) header = child;
          else if (!body && cls.indexOf('flex-1') !== -1) body = child;
        });
        if (!body) return null;
        return { main: main, layout: layout, header: header, body: body };
      }
      function applyActiveMenu() {
        document.querySelectorAll('[data-shtong-usage-menu]').forEach(function (anchor) {
          if (embedActive) {
            if (!anchor.classList.contains('bg-secondary')) anchor.classList.add('bg-secondary');
            if (anchor.getAttribute('aria-current') !== 'page') anchor.setAttribute('aria-current', 'page');
          } else {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
            if (anchor.hasAttribute('aria-current')) anchor.removeAttribute('aria-current');
          }
        });
        if (embedActive) {
          document.querySelectorAll('aside a[href^="#/"]:not([data-shtong-usage-menu])').forEach(function (anchor) {
            if (anchor.classList.contains('bg-secondary')) anchor.classList.remove('bg-secondary');
          });
        }
      }
      function mount() {
        var parts = findLayout();
        if (!parts) return false;
        if (!parts.body.hasAttribute('data-shtong-usage-hidden')) {
          parts.body.setAttribute('data-shtong-usage-hidden', parts.body.style.display || '');
          parts.body.style.display = 'none';
        }
        if (!container) {
          var template = document.getElementById('shtong-usage-template');
          if (!template || !template.content) return false;
          container = document.createElement('div');
          container.setAttribute('data-shtong-usage-embed', '1');
          container.className = 'flex-1 overflow-y-auto bg-background px-4 py-6 md:px-8';
          container.style.minHeight = '0';
          container.appendChild(template.content.cloneNode(true));
          var root = container.querySelector('.usage-admin');
          if (root && window.__shtongUsageInit) window.__shtongUsageInit(root);
        }
        if (container.parentNode !== parts.layout) {
          if (parts.header && parts.header.nextSibling) parts.layout.insertBefore(container, parts.header.nextSibling);
          else parts.layout.appendChild(container);
        }
        return true;
      }
      function activate(push) {
        if (!findLayout()) return false;
        embedActive = true;
        pendingEmbed = false;
        if (!mount()) { embedActive = false; return false; }
        applyActiveMenu();
        document.title = LABEL + ' - ' + ((window.settings && window.settings.title) || originalTitle);
        if (push && window.location.hash !== HASH) {
          try { window.history.pushState(null, '', window.location.pathname + window.location.search + HASH); } catch (e) {}
        }
        return true;
      }
      function deactivate() {
        if (!embedActive && !container) return;
        embedActive = false;
        if (container && container.parentNode) container.parentNode.removeChild(container);
        container = null;
        document.querySelectorAll('[data-shtong-usage-hidden]').forEach(function (el) {
          el.style.display = el.getAttribute('data-shtong-usage-hidden') || '';
          el.removeAttribute('data-shtong-usage-hidden');
        });
        document.title = originalTitle;
        applyActiveMenu();
      }
      function closeMobileDrawer() {
        var toggle = document.querySelector('button[aria-controls="sidebar-menu"][aria-expanded="true"]');
        if (toggle && window.innerWidth < 768) toggle.click();
      }
      document.addEventListener('click', function (event) {
        var anchor = event.target && event.target.closest ? event.target.closest('a') : null;
        if (!anchor) return;
        if (anchor.hasAttribute('data-shtong-usage-menu')) {
          event.preventDefault();
          event.stopPropagation();
          var inDropdown = !!anchor.closest('[role="menu"]');
          if (!activate(true)) {
            window.location.href = standaloneUrl();
            return;
          }
          closeMobileDrawer();
          if (inDropdown) {
            document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
          }
          return;
        }
        if (embedActive && anchor.closest('aside') && (anchor.getAttribute('href') || '').indexOf('#/') === 0) {
          deactivate();
        }
      }, true);
      window.addEventListener('popstate', function (event) {
        if (window.location.hash === HASH) {
          if (findLayout()) {
            event.stopImmediatePropagation();
            activate(false);
          } else {
            pendingEmbed = true;
            window.location.hash = '#/server/manage';
          }
        } else {
          deactivate();
        }
      });
      window.addEventListener('hashchange', function (event) {
        if (window.location.hash === HASH) {
          if (findLayout()) { event.stopImmediatePropagation(); activate(false); }
          else if (!pendingEmbed) { pendingEmbed = true; window.location.hash = '#/server/manage'; }
        } else if (window.location.hash.indexOf('#/sign-in') === 0) {
          pendingEmbed = false; deactivate();
        } else { deactivate(); }
      });
      var scheduled = false;
      function schedule() {
        if (scheduled) return;
        scheduled = true;
        requestAnimationFrame(function () {
          scheduled = false;
          ensureMenuItem();
          if (pendingEmbed) {
            if (window.location.hash.indexOf('#/sign-in') === 0) { pendingEmbed = false; }
            else if (document.querySelector('aside') && findLayout()) { activate(true); }
          } else if (embedActive) { mount(); applyActiveMenu(); }
        });
      }
      ensureMenuItem();
      document.addEventListener('DOMContentLoaded', schedule);
      if (window.MutationObserver) {
        new MutationObserver(schedule).observe(document.documentElement, { childList: true, subtree: true });
      }
    })();
  </script>
  <script>
    // 管理后台左上角标题改为“BestHubs管理后台”：只改侧边栏 header 里的
    // span.font-medium（编译版 SPA 用 window.settings.title 渲染，登录页是单独的
    // h1、document.title 与 window.settings.title 均不动）。
    // 标题是裸文本节点：直接替换第一个非空文本节点；React 重渲染可能还原，
    // 由 MutationObserver + rAF 调度重新纠正（与个人中心标题改法一致）。
    // 注意：真实 DOM 里根本没有 id="sidebar-menu" 的元素（Jlt 组件收了 id
    // prop 但没渲染到 DOM 上，菜单容器是无 id 的 nav），旧版用
    // aside.querySelector('#sidebar-menu') 作守卫永远不成立，标题从未被改过。
    // 改用真实存在的折叠按钮 button[aria-controls="sidebar-menu"] 作侧边栏标识。
    (function () {
      var TARGET = 'BestHubs管理后台';
      var SOURCE = 'BestHubs';
      function setAdminTitle() {
        try {
          var spans = document.querySelectorAll('aside span.font-medium');
          for (var i = 0; i < spans.length; i++) {
            var el = spans[i];
            // 只认侧边栏 header 里的标题 span，且只改仍为 BestHubs 者
            var aside = el.closest ? el.closest('aside') : null;
            if (!aside || !aside.querySelector('button[aria-controls="sidebar-menu"]')) continue;
            if (el.textContent.trim() !== SOURCE) continue;
            var replaced = false;
            for (var j = 0; j < el.childNodes.length; j++) {
              var n = el.childNodes[j];
              if (n.nodeType === 3 && n.textContent.trim()) { n.textContent = TARGET; replaced = true; break; }
            }
            if (!replaced) el.textContent = TARGET;
          }
        } catch (e) {}
      }
      var scheduled = false;
      function schedule() {
        if (scheduled) return;
        scheduled = true;
        var raf = window.requestAnimationFrame || function (fn) { return setTimeout(fn, 0); };
        raf(function () { scheduled = false; setAdminTitle(); });
      }
      setAdminTitle();
      document.addEventListener('DOMContentLoaded', schedule);
      if (window.MutationObserver) {
        new MutationObserver(schedule).observe(document.documentElement, { childList: true, subtree: true });
      }
    })();
  </script>
  <script>
    // v0.2.2 取消订阅/商店/套餐：隐藏后台套餐/订单/优惠券菜单入口
    // （历史订单数据保留，接口仍可查；余额管理等克隆入口不受影响）。
    (function () {
      var HIDE_TEXTS = ['套餐管理', '订单管理', '优惠券管理', '订阅管理'];
      function hide() {
        document.querySelectorAll('aside a').forEach(function (anchor) {
          if (anchor.hasAttribute('data-shtong-balance-menu')) return;
          var text = (anchor.textContent || '').trim();
          var href = anchor.getAttribute('href') || '';
          if (HIDE_TEXTS.indexOf(text) !== -1 || href.indexOf('/coupon') !== -1) {
            var item = anchor.closest('li') || anchor;
            if (item.style.display !== 'none') item.style.display = 'none';
          }
        });
      }
      hide();
      document.addEventListener('DOMContentLoaded', hide);
      if (window.MutationObserver) {
        new MutationObserver(hide).observe(document.documentElement, { childList: true, subtree: true });
      }
    })();
  </script>
</body>

</html>
