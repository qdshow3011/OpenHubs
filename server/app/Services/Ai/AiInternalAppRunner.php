<?php

namespace App\Services\Ai;

use App\Models\AiInternalApp;
use App\Models\User;

/**
* 内部应用运行实现（AI应用修改方案+更新方案11）：八个应用统一走 AiGatewayService
* 预留/结算账本，余额不足/试用锁定由账本拒绝（人话错误），失败不扣费。
* 只做服务端规划与生成；Skydive 执行在桌面客户端安全门后，服务端不执行。
*/
class AiInternalAppRunner
{
public function __construct(
private AiGatewayService $gateway,
private AiInternalAppService $catalog,
) {
}

/**
* @return array{model:string,cost_cents:int,result:array}
* @throws AiQuotaException
*/
public function run(User $user, AiInternalApp $app,?string $model, string $input, array $options): array
{
if (!$app->enabled) {
throw new AiQuotaException('该应用暂时不可用', 403, 'app_disabled');
}
// 方案11：带图请求（联网图片搜索/拍照识题）默认模型须支持图片，从支持图片的可用免费模型选
$needsImage = $app->key === 'learn'
|| ($app->key === 'search' && self::extractImages($options) !== []);
$model = $model ?: $this->catalog->defaultModelForApp($app, $needsImage ? 'image' : null);
if (!$model) {
throw new AiQuotaException('该应用暂无可用模型，请联系管理员配置', 503, 'no_model_available');
}
// 置灰模型不可选：池内且不 allowed 的拒绝；池外模型（如后台勾选的池外
// 生图模型）以 allowed_models 配置为准放行
$pool = $this->catalog->poolForApp($app);
foreach ($pool as $entry) {
if ($entry['id'] === $model &&!$this->catalog->isAllowed($app, $entry)) {
throw new AiQuotaException('该模型不支持本应用，请换一个模型', 400, 'model_not_allowed_for_app');
}
}
if ($app->allowed_models!== null &&!in_array($model, (array) $app->allowed_models, true)) {
throw new AiQuotaException('该模型不支持本应用，请换一个模型', 400, 'model_not_allowed_for_app');
}
if ($needsImage && !$this->catalog->modelSupportsImage($model, $app)) {
$recommended = array_column($this->catalog->imageCapableModels($app), 'name');
throw new AiQuotaException(
'当前模型不支持图片输入，请切换到支持图片的模型'
. ($recommended !== [] ? '（推荐：' . implode('、', array_slice($recommended, 0, 3)) . '）' : ''),
400, 'model_no_image');
}

try {
return $this->dispatch($app, $user, $model, $input, $options);
} catch (AiQuotaException $e) {
// 方案3.8口径：上游繁忙/超时自动切换同类可用模型重试一次
if ($e->errorCode !== 'upstream_error') {
throw $e;
}
$fallback = null;
foreach (['free', 'open', 'top'] as $category) {
foreach ($pool as $entry) {
if ($entry['category'] === $category && $entry['id'] !== $model
&& $this->catalog->isAllowed($app, $entry)
&& (!$needsImage || $this->catalog->supportsImage($entry))) {
$fallback = $entry['id'];
break 2;
}
}
}
if (!$fallback) {
throw $e;
}
return $this->dispatch($app, $user, $fallback, $input, $options);
}
}

private function dispatch(AiInternalApp $app, User $user, string $model, string $input, array $options): array
{
return match ($app->key) {
'image' => $this->runImage($user, $model, $input, $options),
'search' => $this->runSearch($user, $model, $input, $options),
'translate' => $this->runTranslate($user, $model, $input, $options),
'learn' => $this->runPhoto($user, $model, $input, $options),
'ppt' => $this->runPpt($user, $model, $input, $options),
'data' => $this->runData($user, $model, $input, $options),
'skydive' => $this->runSkydive($user, $model, $input, $options),
'words' => $this->runWords($user, $model, $input, $options),
default => $app->programType() === 'chat'
? $this->runGenericChat($app, $user, $model, $input, $options)
: throw new AiQuotaException('应用不存在', 404, 'app_not_found'),
};
}

/**
* 通用对话程序（方案2第6项）：后台手工添加的应用，program.system_prompt
* 即程序本体，服务端按定义真运行（走同一计费账本），不是占位。
*/
private function runGenericChat(AiInternalApp $app, User $user, string $model, string $input, array $options): array
{
$text = $this->requireInput($input, '请输入内容');
$program = $app->programArray();
$system = trim((string) ($program['system_prompt'] ?? ''));
if ($system === '') {
$system = '你是「' . $app->name . '」，' . trim((string) ($app->description ?? ''))
. '。回答简洁、准确；不确定时明确说明，不编造。';
}
$image = $options['image'] ?? null;
$reply = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => $system],
$this->userMessage($text, is_string($image) ? $image : null),
], ['endpoint_label' => 'app:' . $app->key]);
return [
'model' => $reply['model'],
'cost_cents' => $reply['cost_cents'],
'result' => [
'text' => $reply['text'],
'extra' => ['kind' => 'generic_chat', 'program_type' => 'chat'],
],
];
}

