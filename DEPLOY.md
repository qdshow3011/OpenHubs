# OpenHubs / BestHubs 部署指南（双 App 共用后台）

本文档覆盖两件事：**服务端（面板后端）的部署**与**客户端五端构建**。部署本身当前暂缓——本文档是部署时按图索骥的操作手册，不是“已上线”的声明。

> 约定：本文出现的 `shtong.example.com`、`203.0.113.10` 均为占位符，请替换为自己的域名与 IP；不要照抄。

---

## 一、部署目标主机（已定）

### 1.1 目标机器

| 项目 | 内容 |
|---|---|
| 云厂商 / 区域 | 甲骨文 OCI，大阪区域（ap-osaka-1） |
| 实例名 | instance-20261109-1825 |
| 实例规格 | AMD E2.1.Micro：1 核 CPU / 1 GB 内存 / 50 GB 磁盘 |
| 公网 IP | 140.83.49.209 |
| 操作系统 | Ubuntu |
| 登录方式 | SSH 密钥登录 |

部署方式：**PHP-FPM + Nginx 常规方式，不用 Octane**（见 1.3 节）。AWS 日本区免费服务器只作备选，不进入主流程。

**部署本身仍暂缓**：本文档只写部署方案，不实际部署、不连接该机器。

### 1.2 共存红线：不得干扰现有服务

该机已有微信公众号直连线路在跑（甲骨文直连微信接口、IP 已入微信白名单）。部署面板时须遵守：

- **不动现有服务的端口**：先用 `ss -tlnp` 查清已占用的端口，面板只用空闲端口；Nginx 只新增一个 server block，不改现有 server block。
- **不动代理出网配置**：不改出口代理、防火墙规则与现有的出网线路；面板出网（如下游节点同步、发邮件）走本机默认出网，不与微信线路抢配置。
- **不动现有服务进程**：不重启与微信线路相关的服务；面板用独立的 PHP-FPM 池与独立的 supervisor 配置，启停只影响面板自身。
- **内存留有余地**：1 GB 内存上先有微信服务在跑，面板全套（Nginx + PHP-FPM + MySQL + Redis + Horizon）须按 1.3 节的建议值收紧，部署后用 `free -m` 实测，超了就再往下调，不要硬撑。

### 1.3 1 GB 内存的配置建议（建议值，需按实测调整）

以下数值是按“1 GB 内存、须与现有微信服务共存”给的**起点建议**，不是实测结论：部署后按 `free -m`、MySQL 状态与 Horizon 队列情况调整。给值理由一并写明，便于调整时有据可依。

**MySQL**（`my.cnf` 的 `[mysqld]` 段，建议值）：

```ini
innodb_buffer_pool_size = 128M   # MySQL 最大的内存占用项；128M 够个人/小规模面板的热数据，留内存给 PHP-FPM 与 Redis
innodb_log_file_size = 32M       # 与 buffer pool 配套收小，减少恢复与刷盘开销
key_buffer_size = 16M            # MyISAM 键缓存，面板基本不用 MyISAM，给最小值
max_connections = 30             # 面板并发低，30 足够；连接数是内存放大的乘数，不宜给大
performance_schema = OFF        # 关性能库，省约几十 MB 常驻内存
skip-name-resolve                # 免 DNS 反查，加快连接、少占资源
```

**Redis**（`redis.conf`，建议值）：

```conf
maxmemory 128mb                  # 缓存 + 队列共用；128mb 是上限，到顶后按策略处理而非继续吃内存
maxmemory-policy noeviction      # 到顶后新写入报错而非淘汰旧 key——队列数据在 Redis 里，
                                 # 用 allkeys-lru 会误删未消费的任务 key，宁可让缓存写入失败也不要丢队列任务
```

**PHP-FPM**（面板独立的 pool 配置，建议值）：

```ini
pm = dynamic
pm.max_children = 5              # 每个 worker 常驻内存不小，5 个是上限；并发上来先排队，不宜再加
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3
pm.max_requests = 500            # worker 处理 500 个请求后自回收，防内存缓慢增长
```

**其他**：

- 可考虑加 1 GB swap 文件作缓冲（内存顶满时不至于直接 OOM kill），属建议项，视磁盘与实测决定。
- Horizon 队列 worker 数见 2.6 节，同样从最小值起步。
- 部署后实测方法：`free -m` 看可用内存、`mysql -e "SHOW GLOBAL STATUS LIKE 'Innodb_buffer_pool_pages%'"` 看 buffer pool 实际占用、Horizon 面板看队列堆积；任何一项吃紧都先下调对应数值再观察，不要同时调多项。

