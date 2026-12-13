<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * 应用推荐清单（v0.1.20 设计 3.4）：热门 AI 应用按平台给官方下载地址，
 * 管理后台可增删改/启停，用户端只读下发，链接失效不用出包修复。
 */
class AiAppRecommendation extends Model
{
    protected $table = 'v2_ai_app_recommendation';
    protected $guarded = ['id'];
    protected $casts = [
        'enabled' => 'boolean',
        'sort' => 'integer',
    ];

    /** 用户端下发：只给启用的，按排序 */
    public static function enabledList(): array
    {
        return self::where('enabled', true)->orderBy('sort')->orderBy('id')->get()
            ->map(fn (self $app) => $app->toPublicArray())->all();
    }

    public function toPublicArray(): array
    {
        return [
            'id' => $this->id,
            'slug' => $this->slug,
            'name' => $this->name,
            'company' => $this->company,
            'tagline' => $this->tagline,
            'icon_url' => $this->icon_url,
            'downloads' => [
                'ios' => $this->ios_url,
                'android' => $this->android_url,
                'windows' => $this->windows_url,
                'macos' => $this->macos_url,
                'web' => $this->web_url,
            ],
            'ios_url' => $this->ios_url,
            'android_url' => $this->android_url,
            'windows_url' => $this->windows_url,
            'macos_url' => $this->macos_url,
            'web_url' => $this->web_url,
            'region_note' => $this->region_note,
            'scene_key' => $this->scene_key,
            'sort' => (int) $this->sort,
            'enabled' => (bool) $this->enabled,
        ];
    }
}
