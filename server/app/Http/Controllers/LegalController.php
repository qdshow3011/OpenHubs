<?php
namespace App\Http\Controllers;

use App\Services\LegalTextService;
use Illuminate\Http\Request;

/** 协议公开页（方案七第1/2项）：境外主体占位，繁体为主简体可切换。 */
class LegalController extends Controller
{
    public function show(string $doc, Request $request)
    {
        $lang = $request->input('lang', 'zh-Hant');
        $document = LegalTextService::document($doc, is_string($lang) ? $lang : 'zh-Hant');
        if (!$document) abort(404);
        if ($request->expectsJson()) return response()->json($document);
        return response()->view('legal', ['document' => $document]);
    }
}