### 1.4 推荐的最低配置（非本机时）

上游 Xboard 本身没有公布官方最低配置；按其技术栈（PHP 8.2+、Laravel 12、MySQL 5.7+、Redis、Horizon）判断，个人/小规模使用 1 核 1 GB 可跑（须按 1.3 节收紧），生产/多人使用建议 2 核 4 GB 起。磁盘至少预留 20 GB（含系统、镜像、数据库与备份）。本机 50 GB 磁盘够用。

---

## 二、服务端部署（目标机：甲骨文大阪 AMD 实例 140.83.49.209）

服务端基于 Xboard（Laravel 12、MySQL 5.7+、Redis、Laravel Horizon 5.30、Sanctum 认证）。用户前端为 Vue3 编译产物（随面板主题 `server/theme/shtong` 内置），管理前端为 React + Shadcn UI 编译产物（`server/public/assets/admin/`，git 子模块，见 2.1 节）。

**部署方式已定：PHP-FPM + Nginx，不用 Octane。** 上游默认走 Octane（Swoole 常驻进程），在 1 GB 内存且须与现有微信服务共存的本机上太重，改用常规的 PHP-FPM + Nginx；队列仍用 Horizon，见 2.6 节。

### 2.1 方式 A：PHP-FPM + Nginx 裸机部署（主流程，本机用此方式）

要求：PHP **8.2.35 或更高**（上游文档要求该版本以上的安全补丁）、PHP-FPM、Composer、MySQL 5.7+、Redis、Nginx、supervisor（跑 Horizon）。Node.js 仅在重新编译管理前端时需要。

```bash
# 0. 先查共存情况（只读，不改任何东西）
ss -tlnp          # 记下已占用端口；面板的 Nginx 只用 80/443，PHP-FPM 走 unix socket，不抢端口
free -m           # 记下部署前的可用内存，作 1.3 节调参的基线
df -h             # 确认 50GB 磁盘余量

# 1. 装依赖（Ubuntu；MySQL 与 Redis 按 1.3 节先写好低内存配置再启动）
# 注意：Ubuntu 22.04 默认源没有 PHP 8.2，需先加 ondrej/php PPA 再装 php8.2-*；
# 实例的 Ubuntu 版本以实测为准，Ubuntu 24.04 默认源已有 PHP 8.3，可直接装对应版本。
apt install nginx php8.2-fpm php8.2-mysql php8.2-redis php8.2-mbstring php8.2-xml \
    php8.2-curl php8.2-zip php8.2-bcmath php8.2-gd mysql-server redis-server \
    supervisor composer
# 具体扩展清单以 server/composer.json 为准；上面只列常用项。

# 2. 取代码并装依赖（必须带 --recursive，否则管理前端子模块是空的）
git clone --recursive https://github.com/qdshow3011/shtong.git
cd shtong/server
# 已克隆的仓库补一句：git submodule update --init
composer install --no-dev --optimize-autoloader
# 管理前端是已编译产物（子模块），常规部署直接用它，不用重新编译

# 3. 配 .env（见 2.3 节），然后安装
cp .env.example .env
php artisan key:generate
php artisan xboard:install
# 安装过程为交互式：选择数据库类型、建管理员账号；完成后保存屏幕显示的管理面板地址与账号密码。

# 4. PHP-FPM：给面板建独立的 pool（不要改默认的 www.conf 去跑面板），
#    pool 配置按 1.3 节的建议值（pm.max_children=5 等），监听 unix socket，
#    例如 /run/php/shtong-fpm.sock；改完 systemctl reload php8.2-fpm。

# 5. Nginx：新增一个 server block 转发到该 socket（见 2.5 节），
#    只加新文件，不改现有站点的配置；nginx -t 通过后再 reload。

# 6. 用 supervisor 常驻 Horizon（示例，路径按实际修改）
# /etc/supervisor/conf.d/shtong.conf
#   [program:shtong-horizon]
#   command=php /path/to/shtong/server/artisan horizon
# supervisorctl reread && supervisorctl update && supervisorctl start shtong-horizon
# 注意：不要用 supervisor 跑 octane:start，本机不用 Octane。

# 7. 定时任务（Laravel 调度器；任务清单见 app/Console/Kernel.php，
#    如 xboard:statistics 每日 00:10、check:order / check:commission / check:ticket /
#    check:traffic-exceeded / reset:traffic 每分钟、send:remindMail 每日 11:30 等）
# crontab -e，加入：
# * * * * * cd /path/to/shtong/server && php artisan schedule:run >> /dev/null 2>&1
```