private function requireInput(string $input, string $message): string
{
$input = trim($input);
if ($input === '') {
throw new AiQuotaException($message, 400, 'input_required');
}
return $input;
}

/** 多模态用户消息：文本 + 可选图片 dataURI */
private function userMessage(string $text,?string $imageDataUri): array
{
if (is_string($imageDataUri) && $imageDataUri!== '') {
return ['role' => 'user', 'content' => [
['type' => 'text', 'text' => $text],
['type' => 'image_url', 'image_url' => ['url' => $imageDataUri]],
]];
}
return ['role' => 'user', 'content' => $text];
}


/** 从 options 提取图片 dataURI 列表（images[] 优先，兼容单图 image） */
public static function extractImages(array $options): array
{
$images = [];
foreach ((array) ($options['images'] ?? []) as $image) {
if (is_string($image) && $image !== '') {
$images[] = $image;
}
}
if ($images === [] && is_string($options['image'] ?? null) && $options['image'] !== '') {
$images[] = $options['image'];
}
return $images;
}

/**
* 校验上传图片（方案 1.8/1.9）：张数/单张大小上限读应用 config
* （max_images 默认 4、max_image_mb 默认 10），格式 JPG/PNG/WebP/HEIC。
* 超限人话拒绝且不扣费（校验在调用上游前）。
*/
private function validateImages(AiInternalApp $app, array $images): array
{
$config = is_array($app->config) ? $app->config : [];
$maxImages = max(1, (int) ($config['max_images'] ?? 4));
$maxBytes = max(1, (int) ($config['max_image_mb'] ?? 10)) * 1024 * 1024;
if (count($images) > $maxImages) {
throw new AiQuotaException("一次最多上传 {$maxImages} 张图片", 400, 'too_many_images');
}
foreach ($images as $image) {
if (!preg_match('#^data:image/(jpeg|jpg|png|webp|heic|heif);base64,#i', $image, $m)) {
throw new AiQuotaException('图片格式不支持，请上传 JPG、PNG、WebP 或 HEIC 图片', 400, 'image_format_unsupported');
}
$base64 = substr($image, strpos($image, ',') + 1);
$bytes = (int) (strlen(rtrim($base64, '=')) * 3 / 4);
if ($bytes > $maxBytes) {
throw new AiQuotaException('单张图片不能超过 ' . (int) ($config['max_image_mb'] ?? 10) . 'MB，请压缩后重试', 400, 'image_too_large');
}
}
return $images;
}

/** 多图多模态用户消息 */
private function userMessageWithImages(string $text, array $images): array
{
if ($images === []) {
return ['role' => 'user', 'content' => $text];
}
$content = [['type' => 'text', 'text' => $text]];
foreach ($images as $image) {
$content[] = ['type' => 'image_url', 'image_url' => ['url' => $image]];
}
return ['role' => 'user', 'content' => $content];
}

// ---------------- 图像生成 ----------------

private function runImage(User $user, string $model, string $input, array $options): array
{
$prompt = $this->requireInput($input, '请先描述想生成的图像');
$count = (int) ($options['count']?? 1);
if (!in_array($count, [1, 2, 4], true)) {
throw new AiQuotaException('生成张数只能选 1、2 或 4 张', 400, 'invalid_count');
}
$sizeRatio = (string) ($options['size_ratio']?? '1:1');
if (!in_array($sizeRatio, ['1:1', '3:4', '4:3', '9:16', '16:9'], true)) {
throw new AiQuotaException('尺寸比例不支持', 400, 'invalid_size_ratio');
}
$images = [];
$texts = [];
$cost = 0;
for ($i = 0; $i < $count; $i++) {
// 逐张调用、逐张结算；中途失败已生成的保留并只收已生成部分，
// 一张都没生成时异常上抛（账本已释放预留、不扣费）
try {
$generated = $this->gateway->handleImage($user, $prompt, $model, [
'size_ratio' => $sizeRatio,
'reference_image' => $options['reference_image']?? null,
]);
} catch (AiQuotaException $e) {
if ($images === []) {
throw $e;
}
$texts[] = '第 '. ($i + 1). ' 张生成失败，已保留前 '. count($images). ' 张';
break;
}
$images = array_merge($images, $generated['images']);
if ($generated['text']!== '') {
$texts[] = $generated['text'];
}
$cost += $generated['cost_cents'];
}
return [
'model' => $model,
'cost_cents' => $cost,
'result' => [
'text' => implode("\n", $texts),
'images' => $images,
'extra' => ['size_ratio' => $sizeRatio, 'count' => count($images)],
],
];
}

