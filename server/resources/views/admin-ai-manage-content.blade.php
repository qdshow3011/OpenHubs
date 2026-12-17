{{-- AI管理界面（共享 partial）：独立页直接渲染，后台框架内由 admin.blade.php
     克隆 <template> 后调用 window.__shtongAiManageInit 嵌入右侧内容区。
     样式作用域在 .ai-admin 下并使用后台主题 CSS 变量，与同级页面一致。
     密钥类字段只显示已配置/未配置，绝不回显明文。 --}}
@unless($script_only ?? false)
<style>
  .ai-admin { color: hsl(var(--foreground, 222.2 84% 4.9%)); font-family: inherit; }
  .ai-admin * { box-sizing: border-box; }
  .ai-admin .ai-head { display: flex; align-items: flex-start; justify-content: space-between; gap: 16px; margin-bottom: 16px; }
  .ai-admin h1 { font-size: 24px; font-weight: 700; letter-spacing: -0.02em; margin: 0 0 4px; }
  .ai-admin h2 { font-size: 16px; font-weight: 600; margin: 0; }
  .ai-admin h3 { font-size: 14px; font-weight: 600; margin: 14px 0 0; }
  .ai-admin .muted { color: hsl(var(--muted-foreground, 215.4 16.3% 46.9%)); font-size: 14px; line-height: 1.6; }
  .ai-admin .card { background: hsl(var(--card, 0 0% 100%)); color: hsl(var(--card-foreground, 222.2 84% 4.9%)); border: 1px solid hsl(var(--border, 214.3 31.8% 91.4%)); border-radius: calc(var(--radius, 0.5rem) + 4px); padding: 20px; margin-bottom: 16px; box-shadow: 0 1px 2px rgba(16,24,40,.04); }
  .ai-admin .card-head { display: flex; align-items: center; justify-content: space-between; gap: 12px; flex-wrap: wrap; }
  .ai-admin .toolbar { display: flex; gap: 10px; flex-wrap: wrap; margin-top: 14px; align-items: center; }
  .ai-admin .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap: 12px; margin-top: 14px; }
  .ai-admin label { display: block; font-size: 13px; font-weight: 600; margin-bottom: 6px; }
  .ai-admin input, .ai-admin select { border: 1px solid hsl(var(--input, 214.3 31.8% 91.4%)); border-radius: var(--radius, 0.5rem); padding: 9px 12px; font: inherit; font-size: 14px; background: hsl(var(--background, 0 0% 100%)); color: inherit; width: 100%; }
  .ai-admin .toolbar input, .ai-admin .toolbar select { width: auto; }
  .ai-admin input:focus, .ai-admin select:focus { outline: 2px solid hsl(var(--ring, 222.2 84% 4.9%) / .35); outline-offset: 1px; }
  .ai-admin button, .ai-admin .back { border: 0; border-radius: var(--radius, 0.5rem); padding: 9px 16px; font: inherit; font-size: 14px; font-weight: 600; cursor: pointer; text-decoration: none; }
  .ai-admin button.primary { background: hsl(var(--primary, 222.2 47.4% 11.2%)); color: hsl(var(--primary-foreground, 210 40% 98%)); }
  .ai-admin button.secondary, .ai-admin .back { background: hsl(var(--secondary, 210 40% 96.1%)); color: hsl(var(--secondary-foreground, 222.2 47.4% 11.2%)); }
  .ai-admin button.danger { background: hsl(var(--destructive, 0 84.2% 60.2%)); color: hsl(var(--destructive-foreground, 210 40% 98%)); }
  .ai-admin button.small { padding: 5px 10px; font-size: 13px; margin-right: 4px; }
  .ai-admin .table-wrap { overflow-x: auto; margin-top: 14px; }
  .ai-admin table { width: 100%; border-collapse: collapse; font-size: 14px; }
  .ai-admin th, .ai-admin td { text-align: left; padding: 10px 9px; border-bottom: 1px solid hsl(var(--border, 214.3 31.8% 91.4%)); vertical-align: middle; }
  .ai-admin th { color: hsl(var(--muted-foreground, 215.4 16.3% 46.9%)); background: hsl(var(--muted, 210 40% 96.1%) / .5); white-space: nowrap; font-weight: 600; }
  .ai-admin .empty { color: hsl(var(--muted-foreground, 215.4 16.3% 46.9%)); padding: 16px 0 4px; font-size: 14px; }
  .ai-admin .badge { display: inline-block; padding: 2px 8px; border-radius: 999px; font-size: 12px; font-weight: 600; background: hsl(var(--secondary, 210 40% 96.1%)); }
  .ai-admin .tabs { display: flex; gap: 8px; flex-wrap: wrap; margin-bottom: 16px; }
  .ai-admin .tabs button.active { background: hsl(var(--primary, 222.2 47.4% 11.2%)); color: hsl(var(--primary-foreground, 210 40% 98%)); }
  .ai-admin .notice { background: hsl(var(--muted, 210 40% 96.1%) / .6); border: 1px solid hsl(var(--border, 214.3 31.8% 91.4%)); border-radius: var(--radius, 0.5rem); padding: 10px 14px; font-size: 14px; margin-top: 14px; }
  .ai-admin .notice input { width: 100%; margin-top: 6px; }
  @media (max-width: 760px) { .ai-admin .ai-head { flex-direction: column; } }