### 2.2 方式 B：Docker Compose（本机不推荐，仅作记录）

上游官方镜像 `ghcr.io/cedar2025/xboard:latest` 内自带 Caddy（默认监听 7001）、Octane、Horizon、Redis 与 WebSocket 服务，由 supervisor 统一拉起，主机上不需要装 PHP；上游文档的快速安装命令为：

```bash
git clone -b compose --depth 1 https://github.com/cedar2025/Xboard
cd Xboard
cp compose.sample.yaml compose.yaml
docker compose run -it --rm \
    -e ENABLE_SQLITE=true \
    -e ENABLE_REDIS=true \
    -e ADMIN_ACCOUNT=admin@example.com \
    xboard php artisan xboard:install
docker compose up -d
# 访问 http://<服务器IP>:7001；升级：docker compose pull && docker compose up -d
# （容器启动时自动执行 php artisan xboard:update）
```

**但本机不用此方式**：镜像内跑的是 Octane 常驻进程 + 全套服务，与“不用 Octane、PHP-FPM + Nginx”的决定冲突，且单容器内多进程的内存不好按 1.3 节逐项收紧。上面命令只保留作参考；若以后换到内存更大的主机再评估是否改用 Docker。compose 模板另有 `compose.1panel.sample.yaml`（1Panel）、`compose.host.sample.yaml`（aaPanel host 网络）、`compose.split.sample.yaml`（web/horizon/ws-server/redis 拆分）三个变体，按需选用。

> 本仓库的 `server/compose.shtong.yaml` 是给 Docker 路径准备的（应用容器本地构建 + 外置 MySQL / Redis，均按小内存收紧，见该文件头注释）；本机主流程不走它。

### 2.3 环境配置（.env）

以 `server/.env.example` 为准。关键项：

```
APP_NAME=BestHubs             # 面板名称（双站共用后台的共享设置），安装后可在后台改
APP_ENV=production
APP_KEY=base64:...         # php artisan key:generate 生成；切勿与他人共用、切勿提交进仓库
APP_DEBUG=false            # 生产环境必须为 false
APP_URL=https://shtong.example.com

DB_CONNECTION=mysql        # 或 sqlite（安装时可选；本机建议用 MySQL，见 2.4 节）
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=shtong
DB_USERNAME=root
DB_PASSWORD=...

REDIS_HOST=127.0.0.1
REDIS_PASSWORD=
REDIS_PORT=6379

CACHE_DRIVER=redis
QUEUE_CONNECTION=redis

MAIL_DRIVER=smtp           # 找回密码、提醒邮件用；注册不需要邮箱验证码，SMTP 未配置也可注册
MAIL_HOST=
MAIL_PORT=2525
MAIL_USERNAME=
MAIL_PASSWORD=
MAIL_ENCRYPTION=
MAIL_FROM_ADDRESS=
MAIL_FROM_NAME=

INSTALLED=false            # 安装完成后由安装程序改写；为 true 时 xboard:install 不再重复安装
```

注意：

- `.env` 包含密钥与数据库密码，**绝不能提交进仓库**（根 `.gitignore` 已排除 `.env`）。
- 管理接口挂在可变安全路径下：`/api/v2/{secure_path}/...`，`secure_path` 默认是 `hash('crc32b', APP_KEY)`，可在后台修改；修改后须重启服务（本机：`systemctl reload php8.2-fpm`；Docker 部署下为 `docker compose restart`）。
- 注册不需要邮箱验证码：客户端注册只填邮箱、密码、确认密码与可选邀请码，后端注册接口不校验 `email_code`，后台旧 `email_verify` 开关在代码层忽略（保存时强制关）。SMTP 只用于找回密码与通知邮件；找回密码仍须邮箱验证码，未配 SMTP 时该流程不可用，但不影响注册与登录。
- 网页订阅直链为 `GET /{subscribe_path}/{token}`，`subscribe_path` 默认 `s`，即 `https://面板域名/s/{token}`。

### 2.4 数据库与 Redis