// ---------------- 联网搜索（方案 1.8：含图片搜索） ----------------

private function runSearch(User $user, string $model, string $input, array $options): array
{
if (!config('ai.web_search_enabled', true)) {
throw new AiQuotaException('联网搜索暂时不可用', 403, 'web_search_disabled');
}
$app = AiInternalApp::findByKey('search');
$images = $this->validateImages($app, self::extractImages($options));
$question = trim($input);
if ($question === '' && $images === []) {
throw new AiQuotaException('请输入要搜索的问题，或上传图片搜索', 400, 'input_required');
}
$price = (int) config('ai.web_search_price_cents', 16);
$recognition = null;
$recognitionCost = 0;
$searchQuestion = $question;
if ($images !== []) {
// 第一段：支持图片的模型识别图片内容（主体/文字OCR/场景）并给出检索关键词
$recognize = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => '你是图片识别助手。识别用户图片的主体、图中文字（OCR）与场景，'
. '只输出 JSON，不要解释文字，格式：{"subject":"主体","ocr_text":"图中文字，没有则空",'
. '"scene":"场景","keywords":["检索关键词1","检索关键词2"],"uncertain":false}。'
. '识别不确定时 uncertain 置 true 并在 subject 中明示不确定，不得冒充确定结论。'],
$this->userMessageWithImages(
$question !== '' ? '用户问题：' . $question . '。请结合问题识别图片并给出联网检索关键词。'
: '请识别图片内容并给出联网检索关键词。',
$images),
], ['endpoint_label' => 'app:search+recognize']);
$recognitionCost = $recognize['cost_cents'];
$parsed = self::parseJsonObject($recognize['text']);
$recognition = [
'subject' => is_string($parsed['subject'] ?? null) ? trim($parsed['subject']) : trim($recognize['text']),
'ocr_text' => is_string($parsed['ocr_text'] ?? null) ? trim($parsed['ocr_text']) : '',
'scene' => is_string($parsed['scene'] ?? null) ? trim($parsed['scene']) : '',
'keywords' => array_values(array_filter(array_map(
fn ($k) => is_string($k) ? trim($k) : '', (array) ($parsed['keywords'] ?? [])))),
'uncertain' => (bool) ($parsed['uncertain'] ?? false),
];
$searchQuestion = trim(implode(' ', array_filter([
$question,
$recognition['subject'],
implode(' ', $recognition['keywords']),
$recognition['ocr_text'],
])));
if ($searchQuestion === '') {
$searchQuestion = '识别图片内容并检索相关公开信息';
}
}
// 第二段：以问题（图片搜索时含识别结果）联网检索，答案带来源、禁止编造引用
$messages = [[
'role' => 'system',
'content' => '你是联网搜索助手。基于实时检索到的公开网页回答问题：先给答案摘要，'
. '关键结论后以编号引用标注（如 [1][2]）对应来源；无法由来源支持的内容不得编造；'
. '来源说法冲突时明示冲突并并列各方说法；没有检索到相关信息时明说未检索到，'
. '不要用记忆冒充联网结果。'
. ($recognition !== null
? '用户上传了图片，图片识别结果如下（识别不确定处已明示，回答时须保留不确定口径）：'
. json_encode($recognition, JSON_UNESCAPED_UNICODE)
: ''),
]];
foreach ((array) ($options['history'] ?? []) as $turn) {
if (is_array($turn) && in_array($turn['role'] ?? '', ['user', 'assistant'], true)
&& is_string($turn['content'] ?? null)) {
$messages[] = ['role' => $turn['role'], 'content' => mb_substr($turn['content'], 0, 4000)];
}
}
$messages[] = ['role' => 'user', 'content' => $question !== '' ? $question : $searchQuestion];
$reply = $this->gateway->handleChatText($user, $model, $messages, [
'plugins' => [['id' => 'web', 'max_results' => max(1, min(20, (int) config('ai.web_search_max_results', 5)))]],
'reserve_extra_cents' => $price,
'web_search' => true,
'web_fee_cents' => $price,
'endpoint_label' => $images !== [] ? 'app:search+imgsearch' : 'app:search+web_search',
]);
$sources = self::extractSources($reply['raw']);
$text = $reply['text'];
if ($sources === []) {
$text = "未检索到相关公开信息来源，以下回答未经联网来源核实，请自行核实。\n\n" . $text;
}
if ($recognition !== null && $recognition['uncertain']) {
$text = "图片识别不完全确定，以下为最接近的检索结果，请结合图片核对。\n\n" . $text;
}
$total = $recognitionCost + $reply['cost_cents'];
return [
'model' => $reply['model'],
'cost_cents' => $total,
'result' => [
'text' => $text,
'sources' => $sources,
'extra' => array_filter([
'searched_at' => date('c'),
'image_search' => $images !== [],
'image_count' => count($images),
'recognition' => $recognition,
'stages' => $images !== [] ? ['上传图片', '识别内容', '联网检索', '生成答案'] : ['联网检索', '生成答案'],
// 计费分列：图片识别 Token（含图片输入）/ 搜索调用（含检索生成 Token 与搜索插件费）
'billing' => [
'image_recognition_cents' => $recognitionCost,
'search_cents' => $reply['cost_cents'],
'web_search_fee_cents' => (int)($reply['billing']['web_fee_cents'] ?? ($sources !== [] ? $price : 0)),
'model_fee_cents' => (int)($reply['billing']['model_fee_cents'] ?? 0),
'total_cents' => $total,
],
], fn ($v) => $v !== null),
],
];
}

