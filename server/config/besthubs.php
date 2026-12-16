<?php
// 方案七第1/2项：境外主体信息位。香港公司未设立前只留品牌名，
// 主体法定名称/注册号/地址/客服邮箱由后台 admin_setting 填入后自动替换
// 协议、落地页、收据抬头；未填时用户可见面只出现 BestHubs 品牌，
// 不出现任何个人或国内主体标识。密钥绝不放本文件（走后台加密配置）。
return [
    'brand' => 'BestHubs',
    'entity' => [
        'legal_name' => env('BESTHUBS_ENTITY_LEGAL_NAME', ''),   // 如 BestHubs Limited（设立后填）
        'registration_no' => env('BESTHUBS_ENTITY_REG_NO', ''),
        'address' => env('BESTHUBS_ENTITY_ADDRESS', ''),
        'jurisdiction' => env('BESTHUBS_ENTITY_JURISDICTION', 'Hong Kong'),
        'support_email' => env('BESTHUBS_SUPPORT_EMAIL', ''),
        'governing_law' => 'Hong Kong',
    ],
];