- **MySQL（推荐用于生产/多人）**：MySQL 5.7+，建库建用户后把连接信息写入 `.env` 的 `DB_*`，再跑 `php artisan xboard:install`（安装程序会建表与初始数据）。定期备份数据库（上游有 `backup:database` 命令，默认未加入定时任务；如需启用，见 `app/Console/Kernel.php` 里的注释行自行开启）。
- **SQLite（小规模可选）**：安装时选 SQLite 可免装 MySQL，但本机建议用 MySQL（见 1.3 节的低内存配置）；用 SQLite 时数据文件在 `server/database/` 下，请随代码目录一起备份。
- **Redis**：缓存与队列共用；本机另装 Redis 并在 `.env` 配好 `REDIS_*`，内存上限按 1.3 节设 `maxmemory 128mb` + `noeviction`。队列驱动为 `redis`（`QUEUE_CONNECTION=redis`），Horizon 负责消费队列。

### 2.5 Web 服务器（Nginx + PHP-FPM 草图）

本机不用 Octane，Nginx 通过 unix socket 转发给面板独立的 PHP-FPM pool。以下为草图，只新增一个 server block，不改现有站点的配置；域名与路径按实际调整：

```nginx
server {
    listen 80;
    server_name shtong.example.com;
    # HTTPS 配好后（见 2.7 节），80 端口建议只做 301 跳转到 https。
    root /path/to/shtong/server/public;
    index index.php;

    client_max_body_size 20m;

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    location ~ \.php$ {
        fastcgi_pass unix:/run/php/shtong-fpm.sock;   # 与 2.1 节第 4 步的 pool socket 一致
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
        include fastcgi_params;
        fastcgi_param HTTPS $https if_not_empty;
    }

    location ~ /\.(?!well-known).* {
        deny all;
    }
}
```

改完先 `nginx -t`，通过后再 `systemctl reload nginx`。WebSocket（节点同步的 ws-server）如需用，在本机 PHP-FPM 方式下按 Xboard 文档另行配置，不走上面这个 server block。

### 2.6 队列与定时任务（Horizon）

- **Horizon**：队列消费者。`php artisan horizon` 由 supervisor 常驻（见 2.1 节第 6 步），**不要**用 supervisor 跑 `octane:start`。Horizon 面板与队列统计在管理后台的系统状态页可见。
- **小内存起步值**：Horizon 的 worker 数与单 worker 内存由 `server/config/horizon.php` 的环境变量控制（`HORIZON_DATA_PIPELINE_MAX` / `HORIZON_BUSINESS_MAX` / `HORIZON_NOTIFICATION_MAX` / `HORIZON_WORKER_MEMORY_MB`）。本机建议从最小值起步（如各队列 1 个进程、单 worker 内存 64MB），队列堆积时再逐步加，同样是“建议值、按实测调整”。
- **定时任务**：Laravel 调度器，任务清单在 `server/app/Console/Kernel.php`（统计、订单检查、佣金检查、工单检查、流量超限检查、流量重置、提醒邮件等）。须加一条 cron 每分钟跑 `php artisan schedule:run`（见 2.1 节第 7 步）。
- 改动管理安全路径（`secure_path`）后须重启服务（本机：`systemctl reload php8.2-fpm`），否则管理接口仍走旧路径。

### 2.7 HTTPS（certbot）

```bash
# 以 Nginx 为例（域名已解析到本机）
apt install certbot python3-certbot-nginx   # Debian/Ubuntu；其他发行版用对应包管理器
certbot --nginx -d shtong.example.com
# certbot 会自动改 Nginx 配置并设置续期；之后把 .env 的 APP_URL 改为 https://shtong.example.com 并重启服务。
# 证书续期由 certbot 的 systemd timer / cron 自动处理，定期用 certbot renew --dry-run 检查即可。
```

### 2.8 首次创建管理员账号

管理员账号由安装命令创建，不是事后单独建的：

- Docker：安装命令加 `-e ADMIN_ACCOUNT=admin@example.com`，安装完成后屏幕显示管理员账号与初始密码，**请立即保存**。
- 裸机：`php artisan xboard:install` 交互过程中创建管理员账号。
- 管理面板入口：`https://面板域名/{secure_path}`（默认 `secure_path` 为 `hash('crc32b', APP_KEY)`，可在后台修改）。
- 忘记管理员密码时，上游提供重置命令（`app/Console/Commands/ResetPassword.php`，签名为 `reset:password {email} {password?}`）：`php artisan reset:password <管理员邮箱> [新密码]`；切勿直接改数据库。

### 2.9 节点同步（Xboard-Node）

节点侧组件为 Xboard-Node（Go，双内核 sing-box / xray-core，MPL-2.0），与面板之间用 **WebSocket 推送 + REST 轮询**双通道同步，负责限速、设备数限制、在线 IP 追踪与热更新；客户端 App 不直接与它通信。