/**
* 从 OpenRouter web 插件响应解析来源：choices[0].message.annotations[]
* （url_citation）优先，兼容 citations 顶层数组。只收真实返回的链接，
* 不生成不存在的标题/时间。
*
* @return array<int,array{title:string,site:string,url:string,published_at:?string,excerpt:string}>
*/
public static function extractSources(array $raw): array
{
return AiWebChatService::extractSources($raw);
}

// ---------------- 翻译助手 ----------------

private function runTranslate(User $user, string $model, string $input, array $options): array
{
$sourceLang = (string) ($options['source_lang']?? 'auto');
$targetLang = (string) ($options['target_lang']?? '');
if ($targetLang === '') {
throw new AiQuotaException('请选择目标语言', 400, 'target_lang_required');
}
if ($sourceLang!== 'auto' && $sourceLang === $targetLang) {
throw new AiQuotaException('源语言与目标语言相同，无需翻译', 400, 'same_language');
}
$image = $options['image']?? null;
$audioText = trim((string) ($options['audio_text']?? ''));
$text = trim($input)!== ''? trim($input): $audioText;
if ($text === '' &&!(is_string($image) && $image!== '')) {
throw new AiQuotaException('请输入要翻译的文字', 400, 'input_required');
}
$tone = match ((string) ($options['tone']?? 'default')) {
'formal' => '语气正式、书面化',
'casual' => '语气口语化、自然亲切',
default => '语气中性自然',
};
$terms = trim((string) ($options['terms']?? ''));
$system = '你是翻译助手。把用户内容翻译成'. $targetLang
. ($sourceLang === 'auto'? '（先自动检测源语言并在译文前一行明示检测结果）': '（源语言：'. $sourceLang. '）')
. '。保留原文段落结构、标点与专有名词；数字、网址、代码片段原样保留不译；'
. $tone. '。只输出译文（及必要的检测结果行），不要解释。'
. ($terms!== ''? '以下术语对照必须强制采用：'. $terms: '')
. (is_string($image) && $image!== ''? '用户附了图片：先识别图中文字，识别不清处明示、不编造，再翻译识别出的文字，原文与译文对照输出。': '');
$reply = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => $system],
$this->userMessage($text!== ''? $text: '请识别并翻译图片中的文字', is_string($image)? $image: null),
], ['endpoint_label' => 'app:translate']);
return [
'model' => $reply['model'],
'cost_cents' => $reply['cost_cents'],
'result' => [
'text' => $reply['text'],
'extra' => ['source_lang' => $sourceLang, 'target_lang' => $targetLang],
],
];
}

// ---------------- 拍照识题（方案 1.9：只保留拍照识题功能） ----------------

