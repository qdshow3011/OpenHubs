<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class TrafficBillingLog extends Model {
    protected $table = 'v2_traffic_billing_log';
    protected $dateFormat = 'U';
    protected $guarded = ['id'];
    protected $casts = ['created_at' => 'timestamp', 'updated_at' => 'timestamp'];
}
