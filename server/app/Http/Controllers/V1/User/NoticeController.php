<?php

namespace App\Http\Controllers\V1\User;

use App\Http\Controllers\Controller;
use App\Models\Notice;
use App\Services\Billing\NoticeService;
use Illuminate\Http\Request;

class NoticeController extends Controller
{
    public function fetch(Request $request)
    {
        $current = $request->input('current') ? $request->input('current') : 1;
        $pageSize = min(50, max(1, (int) $request->input('page_size', 5)));
        $model = Notice::orderBy('sort', 'ASC')
            ->orderBy('id', 'DESC')
            ->where('show', true);
        if ($request->input('kind')) {
            $model->where('kind', $request->input('kind'));
        }
        $total = $model->count();
        $readIds = NoticeService::readIds($request->user()->id);
        $res = $model->forPage($current, $pageSize)->get()->map(fn (Notice $n) => [
            'id' => $n->id,
            'title' => $n->title,
            'content' => $n->content,
            'img_url' => $n->img_url,
            'tags' => $n->tags,
            'kind' => $n->kind ?? 'manual',
            'payload' => is_array($n->payload) ? $n->payload : null,
            'is_read' => in_array((int) $n->id, $readIds, true),
            'created_at' => is_numeric($n->created_at) ? (int) $n->created_at : $n->created_at?->timestamp,
            'updated_at' => is_numeric($n->updated_at) ? (int) $n->updated_at : $n->updated_at?->timestamp,
        ]);
        return response([
            'data' => $res,
            'total' => $total,
            'unread_count' => NoticeService::unreadCount($request->user()->id),
        ]);
    }

    /** 标已读（点开或点「立即试用」后调用） */
    public function markRead(Request $request)
    {
        $ids = $request->input('ids', []);
        if (!is_array($ids)) {
            $ids = [$ids];
        }
        NoticeService::markRead($request->user()->id, $ids);
        return $this->success(['unread_count' => NoticeService::unreadCount($request->user()->id)]);
    }
}