private function runPhoto(User $user, string $model, string $input, array $options): array
{
$app = AiInternalApp::findByKey('learn');
$images = $this->validateImages($app, self::extractImages($options));
$followUp = trim((string) ($options['follow_up'] ?? ''));
$recognizedInput = trim((string) ($options['recognized'] ?? ''));
$supplement = trim($input);
// 只保留拍照识题：新题必须带题目图片；无图纯文字提问入口已取消。
// 追问须带已识别题干（recognized）或 follow_up 标记且围绕该题。
if ($images === [] && $recognizedInput === '' && $followUp === '') {
throw new AiQuotaException('请先拍照或从相册选择题目图片上传', 400, 'photo_required');
}
$action = (string) ($options['action'] ?? ($images !== [] ? 'recognize' : 'explain'));
if (!in_array($action, ['recognize', 'explain'], true)) {
$action = $images !== [] ? 'recognize' : 'explain';
}
$system = '你是拍照识题辅导助手，定位为讲解辅导，不替代学生独立完成作业与考试；'
. '识别到考试进行中场景时只做知识点讲解、不直接给考试答案。';
if ($action === 'recognize' && $images !== []) {
// 第一段：只识别题干供用户核对修改（多题逐题拆分、识别不确定明示）
$reply = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => $system
. '只识别图片中的题目，不讲解。只输出 JSON，不要解释文字，格式：'
. '{"questions":[{"stem":"题干全文","uncertain":"识别不确定处说明，没有则空"}],"uncertain":false}。'
. '一图多题逐题拆分；文字、公式、图表信息完整转写；识别不清处在 uncertain 中明示，不得编造题干；'
. '图片不清无法识别时 questions 置空数组并在 uncertain 说明。'],
$this->userMessageWithImages(
$supplement !== '' ? '补充说明：' . $supplement : '请识别图片中的题目。', $images),
], ['endpoint_label' => 'app:photo+recognize']);
$parsed = self::parseJsonObject($reply['text']);
$questions = [];
foreach ((array) ($parsed['questions'] ?? []) as $q) {
if (is_array($q) && is_string($q['stem'] ?? null) && trim($q['stem']) !== '') {
$questions[] = ['stem' => trim($q['stem']),
'uncertain' => is_string($q['uncertain'] ?? null) ? trim($q['uncertain']) : ''];
}
}
if ($questions === []) {
throw new AiQuotaException('题目识别失败或图片不清，请重拍或换一张清晰的图片', 422, 'photo_recognize_failed');
}
return [
'model' => $reply['model'],
'cost_cents' => $reply['cost_cents'],
'result' => [
'text' => implode("\n\n", array_map(fn ($q) => $q['stem'], $questions)),
'extra' => [
'kind' => 'photo', 'action' => 'recognize', 'questions' => $questions,
'recognized' => $questions[0]['stem'],
'stages' => ['上传图片', '识别题干', '核对确认', '生成讲解'],
'billing' => ['token_cents' => $reply['cost_cents'], 'total_cents' => $reply['cost_cents']],
],
],
];
}
// 第二段：确认题干后步骤讲解（知识点→分步推导→结论→易错点），可带图一并讲解；追问只围绕该题
$stem = $recognizedInput !== '' ? $recognizedInput : $supplement;
$prompt = $followUp !== ''
? "题目：{$stem}\n学生追问：{$followUp}\n请只围绕这道题澄清追问。"
: ($stem !== '' ? "题目：{$stem}" . ($supplement !== '' && $supplement !== $stem ? "\n补充说明：{$supplement}" : '')
: '请识别图片中的题目并讲解。');
$reply = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => $system
. '做步骤讲解：先点明考查知识点，再分步推导/分析，最后给结论与易错点提示；不只给最终答案。'
. '一图多题逐题讲解。事实性内容无法确认时明示不确定，不编造出处。'
. ($images !== [] ? '用户附了题目图片：先在回答最前面以「题干：」一行给出识别出的题干供核对，识别不清处明示、不编造。' : '')],
$this->userMessageWithImages($prompt, $images),
], ['endpoint_label' => 'app:photo']);
$recognized = $recognizedInput !== '' ? $recognizedInput : null;
if ($recognized === null && preg_match('/题干：\s*(.+)/u', $reply['text'], $m)) {
$recognized = trim($m[1]);
}
return [
'model' => $reply['model'],
'cost_cents' => $reply['cost_cents'],
'result' => [
'text' => $reply['text'],
'extra' => array_filter([
'kind' => 'photo', 'action' => 'explain', 'recognized' => $recognized,
'stages' => ['上传图片', '识别题干', '核对确认', '生成讲解'],
'billing' => ['token_cents' => $reply['cost_cents'], 'total_cents' => $reply['cost_cents']],
], fn ($v) => $v !== null),
],
];
}

// ---------------- 英语背单词（方案 1.12：本体免费，AI 例句/讲解/词表按 Token 扣费） ----------------

private function runWords(User $user, string $model, string $input, array $options): array
{
$app = AiInternalApp::findByKey('words');
$config = is_array($app?->config) ? $app->config : [];
if (($config['ai_enabled'] ?? true) === false) {
throw new AiQuotaException('英语背单词 AI 功能暂时关闭，背单词本体仍可正常使用', 403, 'words_ai_disabled');
}
$action = (string) ($options['action'] ?? '');
$word = trim((string) ($options['word'] ?? '')) ?: trim($input);
$prompts = [
'ai_example' => ['AI 例句', '为英文单词生成 3 条例句（附中文翻译与难度标注），例句自然、贴近日常与考试语境；'
. '明示为 AI 生成、可能有误，释义以词库为准。'],
'ai_explain' => ['AI 讲解', '讲解英文单词的词根词源、记忆法、易混词辨析与常见搭配；'
. '明示为 AI 生成、可能有误，释义以词库为准。'],
'ai_wordlist' => ['AI 生成词表', '按用户主题生成英文词表（每行：单词 | 音标 | 中文释义），20 个以内；'
. '明示为 AI 生成、可能有误。'],
];
if (!isset($prompts[$action])) {
throw new AiQuotaException('背单词本体（学习/复习/测试/生词本/查词）免费不扣费，请走词库接口；'
. 'AI 功能请指定 action=ai_example/ai_explain/ai_wordlist', 400, 'words_action_required');
}
if ($word === '') {
throw new AiQuotaException('请输入单词或主题', 400, 'input_required');
}
[$label, $instruction] = $prompts[$action];
$level = trim((string) ($options['level'] ?? ''));
$scene = trim((string) ($options['scene'] ?? ''));
$reply = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => '你是英语背单词 AI 助手。' . $instruction
. ($level !== '' ? "用户水平：{$level}。" : '') . ($scene !== '' ? "场景：{$scene}。" : '')],
['role' => 'user', 'content' => $word],
], ['endpoint_label' => 'app:words+' . $action]);
return [
'model' => $reply['model'],
'cost_cents' => $reply['cost_cents'],
'result' => [
'text' => $reply['text'],
'extra' => [
'kind' => 'words', 'action' => $action, 'ai_label' => $label, 'word' => $word,
'billing' => ['token_cents' => $reply['cost_cents'], 'total_cents' => $reply['cost_cents']],
],
],
];
}