</style>
<div class="ai-admin" data-secure-path="{{ $secure_path }}"@unless($embedded ?? false) data-shtong-ai-manage-auto-init="1"@endunless>
  <div class="ai-head">
    <div>
      <h1>AI管理</h1>
      <div class="muted">AI渠道、AI模型配置（顶级/开源/免费三分类）、应用列表、虚拟密钥、用户额度、消费日志、统计、兑换码与系统配置。密钥只显示是否已配置，绝不回显明文。</div>
    </div>
    @unless($embedded ?? false)
    <a class="back" href="/{{ $secure_path }}">返回后台</a>
    @endunless
  </div>
  <div class="tabs" data-role="tabs">
    <button class="secondary" data-tab="channels">AI渠道管理</button>
    <button class="secondary" data-tab="models">AI模型配置</button>
    <button class="secondary" data-tab="apps">应用管理</button>
    <button class="secondary" data-tab="vocab">词库管理</button>
    <button class="secondary" data-tab="keys">AI虚拟密钥</button>
    <button class="secondary" data-tab="quotas">AI用户额度</button>
    <button class="secondary" data-tab="logs">AI消费日志</button>
    <button class="secondary" data-tab="stats">AI统计</button>
    <button class="secondary" data-tab="redeem">AI兑换码</button>
    <button class="secondary" data-tab="config">AI系统配置</button>
  </div>

  <section class="card" data-ai-section="channels">
    <div class="card-head"><h2>AI渠道管理</h2><button class="secondary" data-role="load-channels">刷新</button></div>
    <div class="muted">上游 AI 渠道（OpenRouter 兼容）。密钥加密存库、只显示是否已配置；连通测试在服务端用解密后的密钥调上游 /models，超时 10 秒。</div>
    <div class="grid">
      <div><label>渠道名称</label><input data-field="ch-name" placeholder="如 OpenRouter 主渠道"></div>
      <div><label>服务商</label><input data-field="ch-provider" placeholder="如 openrouter"></div>
      <div><label>Base URL</label><input data-field="ch-base-url" placeholder="https://openrouter.ai/api/v1"></div>
      <div><label>上游密钥（留空表示不改动）</label><input data-field="ch-api-key" type="password" autocomplete="off" placeholder="新建时填写，编辑留空不改"></div>
      <div><label>备用密钥（每行一把，最多 5 把；留空不改动）</label><textarea data-field="ch-backup-keys" rows="2" style="width:100%;border:1px solid hsl(var(--input, 214.3 31.8% 91.4%));border-radius:var(--radius, 0.5rem);padding:9px 12px;font:inherit;font-size:14px" placeholder="主密钥失效时按序试用，仅显示把数、永不回显"></textarea></div>
      <div><label>清除全部备用密钥</label><select data-field="ch-clear-backup-keys"><option value="0">否</option><option value="1">是</option></select></div>
      <div><label>排序</label><input data-field="ch-sort" type="number" step="1" value="0"></div>
      <div><label>设为默认渠道</label><select data-field="ch-is-default"><option value="0">否</option><option value="1">是</option></select></div>
    </div>
    <div class="toolbar">
      <button class="primary" data-role="save-channel">保存渠道</button>
      <button class="secondary" data-role="cancel-channel-edit" hidden>取消编辑</button>
      <span class="muted" data-role="channel-edit-hint"></span>
    </div>
    <div class="table-wrap"><table>
      <thead><tr><th>ID</th><th>名称</th><th>服务商</th><th>Base URL</th><th>密钥</th><th>备用密钥</th><th>默认</th><th>状态</th><th>操作</th></tr></thead>
      <tbody data-role="channels"></tbody>
    </table></div>
    <div class="muted" data-role="channel-test-result" style="margin-top:12px"></div>
  </section>

  <section class="card" data-ai-section="models" hidden>
    <div class="card-head"><h2>AI模型配置（顶级/开源/免费三分类）</h2><span><button class="secondary" data-role="sync-categories">同步三分类</button> <button class="secondary" data-role="sync-models">同步AI模型</button> <button class="secondary" data-role="load-models">刷新</button></span></div>
    <div class="muted">大模型按三分类管理：顶级=闭源旗舰前20、开源=开源权重前10、免费=价格为0前10，共40个入库；每12小时自动从OpenRouter同步（失败保留旧名单）并探测首字延迟。客户端下发顶级5/开源2/免费3共10个，每类一公司只选排名最高一个、公司不足不补位。手工改类/调序/移除不被同步无声覆盖并留审计。</div>
    <div data-role="model-categories"></div>
    <div class="grid">
      <div><label>模型 ID</label><input data-field="m-model-id" placeholder="如 openai/gpt-5"></div>
      <div><label>名称</label><input data-field="m-name" placeholder="模型显示名"></div>
      <div><label>服务商</label><input data-field="m-provider" placeholder="如 openai"></div>
      <div><label>类型</label><select data-field="m-kind"><option value="chat">对话 chat</option><option value="embedding">向量 embedding</option></select></div>
      <div><label>上下文长度</label><input data-field="m-context" type="number" step="1" min="0"></div>
      <div><label>输入单价（credits/token）</label><input data-field="m-prompt-price" placeholder="如 0.000001"></div>
      <div><label>输出单价（credits/token）</label><input data-field="m-completion-price" placeholder="如 0.000005"></div>
      <div><label>输入倍率（默认 1）</label><input data-field="m-prompt-mult" type="number" step="0.01" min="0" placeholder="如 1.5"></div>
      <div><label>输出倍率（默认 1）</label><input data-field="m-completion-mult" type="number" step="0.01" min="0" placeholder="如 1.5"></div>
      <div><label>所属渠道</label><select data-field="m-channel-id"><option value="">不指定</option></select></div>
      <div><label>排序</label><input data-field="m-sort" type="number" step="1" value="0"></div>
      <div><label>启用</label><select data-field="m-enabled"><option value="1">启用</option><option value="0">停用</option></select></div>
      <div><label>精选（模型配置页展示）</label><select data-field="m-is-featured"><option value="0">否</option><option value="1">是（每家建议 1-2 个）</option></select></div>
      <div><label>精选排序（小在前）</label><input data-field="m-featured-sort" type="number" step="1" value="0"></div>
      <div><label>最大输出（tokens，展示值）</label><input data-field="m-max-output" type="number" step="1" min="0" placeholder="留空以目录同步为准"></div>
      <div><label>默认温度（展示值）</label><input data-field="m-default-temperature" type="number" step="0.1" min="0" max="2" placeholder="如 0.7"></div>
      <div><label>默认 top_p（展示值）</label><input data-field="m-default-top-p" type="number" step="0.05" min="0" max="1" placeholder="如 1"></div>
      <div><label>定位一句话</label><input data-field="m-tagline" placeholder="如 旗舰推理 / 均衡全能 / 快速便宜"></div>
    </div>
    <div class="muted">精选标记与排序供客户端、个人中心“模型配置”下发（七家：OpenAI、Anthropic、Google、xAI、Meta、DeepSeek、通义千问）；同步扩到七家、只给新模型设默认精选，不覆盖人工标记。最大输出/默认温度/top_p/定位手填后锁定，同步不再覆盖。</div>
    <div class="toolbar">
      <button class="primary" data-role="save-model">保存模型</button>
      <button class="secondary" data-role="cancel-model-edit" hidden>取消编辑</button>
      <span class="muted" data-role="model-edit-hint"></span>
    </div>
    <div data-role="models"></div>
  </section>

  <section class="card" data-ai-section="apps" hidden>
    <div class="card-head"><h2>应用管理（应用仓库）</h2><button class="secondary" data-role="load-apps">刷新</button></div>
    <div class="muted">每个应用是一段存放在管理后台的程序：内置应用（图像生成/翻译助手/拍照识题/PPT助手/数据分析助手/Skydive/英语背单词）程序指向客户端专属页；下方可手工添加新应用程序（通用对话程序，程序本体=系统提示词，服务端真运行）。应用名称与注释保存后即同步到客户端应用页，用户安装后可打开使用、卸载后不可用。每应用可开关、排序、勾选可用模型、宣传语/推荐；默认模型口径自动选可用免费或指定模型。内置应用不可删除（可停用），手工添加的应用可编辑与删除。保存即生效。</div>
    <h3>手工添加应用程序</h3>
    <div class="grid">
      <div><label>应用标识 key（小写字母开头）</label><input data-field="na-key" placeholder="如 poem"></div>
      <div><label>应用名称</label><input data-field="na-name" placeholder="如 写诗助手"></div>
      <div><label>注释（应用页展示）</label><input data-field="na-desc" placeholder="一句话说明这个应用做什么"></div>
      <div><label>宣传语</label><input data-field="na-slogan" placeholder="可选"></div>
      <div><label>输入框提示</label><input data-field="na-placeholder" placeholder="如 输入主题"></div>
      <div><label>欢迎语</label><input data-field="na-welcome" placeholder="打开应用时展示，可选"></div>
      <div><label>排序（留空排最后）</label><input data-field="na-sort" type="number" step="1"></div>
      <div><label>状态</label><select data-field="na-enabled"><option value="1">启用（同步到应用页）</option><option value="0">停用</option></select></div>
    </div>
    <div><label>程序本体（系统提示词，决定这个应用怎么回答）</label>
      <textarea data-field="na-system-prompt" rows="4" style="width:100%;border:1px solid hsl(var(--input, 214.3 31.8% 91.4%));border-radius:var(--radius, 0.5rem);padding:9px 12px;font:inherit;font-size:14px" placeholder="如：你是写诗助手。用户给主题，你写一首七言绝句并简要赏析。"></textarea></div>
    <div class="toolbar"><button class="primary" data-role="create-app">添加应用程序</button><span class="muted">添加后名称与注释立即同步到客户端应用页，用户点「安装」后即可打开使用。</span></div>
    <div class="toolbar"><span class="muted" data-role="default-rule"></span></div>
    <div data-role="apps"></div>
  </section>

  <section class="card" data-ai-section="vocab" hidden>
    <div class="card-head"><h2>词库管理（英语背单词）</h2><button class="secondary" data-role="load-vocab">刷新</button></div>
    <div class="muted">词库统一在后台管理：词书/单词增删改、批量导入（CSV，含 ECDICT 列名，先预览校验）导出、上下架、版本回滚，操作记审计。客户端选择词书之后才下载；已下载词书增量同步更新。试用词包（100 个简单单词）在此维护。</div>
    <div data-role="vocab-books"></div>
    <h3>词书编辑</h3>
    <div class="grid">
      <div><label>词书 ID（留空新建）</label><input data-field="v-book-id" type="number"></div>
      <div><label>key</label><input data-field="v-book-key" placeholder="如 cet4"></div>
      <div><label>名称</label><input data-field="v-book-name" placeholder="如 四级"></div>
      <div><label>排序</label><input data-field="v-book-sort" type="number" value="0"></div>
      <div><label>上下架</label><select data-field="v-book-enabled"><option value="1">上架</option><option value="0">下架</option></select></div>
      <div><label>说明</label><input data-field="v-book-desc"></div>
    </div>
    <div class="toolbar"><button class="primary" data-role="save-vocab-book">保存词书</button></div>
    <h3>单词管理</h3>
    <div class="toolbar">
      <select data-field="v-word-book" style="width:200px"></select>
      <input data-field="v-word-search" placeholder="搜索单词" style="width:180px">
      <button class="secondary" data-role="load-vocab-words">查询</button>
      <button class="secondary" data-role="vocab-words-prev">上一页</button>
      <button class="secondary" data-role="vocab-words-next">下一页</button>
      <span class="muted" data-role="vocab-words-page"></span>
    </div>
    <div data-role="vocab-words"></div>
    <div class="grid">
      <div><label>单词 ID（留空新增）</label><input data-field="v-word-id" type="number"></div>
      <div><label>单词</label><input data-field="v-word-word"></div>
      <div><label>音标</label><input data-field="v-word-phonetic"></div>
      <div><label>词性</label><input data-field="v-word-pos"></div>
      <div><label>中文释义</label><input data-field="v-word-meaning"></div>
      <div><label>例句</label><input data-field="v-word-example"></div>
      <div><label>状态</label><select data-field="v-word-status"><option value="active">上架</option><option value="disabled">下架</option></select></div>
    </div>
    <div class="toolbar"><button class="primary" data-role="save-vocab-word">保存单词</button></div>
    <h3>批量导入 / 导出 / 版本</h3>
    <div class="grid">
      <div><label>导入 CSV 文件</label><input data-field="v-import-file" type="file" accept=".csv,text/csv"></div>
      <div><label>重复词处理</label><select data-field="v-import-dup"><option value="merge">合并更新</option><option value="skip">跳过</option></select></div>
    </div>
    <div class="toolbar">
      <button class="secondary" data-role="preview-vocab-import">预览校验</button>
      <button class="primary" data-role="do-vocab-import">确认导入</button>
      <button class="secondary" data-role="export-vocab">导出当前词书 CSV</button>
      <button class="secondary" data-role="load-vocab-versions">查看版本</button>
      <span class="muted" data-role="vocab-msg"></span>
    </div>
    <div data-role="vocab-versions"></div>
  </section>

  <section class="card" data-ai-section="keys" hidden>
    <div class="card-head"><h2>AI虚拟密钥</h2></div>
    <div class="muted">管理员为指定用户新建虚拟密钥；明文只在创建成功后显示一次，后台只存哈希。列表永不返回密钥明文与哈希。</div>
    <div class="grid">
      <div><label>用户 ID</label><input data-field="k-user-id" type="number" placeholder="新建密钥的目标用户ID"></div>
      <div><label>密钥名称</label><input data-field="k-name" placeholder="如 客服机器人"></div>
      <div><label>月子额度（元，留空不限）</label><input data-field="k-sub-quota" type="number" step="0.01" min="0"></div>
      <div><label>允许模型（逗号分隔，留空全部）</label><input data-field="k-allowed-models" placeholder="如 openai/gpt-5,anthropic/claude-sonnet-5.5"></div>
      <div><label>有效期至（留空不限）</label><input data-field="k-expires" type="date"></div>
    </div>
    <div class="toolbar"><button class="primary" data-role="create-key">新建虚拟密钥</button></div>
    <div class="notice" data-role="new-key-box" hidden>新建密钥（只显示一次，请立即复制保存）：<input readonly data-role="new-key-value" onclick="this.select()"></div>
    <div class="toolbar">
      <input data-role="key-filter-user" type="number" placeholder="按用户ID过滤" style="width:150px">
      <select data-role="key-filter-enabled" style="width:130px"><option value="">全部状态</option><option value="1">已启用</option><option value="0">已停用</option></select>
      <button class="secondary" data-role="load-keys">刷新</button>
      <button class="secondary" data-role="keys-prev">上一页</button>
      <button class="secondary" data-role="keys-next">下一页</button>
      <span class="muted" data-role="keys-page"></span>
    </div>
    <div class="table-wrap"><table>
      <thead><tr><th>ID</th><th>用户</th><th>名称</th><th>前缀</th><th>子额度</th><th>已用</th><th>本月请求</th><th>本月费用</th><th>状态</th><th>操作</th></tr></thead>
      <tbody data-role="keys"></tbody>
    </table></div>
  </section>

  <section class="card" data-ai-section="quotas" hidden>
    <div class="card-head"><h2>AI用户额度</h2></div>
    <div class="toolbar">
      <input data-role="quota-q" placeholder="用户ID或邮箱搜索" style="width:220px">
      <button class="primary" data-role="load-entitlements">查询</button>
      <button class="secondary" data-role="ent-prev">上一页</button>
      <button class="secondary" data-role="ent-next">下一页</button>
      <span class="muted" data-role="ent-page"></span>
    </div>
    <div class="table-wrap"><table>
      <thead><tr><th>用户</th><th>邮箱</th><th>月额度</th><th>已用</th><th>剩余</th><th>超额包</th><th>密钥上限</th><th>权益状态</th><th>调整额度（元）</th><th></th></tr></thead>
      <tbody data-role="entitlements"></tbody>
    </table></div>
    <h3>AI额度变动日志</h3>
    <div class="toolbar">
      <input data-role="quota-log-user" type="number" placeholder="用户ID（可选）" style="width:150px">
      <button class="secondary" data-role="load-quota-logs">刷新</button>
      <button class="secondary" data-role="qlog-prev">上一页</button>
      <button class="secondary" data-role="qlog-next">下一页</button>
      <span class="muted" data-role="qlog-page"></span>
    </div>
    <div class="table-wrap"><table>
      <thead><tr><th>ID</th><th>用户</th><th>变动（元）</th><th>原因</th><th>管理员</th><th>时间</th></tr></thead>
      <tbody data-role="quota-logs"></tbody>
    </table></div>
  </section>

  <section class="card" data-ai-section="logs" hidden>
    <div class="card-head"><h2>AI消费日志</h2></div>
    <div class="toolbar">
      <input data-role="log-user-id" type="number" placeholder="用户ID（可选）" style="width:140px">
      <input data-role="log-model-id" placeholder="模型ID（可选）" style="width:200px">
      <input data-role="log-status" placeholder="状态（可选）" style="width:120px">
      <input data-role="log-from" type="date" style="width:160px">
      <input data-role="log-to" type="date" style="width:160px">
      <button class="secondary" data-role="load-logs">刷新</button>
      <button class="secondary" data-role="logs-prev">上一页</button>
      <button class="secondary" data-role="logs-next">下一页</button>
      <span class="muted" data-role="logs-page"></span>
    </div>
    <div class="table-wrap"><table>
      <thead><tr><th>ID</th><th>用户</th><th>AI模型</th><th>接口</th><th>tokens（入/出）</th><th>费用</th><th>状态</th><th>时间</th></tr></thead>
      <tbody data-role="logs"></tbody>
    </table></div>
  </section>

  <section class="card" data-ai-section="stats" hidden>
    <div class="card-head"><h2>AI统计</h2><button class="secondary" data-role="load-summary">刷新</button></div>
    <div class="toolbar">
      <input data-role="summary-from" type="date" style="width:160px">
      <input data-role="summary-to" type="date" style="width:160px">
      <span class="muted">留空为本月</span>
    </div>
    <div class="muted" data-role="summary-total" style="margin-top:12px"></div>
    <div class="muted">费用为按模型倍率结算后的实际成本（cost_cents）；上游已报成本的按实报结算，不再乘倍率。</div>
    <h3>AI按模型</h3>
    <div class="table-wrap"><table><thead><tr><th>AI模型</th><th>请求</th><th>费用</th><th>输入tokens</th><th>输出tokens</th></tr></thead><tbody data-role="summary-models"></tbody></table></div>
    <h3>AI按用户</h3>
    <div class="table-wrap"><table><thead><tr><th>用户ID</th><th>请求</th><th>费用</th></tr></thead><tbody data-role="summary-users"></tbody></table></div>
  </section>

  <section class="card" data-ai-section="redeem" hidden>
    <div class="card-head"><h2>AI兑换码</h2><button class="secondary" data-role="load-redeem">刷新</button></div>
    <div class="muted">管理员批量生成 AI 额度兑换码。用户在个人中心 AI 页用兑换码兑换，接口 POST /api/v1/user/ai/redeem（登录鉴权）；兑换后额度进入超额包，兑换情况见下表。</div>
    <div class="toolbar">
      <input data-role="redeem-amount" type="number" step="0.01" min="0.01" placeholder="面额（元）" style="width:130px">
      <input data-role="redeem-count" type="number" step="1" min="1" max="100" value="1" placeholder="数量" style="width:90px">
      <input data-role="redeem-expires" type="date" style="width:160px">
      <button class="primary" data-role="generate-redeem">批量生成</button>
      <select data-role="redeem-filter-status" style="width:130px"><option value="">全部状态</option><option value="active">未使用</option><option value="redeemed">已兑换</option><option value="void">已作废</option></select>
      <button class="secondary" data-role="redeem-prev">上一页</button>
      <button class="secondary" data-role="redeem-next">下一页</button>
      <span class="muted" data-role="redeem-page"></span>
    </div>
    <div class="table-wrap"><table>
      <thead><tr><th>ID</th><th>兑换码</th><th>面额</th><th>状态</th><th>使用人</th><th>兑换时间</th><th>批次</th><th>有效期至</th><th>操作</th></tr></thead>
      <tbody data-role="redeem-codes"></tbody>
    </table></div>
  </section>

  <section class="card" data-ai-section="config" hidden>
    <div class="card-head"><h2>AI系统配置</h2><span class="badge" data-role="key-status">AI密钥状态加载中</span></div>
    <div class="grid">
      <div><label>AI上游 Base URL（OpenRouter）</label><input data-cfg="openrouter_base_url"></div>
      <div><label>AI接口 Base URL（对外）</label><input data-cfg="base_url"></div>
      <div><label>AI人民币结算汇率（元/credit）</label><input data-cfg="cny_per_credit" type="number" step="0.01" min="0.01" max="100"></div>
      <div><label>AI全站月上限（人民币分，0=不限）</label><input data-cfg="monthly_cap_cents" type="number" step="1" min="0"></div>
      <div><label>AI默认预留（人民币分）</label><input data-cfg="default_reserve_cents" type="number" step="1" min="0"></div>
      <div><label>AI默认最大输出（tokens）</label><input data-cfg="default_max_output_tokens" type="number" step="1" min="1"></div>
      <div><label>AI别名 besthubs/fast</label><input data-alias="besthubs/fast"></div>
      <div><label>AI别名 besthubs/balanced</label><input data-alias="besthubs/balanced"></div>
      <div><label>AI别名 besthubs/coding</label><input data-alias="besthubs/coding"></div>
      <div><label>AI别名 besthubs/flagship</label><input data-alias="besthubs/flagship"></div>
      <div><label>对话图片输入</label><select data-cfg="chat_image_input_enabled"><option value="1">开启</option><option value="0">关闭</option></select></div>
      <div><label>默认对话模型（模型 ID 或别名）</label><input data-cfg="chat_default_model" placeholder="如 besthubs/balanced"></div>
      <div><label>联网功能（融入AI对话）</label><select data-cfg="web_search_enabled"><option value="1">开启</option><option value="0">关闭</option></select></div>
      <div><label>联网单价（分/次检索，无结果不收）</label><input data-cfg="web_search_price_cents" type="number" step="1" min="0"></div>
      <div><label>联网开关默认值（新用户）</label><select data-cfg="web_search_default_enabled"><option value="1">默认开</option><option value="0">默认关</option></select></div>
      <div><label>单次检索来源条数上限</label><input data-cfg="web_search_max_results" type="number" step="1" min="1" max="20"></div>
      <div><label>自动联网最大尝试次数</label><input data-cfg="auto_vpn_max_attempts" type="number" step="1" min="1" max="10"></div>
    </div>
    <div class="toolbar"><button class="primary" data-role="save-config">保存AI配置</button><span class="muted">AI密钥不在此保存，请在服务器环境变量 OPENROUTER_API_KEY 中配置；渠道密钥请在“AI渠道管理”中配置。</span></div>
  </section>