- 面板侧：管理后台有“机器管理”（Xboard-Node 的部署单元：增删改、重置 Token、取 Token、安装命令、机器下节点、历史记录）与节点管理（增删改查、复制、排序、批量操作、重置节点流量）。
- 节点侧：部署方式为 Docker（镜像 `ghcr.io/cedar2025/xboard-node:latest`）、Docker Compose 或 Linux systemd 安装器（`install.sh` + `xbctl` 管理命令）；具体安装命令以 Xboard-Node 仓库的 README 为准，本文档不另写。
- 节点↔面板通信协议（UniProxy、ShadowsocksTidalab、TrojanTidalab、V2 handshake/report、机器 nodes/status）由节点侧调用，部署时只需保证节点能连通面板域名、Token 正确；节点在线状态按 5 分钟心跳判定。
- 部署模式有节点模式、机器模式、独立模式；单进程可绑定多个面板/节点（多实例），按 Xboard-Node 文档选择。

### 2.10 上游订阅导入（粘贴订阅链接自动导入节点）

服务端支持把合法取得且允许导入的上游订阅链接导入为面板节点。登录管理后台后，在左侧“节点管理”子菜单中点“上游订阅导入”，导入界面嵌入后台框架右侧内容区（左侧菜单与顶部栏保留，与节点管理页同框架）：粘贴订阅链接，选择权限组、路由、标签与倍率，先点“预览”查看脱敏节点清单，确认后点“确认导入”；已保存的订阅源可在同页同步或删除。

- 接口分组：`server/upstream-subscription`（位于管理安全路径下，沿用后台鉴权）。
- 流程：先调用 `preview` 粘贴链接预览脱敏节点清单；确认权限组、倍率、标签、显示状态后调用 `import` 落库；已保存的订阅源可调用 `sync` 手动同步，也可设置 `sync_interval_minutes` 后由调度器自动同步。`sync_interval_minutes` 为空或 0 时默认不自动同步。
- 支持格式：Clash/Mihomo YAML 的 `proxies`、base64 URI 列表、明文 URI 列表；节点类型支持 shadowsocks、vmess、vless、trojan、hysteria/hysteria2、tuic、anytls，以及可映射的 socks/http。
- 默认策略：预览不落库且不返回节点凭据；按订阅源与节点指纹去重更新；更新默认保留已有排序、显示、启用、倍率与权限组；上游消失的节点默认不删除、不禁用，只有显式传 `disable_missing=true` 才禁用；删除订阅源默认保留已导入节点并解除来源关联，只有显式传 `delete_nodes=true` 才删除节点。
- 安全：订阅链接等同密码，加密存入数据库，接口只回显脱敏 host 提示；抓取只允许 http/https，并做私网/保留地址拦截、重定向复检、超时与响应体/节点数限制。不要把真实订阅链接、账号或密码写进聊天、仓库、文档或日志。
- 授权提醒：导入面板分发意味着面板用户会拿到上游节点凭据并共享上游流量与设备限制；只导入自有、采购或明确允许分发的节点。仅自用时优先在客户端导入订阅，不要导入面板。
- 部署注意：上线前先备份数据库，再运行 `php artisan migrate`；确认 cron 已每分钟运行 `php artisan schedule:run`，定时同步命令为 `php artisan upstream-subscriptions:sync`。

---

## 三、客户端构建（五端）

客户端基于 FlClash v0.9.5（Flutter 3.50.1、Go 1.27.1、内核 mihomo v1.19.34，构建 tag 为 `with_gvisor`），包名 `io.shtong.app`。构建入口统一是 `dart tool/package.dart`（在 `client/` 目录内执行），产物输出到 `client/dist/`，命名为 `shtong-<版本>-<系统>-<架构>[-<形式>].<扩展>`，并附 `manifest.json` 与 SHA256 校验文件。

### 3.1 各平台前置要求

| 平台 | 前置要求 |
|---|---|
| 全部 | Flutter **3.50.1**（pubspec 要求 >=3.50.0；低于 3.50.1 的 3.50.0 在无 `glBlitFramebuffer` 的 Linux 驱动上有窗口偏移 bug）、Dart SDK >=3.10.0 <4.0.0、Go **1.27.1**、Rust（stable，rustup 安装） |
| Android | Android NDK **r28c**、JDK 17（Temurin）、Gradle（版本见 `client/android/gradle/libs.versions.toml`） |
| Windows | GCC MinGW-w64、Inno Setup 6 |
| macOS | Xcode 26.2 / 26.3、Node.js + appdmg |
| Linux | ninja-build、libgtk-3-dev、libsecret-1-dev |
| iOS | Xcode、Apple Developer Program 账号（见 3.4 节）；**本仓库未验证** |