// ---------------- PPT助手 ----------------

private function runPpt(User $user, string $model, string $input, array $options): array
{
$action = (string) ($options['action']?? 'outline');
if (!in_array($action, ['outline', 'generate'], true)) {
throw new AiQuotaException('PPT 操作不支持', 400, 'invalid_action');
}
$topic = trim($input);
$documentText = trim((string) ($options['document_text']?? ''));
$outlineInput = $options['outline']?? null;
if ($topic === '' && $documentText === '' && empty($outlineInput)) {
throw new AiQuotaException('请输入 PPT 主题，或粘贴大纲/文档内容', 400, 'input_required');
}
$pages = max(1, min(50, (int) ($options['pages']?? 10)));
$template = trim((string) ($options['template']?? ''));
$ratio = in_array(($options['ratio'] ?? '16:9'), ['16:9', '4:3'], true) ? (string) ($options['ratio'] ?? '16:9') : '16:9';

$context = [];
if ($topic!== '') {
$context[] = '主题/要求：'. $topic;
}
if ($documentText!== '') {
$context[] = "文档正文（客户端解析传入，提炼大纲时以此为准，不要编造文档外事实）：\n"
. mb_substr($documentText, 0, 30000);
}
if (!empty($outlineInput)) {
$context[] = '用户已确认大纲（JSON）：'. json_encode($outlineInput, JSON_UNESCAPED_UNICODE);
}
$contextText = implode("\n\n", $context);

if ($action === 'outline') {
$reply = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => '你是 PPT 大纲助手。只输出 JSON，不要任何解释文字，格式：'
. '{"outline":[{"title":"页标题","points":["要点1","要点2"]}]}。'
. '共 '. $pages. ' 页（含封面与结尾页），每页 2-5 个要点。'
. ($template!== ''? '风格模板：'. $template. '。': ''). '比例 '. $ratio. '。'],
['role' => 'user', 'content' => $contextText],
], ['endpoint_label' => 'app:ppt']);
$parsed = self::parseJsonObject($reply['text']);
$outline = self::normalizeSlides($parsed['outline']?? null);
if ($outline === []) {
throw new AiQuotaException('大纲生成失败，请重试', 502, 'ppt_outline_failed');
}
return [
'model' => $reply['model'],
'cost_cents' => $reply['cost_cents'],
'result' => [
'text' => '已生成 '. count($outline). ' 页大纲，确认后可生成完整 PPT',
'outline' => $outline,
'extra' => ['action' => 'outline', 'pages' => count($outline), 'ratio' => $ratio, 'template' => $template],
],
];
}

