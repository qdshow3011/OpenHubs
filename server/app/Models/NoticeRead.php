<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class NoticeRead extends Model {
    protected $table = 'v2_notice_read';
    protected $guarded = ['id'];
    public $timestamps = false;
}
