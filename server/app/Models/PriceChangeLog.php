<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class PriceChangeLog extends Model {
    protected $table = 'v2_price_change_log';
    protected $dateFormat = 'U';
    protected $guarded = ['id'];
    protected $casts = ['created_at' => 'timestamp'];
    public $timestamps = false;
    protected static function booted(): void {
        static::creating(fn (self $m) => $m->created_at = $m->created_at ?: time());
    }
}