首次克隆必须带子模块（三个子模块：`client/core/Clash.Meta` 与 `client/plugins/prism_ui`，均为上游 fork；`server/public/assets/admin` 为管理前端编译产物）：

```bash
git clone --recursive https://github.com/qdshow3011/shtong.git
cd shtong/client
flutter pub get
```

### 3.2 构建命令（在 `client/` 目录内执行）

```bash
dart tool/package.dart android        # Android：三个 ABI 的 APK（arm64-v8a / armeabi-v7a / x86_64）
dart tool/package.dart windows        # 本机 Windows：安装版 exe（Inno Setup）+ 便携版 zip，x64 与 ARM64
dart tool/package.dart macos          # 本机 macOS：dmg（Apple Silicon 与 Intel）
dart tool/package.dart linux          # 本机 Linux：deb + rpm + AppImage（x64 与 ARM64）
dart tool/package.dart linux --dry-run --arch arm64   # 只列出产物与步骤，不构建
```

- 桌面端只能在对应系统上构建本机架构（交叉架构仅 `--dry-run` 规划）；Android 可在任意系统构建。
- 常用选项：`--env dev|pre|stable`（写入 env.json 的 APP_ENV）、`--targets exe,zip,dmg,deb,rpm,appimage,apk`、`--arch arm64,armv7,amd64,universal`（Android）、`--tag`、`--out`（默认 dist）、`--dry-run`、`-v`；另有 `merge`（合并多平台 manifest）与 `check`（校验发布文件齐全）子命令。
- 发布标签流程（上游 `tool/release.sh`）：`tool/release.sh pre --push`（预发布）或 `tool/release.sh stable --push`（生成 changelog、提交 `chore(release): vX.Y.Z`、打标签并推送）；标签必须是 lightweight。
- 构建时内核 CA 证书包从 curl.se 下载 `cacert-2026-09-25.pem` 并按 SHA256 校验后打包，换新证书包须同步更新校验值（见 CI 里的 `Fetch CA certificates` 步骤）。

### 3.3 签名说明

| 平台 | 签名现状 | 所需密钥/证书 |
|---|---|---|
| Android | CI 用密钥库签名 release APK | GitHub Secrets：`KEYSTORE`（base64 编码的 keystore.jks）、`KEY_ALIAS`、`STORE_PASSWORD`、`KEY_PASSWORD`。**必须自备新 keystore，不可复用上游的。** 没有这四个 Secrets 时 CI 只出未签名构建（见 CI 说明），**绝不要把 keystore 提交进仓库**（根 `.gitignore` 已排除 `*.jks` / `*.keystore`）。包名已改为 `io.shtong.app`，否则与原版冲突、无法共存安装。 |
| Windows | **无代码签名**（上游未见 signtool 调用；Inno Setup 安装包与便携 zip 均不签名） | 无需密钥即可出包；如需消除 SmartScreen 警告，需另购 EV 代码签名证书并自行在打包后加签。 |
| macOS | **无签名、无公证**。首次打开会被系统拒绝，需 `xattr -dr com.apple.quarantine /Applications/OpenHubs*.app` 或在“隐私与安全性”里点“仍要打开” | 无需密钥即可出 DMG；如需正常双击打开，需 Apple Developer Program（$99/年）+ Developer ID 证书 + notarization，并改造打包流程（当前打包只做 appdmg，不做 codesign/notarytool）。 |
| Linux | deb / rpm / AppImage **无签名** | 无需密钥；如需可自行加 GPG 签名。 |
| iOS | 见 3.4 节 | Apple Developer Program + 证书 + provisioning profile |

### 3.4 iOS：TestFlight 路线已备、未验证（请勿当作已工作）

- 上游 FlClash **没有 iOS 目标**（仓库中不存在 `ios/` 目录）；OpenHubs 的 `client/ios/` 有 Runner + PacketTunnel（Network Extension）两个目标，AppIcon 已生成，TestFlight 流水线见 3.6 节。
- 出 iOS 安装包（.ipa）需要：Apple Developer Program 账号（$99/年）、两个 App ID（`io.shtong.app` / `io.shtong.app.PacketTunnel`）+ Network Extension/VPN/App Groups 能力、签名证书与两个 provisioning profile；且 iOS 代理类应用上架 App Store 有政策风险，本仓库走 TestFlight 分发。
- **本仓库的 iOS 目标仍未经 Mac 机器验证——没在 Xcode 打开过、没上过 TestFlight、没在真机跑过。** `build.yaml` 里的 `ios-experimental` 任务保持实验性：tag 时尝试 `flutter build ipa --no-codesign` 并把未签名 IPA 作为 artifact 上传，`continue-on-error: true`，失败不影响发布。
- 在真机验证清单（见 `client/ios/README.md` 第 6 节）全部打勾之前，**不要向用户承诺 iOS 可用**。

