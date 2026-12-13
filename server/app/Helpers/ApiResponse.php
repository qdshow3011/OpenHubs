<?php

namespace App\Helpers;

use App\Helpers\ResponseEnum;
use App\Exceptions\BusinessException;
use Illuminate\Http\JsonResponse;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Collection;

trait ApiResponse
{
    /**
     * 成功
     * @param mixed $data
     * @param array $codeResponse
     * @return JsonResponse
     */
    public function success($data = null, $codeResponse = ResponseEnum::HTTP_OK): JsonResponse
    {
        return $this->jsonResponse('success', $codeResponse, $data, null);
    }

    /**
     * 失败
     * @param array $codeResponse
     * @param mixed $data
     * @param mixed $error
     * @return JsonResponse
     */
    public function fail($codeResponse = ResponseEnum::HTTP_ERROR, $data = null, $error = null): JsonResponse
    {
        return $this->jsonResponse('fail', $codeResponse, $data, $error);
    }

    /**
     * json响应
     * @param $status
     * @param $codeResponse
     * @param $data
     * @param $error
     * @return JsonResponse
     */
    private function jsonResponse($status, $codeResponse, $data, $error): JsonResponse
    {
        // $codeResponse 可带第三个元素 reason（机器可读错误原因，如
        // invalid_credentials / rate_limited / insufficient_balance），
        // 客户端据此给明确提示，不再笼统报“服务器拒绝了请求”。
        $code = $codeResponse[0] ?? 500;
        $message = $codeResponse[1] ?? '';
        $reason = $codeResponse[2] ?? null;
        // 中文不得转成 \uXXXX：浏览器或页面直接展示原始 JSON 时会被当成乱码。
        $options = JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES;
        return response()
            ->json(array_filter([
                'status' => $status,
                'message' => $message,
                'reason' => $reason,
                'data' => $data ?? null,
                'error' => $error,
            ], fn ($v) => $v !== null), (int) substr(((string) $code), 0, 3), [], $options);
    }


    public function paginate(LengthAwarePaginator $page)
    {
        return response()->json([
            'total' => $page->total(),
            'current_page' => $page->currentPage(),
            'per_page' => $page->perPage(),
            'last_page' => $page->lastPage(),
            'data' => $page->items()
        ], 200, [], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    }

    /**
     * 业务异常返回
     * @param array $codeResponse
     * @param string $info
     * @throws BusinessException
     */
    public function throwBusinessException(array $codeResponse = ResponseEnum::HTTP_ERROR, string $info = '')
    {
        throw new BusinessException($codeResponse, $info);
    }
}