// generate：逐页内容 + 演讲备注，可选配图
$reply = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => '你是 PPT 生成助手。只输出 JSON，不要任何解释文字，格式：'
. '{"slides":[{"title":"页标题","points":["要点1","要点2"],"notes":"演讲备注"}]}。'
. '共 '. $pages. ' 页（含封面与结尾页），每页 2-5 个要点，每页备注含讲稿要点与过渡语。'
. ($template!== ''? '风格模板：'. $template. '。': ''). '比例 '. $ratio. '。'
. '有用户大纲时严格按大纲逐页扩写，不擅自增删一级结构。'],
['role' => 'user', 'content' => $contextText],
], ['endpoint_label' => 'app:ppt']);
$parsed = self::parseJsonObject($reply['text']);
$slides = self::normalizeSlides($parsed['slides']?? null, true);
if ($slides === []) {
throw new AiQuotaException('PPT 生成失败，请重试', 502, 'ppt_generate_failed');
}
$cost = $reply['cost_cents'];
$slideImages = [];
if (!empty($options['with_images'])) {
// 配图：封面 + 逐页，限张数；单页失败不整单失败
$maxImages = max(1, min(10, (int) config('ai.ppt_max_images', 6)));
foreach ($slides as $i => $slide) {
if (count($slideImages) >= $maxImages) {
break;
}
try {
$generated = $this->gateway->handleImage(
$user,
'PPT 配图，'. ($template!== ''? $template. '风格，': ''). '主题：'. $slide['title'],
$this->catalog->imageModelId(),
['size_ratio' => $ratio === '4:3'? '4:3': '16:9']
);
$slideImages[] = ['slide_index' => $i, 'image' => $generated['images'][0]?? null];
$cost += $generated['cost_cents'];
} catch (\Throwable) {
$slideImages[] = ['slide_index' => $i, 'image' => null];
}
}
}
return [
'model' => $reply['model'],
'cost_cents' => $cost,
'result' => [
'text' => '已生成 '. count($slides). ' 页 PPT',
'slides' => $slides,
'images' => array_values(array_filter(array_column($slideImages, 'image'))),
'extra' => [
'action' => 'generate',
'pages' => count($slides),
'ratio' => $ratio,
'template' => $template,
'slide_images' => $slideImages,
],
],
];
}

/** 从模型文本里提取 JSON 对象（容忍 ```json 围栏与前后杂字） */
public static function parseJsonObject(string $text): array
{
$text = trim($text);
if (preg_match('/```(?:json)?\s*(.+?)```/s', $text, $m)) {
$text = trim($m[1]);
}
$decoded = json_decode($text, true);
if (is_array($decoded)) {
return $decoded;
}
$start = strpos($text, '{');
$end = strrpos($text, '}');
if ($start!== false && $end!== false && $end > $start) {
$decoded = json_decode(substr($text, $start, $end - $start + 1), true);
if (is_array($decoded)) {
return $decoded;
}
}
return [];
}

/** 归一 outline/slides：[{title,points[]}]，generate 时含 notes */
public static function normalizeSlides($items, bool $withNotes = false): array
{
if (!is_array($items)) {
return [];
}
$out = [];
foreach ($items as $item) {
if (!is_array($item) ||!is_string($item['title']?? null)) {
continue;
}
$points = [];
foreach ((array) ($item['points']?? []) as $point) {
if (is_string($point) && trim($point)!== '') {
$points[] = trim($point);
}
}
$slide = ['title' => trim($item['title']), 'points' => $points];
if ($withNotes) {
$slide['notes'] = is_string($item['notes']?? null)? trim($item['notes']): '';
}
$out[] = $slide;
}
return $out;
}

// ---------------- 数据分析助手 ----------------

private function runData(User $user, string $model, string $input, array $options): array
{
$summary = trim((string) ($options['summary']?? ''));
$question = trim((string) ($options['question']?? ''))?: trim($input);
if ($summary === '') {
throw new AiQuotaException('请先上传或粘贴数据，客户端算好统计摘要后再分析', 400, 'summary_required');
}
if ($question === '') {
throw new AiQuotaException('请输入分析问题', 400, 'input_required');
}
$reply = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => '你是数据分析助手。真实计算已在客户端完成，你只基于用户提供的统计摘要作答：'
. '所有数字必须来自摘要，严禁编造、估算或引用摘要外的数字；摘要里没有的明说无法分析。'
. '先给核心结论（关键数字+一句话判断），再给依据与可执行建议，并明示计算口径'
. '（用了哪些字段、筛选与分组方式，以摘要口径为准）。建议标注为基于数据的推断，'
. '不承诺经营结果；涉及投资、财务决策附免责提示。'
. '回答最后单独一行输出图表建议 JSON（不要围栏）：'
. '{"chart":{"type":"bar|line|pie","labels":["..."],"values":[数字]}}，'
. 'labels/values 只能取摘要中已有的分组与数字；不适合图表时输出 {"chart":null}。'],
['role' => 'user', 'content' => "统计摘要（客户端计算）：\n". mb_substr($summary, 0, 30000)
. "\n\n分析问题：". $question],
], ['endpoint_label' => 'app:data']);
$text = $reply['text'];
$chart = null;
if (preg_match('/\{"chart"\s*:\s*(\{.*?\}|null)\}\s*$/s', trim($text), $m)) {
$decoded = json_decode($m[0], true);
if (is_array($decoded) && is_array($decoded['chart']?? null)
&& isset($decoded['chart']['labels'], $decoded['chart']['values'])
&& is_array($decoded['chart']['labels']) && is_array($decoded['chart']['values'])) {
$chart = [
'type' => in_array($decoded['chart']['type']?? 'bar', ['bar', 'line', 'pie'], true)
? $decoded['chart']['type']: 'bar',
'labels' => array_map('strval', $decoded['chart']['labels']),
'values' => array_map(fn ($v) => is_numeric($v)? $v + 0: 0, $decoded['chart']['values']),
];
}
$text = trim(substr(trim($text), 0, -strlen($m[0])));
}
return [
'model' => $reply['model'],
'cost_cents' => $reply['cost_cents'],
'result' => [
'text' => $text,
'extra' => ['chart' => $chart, 'basis' => '基于客户端统计摘要，数字以摘要口径为准'],
],
];
}