### 3.5 CI 出包（打标签即发布）

推送 `v*` 标签（如 `v0.9.6`）到 `qdshow3011/shtong`，或在 GitHub Actions 页面手动触发（workflow_dispatch），CI 会：

1. 校验标签格式（`vX.Y.Z` / `vX.Y.Z-pre.N[+M]`），版本号写入 pubspec 的构建号为打标签时的 UTC `YYYYMMDDHH`（若不大于已提交的构建号则 +1，因 Android 不接受更低的 versionCode）。
2. 按矩阵构建：Android（3 个 APK）、Windows x64 + ARM64（exe + zip）、macOS arm64 + Intel（dmg）、Linux x64 + ARM64（deb / rpm / AppImage）。Windows ARM64 与 Linux ARM64 用 Flutter master 通道（stable 无对应发布物）。
3. 合并各平台 manifest、生成 release notes、校验全部文件名后创建 GitHub Release（稳定版 `make_latest`，预发布版标记 prerelease）。
4. iOS 任务独立、实验性、允许失败（见 3.4 节），不阻塞发布。

CI 已去掉上游的 Homebrew cask 推送、F-Droid 推送与 Telegram 通知（没有对应的 Secrets 与目标仓库）。检查类任务（dart format / analyze / test、Go、Rust）随手动触发与标签推送运行，路径均已改为 `client/` 下。

### 3.6 iOS TestFlight（手动触发）

iOS 不走上面的 tag 发布，单独用 `.github/workflows/ios-testflight.yaml`（Actions 页面手动触发，输入 `upload_testflight` 与可选 `build_number`）：

- 无签名 Secrets 时只出**未签名 IPA**（artifact 名带 `UNSIGNED-not-installable`，不能安装、不能上 TestFlight），仅作编译检查。
- 配齐签名组 5 个 Secrets（`APPLE_TEAM_ID`、分发证书 `.p12` 及密码、两个 provisioning profile，证书/profile 为 base64）后出签名 IPA；再配齐 App Store Connect API 组 3 个 Secrets 并勾选 `upload_testflight`，才上传 TestFlight。
- Apple 侧准备（付费账号、两个 App ID 与能力、App 记录、API key、证书与 profiles）、Secrets 的 base64 编码方法、测试员与真机验证清单、已知未验证风险，全部见 [`client/ios/README.md`](client/ios/README.md)。`.p8` 私钥、证书密码、Apple ID 密码不要发聊天、不要进仓库，只放本地安全存储与 GitHub Secrets。

---

## 四、新部署首次运行检查清单

### 服务端

- [ ] 目标机已确认：甲骨文大阪 AMD 实例 instance-20261109-1825（140.83.49.209），SSH 密钥登录可用；安全组放行 80/443（面板经 Nginx 对外，PHP-FPM 只走本机 socket）。
- [ ] 共存检查已做：`ss -tlnp` 确认无端口冲突，`free -m` 记下部署前可用内存；部署全程未改现有微信服务的配置、端口与出网线路。
- [ ] MySQL / Redis 已按 1.3 节低内存建议值配置并启动；PHP-FPM 为面板建了独立 pool（max_children=5 起步）。
- [ ] 面板可访问（反代域名），HTTPS 证书有效，`.env` 的 `APP_URL` 已改为 https 域名。
- [ ] 管理员账号已创建、密码已保存；管理面板入口（`/{secure_path}`）可进。
- [ ] `.env` 的 `APP_DEBUG=false`，`.env` 未进仓库。
- [ ] 数据库有备份方案（定期备份，恢复演练过一次）。
- [ ] Horizon 正在运行（管理后台系统状态页可见队列统计），定时任务 cron 已加。
- [ ] 邮件可发出（找回密码/提醒测试通过；注册不依赖邮件，无需为注册配 SMTP）。
- [ ] 至少一个节点已接通 Xboard-Node 并显示在线（5 分钟心跳），订阅链接 `https://面板域名/s/{token}` 可拉取。
- [ ] 用测试账号走完一遍：注册 → 买套餐/下单 → 支付回调 → 订阅拉取 → 客户端连接成功。

