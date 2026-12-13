<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class AiModelRankingSnapshot extends Model {
    protected $table = 'v2_ai_model_ranking_snapshot';
    protected $dateFormat = 'U';
    protected $guarded = ['id'];
    protected $casts = ['created_at' => 'timestamp', 'updated_at' => 'timestamp'];
}
