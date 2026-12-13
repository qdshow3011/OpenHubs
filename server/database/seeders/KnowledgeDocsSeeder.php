<?php

namespace Database\Seeders;

use App\Models\Knowledge;
use Illuminate\Database\Seeder;

/**
 * BestHubs 使用文档（6 篇教程）写入原生知识库 v2_knowledge。
 * 单一数据源：个人中心原生“使用文档”页（/knowledge）与管理后台
 * “系统管理 → 知识库管理”（/config/knowledge）读同一张表，
 * 管理员改动后个人中心即时同步；不要再在 dashboard 注入里另写一份。
 * 幂等：按 (language, category, title) updateOrCreate，重跑不重复。
 */
class KnowledgeDocsSeeder extends Seeder
{
    public function run(): void
    {
        $docs = [
            [
                'sort' => 1,
                'title' => '使用文档',
                'body' => <<<'HTML'
<h3>BestHubs 是什么</h3>
<p>BestHubs 是一个 AI 应用加速器，提供两种加速：<strong>线路加速</strong>（精选全球最佳线路，一键连接、智能分流，让 ChatGPT、Claude、Gemini 等 AI 应用更快打开、更稳连接）与<strong>模型直达</strong>（精选全球最佳大模型，统一接口、人民币额度，一个账号直达约 20 个主流模型）。一个账号、同一账单，线路与模型是两项独立权益，可以只买其一，也可以买组合套餐。</p>
<p>适用系统：Windows、macOS、Linux 桌面，Android 手机与 PAD（安装包在官网首页下载区）。iPhone / iPad 版已进入 TestFlight 测试，内部测试进行中，外部测试已提交苹果 Beta 审核，通过后可通过邀请安装；App Store 正式版上架时间待定。</p>
<h3>教程目录</h3>
<ol>
<li><strong>快速上手</strong>：注册、登录、买套餐、充值、连接，五步用起来。</li>
<li><strong>VPN 使用教程</strong>：下载安装、节点选择、三种代理模式、境外应用选择。</li>
<li><strong>AI 大模型教程</strong>：AI最佳模型试用与设置七组、应用助手与记忆、虚拟密钥、一键配置常用软件、接口调用。</li>
<li><strong>商店与余额</strong>：买套餐、余额支付、余额不足自动充值、充值记录。</li>
<li><strong>常见问题与捷径</strong>：连不上、支付失败、充值未到账，先看这里。</li>
</ol>
<p>常用入口：<a href="/dashboard#/plan">购买订阅（商店）</a>、<a href="/dashboard#/recharge">我的充值</a>、<a href="/dashboard#/ai">AI总览</a>、<a href="/dashboard#/ai/keys">我的虚拟密钥</a>。</p>
HTML,
            ],
            [
                'sort' => 2,
                'title' => '快速上手',
                'body' => <<<'HTML'
<h3>五步用起来</h3>
<ol>
<li><strong>注册账号</strong>：打开官网 <a href="https://aaa.getbesthubs.com/" target="_blank" rel="noopener">aaa.getbesthubs.com</a>，注册只需邮箱与密码，不需要邮箱验证码；已有账号直接登录。</li>
<li><strong>下载客户端</strong>：官网首页下载区按系统选安装包——Windows（安装版 / 便携版）、macOS（Intel / Apple 芯片）、Linux（AppImage / deb / rpm）、Android（APK，侧载安装，优先 arm64）。iOS 版在 TestFlight 测试中，通过邀请安装，官网暂不提供直接下载。</li>
<li><strong>购买套餐</strong>：登录个人中心，左侧订阅栏点“购买订阅”，商店里按需选 VPN 单项、AI 单项或组合套餐；也可以只买 AI 超额包、流量超额包。</li>
<li><strong>充值</strong>：套餐费用用余额支付。先在“我的充值”充值，支持支付宝电脑网站支付；微信支付暂未配置，暂不可用。</li>
<li><strong>连接</strong>：打开客户端，点“一键连接”，默认智能分流模式即可上网；要用 AI 应用时，在场景里选 ChatGPT、Claude 等，节点会自动配好并验证连通；要用大模型时，进底部“AI应用”标签直接对话（点模型即自动配置），或在个人中心“AI应用”里建虚拟密钥接入其他软件。客户端为全新界面一键优选：首页、AI应用、配置、我的；启动时会自动检测登录与订阅状态，未登录跳注册/登录，无订阅、到期或耗尽跳订阅窗口。</li>
</ol>
<p>注意：一个账号最多持有一份 VPN 权益和一份 AI 权益；流量与 AI 额度分别计量、分别封顶，流量用完只停连接，AI 额度用完只停 AI，互不拖累。</p>
HTML,
            ],
            [
                'sort' => 3,
                'title' => 'VPN 使用教程',
                'body' => <<<'HTML'
<h3>下载与安装</h3>
<ul>
<li><strong>Windows</strong>：官网下载安装版（setup.exe）或便携版（portable.zip），安装后在客户端登录 BestHubs 账号。</li>
<li><strong>macOS</strong>：按芯片选 Intel（amd64）或 Apple 芯片（arm64）DMG，拖入应用程序后打开登录。</li>
<li><strong>Linux</strong>：AppImage 直接运行，或装 deb / rpm 包，同样按 amd64 / arm64 选架构。</li>
<li><strong>Android 手机 / PAD</strong>：下载 APK 侧载安装（允许安装未知应用），优先选 arm64 包；登录后即可连接。</li>
<li><strong>iPhone / iPad</strong>：iOS 版已进入 TestFlight 测试，内部测试进行中，外部测试已提交苹果 Beta 审核，通过后可通过邀请在 TestFlight 安装；App Store 正式版上架时间待定。</li>
</ul>
<p>客户端登录后，服务地址默认为 <code>https://aaa.getbesthubs.com</code>，可在高级设置里修改。</p>
<h3>一键连接与节点选择</h3>
<ol>
<li>客户端首页点“一键连接”，即按当前模式连接。</li>
<li>想换线路：进底部“配置”标签的节点列表，按地区分组挑节点，可按延迟、倍率排序，常用节点点收藏；节点列表支持批量延迟测试，超时或失败的节点会标出来。“配置”里还有订阅与配置、规则与分流、VPN 流量统计、Token 流量统计与 AI 模型配置；用量按天默认看最近五天，点“更多查询”可看 30 天或自定义范围。</li>
<li>节点页顶部有“境外应用选择”：选不同应用或场景，自动用合规节点连接；AI 应用场景选定节点前会先用真实域名验证连通，通了才切换。</li>
</ol>
<h3>三种代理模式</h3>
<ul>
<li><strong>智能分流</strong>（默认）：国内直连、境外走代理，最省流量，日常推荐。</li>
<li><strong>全局代理</strong>：全部流量走代理，适合需要全程境外 IP 的场景。</li>
<li><strong>手动选择</strong>：自己指定节点与规则，适合有经验的用户。</li>
</ul>
<h3>境外应用选择</h3>
<p>按场景自动筛选节点：通用境外浏览、AI 应用、ChatGPT、Claude、Muse、Gemini、流媒体、社交、开发办公。AI 类场景只会用合规地区的节点，香港、澳门、中国大陆与未知地区节点不会被用于 ChatGPT、Claude、Muse、Gemini 等应用；若没有合规节点，会明确提示而不是错连。</p>
<h3>订阅同步</h3>
<p>客户端订阅每小时自动更新；打开节点配置页时，若超过 15 分钟未同步会自动同步一次。节点列表长时间没变时，手动点一次同步即可。</p>
<p>连不上时先排查：套餐是否到期、流量是否用完；换一个节点再试；把模式切到全局代理试一次；仍不行，到个人中心“我的订单”确认套餐状态，或重新同步订阅。</p>
HTML,
            ],
            [
                'sort' => 4,
                'title' => 'AI 大模型教程',
                'body' => <<<'HTML'
<p>BestHubs 的模型直达，是 AI 应用加速的另一半：不用逐家注册、不用备外币卡，一个账号、人民币额度，直达约 20 个主流大模型。</p>
<h3>先开通 AI 权益</h3>
<p>在商店购买 AI 单项套餐或组合套餐后，即可使用大模型。AI 额度以人民币计价：轻量版 39 元/月含 30 元额度，标准版 99 元/月含 80 元额度，专业版 299 元/月含 250 元额度；组合套餐同时含流量与 AI 额度。月额度按月清零，超额包保留到次月底；额度用完只停 AI，不影响 VPN。</p>
<h3>AI最佳模型试用</h3>
<p>客户端“AI应用”标签与个人中心网页版均为 ChatGPT 式对话界面（AI最佳模型试用）：左上角打开历史会话列表（可搜索、重命名、删除），对话支持流式输出、编辑重发、附件与图片理解、语音输入与朗读、临时对话（不保存、不使用记忆）。底部设置分七组：<strong>模型试用</strong>（点某个模型即自动配置对话窗口，参数带入、上下文保留）、<strong>应用助手</strong>（预设与自建助手）、<strong>工具调用</strong>（联网搜索、图片生成、文件解析等开关与计费说明）、<strong>记忆</strong>（跨会话记忆条目与自定义指令）、<strong>数据</strong>（历史导出/导入/清除与 Token 统计）、<strong>接入</strong>（虚拟密钥与一键配置）、<strong>外观</strong>（主题、字号、密度、代码主题）。助手与记忆与个人中心网页版共用同一账号数据，两边同步。</p>
<h3>模型配置</h3>
<p>个人中心“AI应用 → 模型配置”里是后端下发的模型目录，按模型公司分类，约 20 个对话模型加 Embeddings 模型，可搜索、复制模型 ID；目录由后端维护，模型上线、下线或调价不用重装客户端。点“选用”会跳到密钥页生成配置。</p>
<h3>虚拟密钥：接入其他软件</h3>
<ol>
<li>进“我的虚拟密钥”，填应用名称、选模型范围、设月子额度，点创建密钥。</li>
<li>密钥只完整显示一次，请立即复制保存；之后页面只显示前缀，丢了只能重新建一把。</li>
<li>每把密钥独立：可单独停用、删除、限模型、限月额度；一把泄露不影响其他密钥。</li>
</ol>
<p>接口 Base URL：<code>https://aaa.getbesthubs.com/v1</code>，OpenAI 兼容。支持 <code>/v1/chat/completions</code>、<code>/v1/responses</code>、<code>/v1/messages</code>、<code>/v1/embeddings</code>、<code>/v1/models</code>。</p>
<h3>一键配置常用软件</h3>
<p>在“我的虚拟密钥”页下方选应用与模型，会生成现成配置，复制后按提示填入即可：Cherry Studio、Cursor、Cline、Continue、Dify、OpenWebUI，以及通用 curl / 环境变量模板。注意：只有支持自定义服务商、Base URL 或 API Key 的软件才能接入，封闭的官方 App 不能替换模型接口；官方 AI 应用请用线路加速连接。</p>
<p>安全提醒：发给软件的是 BestHubs 虚拟密钥，绝不要把 OpenRouter 真实密钥发给任何人；虚拟密钥只在服务器端保管真实密钥，客户端与配置里不会出现。</p>
<h3>额度、消费与兑换码</h3>
<ul>
<li><strong>AI总览</strong>：看套餐、剩余额度、本月已用、超额包与到期日。</li>
<li><strong>我的消费记录 / AI用量统计</strong>：按模型、按密钥查每次请求的 Token 与人民币费用。</li>
<li><strong>我的兑换码</strong>：输入兑换码，额度进入超额包；同一码只能兑一次。</li>
<li>额度到 80% 与 95% 会提醒，到 100% 默认硬停，不产生欠费。</li>
</ul>
HTML,
            ],
            [
                'sort' => 5,
                'title' => '商店与余额',
                'body' => <<<'HTML'
<h3>商店里有什么</h3>
<p>个人中心左侧订阅栏“购买订阅”就是小型商店，按分类列出全部可购商品：VPN 单项（轻量 29 元/月、标准 59 元/月、专业 119 元/月）、AI 单项（39 / 99 / 299 元/月）、组合套餐（59 / 139 / 379 元/月），以及 AI 超额包（20 / 50 / 100 元）、流量超额包（50GB 15 元、100GB 25 元、500GB 99 元）。每张商品卡有价格、周期、流量、AI 额度、设备数，点“订阅/购买”即下单。</p>
<h3>余额支付</h3>
<ol>
<li>点购买后先下单，再用余额结算：余额够直接扣款开通，套餐与额度立即生效。</li>
<li>余额不足时出现“待完成购买”，点“去充值补差额”，充值页会自动预填差额。</li>
<li>充值成功后自动回到商店继续完成购买，不用重新选商品；下次进商店，未完成的订单仍在横幅里，可继续完成或取消。</li>
</ol>
<h3>充值</h3>
<p>“我的充值”页：快捷金额 50 / 100 / 200 / 500 元，也可自定义 1–100000 元；支付方式自动展示管理后台已启用的方式，当前可用支付宝电脑网站支付，微信支付暂未配置。付款后回到充值页，记录会显示“已支付（已到账）”并标出支付时间，余额与累计充值同步更新。</p>
<p>查账去两处：“我的充值”看充值记录，“我的余额”看当前余额、累计充值/消费与每笔流水；“我的订单”看全部购买订单。</p>
HTML,
            ],
            [
                'sort' => 6,
                'title' => '常见问题与捷径',
                'body' => <<<'HTML'
<h3>常见问题</h3>
<ul>
<li><strong>连不上 VPN？</strong>先看套餐是否到期、流量是否用完；换一个节点；模式切到全局代理试一次；节点配置页手动同步一次订阅。</li>
<li><strong>节点延迟高？</strong>节点页按延迟排序，挑延迟低的；批量延迟测试会标出超时节点，避开它们。</li>
<li><strong>AI 应用打不开或很慢？</strong>在场景里选对应的 AI 应用（如 ChatGPT、Claude），系统会自动挑合规节点并验证连通；仍不行，换一个节点或切全局代理试一次。</li>
<li><strong>iOS 版怎么装？</strong>iOS 版在 TestFlight 测试中：内部测试进行中，外部测试已提交苹果 Beta 审核，通过后可通过邀请在 TestFlight 安装。App Store 正式版上架时间待定，官网暂不提供 iOS 直接下载。</li>
<li><strong>AI 模型调不通？</strong>先看 AI总览：额度是否用完、密钥是否被停用；再核对 Base URL 与模型 ID 是否与密钥页一键配置一致；模型 ID 复制错一个字符也会失败。</li>
<li><strong>支付失败？</strong>看订单状态与提示：支付宝走电脑网站支付，付款时不要中途关闭收银台；微信支付暂未配置，选它会提示不可用，请改用支付宝。</li>
<li><strong>充值成功但余额没变？</strong>先点“我的充值”页上的刷新按钮，等 1 分钟内自动确认到账；充值记录里该笔应为“已支付（已到账）”并有支付时间；仍无变化时，把订单号记下来联系管理员核对。</li>
<li><strong>买了套餐没生效？</strong>到“我的订单”确认订单已支付；商店里的待完成购买需点“继续完成购买”才开通。</li>
<li><strong>密钥丢了怎么办？</strong>密钥只显示一次，丢了无法找回，在“我的虚拟密钥”里删除旧密钥、重新建一把，旧密钥立即失效。</li>
</ul>
<h3>捷径：常用入口</h3>
<p><a href="/dashboard#/plan">购买订阅（商店）</a>、<a href="/dashboard#/recharge">我的充值</a>、<a href="/dashboard#/balance">我的余额</a>、<a href="/dashboard#/ai">AI总览</a>、<a href="/dashboard#/ai/models">模型配置</a>、<a href="/dashboard#/ai/keys">我的虚拟密钥</a>、<a href="/dashboard#/ai/redeem">我的兑换码</a>、<a href="/dashboard#/ai/stats">AI用量统计</a>。</p>
<p>客户端下载与官网首页：<a href="https://aaa.getbesthubs.com/" target="_blank" rel="noopener">aaa.getbesthubs.com</a>；客户端为全新界面一键优选：“首页、AI应用、配置、我的”；整体用量统计在“我的”里，按天默认最近五天，更多查询可看 30 天或自定义范围。</p>
HTML,
            ],
        ];

        $now = time();
        foreach ($docs as $doc) {
            Knowledge::updateOrCreate(
                ['language' => 'zh-CN', 'category' => '使用文档', 'title' => $doc['title']],
                [
                    'body' => $doc['body'],
                    'sort' => $doc['sort'],
                    'show' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]
            );
        }
    }
}
