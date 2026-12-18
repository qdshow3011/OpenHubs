<?php

namespace App\Http\Controllers\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;

/**
 * v0.2.2 全系统取消订阅/商店/套餐：旧套餐与商店订单接口统一
 * 返回 410 + reason=plan_discontinued，旧客户端能显示明确原因，
 * 而不是 404 笼统失败。历史订单数据保留，后台仍可查。
 */
class DiscontinuedController extends Controller
{
    public function plan(Request $request)
    {
        return $this->fail([410, '套餐与商店已取消，全部按余额按量扣费：VPN ¥0.35/GB 起，Token 按模型单价。登录即拥有全部节点，余额不足请充值（最低 100 元）。', 'plan_discontinued']);
    }
}