</div>
@endunless
@unless($markup_only ?? false)
<script>
  window.__shtongAiManageInit = function (root, section) {
    if (!root || root.dataset.shtongAiManageReady) return;
    root.dataset.shtongAiManageReady = '1';
    var securePath = root.dataset.securePath || (window.settings && window.settings.secure_path) || '';
    var currentRoot = root;
    window.__shtongAiManageRoot = root;
    var loaded = {};
    var logPage = 1, logLastPage = 1;
    var keysPage = 1, keysLastPage = 1;
    var entPage = 1, entLastPage = 1;
    var qlogPage = 1, qlogLastPage = 1;
    var redeemPage = 1, redeemLastPage = 1;
    var editingChannelId = null;
    var editingModelId = null;
    var appsCache = [];
    var channelsCache = [];
    function token() {
      // 管理端 SPA 登录时把 token 存进 sessionStorage，键是 pinia 持久化前缀 + 键名：
      //   Xboard_access_token = {"value":"Bearer <hash>","time":...,"expire":...}（3 天过期）
      // 旧写法只读根本不存在的 XBOARD_ACCESS_TOKEN，读不到 token 就发空
      // Authorization，后端一律 403（Nginx 日志已证实用户浏览器连收 403）。
      // 这里轮询全部可能键名与两种 storage，解析出 .value 并保证带
      // "Bearer " 前缀；过期条目跳过；兼容明文 token。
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
    function withBearer(val) {
      val = (val || '').trim();
      if (val && val.indexOf('Bearer ') !== 0) val = 'Bearer ' + val;
      return val;
    }
    function api(path, opts) {
      opts = opts || {};
      opts.headers = Object.assign({ 'Content-Type': 'application/json', 'Accept': 'application/json', 'Authorization': token() }, opts.headers || {});
      // 非 2xx / 非 JSON（如 403 Unauthorized、500 HTML）不再直接 r.json() 抛错，
      // 而是返回带真实原因的 fail 对象，调用方 failMsg() 会显示真正原因。
      return fetch('/api/v2/' + securePath + path, opts).then(function (r) {
        return r.text().then(function (text) {
          var data = null;
          try { data = JSON.parse(text); } catch (e) { /* 非 JSON 响应 */ }
          if (r.ok && data) return data;
          var reason = (data && (data.message || data.error)) || text || ('HTTP ' + r.status);
          if (r.status === 401 || r.status === 403) reason = '未登录或登录已过期，请重新登录管理后台（HTTP ' + r.status + '）';
          return { status: 'fail', message: reason, errors: data && data.errors };
        });
      });
    }
    function yuan(c) { return '¥' + ((c || 0) / 100).toFixed(2); }
    function esc(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
    function time(t) { return t ? new Date(t * 1000).toLocaleString() : '-'; }
    function dateOnly(t) { return t ? new Date(t * 1000).toLocaleDateString() : '-'; }
    function el(role) { return root.querySelector('[data-role="' + role + '"]'); }
    function field(name) { return root.querySelector('[data-field="' + name + '"]'); }
    function failMsg(r, fallback) {
      // Laravel 校验失败时 message 只是 "validation.required" 这类原始键，
      // 在此翻成可读原因；没有 errors 时才用 message/兜底文案。
      if (r && r.errors) {
        var labels = { name: '渠道名称', provider: '服务商', base_url: 'Base URL', api_key: '上游密钥', sort: '排序', backup_keys: '备用密钥', is_default: '默认渠道', id: '渠道' };
        var msgs = [];
        Object.keys(r.errors).forEach(function (k) {
          var first = String((r.errors[k] || [])[0] || '');
          var reason = first.indexOf('validation.required') === 0 ? '必填'
            : first.indexOf('validation.url') === 0 ? '须为合法 URL（带 https://）'
            : first.indexOf('validation.max') === 0 ? '过长'
            : first.indexOf('validation.integer') === 0 ? '须为整数'
            : first.indexOf('validation.boolean') === 0 ? '须为是/否' : first;
          msgs.push((labels[k] || k) + reason);
        });
        if (msgs.length) return msgs.join('；');
      }
      return (r && r.message) || fallback;
    }

    function showSection(key) {
      root.querySelectorAll('[data-ai-section]').forEach(function (sec) {
        sec.hidden = sec.dataset.aiSection !== key;
      });
      root.querySelectorAll('[data-tab]').forEach(function (btn) {
        btn.classList.toggle('active', btn.dataset.tab === key);
      });
      if (!loaded[key]) { loaded[key] = true; loadSection(key); }
    }
    window.__shtongAiManageShow = function (key) { showSection(key); };

    function loadSection(key) {
      if (key === 'channels') loadChannels();
      else if (key === 'models') { loadChannelsIntoModelForm(); loadModels(); }
      else if (key === 'apps') loadApps();
      else if (key === 'vocab') loadVocab();
      else if (key === 'keys') loadKeys();
      else if (key === 'quotas') { loadEntitlements(); loadQuotaLogs(); }
      else if (key === 'logs') loadLogs();
      else if (key === 'stats') loadSummary();
      else if (key === 'redeem') loadRedeemCodes();
      else if (key === 'config') loadConfig();
    }

    /* ---- AI渠道管理 ---- */
    function loadChannels() {
      api('/ai/channels').then(function (r) {
        var list = (r.data || []);
        channelsCache = list;
        el('channels').innerHTML = list.map(function (c) {
          return '<tr><td>' + c.id + '</td><td>' + esc(c.name) + '</td><td>' + esc(c.provider) + '</td><td>' + esc(c.base_url) + '</td>'
            + '<td>' + (c.key_configured ? '已配置' : '未配置') + '</td>'
            + '<td>' + (c.backup_keys_count ? c.backup_keys_count + ' 把' : '-') + '</td>'
            + '<td>' + (c.is_default ? '默认' : '-') + '</td>'
            + '<td>' + (c.enabled ? '已启用' : '已停用') + '</td>'
            + '<td><button class="secondary small" data-ch-test="' + c.id + '">连通测试</button>'
            + (c.is_default ? '' : '<button class="secondary small" data-ch-default="' + c.id + '">设默认</button>')
            + '<button class="secondary small" data-ch-toggle="' + c.id + '" data-enabled="' + (c.enabled ? '0' : '1') + '">' + (c.enabled ? '停用' : '启用') + '</button>'
            + '<button class="secondary small" data-ch-edit="' + c.id + '">编辑</button>'
            + '<button class="danger small" data-ch-delete="' + c.id + '">删除</button></td></tr>';
        }).join('') || '<tr><td colspan="9" class="empty">暂无AI渠道</td></tr>';
        bindChannelButtons();
      }).catch(function () {});
    }
    function bindChannelButtons() {
      root.querySelectorAll('[data-ch-test]').forEach(function (btn) {
        btn.onclick = function () {
          el('channel-test-result').textContent = '连通测试中…';
          api('/ai/channels/test', { method: 'POST', body: JSON.stringify({ id: Number(btn.dataset.chTest) }) }).then(function (r) {
            var d = r.data || {};
            if (r.status === 'success') {
              if (d.keys && d.keys.length) {
                el('channel-test-result').textContent = '连通测试（共 ' + d.keys.length + ' 把）：' + d.keys.map(function (k) {
                  var keyNote = k.key_valid === true ? '密钥有效' : k.key_valid === false ? '密钥无效' : '密钥未校验';
                  return k.label + (k.ok ? '通过' : '失败') + '（HTTP ' + k.status + '，' + k.elapsed_ms + 'ms，' + keyNote + (k.models != null ? '，模型 ' + k.models + ' 个' : '') + (k.error && !k.ok ? '，' + k.error : '') + '）';
                }).join('；');
              } else {
                var keyNote = d.key_valid === true ? '，密钥有效' : d.key_valid === false ? '，密钥无效' : '，密钥未校验';
                el('channel-test-result').textContent = d.ok
                  ? '连通测试成功：HTTP ' + d.status + '，耗时 ' + d.elapsed_ms + 'ms' + keyNote + (d.models != null ? '，模型 ' + d.models + ' 个' : '')
                  : '连通测试失败：' + (d.error || ('HTTP ' + d.status)) + '，耗时 ' + d.elapsed_ms + 'ms' + keyNote;
              }
            } else { el('channel-test-result').textContent = '连通测试失败：' + failMsg(r, '未知错误'); }
          }).catch(function () { el('channel-test-result').textContent = '连通测试请求失败'; });
        };
      });
      root.querySelectorAll('[data-ch-default]').forEach(function (btn) {
        btn.onclick = function () {
          api('/ai/channels/set-default', { method: 'POST', body: JSON.stringify({ id: Number(btn.dataset.chDefault) }) }).then(function (r) {
            alert(failMsg(r, '已设为默认渠道')); loadChannels();
          }).catch(function () { alert('设置默认渠道失败'); });
        };
      });
      root.querySelectorAll('[data-ch-toggle]').forEach(function (btn) {
        btn.onclick = function () {
          api('/ai/channels/toggle', { method: 'POST', body: JSON.stringify({ id: Number(btn.dataset.chToggle), enabled: btn.dataset.enabled === '1' }) }).then(function () { loadChannels(); });
        };
      });
      root.querySelectorAll('[data-ch-edit]').forEach(function (btn) {
        btn.onclick = function () {
          var c = null;
          channelsCache.forEach(function (x) { if (String(x.id) === btn.dataset.chEdit) c = x; });
          if (!c) return;
          editingChannelId = c.id;
          field('ch-name').value = c.name;
          field('ch-provider').value = c.provider;
          field('ch-base-url').value = c.base_url;
          field('ch-api-key').value = '';
          field('ch-backup-keys').value = '';
          field('ch-clear-backup-keys').value = '0';
          field('ch-sort').value = c.sort;
          field('ch-is-default').value = c.is_default ? '1' : '0';
          el('channel-edit-hint').textContent = '正在编辑渠道 #' + c.id + '（密钥留空表示不改动；已配置 ' + (c.backup_keys_count || 0) + ' 把备用密钥，备用密钥留空表示不改动）';
          el('cancel-channel-edit').hidden = false;
        };
      });
      root.querySelectorAll('[data-ch-delete]').forEach(function (btn) {
        btn.onclick = function () {
          if (!confirm('确定删除该AI渠道吗？引用它的模型将解除渠道关联。')) return;
          api('/ai/channels/delete', { method: 'POST', body: JSON.stringify({ id: Number(btn.dataset.chDelete) }) }).then(function (r) {
            alert(failMsg(r, '渠道已删除')); loadChannels();
          }).catch(function () { alert('删除渠道失败'); });
        };
      });
    }
    function saveChannel() {
      var baseUrl = field('ch-base-url').value.trim();
      // 用户常只填 openrouter.ai/api/v1 这类无协议地址，后端 url 校验会 422；
      // 这里自动补 https://，仍由后端校验兜底。
      if (baseUrl && baseUrl.indexOf('://') === -1) baseUrl = 'https://' + baseUrl;
      var body = {
        name: field('ch-name').value.trim(),
        provider: field('ch-provider').value.trim(),
        base_url: baseUrl,
        sort: Number(field('ch-sort').value || 0),
        is_default: field('ch-is-default').value === '1',
      };
      if (!body.name || !body.provider || !body.base_url) { alert('请填写渠道名称、服务商与 Base URL'); return; }
      var key = field('ch-api-key').value;
      if (key) body.api_key = key;
      var backups = field('ch-backup-keys').value.split('\n').map(function (x) { return x.trim(); }).filter(Boolean);
      if (backups.length) body.backup_keys = backups;
      if (field('ch-clear-backup-keys').value === '1') body.clear_backup_keys = true;
      var path = '/ai/channels/create';
      if (editingChannelId) { path = '/ai/channels/update'; body.id = editingChannelId; }
      api(path, { method: 'POST', body: JSON.stringify(body) }).then(function (r) {
        if (r.status === 'success') {
          alert('渠道已保存'); resetChannelForm(); loadChannels();
        } else { alert(failMsg(r, '保存渠道失败')); }
      }).catch(function () { alert('保存渠道失败'); });
    }
    function resetChannelForm() {
      editingChannelId = null;
      ['ch-name', 'ch-provider', 'ch-base-url', 'ch-api-key', 'ch-backup-keys'].forEach(function (n) { field(n).value = ''; });
      field('ch-clear-backup-keys').value = '0';
      field('ch-sort').value = '0';
      field('ch-is-default').value = '0';
      el('channel-edit-hint').textContent = '';
      el('cancel-channel-edit').hidden = true;
    }

    /* ---- AI模型目录 ---- */
    function loadChannelsIntoModelForm() {
      api('/ai/channels').then(function (r) {
        var list = (r.data || []);
        channelsCache = list;
        var sel = field('m-channel-id');
        sel.innerHTML = '<option value="">不指定</option>' + list.map(function (c) {
          return '<option value="' + c.id + '">' + esc(c.name) + '（' + esc(c.provider) + '）</option>';
        }).join('');
      }).catch(function () {});
    }
    function renderCategories(byCategory) {
      var host = el('model-categories');
      if (!host) return;
      var cats = [['top', '顶级模型'], ['open', '开源模型'], ['free', '免费模型']];
      var clientLimits = { top: 5, open: 2, free: 3 };
      var updated = byCategory && byCategory.updated_at
        ? '最近同步 ' + new Date(byCategory.updated_at * 1000).toLocaleString() + '（每12小时自动同步，客户端下发顶级5+开源2+免费3、一公司一模型）'
        : '尚未同步三分类，点「同步三分类」立即抓取';
      host.innerHTML = '<div class="muted">' + esc(updated) + '</div>' + cats.map(function (pair) {
        var list = (byCategory && byCategory[pair[0]]) || [];
        var seenCompany = {}, clientCount = 0;
        return '<h3>' + pair[1] + '（' + list.length + '）</h3><div class="table-wrap"><table>'
          + '<thead><tr><th>名次</th><th>模型</th><th>名称</th><th>公司</th><th>智能指数</th><th>首字延迟</th><th>单价（入/出）</th><th>状态</th><th>手工调整</th></tr></thead><tbody>'
          + (list.map(function (m) {
              var company = m.company || m.provider || '';
              var inClient = !seenCompany[company] && clientCount < clientLimits[pair[0]];
              if (inClient) { seenCompany[company] = true; clientCount++; }
              var catOptions = cats.map(function (c) {
                return '<option value="' + c[0] + '"' + (c[0] === pair[0] ? ' selected' : '') + '>' + c[1] + '</option>';
              }).join('');
              return '<tr><td>#' + m.category_rank + (inClient ? ' <span class="badge">客户端</span>' : '')
                + (m.manual ? ' <span class="badge">手工</span>' : '') + '</td>'
                + '<td>' + esc(m.id) + '</td><td>' + esc(m.name) + '</td><td>' + esc(company) + '</td>'
                + '<td>' + (m.intelligence_index != null ? m.intelligence_index : '-') + '</td>'
                + '<td>' + (m.first_token_ms != null ? m.first_token_ms + 'ms' : '-') + '</td>'
                + '<td>' + (m.prompt_price != null ? m.prompt_price : '-') + ' / ' + (m.completion_price != null ? m.completion_price : '-') + '</td>'
                + '<td>' + (m.available ? '可用' : '已停用') + '</td>'
                + '<td><select data-cat-move="' + esc(m.id) + '">' + catOptions + '</select> '
                + '<button class="secondary small" data-cat-rank="' + esc(m.id) + '" data-cat="' + pair[0] + '" data-rank="' + Math.max(1, m.category_rank - 1) + '">上移</button>'
                + '<button class="secondary small" data-cat-rank="' + esc(m.id) + '" data-cat="' + pair[0] + '" data-rank="' + Math.min(pair[0] === 'top' ? 20 : 10, m.category_rank + 1) + '">下移</button>'
                + '<button class="danger small" data-cat-remove="' + esc(m.id) + '" data-cat="' + pair[0] + '">移除</button></td></tr>';
            }).join('') || '<tr><td colspan="9" class="empty">暂无，等待同步</td></tr>')
          + '</tbody></table></div>';
      }).join('');
      function manual(body) {
        api('/ai/model-categories/manual', { method: 'POST', body: JSON.stringify(body) })
          .then(function (r) { if (r.status !== 'success') alert(failMsg(r, '手工调整失败')); loadModels(); });
      }
      host.querySelectorAll('[data-cat-move]').forEach(function (sel) {
        sel.onchange = function () { manual({ model_id: sel.dataset.catMove, category: sel.value, action: 'move' }); };
      });
      host.querySelectorAll('[data-cat-rank]').forEach(function (btn) {
        btn.onclick = function () { manual({ model_id: btn.dataset.catRank, category: btn.dataset.cat, rank: Number(btn.dataset.rank), action: 'move' }); };
      });
      host.querySelectorAll('[data-cat-remove]').forEach(function (btn) {
        btn.onclick = function () {
          if (confirm('将该模型移出本类？同步时不会自动回填。')) {
            manual({ model_id: btn.dataset.catRemove, category: btn.dataset.cat, action: 'remove' });
          }
        };
      });
    }
    function loadModels() {
      api('/ai/models').then(function (r) {
        renderCategories(r.data && r.data.by_category);
        var byProvider = (r.data && r.data.by_provider) || {};
        var providers = Object.keys(byProvider);
        el('models').innerHTML = providers.length ? providers.map(function (p) {
          return '<h3>AI模型公司：' + esc(p) + '</h3><div class="table-wrap"><table>'
            + '<thead><tr><th>AI模型</th><th>名称</th><th>类型</th><th>精选</th><th>上下文</th><th>单价（入/出）</th><th>倍率（入/出）</th><th>状态</th><th></th></tr></thead><tbody>'
            + byProvider[p].map(function (m) {
              return '<tr><td>' + esc(m.id) + '</td><td>' + esc(m.name) + '</td><td>' + esc(m.kind) + '</td>'
                + '<td>' + (m.is_featured ? '<span class="badge">精选 #' + (m.featured_sort != null ? m.featured_sort : 0) + '</span>' : '-') + '</td><td>' + (m.context_length || '-') + '</td>'
                + '<td>' + (m.prompt_price != null ? m.prompt_price : '-') + ' / ' + (m.completion_price != null ? m.completion_price : '-') + '</td>'
                + '<td>×' + (m.prompt_multiplier != null ? m.prompt_multiplier : 1) + ' / ×' + (m.completion_multiplier != null ? m.completion_multiplier : 1) + '</td>'
                + '<td>' + (m.enabled ? '已启用' : '已停用') + '</td>'
                + '<td><button class="secondary small" data-model-featured="' + esc(m.id) + '" data-featured="' + (m.is_featured ? '0' : '1') + '">' + (m.is_featured ? '取消精选' : '设精选') + '</button>'
                + '<button class="secondary small" data-model-toggle="' + esc(m.id) + '" data-enabled="' + (m.enabled ? '0' : '1') + '">' + (m.enabled ? '停用' : '启用') + '</button>'
                + '<button class="secondary small" data-model-edit="' + esc(m.id) + '">编辑</button>'
                + '<button class="danger small" data-model-delete="' + esc(m.id) + '">删除</button></td></tr>';
            }).join('') + '</tbody></table></div>';
        }).join('') : '<div class="empty">暂无AI模型，请先同步</div>';
        root.querySelectorAll('[data-model-toggle]').forEach(function (btn) {
          btn.onclick = function () {
            api('/ai/models/toggle', { method: 'POST', body: JSON.stringify({ model_id: btn.dataset.modelToggle, enabled: btn.dataset.enabled === '1' }) })
              .then(function () { loadModels(); });
          };
        });
        root.querySelectorAll('[data-model-featured]').forEach(function (btn) {
          btn.onclick = function () {
            api('/ai/models/update', { method: 'POST', body: JSON.stringify({ model_id: btn.dataset.modelFeatured, is_featured: btn.dataset.featured === '1' }) })
              .then(function (r) { if (r.status !== 'success') alert(failMsg(r, '精选标记保存失败')); loadModels(); });
          };
        });
        root.querySelectorAll('[data-model-edit]').forEach(function (btn) {
          btn.onclick = function () {
            api('/ai/models').then(function (r) {
              var found = null;
              Object.keys((r.data && r.data.by_provider) || {}).forEach(function (p) {
                ((r.data.by_provider[p]) || []).forEach(function (m) { if (m.id === btn.dataset.modelEdit) found = m; });
              });
              if (!found) { alert('模型不存在'); return; }
              editingModelId = found.id;
              field('m-model-id').value = found.id;
              field('m-model-id').disabled = true;
              field('m-name').value = found.name;
              field('m-provider').value = found.provider;
              field('m-kind').value = found.kind || 'chat';
              field('m-context').value = found.context_length || '';
              field('m-prompt-price').value = found.prompt_price != null ? found.prompt_price : '';
              field('m-completion-price').value = found.completion_price != null ? found.completion_price : '';
              field('m-prompt-mult').value = found.prompt_multiplier != null ? found.prompt_multiplier : '';
              field('m-completion-mult').value = found.completion_multiplier != null ? found.completion_multiplier : '';
              field('m-channel-id').value = found.channel_id != null ? String(found.channel_id) : '';
              field('m-sort').value = found.sort != null ? found.sort : '0';
              field('m-enabled').value = found.enabled ? '1' : '0';
              field('m-is-featured').value = found.is_featured ? '1' : '0';
              field('m-featured-sort').value = found.featured_sort != null ? found.featured_sort : '0';
              field('m-max-output').value = found.max_output_tokens != null ? found.max_output_tokens : '';
              field('m-default-temperature').value = found.default_params && found.default_params.temperature != null ? found.default_params.temperature : '';
              field('m-default-top-p').value = found.default_params && found.default_params.top_p != null ? found.default_params.top_p : '';
              field('m-tagline').value = found.tagline || '';
              el('model-edit-hint').textContent = '正在编辑模型 ' + found.id + '（价格/倍率留空表示不改动）';
              el('cancel-model-edit').hidden = false;
            });
          };
        });
        root.querySelectorAll('[data-model-delete]').forEach(function (btn) {
          btn.onclick = function () {
            if (!confirm('确定删除模型 ' + btn.dataset.modelDelete + ' 吗？同步可能重新拉回上游在售模型。')) return;
            api('/ai/models/delete', { method: 'POST', body: JSON.stringify({ model_id: btn.dataset.modelDelete }) }).then(function (r) {
              alert(failMsg(r, '模型已删除')); loadModels();
            }).catch(function () { alert('删除模型失败'); });
          };
        });
      }).catch(function () {});
    }
    function saveModel() {
      var body = {
        model_id: field('m-model-id').value.trim(),
        name: field('m-name').value.trim(),
        provider: field('m-provider').value.trim(),
        kind: field('m-kind').value,
        sort: Number(field('m-sort').value || 0),
        enabled: field('m-enabled').value === '1',
        is_featured: field('m-is-featured').value === '1',
        featured_sort: Number(field('m-featured-sort').value || 0),
      };
      if (!body.model_id || !body.name || !body.provider) { alert('请填写模型 ID、名称与服务商'); return; }
      var ctx = field('m-context').value;
      if (ctx !== '') body.context_length = Number(ctx);
      var pp = field('m-prompt-price').value.trim();
      if (pp !== '') body.prompt_price = pp;
      var cp = field('m-completion-price').value.trim();
      if (cp !== '') body.completion_price = cp;
      var pm = field('m-prompt-mult').value.trim();
      if (pm !== '') body.prompt_multiplier = Number(pm);
      var cm = field('m-completion-mult').value.trim();
      if (cm !== '') body.completion_multiplier = Number(cm);
      var ch = field('m-channel-id').value;
      if (ch !== '') body.channel_id = Number(ch);
      var mo = field('m-max-output').value;
      if (mo !== '') body.max_output_tokens = Number(mo);
      var dt = field('m-default-temperature').value;
      if (dt !== '') body.default_temperature = Number(dt);
      var dp = field('m-default-top-p').value;
      if (dp !== '') body.default_top_p = Number(dp);
      var tg = field('m-tagline').value.trim();
      if (tg !== '') body.tagline = tg;
      var path = '/ai/models/create';
      if (editingModelId) { path = '/ai/models/update'; body.model_id = editingModelId; }
      api(path, { method: 'POST', body: JSON.stringify(body) }).then(function (r) {
        if (r.status === 'success') {
          alert('模型已保存'); resetModelForm(); loadModels();
        } else { alert(failMsg(r, '保存模型失败')); }
      }).catch(function () { alert('保存模型失败'); });
    }
    function resetModelForm() {
      editingModelId = null;
      ['m-model-id', 'm-name', 'm-provider', 'm-context', 'm-prompt-price', 'm-completion-price', 'm-prompt-mult', 'm-completion-mult', 'm-max-output', 'm-default-temperature', 'm-default-top-p', 'm-tagline'].forEach(function (n) { field(n).value = ''; });
      field('m-model-id').disabled = false;
      field('m-kind').value = 'chat';
      field('m-sort').value = '0';
      field('m-enabled').value = '1';
      field('m-is-featured').value = '0';
      field('m-featured-sort').value = '0';
      field('m-channel-id').value = '';
      el('model-edit-hint').textContent = '';
      el('cancel-model-edit').hidden = true;
    }
    function syncModels() {
      api('/ai/sync-models', { method: 'POST', body: '{}' }).then(function (r) {
        alert(failMsg(r, 'AI模型同步完成')); loadModels();
      }).catch(function () { alert('AI模型同步失败'); });
    }
    function syncCategories() {
      api('/ai/model-categories/sync', { method: 'POST', body: '{}' }).then(function (r) {
        if (r.status === 'success') {
          var d = r.data || {};
          alert('三分类同步完成：顶级 ' + (d.top || []).length + '、开源 ' + (d.open || []).length
            + '、免费 ' + (d.free || []).length + '，首字探测成功 ' + (d.probed || 0) + ' 个');
        } else { alert(failMsg(r, '三分类同步失败（保留旧名单）')); }
        loadModels();
      }).catch(function () { alert('三分类同步失败（保留旧名单）'); });
    }

    /* ---- 应用列表管理 ---- */
    function loadApps() {
      api('/ai/internal-apps').then(function (r) {
        var d = r.data || {};
        var list = d.apps || [];
        appsCache = list;
        var rule = d.default_model_rule || {}, mainDefault = d.main_default_model || {};
        el('default-rule').textContent = '全站默认模型口径：' + (rule.mode === 'specified' ? '指定 ' + (rule.model || '') : '自动选可用免费模型')
          + '；当前主对话默认：' + (mainDefault.model || '无') + (mainDefault.notice ? '（' + mainDefault.notice + '）' : '')
          + '。改口径走 AI系统配置 default_model_rule 或各应用下方设置。';
        var catLabels = { top: '顶级', open: '开源', free: '免费' };
        var adminPool = [];
        ['top', 'open', 'free'].forEach(function (cat) {
          (((d.model_categories || {})[cat]) || []).forEach(function (m) {
            adminPool.push({ id: m.id, name: m.name, category: cat });
          });
        });
        el('apps').innerHTML = list.map(function (a, idx) {
          var allowedSet = {};
          (a.allowed_models || []).forEach(function (id) { allowedSet[id] = true; });
          var poolForApp = adminPool.length ? adminPool : (a.models || []);
          var models = poolForApp.map(function (m) {
            var checked = a.allowed_models == null
              ? (a.models || []).some(function (x) { return x.id === m.id && x.allowed; })
              : !!allowedSet[m.id];
            return '<label style="display:inline-block;margin:2px 10px 2px 0"><input type="checkbox" data-app-model="' + esc(a.key) + '" value="' + esc(m.id) + '"' + (checked ? ' checked' : '') + '> '
              + esc(m.name) + ' <span class="muted">(' + (catLabels[m.category] || m.category) + ')</span></label>';
          }).join('');
          var defaultInPool = poolForApp.some(function (m) { return m.id === a.configured_default_model; });
          var options = '<option value="">未指定（自动选可用免费）</option>'
            + (a.configured_default_model && !defaultInPool
              ? '<option value="' + esc(a.configured_default_model) + '" selected>' + esc(a.configured_default_model) + '（专用模型）</option>' : '')
            + poolForApp.map(function (m) {
            return '<option value="' + esc(m.id) + '"' + (a.configured_default_model === m.id ? ' selected' : '') + '>' + esc(m.name) + '</option>';
          }).join('');
          var prog = a.program || {};
          var registryRow = '<div style="margin:8px 0">名称 <input data-app-name="' + esc(a.key) + '" value="' + esc(a.name) + '" style="width:160px"> '
            + '注释 <input data-app-desc="' + esc(a.key) + '" value="' + esc(a.description || '') + '" style="width:340px"> '
            + '<button class="secondary small" data-app-registry-save="' + esc(a.key) + '">保存名称/注释' + (a.is_builtin ? '' : '/程序') + '</button>'
            + (a.is_builtin ? ' <span class="muted">内置应用不可删除</span>'
              : ' <button class="danger small" data-app-delete="' + esc(a.key) + '" data-name="' + esc(a.name) + '">删除应用</button>')
            + (a.is_builtin ? '' : '<br>欢迎语 <input data-app-welcome="' + esc(a.key) + '" value="' + esc(prog.welcome || '') + '" style="width:340px">'
              + '<br><label>程序本体（系统提示词）</label><textarea data-app-system-prompt="' + esc(a.key) + '" rows="3" style="width:100%">' + esc(prog.system_prompt || '') + '</textarea>')
            + '</div>';
          return '<div style="border:1px solid hsl(var(--border, 214.3 31.8% 91.4%));border-radius:var(--radius, 0.5rem);padding:12px;margin-bottom:12px">'
            + '<div><b>' + esc(a.name) + '</b> <span class="muted">' + esc(a.key)
            + ' · ' + (a.is_builtin ? '内置程序' : '后台添加的程序') + (a.desktop_only ? ' · 桌面端专属' : '') + '</span> '
            + '<span class="muted">' + esc(a.description || '') + '</span></div>'
            + registryRow
            + '<div style="margin:8px 0">开关 <select data-app-enabled="' + esc(a.key) + '"><option value="1"' + (a.enabled ? ' selected' : '') + '>启用</option><option value="0"' + (!a.enabled ? ' selected' : '') + '>停用</option></select> '
            + '默认口径 <select data-app-default-mode="' + esc(a.key) + '"><option value="auto_free"' + (a.default_mode !== 'specified' ? ' selected' : '') + '>自动选可用免费</option><option value="specified"' + (a.default_mode === 'specified' ? ' selected' : '') + '>指定模型</option></select> '
            + '默认模型 <select data-app-default="' + esc(a.key) + '">' + options + '</select> '
            + '<span class="muted">当前默认：' + esc(a.default_model || '无') + (a.default_model_notice ? '（' + esc(a.default_model_notice) + '）' : '') + '</span><br>'
            + '宣传语 <input data-app-slogan="' + esc(a.key) + '" value="' + esc(a.slogan || '') + '" style="width:320px"> '
            + '为你推荐 <select data-app-recommended="' + esc(a.key) + '"><option value="1"' + (a.recommended ? ' selected' : '') + '>推荐</option><option value="0"' + (!a.recommended ? ' selected' : '') + '>不推荐</option></select> '
            + '推荐排序 <input data-app-recommend-sort="' + esc(a.key) + '" type="number" value="' + (a.recommend_sort || 0) + '" style="width:70px"> '
            + '<button class="secondary small" data-app-move="' + esc(a.key) + '" data-dir="-1">上移</button>'
            + '<button class="secondary small" data-app-move="' + esc(a.key) + '" data-dir="1">下移</button>'
            + '<button class="primary small" data-app-save="' + esc(a.key) + '">保存</button><br>'
            + '<span class="muted">总使用次数 ' + (a.total_use_count || 0) + '（' + (a.total_user_count || 0) + ' 人）' + (a.retired ? ' · 已取消（融入AI对话）' : '') + '</span> '
            + '搜索关键词 <input data-app-keywords="' + esc(a.key) + '" value="' + esc((a.search_keywords || []).join(',')) + '" style="width:260px" placeholder="逗号分隔"> '
            + '须VPN <select data-app-vpn="' + esc(a.key) + '"><option value=""' + (a.requires_vpn == null ? ' selected' : '') + '>自动判断</option><option value="1"' + (a.requires_vpn === true ? ' selected' : '') + '>必须</option><option value="0"' + (a.requires_vpn === false ? ' selected' : '') + '>不需要</option></select> '
            + '适合场景 <input data-app-vpn-scenes="' + esc(a.key) + '" value="' + esc((a.vpn_scenes || []).join(',')) + '" style="width:160px" placeholder="如 ai,general"> '
            + '节点范围 <input data-app-vpn-scope="' + esc(a.key) + '" value="' + esc((a.vpn_node_scope || []).join(',')) + '" style="width:160px" placeholder="地区/组，逗号分隔"></div>'
            + '<div>可用模型（勾选可用，未勾选置灰）：<br>' + models + '</div>'
            + '</div>';
        }).join('') || '<div class="empty">暂无应用</div>';
        root.querySelectorAll('[data-app-save]').forEach(function (btn) {
          btn.onclick = function () {
            var key = btn.dataset.appSave;
            var allowed = [];
            root.querySelectorAll('[data-app-model="' + key + '"]:checked').forEach(function (box) { allowed.push(box.value); });
            var cur = (appsCache || []).filter(function (x) { return x.key === key; })[0];
            var poolIds = {};
            root.querySelectorAll('[data-app-model="' + key + '"]').forEach(function (box) { poolIds[box.value] = true; });
            ((cur && cur.allowed_models) || []).forEach(function (id) {
              if (!poolIds[id] && allowed.indexOf(id) < 0) allowed.push(id);
            });
            var body = {
              key: key,
              enabled: root.querySelector('[data-app-enabled="' + key + '"]').value === '1',
              default_mode: root.querySelector('[data-app-default-mode="' + key + '"]').value,
              default_model: root.querySelector('[data-app-default="' + key + '"]').value || null,
              slogan: root.querySelector('[data-app-slogan="' + key + '"]').value || null,
              recommended: root.querySelector('[data-app-recommended="' + key + '"]').value === '1',
              recommend_sort: Number(root.querySelector('[data-app-recommend-sort="' + key + '"]').value || 0),
              allowed_models: allowed,
              search_keywords: root.querySelector('[data-app-keywords="' + key + '"]').value.split(/[,，]/).map(function (x) { return x.trim(); }).filter(Boolean),
              requires_vpn: root.querySelector('[data-app-vpn="' + key + '"]').value === '' ? null : root.querySelector('[data-app-vpn="' + key + '"]').value === '1',
              vpn_scenes: root.querySelector('[data-app-vpn-scenes="' + key + '"]').value.split(/[,，]/).map(function (x) { return x.trim(); }).filter(Boolean),
              vpn_node_scope: root.querySelector('[data-app-vpn-scope="' + key + '"]').value.split(/[,，]/).map(function (x) { return x.trim(); }).filter(Boolean)
            };
            api('/ai/internal-apps/update', { method: 'POST', body: JSON.stringify(body) }).then(function (r) {
              alert(failMsg(r, r.status === 'success' ? '已保存' : '保存失败'));
              loadApps();
            }).catch(function () { alert('保存失败'); });
          };
        });
        root.querySelectorAll('[data-app-registry-save]').forEach(function (btn) {
          btn.onclick = function () {
            var key = btn.dataset.appRegistrySave;
            var body = {
              key: key,
              name: root.querySelector('[data-app-name="' + key + '"]').value,
              description: root.querySelector('[data-app-desc="' + key + '"]').value
            };
            var sp = root.querySelector('[data-app-system-prompt="' + key + '"]');
            if (sp) body.system_prompt = sp.value;
            var wc = root.querySelector('[data-app-welcome="' + key + '"]');
            if (wc) body.welcome = wc.value;
            api('/ai/internal-apps/registry-update', { method: 'POST', body: JSON.stringify(body) }).then(function (r) {
              alert(failMsg(r, r.status === 'success' ? '已保存，名称与注释已同步到应用页' : '保存失败'));
              loadApps();
            }).catch(function () { alert('保存失败'); });
          };
        });
        root.querySelectorAll('[data-app-delete]').forEach(function (btn) {
          btn.onclick = function () {
            if (!confirm('删除应用「' + btn.dataset.name + '」（' + btn.dataset.appDelete + '）？删除后应用页不再展示，用户已安装的也不可用。')) return;
            api('/ai/internal-apps/delete', { method: 'POST', body: JSON.stringify({ key: btn.dataset.appDelete }) }).then(function (r) {
              alert(failMsg(r, r.status === 'success' ? '已删除' : '删除失败'));
              loadApps();
            }).catch(function () { alert('删除失败'); });
          };
        });
        root.querySelectorAll('[data-app-move]').forEach(function (btn) {
          btn.onclick = function () {
            var keys = appsCache.map(function (x) { return x.key; });
            var idx = keys.indexOf(btn.dataset.appMove);
            var swap = idx + Number(btn.dataset.dir);
            if (idx < 0 || swap < 0 || swap >= keys.length) return;
            var tmp = keys[idx]; keys[idx] = keys[swap]; keys[swap] = tmp;
            api('/ai/internal-apps/sort', { method: 'POST', body: JSON.stringify({ keys: keys }) })
              .then(function () { loadApps(); });
          };
        });
      }).catch(function () {});
    }

    /* ---- 词库管理（方案11 英语背单词） ---- */
    var vocabBooks = [], vocabWordsPage = 1, vocabWordsLast = 1, vocabImportCsv = '';
    function vocabBookId() { return Number(field('v-word-book').value || 0); }
    function loadVocab() {
      api('/ai/vocab/books').then(function (r) {
        vocabBooks = r.data && r.data.books || [];
        el('vocab-books').innerHTML = '<div class="table-wrap"><table><thead><tr><th>ID</th><th>key</th><th>名称</th><th>词数</th><th>版本</th><th>大小</th><th>状态</th><th>操作</th></tr></thead><tbody>'
          + vocabBooks.map(function (b) {
            return '<tr><td>' + b.id + '</td><td>' + esc(b.key) + '</td><td>' + esc(b.name) + (b.is_trial ? '（试用）' : '')
              + '</td><td>' + b.word_count + '</td><td>v' + b.version + '</td><td>' + Math.round(b.download_size / 1024) + 'KB</td><td>'
              + (b.enabled ? '上架' : '下架') + '</td><td><button class="secondary small" data-vocab-edit="' + b.id + '">编辑</button>'
              + '<button class="danger small" data-vocab-del="' + b.id + '" data-key="' + esc(b.key) + '">删除</button></td></tr>';
          }).join('') + '</tbody></table></div>';
        field('v-word-book').innerHTML = vocabBooks.map(function (b) {
          return '<option value="' + b.id + '">' + esc(b.name) + '（' + esc(b.key) + '）</option>';
        }).join('');
        root.querySelectorAll('[data-vocab-edit]').forEach(function (btn) {
          btn.onclick = function () {
            var b = vocabBooks.filter(function (x) { return String(x.id) === btn.dataset.vocabEdit; })[0];
            if (!b) return;
            field('v-book-id').value = b.id; field('v-book-key').value = b.key;
            field('v-book-name').value = b.name; field('v-book-sort').value = b.sort;
            field('v-book-enabled').value = b.enabled ? '1' : '0'; field('v-book-desc').value = b.description || '';
            field('v-word-book').value = b.id; vocabWordsPage = 1; loadVocabWords();
          };
        });
        root.querySelectorAll('[data-vocab-del]').forEach(function (btn) {
          btn.onclick = function () {
            var confirmKey = prompt('删除词书须二次确认：请输入词书 key（' + btn.dataset.key + '）。用户进度不删除。');
            if (!confirmKey) return;
            api('/ai/vocab/books/delete', { method: 'POST', body: JSON.stringify({ id: Number(btn.dataset.vocabDel), confirm: confirmKey }) })
              .then(function (r) { alert(failMsg(r, '已删除')); loadVocab(); });
          };
        });
        loadVocabWords();
      }).catch(function () {});
    }
    function loadVocabWords() {
      if (!vocabBookId()) return;
      var q = '/ai/vocab/words?book_id=' + vocabBookId() + '&page=' + vocabWordsPage + '&per_page=50'
        + (field('v-word-search').value ? '&search=' + encodeURIComponent(field('v-word-search').value) : '');
      api(q).then(function (r) {
        var d = r.data || {}; vocabWordsLast = d.last_page || 1;
        el('vocab-words-page').textContent = '第 ' + (d.page || 1) + ' / ' + vocabWordsLast + ' 页，共 ' + (d.total || 0) + ' 词';
        el('vocab-words').innerHTML = '<div class="table-wrap"><table><thead><tr><th>单词</th><th>音标</th><th>释义</th><th>状态</th><th>操作</th></tr></thead><tbody>'
          + (d.data || []).map(function (w) {
            return '<tr><td>' + esc(w.word) + '</td><td>' + esc(w.phonetic) + '</td><td>' + esc((w.meaning || '').slice(0, 60))
              + '</td><td>' + esc(w.status) + '</td><td><button class="secondary small" data-vword-edit="' + w.id + '">编辑</button>'
              + '<button class="danger small" data-vword-del="' + w.id + '">删除</button></td></tr>';
          }).join('') + '</tbody></table></div>';
        root.querySelectorAll('[data-vword-del]').forEach(function (btn) {
          btn.onclick = function () {
            if (!confirm('删除该单词？已学记录保留，增量同步下发墓碑。')) return;
            api('/ai/vocab/words/delete', { method: 'POST', body: JSON.stringify({ id: Number(btn.dataset.vwordDel) }) })
              .then(function (r) { alert(failMsg(r, '已删除')); loadVocab(); });
          };
        });
        root.querySelectorAll('[data-vword-edit]').forEach(function (btn) {
          btn.onclick = function () {
            var row = btn.closest('tr');
            field('v-word-id').value = btn.dataset.vwordEdit;
            field('v-word-word').value = row.children[0].textContent;
            field('v-word-phonetic').value = row.children[1].textContent;
          };
        });
      }).catch(function () {});
    }
    function vocabImport(preview) {
      var file = field('v-import-file').files[0];
      var send = function (csv) {
        api('/ai/vocab/import', { method: 'POST', body: JSON.stringify({
          book_id: vocabBookId(), csv: csv, duplicate: field('v-import-dup').value, preview: preview }) })
          .then(function (r) {
            var d = r.data || {};
            el('vocab-msg').textContent = failMsg(r, (preview ? '预览：' : '导入完成：')
              + '新增 ' + (d.created || 0) + '、更新 ' + (d.updated || 0) + '、跳过 ' + (d.skipped || 0)
              + '、失败 ' + ((d.errors || []).length) + (d.version ? '、新版本 v' + d.version : ''));
            if (!preview) loadVocab();
          });
      };
      if (file) { var reader = new FileReader(); reader.onload = function () { send(String(reader.result || '')); }; reader.readAsText(file); }
      else if (vocabImportCsv) send(vocabImportCsv);
      else alert('请先选择 CSV 文件');
    }

    /* ---- AI虚拟密钥 ---- */
    function loadKeys() {
      var q = '/ai/keys?page=' + keysPage + '&per_page=20';
      if (el('key-filter-user').value) q += '&user_id=' + encodeURIComponent(el('key-filter-user').value);
      if (el('key-filter-enabled').value !== '') q += '&enabled=' + el('key-filter-enabled').value;
      api(q).then(function (r) {
        var d = r.data || {};
        keysLastPage = d.last_page || 1;
        el('keys-page').textContent = '第 ' + (d.page || keysPage) + ' / ' + keysLastPage + ' 页，共 ' + (d.total || 0) + ' 条';
        el('keys').innerHTML = (d.data || []).map(function (k) {
          return '<tr><td>' + k.id + '</td><td>' + k.user_id + (k.email ? '<br><span class="muted">' + esc(k.email) + '</span>' : '') + '</td>'
            + '<td>' + esc(k.name) + '</td><td>' + esc(k.key_prefix) + '…</td>'
            + '<td>' + (k.sub_quota_cents == null ? '不限' : yuan(k.sub_quota_cents)) + '</td>'
            + '<td>' + yuan(k.used_cents) + '</td>'
            + '<td>' + (k.month_requests || 0) + '</td>'
            + '<td>' + yuan(k.month_cost_cents) + '</td>'
            + '<td>' + (k.enabled ? '已启用' : '已停用') + '</td>'
            + '<td><button class="secondary small" data-key-toggle="' + k.id + '" data-enabled="' + (k.enabled ? '0' : '1') + '">' + (k.enabled ? '停用' : '启用') + '</button>'
            + '<button class="danger small" data-key-delete="' + k.id + '">删除</button></td></tr>';
        }).join('') || '<tr><td colspan="10" class="empty">暂无虚拟密钥</td></tr>';
        root.querySelectorAll('[data-key-toggle]').forEach(function (btn) {
          btn.onclick = function () {
            api('/ai/keys/toggle', { method: 'POST', body: JSON.stringify({ id: Number(btn.dataset.keyToggle), enabled: btn.dataset.enabled === '1' }) })
              .then(function () { loadKeys(); });
          };
        });
        root.querySelectorAll('[data-key-delete]').forEach(function (btn) {
          btn.onclick = function () {
            if (!confirm('确定删除该虚拟密钥吗？使用它的应用将立即无法调用。')) return;
            api('/ai/keys/delete', { method: 'POST', body: JSON.stringify({ id: Number(btn.dataset.keyDelete) }) }).then(function (r) {
              alert(failMsg(r, '密钥已删除')); loadKeys();
            }).catch(function () { alert('删除密钥失败'); });
          };
        });
      }).catch(function () {});
    }
    function createKey() {
      var userId = Number(field('k-user-id').value);
      var name = field('k-name').value.trim();
      if (!userId || !name) { alert('请填写用户ID与密钥名称'); return; }
      var body = { user_id: userId, name: name };
      var sub = field('k-sub-quota').value;
      if (sub !== '') body.sub_quota_cents = Math.round(parseFloat(sub) * 100);
      var allowed = field('k-allowed-models').value.trim();
      if (allowed) body.allowed_models = allowed.split(',').map(function (s) { return s.trim(); }).filter(Boolean);
      var exp = field('k-expires').value;
      if (exp) body.expires_at = Math.floor(new Date(exp + 'T00:00:00').getTime() / 1000);
      api('/ai/keys/create', { method: 'POST', body: JSON.stringify(body) }).then(function (r) {
        if (r.status === 'success' && r.data && r.data.api_key) {
          el('new-key-box').hidden = false;
          el('new-key-value').value = r.data.api_key;
          alert('虚拟密钥已创建，明文只显示一次，请立即复制保存');
          loadKeys();
        } else { alert(failMsg(r, '创建密钥失败')); }
      }).catch(function () { alert('创建密钥失败'); });
    }

    /* ---- AI用户额度 ---- */
    function loadEntitlements() {
      var q = '/ai/entitlements?page=' + entPage + '&per_page=20';
      if (el('quota-q').value.trim()) q += '&q=' + encodeURIComponent(el('quota-q').value.trim());
      api(q).then(function (r) {
        var d = r.data || {};
        entLastPage = d.last_page || 1;
        el('ent-page').textContent = '第 ' + (d.page || entPage) + ' / ' + entLastPage + ' 页，共 ' + (d.total || 0) + ' 条';
        el('entitlements').innerHTML = (d.data || []).map(function (e) {
          return '<tr><td>' + e.user_id + '</td><td>' + esc(e.email || '-') + '</td>'
            + '<td>' + yuan(e.quota_cny_cents) + '</td><td>' + yuan(e.used_cny_cents) + '</td>'
            + '<td>' + yuan(e.remaining_cny_cents) + '</td><td>' + yuan(e.extra_quota_cny_cents) + '</td>'
            + '<td>' + (e.key_limit == null ? '-' : e.key_limit) + '</td>'
            + '<td>' + (e.status === 'disabled' ? '已停用' : e.active ? '已启用' : '未开通') + '</td>'
            + '<td><input type="number" step="0.01" placeholder="增减金额（元）" style="width:130px" data-adjust="' + e.user_id + '"></td>'
            + '<td><button class="secondary small" data-adjust-btn="' + e.user_id + '">调整</button>'
            + '<button class="secondary small" data-ent-toggle="' + e.user_id + '" data-enabled="' + (e.status === 'disabled' ? '1' : '0') + '">' + (e.status === 'disabled' ? '启用' : '停用') + '</button>'
            + '<button class="secondary small" data-ent-reset="' + e.user_id + '">重置已用</button></td></tr>';
        }).join('') || '<tr><td colspan="10" class="empty">暂无AI额度记录</td></tr>';
        root.querySelectorAll('[data-adjust-btn]').forEach(function (btn) {
          btn.onclick = function () {
            var input = root.querySelector('[data-adjust="' + btn.dataset.adjustBtn + '"]');
            var delta = Math.round(parseFloat(input.value) * 100);
            if (!delta) { alert('请输入增减金额'); return; }
            api('/ai/adjust-quota', { method: 'POST', body: JSON.stringify({ user_id: Number(btn.dataset.adjustBtn), delta_cents: delta }) }).then(function (r) {
              alert(failMsg(r, 'AI额度已调整')); loadEntitlements(); loadQuotaLogs();
            }).catch(function () { alert('调整额度失败'); });
          };
        });
        root.querySelectorAll('[data-ent-toggle]').forEach(function (btn) {
          btn.onclick = function () {
            var enabling = btn.dataset.enabled === '1';
            if (!enabling && !confirm('确定停用该用户的 AI 权益吗？停用后其虚拟密钥与内置聊天将无法调用（已购额度保留）。')) return;
            api('/ai/entitlements/toggle', { method: 'POST', body: JSON.stringify({ user_id: Number(btn.dataset.entToggle), enabled: enabling }) }).then(function (r) {
              alert(failMsg(r, enabling ? 'AI 权益已启用' : 'AI 权益已停用')); loadEntitlements(); loadQuotaLogs();
            }).catch(function () { alert('切换 AI 权益失败'); });
          };
        });
        root.querySelectorAll('[data-ent-reset]').forEach(function (btn) {
          btn.onclick = function () {
            if (!confirm('确定重置该用户本月已用额度吗？月额度已用将清零（超额包不动），操作记入审计日志。')) return;
            api('/ai/entitlements/reset-usage', { method: 'POST', body: JSON.stringify({ user_id: Number(btn.dataset.entReset) }) }).then(function (r) {
              alert(failMsg(r, '本月已用额度已重置')); loadEntitlements(); loadQuotaLogs();
            }).catch(function () { alert('重置已用额度失败'); });
          };
        });
      }).catch(function () {});
    }
    function loadQuotaLogs() {
      var q = '/ai/quota-logs?page=' + qlogPage + '&per_page=20';
      if (el('quota-log-user').value) q += '&user_id=' + encodeURIComponent(el('quota-log-user').value);
      api(q).then(function (r) {
        var d = r.data || {};
        qlogLastPage = d.last_page || 1;
        el('qlog-page').textContent = '第 ' + (d.page || qlogPage) + ' / ' + qlogLastPage + ' 页，共 ' + (d.total || 0) + ' 条';
        el('quota-logs').innerHTML = (d.data || []).map(function (l) {
          return '<tr><td>' + l.id + '</td><td>' + l.user_id + (l.email ? '<br><span class="muted">' + esc(l.email) + '</span>' : '') + '</td>'
            + '<td>' + (l.delta_cents >= 0 ? '+' : '') + yuan(l.delta_cents) + '</td><td>' + esc(l.reason) + '</td>'
            + '<td>' + (l.admin_email ? esc(l.admin_email) : (l.admin_id || '-')) + '</td><td>' + time(l.created_at) + '</td></tr>';
        }).join('') || '<tr><td colspan="6" class="empty">暂无额度变动日志</td></tr>';
      }).catch(function () {});
    }

    /* ---- AI消费日志 ---- */
    function loadLogs() {
      var q = '/ai/usage-logs?page=' + logPage + '&per_page=20';
      if (el('log-user-id').value) q += '&user_id=' + encodeURIComponent(el('log-user-id').value);
      if (el('log-model-id').value) q += '&model_id=' + encodeURIComponent(el('log-model-id').value);
      if (el('log-status').value) q += '&status=' + encodeURIComponent(el('log-status').value);
      if (el('log-from').value) q += '&from=' + encodeURIComponent(el('log-from').value);
      if (el('log-to').value) q += '&to=' + encodeURIComponent(el('log-to').value);
      api(q).then(function (r) {
        var d = r.data || {};
        logLastPage = d.last_page || 1;
        el('logs-page').textContent = '第 ' + (d.page || logPage) + ' / ' + logLastPage + ' 页，共 ' + (d.total || 0) + ' 条';
        el('logs').innerHTML = (d.data || []).map(function (l) {
          return '<tr><td>' + l.id + '</td><td>' + l.user_id + '</td><td>' + esc(l.model_id) + '</td><td>' + esc(l.endpoint) + '</td>'
            + '<td>' + (l.prompt_tokens || 0) + ' / ' + (l.completion_tokens || 0) + '</td><td>' + yuan(l.cost_cents) + '</td>'
            + '<td>' + esc(l.status) + '</td><td>' + time(l.created_at) + '</td></tr>';
        }).join('') || '<tr><td colspan="8" class="empty">暂无AI调用日志</td></tr>';
      }).catch(function () {});
    }

    /* ---- AI统计 ---- */
    function loadSummary() {
      var q = '/ai/usage-summary';
      var params = [];
      if (el('summary-from').value) params.push('from=' + encodeURIComponent(el('summary-from').value));
      if (el('summary-to').value) params.push('to=' + encodeURIComponent(el('summary-to').value));
      if (params.length) q += '?' + params.join('&');
      api(q).then(function (r) {
        var d = r.data || {};
        el('summary-total').textContent = 'AI统计（' + (d.month || '') + '）总费用 ' + yuan(d.total_cost_cents) + '，总请求 ' + (d.total_requests || 0);
        el('summary-models').innerHTML = (d.by_model || []).map(function (m) {
          return '<tr><td>' + esc(m.model_id) + '</td><td>' + m.requests + '</td><td>' + yuan(m.cost_cents) + '</td><td>' + (m.prompt_tokens || 0) + '</td><td>' + (m.completion_tokens || 0) + '</td></tr>';
        }).join('') || '<tr><td colspan="5" class="empty">暂无AI用量</td></tr>';
        el('summary-users').innerHTML = (d.by_user || []).map(function (u) {
          return '<tr><td>' + u.user_id + '</td><td>' + u.requests + '</td><td>' + yuan(u.cost_cents) + '</td></tr>';
        }).join('') || '<tr><td colspan="3" class="empty">暂无AI用量</td></tr>';
      }).catch(function () {});
    }

    /* ---- AI兑换码 ---- */
    function loadRedeemCodes() {
      var q = '/ai/redeem-codes?page=' + redeemPage + '&per_page=20';
      if (el('redeem-filter-status').value) q += '&status=' + el('redeem-filter-status').value;
      api(q).then(function (r) {
        var d = r.data || {};
        redeemLastPage = d.last_page || 1;
        el('redeem-page').textContent = '第 ' + (d.page || redeemPage) + ' / ' + redeemLastPage + ' 页，共 ' + (d.total || 0) + ' 条';
        el('redeem-codes').innerHTML = (d.data || []).map(function (c) {
          return '<tr><td>' + c.id + '</td><td>' + esc(c.code) + '</td><td>' + yuan(c.amount_cents) + '</td>'
            + '<td>' + (c.status === 'active' ? '未使用' : c.status === 'redeemed' ? '已兑换' : '已作废') + '</td>'
            + '<td>' + (c.used_by_email ? esc(c.used_by_email) : (c.used_by || '-')) + '</td><td>' + time(c.used_at) + '</td><td>' + esc(c.batch || '-') + '</td><td>' + dateOnly(c.expires_at) + '</td>'
            + '<td>' + (c.status === 'active' ? '<button class="danger small" data-redeem-void="' + c.id + '">作废</button>' : '-') + '</td></tr>';
        }).join('') || '<tr><td colspan="9" class="empty">暂无兑换码</td></tr>';
        root.querySelectorAll('[data-redeem-void]').forEach(function (btn) {
          btn.onclick = function () {
            if (!confirm('确定作废该兑换码吗？作废后不可恢复。')) return;
            api('/ai/redeem-codes/void', { method: 'POST', body: JSON.stringify({ id: Number(btn.dataset.redeemVoid) }) }).then(function (r) {
              alert(failMsg(r, '兑换码已作废')); loadRedeemCodes();
            }).catch(function () { alert('作废兑换码失败'); });
          };
        });
      }).catch(function () {});
    }
    function generateRedeem() {
      var amount = parseFloat(el('redeem-amount').value);
      var count = Number(el('redeem-count').value || 1);
      if (!amount || amount <= 0) { alert('请填写兑换码面额（元）'); return; }
      var body = { amount_cents: Math.round(amount * 100), count: count };
      var exp = el('redeem-expires').value;
      if (exp) body.expires_at = Math.floor(new Date(exp + 'T23:59:59').getTime() / 1000);
      api('/ai/redeem-codes/generate', { method: 'POST', body: JSON.stringify(body) }).then(function (r) {
        if (r.status === 'success') {
          alert('已生成 ' + (r.data.codes || []).length + ' 张兑换码（批次 ' + r.data.batch + '）');
          loadRedeemCodes();
        } else { alert(failMsg(r, '生成兑换码失败')); }
      }).catch(function () { alert('生成兑换码失败'); });
    }

    /* ---- AI系统配置 ---- */
    function loadConfig() {
      api('/ai/config/fetch').then(function (r) {
        var d = r.data || {};
        root.querySelectorAll('[data-cfg]').forEach(function (input) {
          var v = d[input.dataset.cfg];
          input.value = v == null ? '' : (typeof v === 'boolean' ? (v ? '1' : '0') : v);
        });
        root.querySelectorAll('[data-alias]').forEach(function (input) { input.value = (d.aliases || {})[input.dataset.alias] || ''; });
        el('key-status').textContent = d.openrouter_key_configured ? 'AI密钥已配置' : 'AI密钥未配置';
      }).catch(function () {});
    }
    function saveConfig() {
      var body = { aliases: {} };
      root.querySelectorAll('[data-cfg]').forEach(function (input) {
        var v = input.value;
        if (['chat_image_input_enabled','web_search_enabled','web_search_default_enabled'].indexOf(input.dataset.cfg) >= 0) body[input.dataset.cfg] = v === '1';
        else if (input.dataset.cfg === 'chat_default_model') body[input.dataset.cfg] = v.trim() === '' ? null : v.trim();
        else body[input.dataset.cfg] = input.type === 'number' ? Number(v) : v;
      });
      root.querySelectorAll('[data-alias]').forEach(function (input) { if (input.value) body.aliases[input.dataset.alias] = input.value; });
      api('/ai/config/save', { method: 'POST', body: JSON.stringify(body) }).then(function (r) {
        alert(failMsg(r, 'AI配置已保存')); loadConfig();
      }).catch(function () { alert('AI配置保存失败'); });
    }

    // 顶部子菜单点击：切页的同时把 hash 同步为 #/ai/<section>，使刷新/前进后退
    // 恢复到当前页；壳页面的 MutationObserver→rAF 补挂会按可见页同步 activeSection，
    // 不会再把顶部切换打回左侧菜单的旧 section。
    function goSection(key) {
      showSection(key);
      try {
        if (window.location.hash !== '#/ai/' + key) {
          window.history.pushState(null, '', window.location.pathname + window.location.search + '#/ai/' + key);
        }
      } catch (e) {}
    }
    root.querySelectorAll('[data-tab]').forEach(function (btn) {
      btn.onclick = function () { goSection(btn.dataset.tab); };
    });
    el('save-channel').onclick = saveChannel;
    el('cancel-channel-edit').onclick = resetChannelForm;
    el('load-channels').onclick = loadChannels;
    el('save-model').onclick = saveModel;
    el('cancel-model-edit').onclick = resetModelForm;
    el('load-models').onclick = loadModels;
    el('sync-models').onclick = syncModels;
    el('sync-categories').onclick = syncCategories;
    el('load-apps').onclick = loadApps;
    var createAppBtn = el('create-app');
    if (createAppBtn) createAppBtn.onclick = function () {
      var body = {
        key: field('na-key').value.trim(),
        name: field('na-name').value.trim(),
        description: field('na-desc').value.trim(),
        slogan: field('na-slogan').value.trim(),
        placeholder: field('na-placeholder').value.trim(),
        welcome: field('na-welcome').value.trim(),
        system_prompt: field('na-system-prompt').value,
        enabled: field('na-enabled').value === '1'
      };
      var sortVal = field('na-sort').value;
      if (sortVal !== '') body.sort = Number(sortVal);
      if (!body.key || !body.name) { alert('请填写应用标识 key 与应用名称'); return; }
      api('/ai/internal-apps/create', { method: 'POST', body: JSON.stringify(body) }).then(function (r) {
        alert(failMsg(r, r.status === 'success' ? '已添加，名称与注释已同步到应用页' : '添加失败'));
        if (r.status === 'success') {
          ['na-key','na-name','na-desc','na-slogan','na-placeholder','na-welcome','na-sort','na-system-prompt']
            .forEach(function (f) { field(f).value = ''; });
        }
        loadApps();
      }).catch(function () { alert('添加失败'); });
    };
    el('load-vocab').onclick = loadVocab;
    el('load-vocab-words').onclick = function () { vocabWordsPage = 1; loadVocabWords(); };
    el('vocab-words-prev').onclick = function () { if (vocabWordsPage > 1) { vocabWordsPage--; loadVocabWords(); } };
    el('vocab-words-next').onclick = function () { if (vocabWordsPage < vocabWordsLast) { vocabWordsPage++; loadVocabWords(); } };
    el('save-vocab-book').onclick = function () {
      api('/ai/vocab/books/save', { method: 'POST', body: JSON.stringify({
        id: field('v-book-id').value ? Number(field('v-book-id').value) : undefined,
        key: field('v-book-key').value, name: field('v-book-name').value,
        sort: Number(field('v-book-sort').value || 0), enabled: field('v-book-enabled').value === '1',
        description: field('v-book-desc').value }) }).then(function (r) { alert(failMsg(r, '已保存')); loadVocab(); });
    };
    el('save-vocab-word').onclick = function () {
      api('/ai/vocab/words/save', { method: 'POST', body: JSON.stringify({
        id: field('v-word-id').value ? Number(field('v-word-id').value) : undefined,
        book_id: vocabBookId(), word: field('v-word-word').value,
        phonetic: field('v-word-phonetic').value, pos: field('v-word-pos').value,
        meaning: field('v-word-meaning').value, example: field('v-word-example').value,
        status: field('v-word-status').value }) }).then(function (r) { alert(failMsg(r, '已保存')); loadVocab(); });
    };
    el('preview-vocab-import').onclick = function () { vocabImport(true); };
    el('do-vocab-import').onclick = function () { vocabImport(false); };
    el('export-vocab').onclick = function () {
      fetch('/api/v2/' + securePath + '/ai/vocab/export?book_id=' + vocabBookId(),
        { headers: { 'Authorization': token() } }).then(function (r) { return r.blob(); })
        .then(function (blob) {
          var a = document.createElement('a');
          a.href = URL.createObjectURL(blob); a.download = 'vocab.csv'; a.click();
          setTimeout(function () { URL.revokeObjectURL(a.href); }, 2000);
        }).catch(function () { alert('导出失败'); });
    };
    el('load-vocab-versions').onclick = function () {
      api('/ai/vocab/versions?book_id=' + vocabBookId()).then(function (r) {
        var list = (r.data || {}).versions || [];
        el('vocab-versions').innerHTML = list.map(function (v) {
          return '<div>v' + v.version + ' ' + esc(v.change_summary || '') + ' <span class="muted">' + esc(v.created_at || '') + '</span> '
            + '<button class="secondary small" data-vocab-rollback="' + v.version + '">回滚到此版</button></div>';
        }).join('') || '<div class="empty">暂无版本记录</div>';
        root.querySelectorAll('[data-vocab-rollback]').forEach(function (btn) {
          btn.onclick = function () {
            if (!confirm('回滚到版本 v' + btn.dataset.vocabRollback + '？将生成新版本，记审计。')) return;
            api('/ai/vocab/rollback', { method: 'POST', body: JSON.stringify({
              book_id: vocabBookId(), version: Number(btn.dataset.vocabRollback) }) })
              .then(function (r) { alert(failMsg(r, '已回滚')); loadVocab(); });
          };
        });
      });
    };
    el('create-key').onclick = createKey;
    el('load-keys').onclick = function () { keysPage = 1; loadKeys(); };
    el('keys-prev').onclick = function () { if (keysPage > 1) { keysPage--; loadKeys(); } };
    el('keys-next').onclick = function () { if (keysPage < keysLastPage) { keysPage++; loadKeys(); } };
    el('load-entitlements').onclick = function () { entPage = 1; loadEntitlements(); };
    el('ent-prev').onclick = function () { if (entPage > 1) { entPage--; loadEntitlements(); } };
    el('ent-next').onclick = function () { if (entPage < entLastPage) { entPage++; loadEntitlements(); } };
    el('load-quota-logs').onclick = function () { qlogPage = 1; loadQuotaLogs(); };
    el('qlog-prev').onclick = function () { if (qlogPage > 1) { qlogPage--; loadQuotaLogs(); } };
    el('qlog-next').onclick = function () { if (qlogPage < qlogLastPage) { qlogPage++; loadQuotaLogs(); } };
    el('load-logs').onclick = function () { logPage = 1; loadLogs(); };
    el('logs-prev').onclick = function () { if (logPage > 1) { logPage--; loadLogs(); } };
    el('logs-next').onclick = function () { if (logPage < logLastPage) { logPage++; loadLogs(); } };
    el('load-summary').onclick = loadSummary;
    el('load-redeem').onclick = function () { redeemPage = 1; loadRedeemCodes(); };
    el('generate-redeem').onclick = generateRedeem;
    el('redeem-prev').onclick = function () { if (redeemPage > 1) { redeemPage--; loadRedeemCodes(); } };
    el('redeem-next').onclick = function () { if (redeemPage < redeemLastPage) { redeemPage++; loadRedeemCodes(); } };
    el('save-config').onclick = saveConfig;
    showSection(section || 'channels');
  };
  document.querySelectorAll('[data-shtong-ai-manage-auto-init]').forEach(function (el) {
    var params = new URLSearchParams(window.location.search);
    window.__shtongAiManageInit(el, params.get('section') || 'channels');
  });
</script>
@endunless