// ---------------- Skydive（只规划不执行） ----------------

private function runSkydive(User $user, string $model, string $input, array $options): array
{
$action = (string) ($options['action']?? 'plan');
if ($action!== 'plan') {
throw new AiQuotaException('Skydive 服务端只做动作规划，执行在桌面客户端', 400, 'invalid_action');
}
$task = trim((string) ($options['task']?? ''))?: trim($input);
if ($task === '') {
throw new AiQuotaException('请输入要电脑完成的任务', 400, 'input_required');
}
$screenshot = $options['screenshot']?? null;
if (!is_string($screenshot) || $screenshot === '') {
throw new AiQuotaException('缺少屏幕截图，无法感知当前界面', 400, 'screenshot_required');
}
$stepsDone = array_values(array_filter((array) ($options['steps_done']?? $options['history']?? []), 'is_string'));
$reply = $this->gateway->handleChatText($user, $model, [
['role' => 'system', 'content' => '你是电脑操作 Agent 的规划器。根据屏幕截图与任务，只规划下一步一个动作，'
. '只输出 JSON，不要解释文字，格式：'
. '{"type":"click|type|key|scroll|open_app|wait|done",'
. '"x":0到1000的横坐标或null,"y":0到1000的纵坐标或null,"text":"输入文本或按键或null",'
. '"app":"要打开的应用名或null","reason":"一句话理由","risk":"low|high","confirm":true或false}。'
. '坐标以截图宽高归一到 0-1000。涉及付款、删除、发送、输入密码、安装软件、'
. '修改系统设置等高风险动作，risk 必须为 high 且 confirm 为 true，type 保留真实动作类型不要改写，等待用户确认；'
. '任务已完成用 done；界面加载中用 wait。不要规划多步，只给下一步。'],
$this->userMessage(
'任务：'. $task. ($stepsDone!== []? "\n已完成步骤：". implode('；', $stepsDone): ''),
$screenshot
),
], ['endpoint_label' => 'app:skydive']);
$parsed = self::parseJsonObject($reply['text']);
$plan = self::normalizeSkydiveAction($parsed, $task);
return [
'model' => $reply['model'],
'cost_cents' => $reply['cost_cents'],
'result' => [
'text' => $plan['reason'],
'extra' => ['action' => $plan, 'actions' => [$plan], 'done' => $plan['type'] === 'done'],
],
];
}

/** 归一 Skydive 动作；高风险强制 risk=high + confirm=true，保留原始 type（旧 confirm_needed 仅作兼容输入） */
public static function normalizeSkydiveAction(array $parsed, string $task = ''): array
{
$type = (string) ($parsed['type']?? 'confirm_needed');
if (!in_array($type, ['click', 'type', 'key', 'scroll', 'open_app', 'wait', 'done', 'confirm_needed'], true)) {
$type = 'confirm_needed';
}
$reason = is_string($parsed['reason']?? null) && trim($parsed['reason'])!== ''
? trim($parsed['reason']): '需要确认下一步操作';
$text = is_string($parsed['text']?? null)? $parsed['text']: null;
$app = is_string($parsed['app']?? null)? $parsed['app']: null;
$risk = ($parsed['risk']?? 'low') === 'high'? 'high': 'low';
$confirm = $type === 'confirm_needed' || ($parsed['confirm']?? false) === true || $risk === 'high';
// 服务端安全兜底：高风险语义一律升级，不信任模型自报 low
$haystack = $task. ' '. $reason. ' '. ($text?? ''). ' '. ($app?? '');
foreach (['付款', '支付', '转账', '删除', '发送', '密码', '安装', '系统设置', '卸载', '格式化',
'pay', 'delete', 'password', 'install', 'uninstall'] as $needle) {
if (mb_stripos($haystack, $needle)!== false) {
$risk = 'high';
if ($type!== 'done') {
$confirm = true;
}
break;
}
}
if ($type === 'done') {
$confirm = false;
}
if ($confirm) {
$risk = 'high';
}
$coord = fn ($v) => is_numeric($v)? max(0, min(1000, (int) round((float) $v))): null;
return [
'type' => $type,
'action_type' => $type,
'confirm' => $confirm,
'x' => $coord($parsed['x']?? null),
'y' => $coord($parsed['y']?? null),
'text' => $text,
'app' => $app,
'reason' => $reason,
'risk' => $risk,
];
}
}
