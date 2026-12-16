<?php

namespace App\Http\Requests\Concerns;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Http\Exceptions\HttpResponseException;

/**
 * 校验失败统一走 ApiResponse 信封并带 reason=validation_failed，
 * 客户端可区分“输入有误”与账号密码错误/限流/服务器异常，
 * 不再落到笼统的“服务器拒绝了请求（HTTP 422）”。
 */
trait ApiValidationResponse
{
    protected function failedValidation(Validator $validator): void
    {
        $errors = $validator->errors();
        throw new HttpResponseException(response()->json([
            'status' => 'fail',
            'message' => $errors->first(),
            'reason' => 'validation_failed',
            'data' => ['errors' => $errors->toArray()],
        ], 422, [], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
    }
}