### 客户端

- [ ] 打一个 `v*` 标签，CI 全矩阵成功，Release 里五个平台的产物齐全，SHA256 校验通过。
- [ ] Android：三个 ABI 的 APK 可安装；已签名构建（配好四个 keystore Secrets 的情况下）。
- [ ] Windows：exe 可安装、zip 便携版可运行（接受 SmartScreen 警告未签名）。
- [ ] macOS：dmg 可安装；首次打开按 3.3 节去隔离属性后可运行。
- [ ] Linux：deb / rpm / AppImage 至少一种可安装运行。
- [ ] iOS：**未验证**——不要勾选此项，直到真机/TestFlight 验证通过。
- [ ] 客户端用面板订阅链接导入配置，可正常连接、测速、分流；订阅流量头（`subscription-userinfo`）可展示。

---

## 五、客户端 bootstrap / 设备接口（服务端，2026-12-09 新增）

登录后的客户端启动聚合接口，鉴权与现有用户接口一致：`Authorization: Bearer <登录返回的 auth_data>`，响应沿用现有 `{status, message, data, error}` 信封。

| 接口 | 说明 | 限流 |
|---|---|---|
| `GET /api/v1/user/client/bootstrap` | 一次返回 `user{email,plan_name,expired_at,transfer_enable,u,d,device_limit}`、`subscription{status,expired_at,traffic_exhausted,message}`、`nodes[{id,name,type,rate,tags,online,maintenance,sort,region,available}]`、`announcements[]`（已发布公告前 5 条）、`service{server_time,maintenance,email_configured,payment_configured,messages}` | 60/分钟 |
| `GET /api/v1/user/client/devices` | 已登记设备列表、`count`、`device_limit` | 60/分钟 |
| `POST /api/v1/user/client/devices/register` | 登记/刷新设备：`device_id` 必填（`[A-Za-z0-9._-]`，≤128），`name/platform/app_version` 可选；同 `device_id` 重复登记只更新。超过套餐 `device_limit`（>0 时）拒绝新设备 | 30/分钟 |
| `POST /api/v1/user/client/devices/remove` | 移除设备 `{device_id}`；登记时绑定的登录会话一并失效（`session_revoked`） | 30/分钟 |
| `POST /api/v1/user/client/subscription/reset` | 重置订阅（轮换订阅 token 与节点 uuid，旧订阅链接立即失效），返回新 `subscribe_url`；旧的 `GET /api/v1/user/resetSecurity` 保留兼容。不轮换的“刷新”直接重调 bootstrap / `getSubscribe` | 5/分钟 |

要点与边界：

- `subscription.status` 取值：`active` / `expired` / `traffic_exhausted` / `no_plan` / `banned`，`message` 为可直接展示的白话说明。过期/耗尽时节点仍按权限组列出展示元数据（方便续费界面展示），实际可用性以 `status` 为准；订阅下发仍走原有 `/s/{token}` 安全模型。
- 节点只给展示元数据：不含 host、端口、协议设置、上游订阅链接或任何节点凭据。按用户权限组（`group_ids`）过滤，只列 `show=true` 的节点，按 `sort` 排序；`online` 来自节点心跳（5 分钟窗口），`maintenance` 为节点维护标记或 `enabled=false`。
- 迁移 `2026_12_09_000002_add_client_bootstrap_fields_and_user_devices`：`v2_server` 新增 `region`（可空）与 `maintenance`（默认 false），新建 `v2_user_device` 设备登记表。部署时先跑 `php artisan migrate` 再切新代码（bootstrap 对新列做了存在性判断，旧库未迁移时也能返回、只是 region 只能靠 tags/名称解析、maintenance 只看 `enabled`）。
- `region` 解析顺序：节点 `region` 字段 → 标签 `region:JP` / `地区：日本` → 标签/名称中的地区关键词（香港→HK 等）。后台节点保存接口（ServerSave）已接受 `region` / `maintenance` 字段；管理前端若未加输入框，可先经后台 API 或改库设置。
- 设备登记是客户端会话管理，与节点侧在线 IP 计数（`DeviceStateService` / `device_limit_mode`）是两套口径：移除设备会失效其绑定的登录会话，但不会断开已建立的节点连接。
- SMTP 与支付是外部配置，接口不假装已配置：未配置时 `service.email_configured` / `payment_configured` 为 `false`，`service.messages` 给出白话提示，客户端应据此隐藏或置灰相应入口。`service.maintenance` 反映应用维护模式（`php artisan down`）。
