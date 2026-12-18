<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Http\Resources\NodeResource;
use App\Models\User;
use App\Services\ServerService;
use App\Services\UserService;
use Illuminate\Http\Request;

class ServerController extends Controller
{
    public function fetch(Request $request)
    {
        $user = User::find($request->user()->id);
        // v0.2.2：登录即下发全部可用节点，不再依赖订阅/套餐/到期；
        // 余额不足时节点照常下发，account 状态明确提示充值。
        $servers = ServerService::getAvailableServers($user);
        $account = (new UserService())->accountStatus($user);
        $eTag = sha1(json_encode(array_column($servers, 'cache_key')) . $account['status']);
        if (strpos($request->header('If-None-Match', ''), $eTag) !== false) {
            return response(null, 304);
        }
        $data = NodeResource::collection($servers);
        return response([
            'data' => $data,
            'account' => $account,
        ])->header('ETag', "\"{$eTag}\"");
    }
}
