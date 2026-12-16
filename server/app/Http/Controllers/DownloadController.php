<?php

namespace App\Http\Controllers;

use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\URL;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

/**
 * 客户端下载（登录后定向，方案四第 17 项）。
 *
 * 发行文件存放在 storage/app/downloads/{version}/ 下（web 根目录之外），
 * 不再放 public/downloads 公开直链。流程：
 *   1. 个人中心带登录令牌调 index() 列文件、link() 换短期签名链接；
 *   2. 浏览器打开签名链接（路由带 signed 中间件）由 download() 发文件。
 * 签名链接默认 60 分钟有效，过期回个人中心重新获取。
 */
class DownloadController extends Controller
{
    /** 签名链接有效期（分钟）。 */
    private const LINK_TTL_MINUTES = 60;

    private function basePath(): string
    {
        return storage_path('app/downloads');
    }

    /**
     * 列出最新版本目录下的发行文件。须登录（路由 user 中间件）。
     */
    public function index(): JsonResponse
    {
        $base = $this->basePath();
        $versions = [];
        if (is_dir($base)) {
            foreach (scandir($base) ?: [] as $entry) {
                if ($this->isVersionDir($entry) && is_dir($base . DIRECTORY_SEPARATOR . $entry)) {
                    $versions[] = $entry;
                }
            }
        }
        usort($versions, fn ($a, $b) => version_compare(ltrim($b, 'v'), ltrim($a, 'v')));

        $version = $versions[0] ?? null;
        $files = [];
        if ($version !== null) {
            $dir = $base . DIRECTORY_SEPARATOR . $version;
            foreach (scandir($dir) ?: [] as $entry) {
                $path = $dir . DIRECTORY_SEPARATOR . $entry;
                if (is_file($path) && $entry[0] !== '.') {
                    $files[] = ['name' => $entry, 'size' => filesize($path)];
                }
            }
            usort($files, fn ($a, $b) => strcmp($a['name'], $b['name']));
        }

        return response()->json(['data' => ['version' => $version, 'files' => $files]]);
    }

    /**
     * 为某个发行文件签发短期下载链接。须登录（路由 user 中间件）。
     */
    public function link(string $version, string $file): JsonResponse
    {
        if ($this->resolveFile($version, $file) === null) {
            abort(404);
        }

        return response()->json(['data' => [
            'url' => URL::temporarySignedRoute(
                'client.download',
                now()->addMinutes(self::LINK_TTL_MINUTES),
                ['version' => $version, 'file' => $file]
            ),
            'expires_in_minutes' => self::LINK_TTL_MINUTES,
        ]]);
    }

    /**
     * 发文件。路由带 signed 中间件，无有效签名一律 403。
     */
    public function download(string $version, string $file): BinaryFileResponse
    {
        $path = $this->resolveFile($version, $file);
        if ($path === null) {
            abort(404);
        }

        return response()->download($path, $file);
    }

    private function isVersionDir(string $entry): bool
    {
        return (bool) preg_match('/^v\d+(\.\d+){1,3}$/', $entry);
    }

    /**
     * 校验版本/文件名并解析真实路径，防目录穿越；不存在返回 null。
     */
    private function resolveFile(string $version, string $file): ?string
    {
        if (!$this->isVersionDir($version)) {
            return null;
        }
        // 文件名只允许单段 basename：拒绝斜杠、反斜杠与隐藏文件。
        if ($file === '' || $file[0] === '.' || basename($file) !== $file || str_contains($file, '\\')) {
            return null;
        }

        $base = realpath($this->basePath());
        if ($base === false) {
            return null;
        }
        $path = realpath($base . DIRECTORY_SEPARATOR . $version . DIRECTORY_SEPARATOR . $file);
        if ($path === false || !is_file($path)) {
            return null;
        }
        // 真实路径必须落在下载根目录内（挡符号链接外跳）。
        if (!str_starts_with($path, $base . DIRECTORY_SEPARATOR)) {
            return null;
        }

        return $path;
    }
}
