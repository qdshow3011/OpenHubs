<!doctype html>
<html lang="{{ $document['lang'] }}">
<head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{{ $document['title'] }} · BestHubs</title>
<style>body{margin:0;font-family:-apple-system,"PingFang HK","PingFang SC","Microsoft JhengHei",sans-serif;color:#172033;background:#f6f8fc;line-height:1.8}main{width:min(820px,calc(100% - 40px));margin:48px auto;background:#fff;border:1px solid #e3eaf4;border-radius:20px;padding:36px}h1{margin-top:0}a{color:#0f766e}footer{color:#5b6b82;font-size:14px;margin-top:32px}</style></head>
<body><main>
<p><a href="/">BestHubs</a> · <a href="?lang=zh-Hant">繁體</a> · <a href="?lang=zh-Hans">简体</a></p>
<h1>{{ $document['title'] }}</h1>
<p>{{ $document['body'] }}</p>
<footer>© {{ date('Y') }} {{ $document['entity']['display_name'] }}@if($document['entity']['address']) · {{ $document['entity']['address'] }}@endif</footer>
</main></body></html>
