import 'package:shtong/models/profile.dart';

/// Plain data classes for the Xboard panel API (see
/// research/xboard-inventory.md section 5). They are plain classes with
/// manual fromJson on purpose: the module needs no build_runner output.
int xboardAsInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? xboardAsNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

String xboardAsString(Object? value, [String fallback = '']) {
  if (value is String) return value;
  if (value == null) return fallback;
  return value.toString();
}

bool xboardAsBool(Object? value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value == '1' || value.toLowerCase() == 'true';
  return fallback;
}

List<String> xboardAsStringList(Object? value) {
  if (value is List) {
    return [for (final item in value) item.toString()];
  }
  if (value is String && value.isNotEmpty) {
    return [
      for (final item in value.split(RegExp(r'[,|]')))
        if (item.trim().isNotEmpty) item.trim(),
    ];
  }
  return const [];
}

double xboardAsDouble(Object? value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

double? xboardAsNullableDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

/// Panel timestamps arrive as epoch seconds, epoch milliseconds, or ISO
/// strings depending on the endpoint; all become epoch seconds, 0 unknown.
int xboardAsEpochSeconds(Object? value) {
  if (value is num) {
    final raw = value.toInt();
    return raw > 100000000000 ? raw ~/ 1000 : raw;
  }
  if (value is String && value.isNotEmpty) {
    final parsed = int.tryParse(value);
    if (parsed != null) return xboardAsEpochSeconds(parsed);
    final date = DateTime.tryParse(value);
    if (date != null) return date.millisecondsSinceEpoch ~/ 1000;
  }
  return 0;
}

Map<String, Object?>? xboardAsMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return {for (final e in value.entries) e.key.toString(): e.value};
  }
  return null;
}

/// Epoch milliseconds from a panel timestamp: epoch seconds or
/// milliseconds, or an ISO/date string; 0 when unreported.
int xboardAsEpochMs(Object? value) {
  if (value is num) {
    final raw = value.toInt();
    if (raw <= 0) return 0;
    return raw < 100000000000 ? raw * 1000 : raw;
  }
  if (value is String && value.trim().isNotEmpty) {
    final numeric = int.tryParse(value.trim());
    if (numeric != null) return xboardAsEpochMs(numeric);
    return DateTime.tryParse(value.trim())?.millisecondsSinceEpoch ?? 0;
  }
  return 0;
}

/// Amounts the panel returns are in fen (cents); a yuan is 100 fen.
/// The panel's PlanResource multiplies the stored yuan price by 100, so the
/// API value is fen, not li: display it divided by 100.
String formatCents(int cents, {String symbol = '¥'}) {
  final value = (cents / 100).abs().toStringAsFixed(2);
  final dot = value.indexOf('.');
  final whole = value.substring(0, dot);
  final grouped = whole.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );
  return '$symbol${cents < 0 ? '-' : ''}$grouped${value.substring(dot)}';
}

String formatSignedCents(int cents) {
  return cents < 0 ? '-${formatCents(-cents)}' : '+${formatCents(cents)}';
}

/// Parses a yuan amount the user typed into fen; null when it is not a
/// positive amount with at most two decimal places.
int? xboardYuanToCents(String raw) {
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(raw.trim());
  if (match == null) return null;
  final yuan = int.tryParse(match.group(1)!);
  if (yuan == null) return null;
  final cents = yuan * 100 + int.parse((match.group(2) ?? '').padRight(2, '0'));
  return cents > 0 ? cents : null;
}

String formatBytes(int bytes) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(value >= 100 || unit == 0 ? 0 : 2)} ${units[unit]}';
}

class XboardPlan {
  const XboardPlan({
    required this.id,
    required this.name,
    this.content = '',
    this.monthPrice,
    this.quarterPrice,
    this.halfYearPrice,
    this.yearPrice,
    this.twoYearPrice,
    this.threeYearPrice,
    this.onetimePrice,
    this.resetPrice,
    this.transferEnable = 0,
    this.speedLimit,
    this.deviceLimit,
    this.capacityLimit,
    this.resetTrafficMethod,
    this.show = true,
    this.sell = true,
    this.renew = true,
    this.productType = '',
    this.aiQuotaCents,
    this.aiKeyLimit,
    this.groupName = '',
  });

  factory XboardPlan.fromJson(Map<String, Object?> json) {
    return XboardPlan(
      id: xboardAsInt(json['id']),
      name: xboardAsString(json['name']),
      content: xboardAsString(json['content']),
      monthPrice: xboardAsNullableInt(json['month_price']),
      quarterPrice: xboardAsNullableInt(json['quarter_price']),
      halfYearPrice: xboardAsNullableInt(json['half_year_price']),
      yearPrice: xboardAsNullableInt(json['year_price']),
      twoYearPrice: xboardAsNullableInt(json['two_year_price']),
      threeYearPrice: xboardAsNullableInt(json['three_year_price']),
      onetimePrice: xboardAsNullableInt(json['onetime_price']),
      resetPrice: xboardAsNullableInt(json['reset_price']),
      transferEnable: xboardAsInt(json['transfer_enable']),
      speedLimit: xboardAsNullableInt(json['speed_limit']),
      deviceLimit: xboardAsNullableInt(json['device_limit']),
      capacityLimit: json['capacity_limit'],
      resetTrafficMethod: xboardAsNullableInt(json['reset_traffic_method']),
      show: xboardAsBool(json['show'], true),
      sell: xboardAsBool(json['sell'], true),
      renew: xboardAsBool(json['renew'], true),
      productType: xboardAsString(json['product_type']),
      aiQuotaCents: xboardAsNullableInt(
        json['ai_quota_cents'] ?? json['ai_quota_cny_cents'],
      ),
      aiKeyLimit: xboardAsNullableInt(json['ai_key_limit']),
      groupName: xboardGroupNameOf(json),
    );
  }

  final int id;
  final String name;
  final String content;
  final int? monthPrice;
  final int? quarterPrice;
  final int? halfYearPrice;
  final int? yearPrice;
  final int? twoYearPrice;
  final int? threeYearPrice;
  final int? onetimePrice;
  final int? resetPrice;
  final int transferEnable;
  final int? speedLimit;
  final int? deviceLimit;
  final Object? capacityLimit;
  final int? resetTrafficMethod;
  final bool show;
  final bool sell;
  final bool renew;

  /// `vpn`, `ai` or `combo` when the panel tags the plan; empty on panels
  /// that predate AI plans, where the quota fields decide instead.
  final String productType;
  final int? aiQuotaCents;
  final int? aiKeyLimit;

  /// Permission group the plan grants, when the panel sends it; the
  /// config label shows this instead of the plan name.
  final String groupName;

  bool get soldOut => capacityLimit is String;

  bool get hasAi =>
      productType == 'ai' || productType == 'combo' || (aiQuotaCents ?? 0) > 0;

  bool get hasVpn =>
      productType == 'vpn' || productType == 'combo' || transferEnable > 0;

  bool get isAiOnly => hasAi && !hasVpn;

  bool get isCombo => hasAi && hasVpn;

  static const periodKeys = [
    'monthly',
    'quarterly',
    'half_yearly',
    'yearly',
    'two_yearly',
    'three_yearly',
    'onetime',
    'reset_traffic',
  ];

  int? priceFor(String period) {
    return switch (period) {
      'monthly' => monthPrice,
      'quarterly' => quarterPrice,
      'half_yearly' => halfYearPrice,
      'yearly' => yearPrice,
      'two_yearly' => twoYearPrice,
      'three_yearly' => threeYearPrice,
      'onetime' => onetimePrice,
      'reset_traffic' => resetPrice,
      _ => null,
    };
  }

  List<String> get availablePeriods {
    return [
      for (final period in periodKeys)
        if (priceFor(period) != null) period,
    ];
  }
}

/// Permission-group name from any of the shapes the panel may send:
/// `group_name`, a nested `group`/`permission_group` object, or the
/// plan's own group fields. Empty when the panel sends none.
String xboardGroupNameOf(Map<String, Object?> json) {
  final direct = xboardAsString(
    json['group_name'] ?? json['permission_group_name'],
  );
  if (direct.isNotEmpty) return direct;
  for (final key in const ['group', 'permission_group']) {
    final nested = xboardAsMap(json[key]);
    final name = xboardAsString(nested?['name']);
    if (name.isNotEmpty) return name;
  }
  final plan = xboardAsMap(json['plan']);
  return plan == null ? '' : xboardGroupNameOf(plan);
}

class XboardSubscribe {
  const XboardSubscribe({
    this.planId,
    this.token = '',
    this.expiredAt = 0,
    this.upload = 0,
    this.download = 0,
    this.transferEnable = 0,
    this.email = '',
    this.uuid = '',
    this.deviceLimit,
    this.speedLimit,
    this.nextResetAt,
    this.resetDay = 0,
    this.subscribeUrl = '',
    this.plan,
    this.groupName = '',
  });

  factory XboardSubscribe.fromJson(Map<String, Object?> json) {
    final plan = json['plan'];
    return XboardSubscribe(
      planId: xboardAsNullableInt(json['plan_id']),
      token: xboardAsString(json['token']),
      expiredAt: xboardAsInt(json['expired_at']),
      upload: xboardAsInt(json['u']),
      download: xboardAsInt(json['d']),
      transferEnable: xboardAsInt(json['transfer_enable']),
      email: xboardAsString(json['email']),
      uuid: xboardAsString(json['uuid']),
      deviceLimit: xboardAsNullableInt(json['device_limit']),
      speedLimit: xboardAsNullableInt(json['speed_limit']),
      nextResetAt: xboardAsNullableInt(json['next_reset_at']),
      resetDay: xboardAsInt(json['reset_day']),
      subscribeUrl: xboardAsString(json['subscribe_url']),
      plan: plan is Map<String, Object?> ? XboardPlan.fromJson(plan) : null,
      groupName: xboardGroupNameOf(json),
    );
  }

  final int? planId;
  final String token;
  final int expiredAt;
  final int upload;
  final int download;
  final int transferEnable;
  final String email;
  final String uuid;
  final int? deviceLimit;
  final int? speedLimit;
  final int? nextResetAt;
  final int resetDay;
  final String subscribeUrl;
  final XboardPlan? plan;

  /// Permission group name; the imported config is labelled with this,
  /// never with the plan name.
  final String groupName;

  SubscriptionInfo get subscriptionInfo {
    return SubscriptionInfo(
      upload: upload,
      download: download,
      total: transferEnable,
      expire: expiredAt,
    );
  }

  DateTime? get expireDate {
    return expiredAt > 0
        ? DateTime.fromMillisecondsSinceEpoch(expiredAt * 1000)
        : null;
  }
}

/// Free-trial state (scheme section 9): VPN only, AI locked until the
/// first recharge. Parsed flexibly so panel field naming can evolve.
class XboardTrialInfo {
  const XboardTrialInfo({
    this.active = false,
    this.trafficTotalBytes = 0,
    this.trafficUsedBytes = 0,
    this.expiresAt = 0,
  });

  static XboardTrialInfo? fromJson(Map<String, Object?> json) {
    final nested = xboardAsMap(json['trial']);
    final source = nested ?? json;
    final active = xboardAsBool(
      source['is_trial'] ??
          source['trial_active'] ??
          source['active'] ??
          json['is_trial'],
    );
    final total = xboardAsInt(
      source['trial_traffic_total'] ??
          source['traffic_total_bytes'] ??
          source['traffic_total'] ??
          source['transfer_enable'] ??
          source['trial_transfer_enable'],
    );
    final used = xboardAsInt(
      source['trial_traffic_used'] ??
          source['traffic_used_bytes'] ??
          source['traffic_used'],
    );
    final expires = xboardAsEpochSeconds(
      source['trial_expires_at'] ??
          source['expires_at'] ??
          source['expired_at'] ??
          source['trial_expired_at'],
    );
    if (!active && nested == null && total == 0 && expires == 0) return null;
    return XboardTrialInfo(
      active: active || nested != null,
      trafficTotalBytes: total,
      trafficUsedBytes: used,
      expiresAt: expires,
    );
  }

  final bool active;
  final int trafficTotalBytes;
  final int trafficUsedBytes;

  /// Epoch seconds; 0 when the panel did not report an expiry.
  final int expiresAt;

  int get remainingBytes => trafficTotalBytes > trafficUsedBytes
      ? trafficTotalBytes - trafficUsedBytes
      : 0;

  int? daysLeft({DateTime? now}) {
    if (expiresAt <= 0) return null;
    final seconds =
        expiresAt - (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    if (seconds <= 0) return 0;
    return (seconds + 86399) ~/ 86400;
  }

  bool get expired =>
      expiresAt > 0 &&
      expiresAt < DateTime.now().millisecondsSinceEpoch ~/ 1000;
}

/// Price parameters the panel maintains (scheme sections 6-7), synced
/// at startup; null fields mean the panel did not report them.
/// Field names follow the server pricing structure
/// (`PricingService::all()`): `traffic_price_cents_per_gb`,
/// `traffic_price_yuan_per_gb`, `traffic_price_hkd_per_gb`,
/// `hkd_cny_rate`, `recharge_min_cents`, `recharge_tiers_cents`,
/// `token_price_multiplier`, `usd_cny_rate`. Legacy spellings stay
/// readable. Display fallbacks are the current rates only (¥0.95/GB
/// pay-as-you-go from v0.2.41, annual-fee recharge tiers
/// ¥240/¥456/¥840) for panels that send no pricing at all; a synced
/// value always wins.
class XboardPricing {
  const XboardPricing({
    this.trafficCnyPerGb,
    this.trafficHkdPerGb,
    this.hkdCnyRate,
    this.tokenMultiplier,
    this.exchangeRate,
    this.minRechargeCents,
    this.rechargeTiersCents = const [],
    this.balanceWarnCents,
  });

  static XboardPricing? fromJson(Map<String, Object?> json) {
    // Accepts the pricing map itself (payment-methods sends it as
    // data.pricing) as well as a wrapper carrying it under
    // pricing/price_params (bootstrap, balance info).
    final nested =
        xboardAsMap(json['pricing']) ??
        xboardAsMap(json['price_params']) ??
        (json.containsKey('recharge_tiers_cents') ||
                json.containsKey('recharge_min_cents') ||
                json.containsKey('traffic_price_cents_per_gb')
            ? json
            : null);
    if (nested == null) return null;
    final trafficCents = xboardAsNullableInt(
      nested['traffic_price_cents_per_gb'],
    );
    final tiersRaw = nested['recharge_tiers_cents'];
    final tiersYuanRaw = nested['recharge_tiers_yuan'];
    return XboardPricing(
      trafficCnyPerGb:
          xboardAsNullableDouble(
            nested['traffic_price_yuan_per_gb'] ??
                nested['traffic_cny_per_gb'] ??
                nested['traffic_price_per_gb'],
          ) ??
          (trafficCents == null ? null : trafficCents / 100),
      trafficHkdPerGb: xboardAsNullableDouble(
        nested['traffic_price_hkd_per_gb'],
      ),
      hkdCnyRate: xboardAsNullableDouble(nested['hkd_cny_rate']),
      tokenMultiplier: xboardAsNullableDouble(
        nested['token_price_multiplier'] ?? nested['token_multiplier'],
      ),
      exchangeRate: xboardAsNullableDouble(
        nested['usd_cny_rate'] ?? nested['exchange_rate'],
      ),
      minRechargeCents: xboardAsNullableInt(
        nested['recharge_min_cents'] ?? nested['min_recharge_cents'],
      ),
      rechargeTiersCents: [
        if (tiersRaw is List && tiersRaw.isNotEmpty)
          for (final tier in tiersRaw)
            if (xboardAsNullableInt(tier) case final cents? when cents > 0)
              cents,
        if ((tiersRaw is! List || tiersRaw.isEmpty) && tiersYuanRaw is List)
          for (final tier in tiersYuanRaw)
            if (xboardAsNullableDouble(tier) case final yuan? when yuan > 0)
              (yuan * 100).round(),
      ],
      balanceWarnCents: xboardAsNullableInt(nested['balance_warn_cents']),
    );
  }

  final double? trafficCnyPerGb;
  final double? trafficHkdPerGb;

  /// CNY per HKD, for the HKD reference conversion.
  final double? hkdCnyRate;
  final double? tokenMultiplier;

  /// CNY per USD, for Token price conversion.
  final double? exchangeRate;
  final int? minRechargeCents;
  final List<int> rechargeTiersCents;
  final int? balanceWarnCents;

  /// Display unit price: synced value, else the current ¥0.95/GB.
  double get trafficCnyPerGbOrDefault => trafficCnyPerGb ?? 0.95;

  /// HKD reference unit price: synced value, else converted from the
  /// CNY price at the synced rate; null when neither is known.
  double? get trafficHkdPerGbOrNull {
    if (trafficHkdPerGb != null) return trafficHkdPerGb;
    final rate = hkdCnyRate;
    if (rate == null || rate <= 0) return null;
    return trafficCnyPerGbOrDefault / rate;
  }

  int get minRechargeCentsOrDefault => minRechargeCents ?? 10000;

  List<int> get rechargeTiersCentsOrDefault => rechargeTiersCents.isNotEmpty
      ? rechargeTiersCents
      : rechargeAnnualTiersCents;

  /// HKD reference for a CNY cents amount; null without a synced rate.
  double? hkdOfCents(int cents) {
    final rate = hkdCnyRate;
    if (rate == null || rate <= 0) return null;
    return cents / 100 / rate;
  }
}

/// One-line traffic price for home / mine / recharge display, always
/// from synced pricing (current-rate fallback only when unsynced):
/// `流量 ¥0.95/GB · 约 HK$1.03/GB（港币汇算，扣费以人民币为准）`.
String xboardTrafficPriceLine(XboardPricing? pricing) {
  final cny = pricing?.trafficCnyPerGbOrDefault ?? 0.95;
  final hkd = pricing?.trafficHkdPerGbOrNull;
  final base = '流量 ¥${cny.toStringAsFixed(2)}/GB';
  if (hkd == null) return base;
  return '$base · 约 HK\$${hkd.toStringAsFixed(2)}/GB'
      '（港币汇算，扣费以人民币为准）';
}

/// Server billing state (v0.2.42): the one source for two-mode
/// copy. Subscribed pages speak plan only (overage line aside);
/// pay-as-you-go pages speak the unit price only. Every page
/// renders [lines] from here instead of computing its own copy.
class XboardBillingState {
  const XboardBillingState({
    this.mode = '',
    this.planName = '',
    this.planCode = '',
    this.quotaGb = 0,
    this.quotaUsedGb = 0,
    this.quotaRemainingGb = 0,
    this.annualCents = 0,
    this.expiresAt = 0,
    this.daysToExpiry = 0,
    this.expiryBanner,
    this.expiredNotice,
    this.lines = const {},
  });

  static XboardBillingState? fromJson(Object? value) {
    final json = xboardAsMap(value);
    if (json == null || json.isEmpty) return null;
    final rawLines = xboardAsMap(json['lines']) ?? const {};
    return XboardBillingState(
      mode: xboardAsString(json['mode']),
      planName: xboardAsString(json['plan_name']),
      planCode: xboardAsString(json['plan_code']),
      quotaGb: xboardAsInt(json['quota_gb']),
      quotaUsedGb: xboardAsNullableDouble(json['quota_used_gb']) ?? 0,
      quotaRemainingGb: xboardAsNullableDouble(json['quota_remaining_gb']) ?? 0,
      annualCents: xboardAsInt(json['annual_cents']),
      expiresAt: xboardAsEpochSeconds(json['expires_at']),
      daysToExpiry: xboardAsInt(json['days_to_expiry']),
      expiryBanner: xboardAsString(json['expiry_banner']).isEmpty
          ? null
          : xboardAsString(json['expiry_banner']),
      expiredNotice: xboardAsString(json['expired_notice']).isEmpty
          ? null
          : xboardAsString(json['expired_notice']),
      lines: {
        for (final entry in rawLines.entries)
          entry.key: xboardAsString(entry.value),
      },
    );
  }

  final String mode;
  final String planName;
  final String planCode;
  final int quotaGb;
  final double quotaUsedGb;
  final double quotaRemainingGb;
  final int annualCents;
  final int expiresAt;
  final int daysToExpiry;
  final String? expiryBanner;
  final String? expiredNotice;
  final Map<String, String> lines;

  bool get isSubscribed => mode == 'subscription';
  bool get quotaExhausted => isSubscribed && quotaRemainingGb <= 0;
  String line(String key) => lines[key] ?? '';
}

class XboardUserInfo {
  const XboardUserInfo({
    this.email = '',
    this.transferEnable = 0,
    this.expiredAt = 0,
    this.balance = 0,
    this.commissionBalance = 0,
    this.planId,
    this.uuid = '',
    this.lastLoginAt,
    this.createdAt,
    this.banned = false,
    this.trial,
  });

  factory XboardUserInfo.fromJson(Map<String, Object?> json) {
    return XboardUserInfo(
      email: xboardAsString(json['email']),
      transferEnable: xboardAsInt(json['transfer_enable']),
      expiredAt: xboardAsInt(json['expired_at']),
      balance: xboardAsInt(json['balance']),
      commissionBalance: xboardAsInt(json['commission_balance']),
      planId: xboardAsNullableInt(json['plan_id']),
      uuid: xboardAsString(json['uuid']),
      lastLoginAt: xboardAsNullableInt(json['last_login_at']),
      createdAt: xboardAsNullableInt(json['created_at']),
      banned: xboardAsBool(json['banned']),
      trial: XboardTrialInfo.fromJson(json),
    );
  }

  final String email;
  final int transferEnable;
  final int expiredAt;
  final int balance;
  final int commissionBalance;
  final int? planId;
  final String uuid;
  final int? lastLoginAt;
  final int? createdAt;
  final bool banned;
  final XboardTrialInfo? trial;
}

class XboardNode {
  const XboardNode({
    required this.id,
    this.type = '',
    this.name = '',
    this.rate = 1,
    this.tags = const [],
    this.isOnline = false,
    this.maintenance = false,
    this.sort = 0,
    this.region = '',
    this.lastCheckAt = 0,
  });

  factory XboardNode.fromJson(Map<String, Object?> json) {
    final maintenance = xboardAsBool(
      json['maintenance'] ?? json['is_maintenance'],
    );
    final onlineValue = json['online'] ?? json['is_online'];
    return XboardNode(
      id: xboardAsInt(json['id']),
      type: xboardAsString(json['type']),
      name: xboardAsString(json['name']),
      rate: xboardAsDouble(json['rate'], 1),
      tags: xboardAsStringList(json['tags']),
      isOnline: !maintenance && xboardAsBool(onlineValue),
      maintenance: maintenance,
      sort: xboardAsInt(json['sort']),
      region: xboardAsString(json['region']),
      lastCheckAt: xboardAsEpochSeconds(json['last_check_at']),
    );
  }

  final int id;
  final String type;
  final String name;
  final double rate;
  final List<String> tags;
  final bool isOnline;
  final bool maintenance;
  final int sort;
  final String region;
  final int lastCheckAt;
}

class XboardServerGroupNode {
  const XboardServerGroupNode({
    required this.id,
    this.name = '',
    this.selected = false,
  });

  factory XboardServerGroupNode.fromJson(
    Map<String, Object?> json, {
    bool groupSelected = false,
  }) {
    return XboardServerGroupNode(
      id: xboardAsInt(json['id']),
      name: xboardAsString(json['name']),
      selected: json.containsKey('selected')
          ? xboardAsBool(json['selected'])
          : groupSelected,
    );
  }

  final int id;
  final String name;
  final bool selected;
}

class XboardServerGroup {
  const XboardServerGroup({
    required this.id,
    this.name = '',
    this.nodeCount = 0,
    this.selected = false,
    this.nodes = const [],
  });

  factory XboardServerGroup.fromJson(Map<String, Object?> json) {
    final selected = xboardAsBool(json['selected']);
    final rawNodes = json['nodes'];
    final nodes = <XboardServerGroupNode>[
      if (rawNodes is List)
        for (final item in rawNodes)
          if (xboardAsMap(item) case final map?)
            if (xboardAsInt(map['id']) != 0)
              XboardServerGroupNode.fromJson(map, groupSelected: selected),
    ];
    final declared = json.containsKey('node_count')
        ? xboardAsInt(json['node_count'])
        : xboardAsInt(json['server_count']);
    return XboardServerGroup(
      id: xboardAsInt(json['id']),
      name: xboardAsString(json['name']),
      nodeCount: declared > 0 ? declared : nodes.length,
      selected: selected,
      nodes: nodes,
    );
  }

  final int id;
  final String name;
  final int nodeCount;
  final bool selected;
  final List<XboardServerGroupNode> nodes;

  int get serverCount => nodeCount;
}

/// The picker's payload. Selected ids the panel no longer offers are
/// dropped, so a save never sends back a group or node that is gone.
class XboardServerGroups {
  const XboardServerGroups({
    this.groups = const [],
    this.selected = const [],
    this.selectedNodeIds = const [],
    this.groupId,
  });

  factory XboardServerGroups.fromJson(Map<String, Object?> json) {
    final rawGroups = json['groups'];
    final groups = <XboardServerGroup>[
      if (rawGroups is List)
        for (final item in rawGroups)
          if (xboardAsMap(item) case final map?)
            if (xboardAsInt(map['id']) != 0) XboardServerGroup.fromJson(map),
    ];
    final offered = {for (final group in groups) group.id};
    final offeredNodes = {
      for (final group in groups)
        for (final node in group.nodes) node.id,
    };
    final rawSelected = json['selected_group_ids'] ?? json['selected'];
    final selected = <int>{};
    if (rawSelected is List) {
      for (final item in rawSelected) {
        final id = xboardAsInt(item);
        if (offered.contains(id)) selected.add(id);
      }
    } else {
      for (final group in groups) {
        if (group.selected) selected.add(group.id);
      }
    }
    final hasNodeIdsKey =
        json.containsKey('selected_node_ids') || json.containsKey('node_ids');
    final rawNodeIds = json.containsKey('selected_node_ids')
        ? json['selected_node_ids']
        : json['node_ids'];
    final selectedNodeIds = <int>{};
    if (hasNodeIdsKey && rawNodeIds is List) {
      for (final item in rawNodeIds) {
        final id = xboardAsInt(item);
        if (offeredNodes.contains(id)) selectedNodeIds.add(id);
      }
    } else if (hasNodeIdsKey && rawNodeIds == null) {
      for (final group in groups) {
        if (!selected.contains(group.id)) continue;
        for (final node in group.nodes) {
          selectedNodeIds.add(node.id);
        }
      }
    } else {
      for (final group in groups) {
        if (!selected.contains(group.id)) continue;
        for (final node in group.nodes) {
          if (node.selected) selectedNodeIds.add(node.id);
        }
      }
    }
    return XboardServerGroups(
      groups: groups,
      selected: [
        for (final group in groups)
          if (selected.contains(group.id)) group.id,
      ],
      selectedNodeIds: selectedNodeIds.toList(),
      groupId: xboardAsNullableInt(json['group_id']),
    );
  }

  /// The bootstrap carries the same payload under `groups`, either as
  /// the payload object itself or as the bare group list.
  static XboardServerGroups? fromBootstrapValue(Object? value) {
    final map = xboardAsMap(value);
    if (map != null) return XboardServerGroups.fromJson(map);
    if (value is List) {
      return XboardServerGroups.fromJson({'groups': value});
    }
    return null;
  }

  /// The `node_ids` to save: null for a full pick (later additions
  /// join on their own), explicit ids otherwise, never null when no
  /// group is picked.
  static List<int>? nodeIdsForSave({
    required List<XboardServerGroup> groups,
    required Set<int> selectedGroupIds,
    required Set<int> selectedNodeIds,
  }) {
    if (selectedGroupIds.isEmpty) return const [];
    var allPicked = true;
    final picked = <int>[];
    for (final group in groups) {
      if (!selectedGroupIds.contains(group.id)) continue;
      for (final node in group.nodes) {
        if (selectedNodeIds.contains(node.id)) {
          if (!picked.contains(node.id)) picked.add(node.id);
        } else {
          allPicked = false;
        }
      }
    }
    return allPicked ? null : picked;
  }

  final List<XboardServerGroup> groups;
  final List<int> selected;
  final List<int> selectedNodeIds;
  final int? groupId;
}

/// Recharge quick tiers are the three subscription annual fees
/// (v0.2.41): ¥240 basic / ¥456 standard (main) / ¥840 heavy, i.e.
/// monthly fee x 12. Custom amounts stay unlimited.
const rechargeAnnualTiersCents = [24000, 45600, 84000];

/// Annual-tier caption under the amount; empty for other amounts.
String rechargeAnnualTierLabel(int cents) => switch (cents) {
  24000 => '基础套餐一年',
  45600 => '标准套餐一年 · 主推',
  84000 => '重度套餐一年',
  _ => '',
};

class XboardPaymentMethod {
  const XboardPaymentMethod({
    required this.id,
    this.name = '',
    this.payment = '',
    this.icon = '',
    this.handlingFeeFixed = 0,
    this.handlingFeePercent = 0,
    this.payType = '',
    this.mode = '',
    this.platforms = const [],
  });

  factory XboardPaymentMethod.fromJson(Map<String, Object?> json) {
    return XboardPaymentMethod(
      id: xboardAsInt(json['id']),
      name: xboardAsString(json['name']),
      payment: xboardAsString(json['payment']),
      icon: xboardAsString(json['icon']),
      handlingFeeFixed: xboardAsInt(json['handling_fee_fixed']),
      handlingFeePercent: xboardAsInt(json['handling_fee_percent']),
      payType: xboardAsString(json['pay_type']),
      mode: xboardAsString(json['mode']),
      platforms: [
        for (final item in (json['platforms'] as List? ?? const []))
          if (item is String) item,
      ],
    );
  }

  final int id;
  final String name;
  final String payment;
  final String icon;
  final int handlingFeeFixed;
  final int handlingFeePercent;

  /// Server channel code: alipay (website), wxpay (scan), wxapp
  /// (WeChat APP), aliapp (Alipay APP). Empty on older panels.
  final String payType;

  /// web | qr | app, as the server labels the launch shape.
  final String mode;
  final List<String> platforms;

  bool get isAlipayApp => payType == 'aliapp';

  /// mode 'app' alone is the legacy WeChat shape; an aliapp row also
  /// carries mode 'app' and must never read as WeChat.
  bool get isWeChatApp =>
      payType == 'wxapp' || (mode == 'app' && !isAlipayApp && !isAlipay);

  bool get isAlipay => payType == 'alipay';

  bool get isWeChatScan => payType == 'wxpay' || mode == 'qr';
}

/// Payment methods a platform may show (v0.2.41): phones show
/// WeChat APP pay plus Alipay APP pay only — Alipay website pay
/// and WeChat scan are retired on phones; desktop/web keep Alipay
/// website plus WeChat scan. Older panels send no pay_type; then
/// the list stays as sent rather than hiding everything.
List<XboardPaymentMethod> visiblePaymentMethods(
  List<XboardPaymentMethod> methods, {
  required bool isPhone,
}) {
  if (methods.every((m) => m.payType.isEmpty && m.mode.isEmpty)) {
    return methods;
  }
  return [
    for (final method in methods)
      if (isPhone
          ? method.isWeChatApp || method.isAlipayApp
          : !method.isWeChatApp && !method.isAlipayApp)
        method,
  ];
}

/// Display label by channel code, never the raw server row name,
/// so no gateway brand or scan wording reaches the phone page.
String paymentMethodLabel(XboardPaymentMethod method, {required bool isPhone}) {
  if (method.isWeChatApp) return '微信APP支付';
  if (method.isAlipayApp) return '支付宝APP支付';
  if (method.isAlipay) return '支付宝';
  if (method.isWeChatScan) return '微信扫码支付';
  return method.name;
}

/// Payment-methods answer in both shapes the panel has sent: the
/// current object `{methods, channels, pricing, ...}` and the older
/// bare method list. Pricing rides along so recharge tiers and the
/// suggested amount always come from the server, never a client
/// constant.
class XboardPaymentMethodsResult {
  const XboardPaymentMethodsResult({
    this.methods = const [],
    this.channels = const [],
    this.pricing,
  });

  factory XboardPaymentMethodsResult.fromData(Object? data) {
    if (data is List) {
      return XboardPaymentMethodsResult(methods: _methodsOf(data));
    }
    final map = xboardAsMap(data);
    if (map == null) return const XboardPaymentMethodsResult();
    // _envelopeData wraps a bare list payload as {items: [...]}.
    final items = map['items'];
    if (items is List && map['methods'] == null) {
      return XboardPaymentMethodsResult(methods: _methodsOf(items));
    }
    final methods = map['methods'];
    final channels = map['channels'];
    return XboardPaymentMethodsResult(
      methods: methods is List ? _methodsOf(methods) : const [],
      channels: channels is List
          ? [for (final item in channels) ?xboardAsMap(item)]
          : const [],
      pricing: XboardPricing.fromJson(map),
    );
  }

  static List<XboardPaymentMethod> _methodsOf(List<Object?> items) {
    return [
      for (final item in items)
        if (xboardAsMap(item) case final map?)
          XboardPaymentMethod.fromJson(map),
    ];
  }

  final List<XboardPaymentMethod> methods;
  final List<Map<String, Object?>> channels;
  final XboardPricing? pricing;
}

class XboardOrder {
  const XboardOrder({
    required this.id,
    this.tradeNo = '',
    this.planId,
    this.period = '',
    this.totalAmount = 0,
    this.handlingAmount = 0,
    this.balanceAmount = 0,
    this.type = 1,
    this.status = 0,
    this.createdAt = 0,
    this.plan,
    this.payment,
    this.balance,
    this.shortfall,
  });

  factory XboardOrder.fromJson(Map<String, Object?> json) {
    final plan = json['plan'];
    final payment = json['payment'];
    return XboardOrder(
      id: xboardAsInt(json['id']),
      tradeNo: xboardAsString(json['trade_no']),
      planId: xboardAsNullableInt(json['plan_id']),
      period: xboardAsString(json['period']),
      totalAmount: xboardAsInt(json['total_amount']),
      handlingAmount: xboardAsInt(json['handling_amount']),
      balanceAmount: xboardAsInt(json['balance_amount']),
      type: xboardAsInt(json['type'], 1),
      status: xboardAsInt(json['status']),
      createdAt: xboardAsInt(json['created_at']),
      plan: plan is Map<String, Object?> ? XboardPlan.fromJson(plan) : null,
      payment: payment is Map<String, Object?>
          ? XboardPaymentMethod.fromJson(payment)
          : null,
      balance: xboardAsNullableInt(json['balance']),
      shortfall: xboardAsNullableInt(json['shortfall']),
    );
  }

  final int id;
  final String tradeNo;
  final int? planId;
  final String period;
  final int totalAmount;
  final int handlingAmount;
  final int balanceAmount;
  final int type;
  final int status;
  final int createdAt;
  final XboardPlan? plan;
  final XboardPaymentMethod? payment;

  /// Current balance and the amount still missing to pay this order from
  /// it, in fen; only the order detail payload carries them.
  final int? balance;
  final int? shortfall;
}

class XboardCheckoutResult {
  const XboardCheckoutResult({
    required this.type,
    this.data,
    this.tradeNo = '',
    this.payType = '',
    this.mode = '',
    this.returnMarker = '',
    this.returnUrl = '',
  });

  factory XboardCheckoutResult.fromJson(Map<String, Object?> json) {
    return XboardCheckoutResult(
      type: xboardAsInt(json['type'], -1),
      data: json['data'],
      tradeNo: xboardAsString(
        json['trade_no'] ?? xboardAsMap(json['data'])?['trade_no'],
      ),
      payType: xboardAsString(json['pay_type']),
      mode: xboardAsString(json['mode']),
      returnMarker: xboardAsString(json['return_marker']),
      returnUrl: xboardAsString(json['return_url']),
    );
  }

  /// -1 paid, 0 QR code, 1 payment URL, 2 WeChat APP launch
  /// params, 3 Alipay form payload for the in-app WebView.
  /// Balance too low for method 0 also answers 2 with a shortfall map.
  final int type;
  final Object? data;
  final String tradeNo;
  final String payType;
  final String mode;

  /// URL fragment the cashier returns to; the WebView watches for
  /// it, closes, and the recharge page checks the order at once.
  final String returnMarker;
  final String returnUrl;

  bool get isAlipayWebView => type == 3 || (type == 1 && mode == 'webview');

  /// Alipay cashier form (type 3): HTTPS action plus signed
  /// fields, submitted by the WebView so no intermediate page
  /// shows. Null when the payload is incomplete or not HTTPS.
  ({String action, Map<String, String> fields})? get alipayForm {
    if (type != 3) return null;
    final data = xboardAsMap(this.data);
    if (data == null) return null;
    final action = xboardAsString(data['action']);
    if (!action.startsWith('https://')) return null;
    final rawFields = xboardAsMap(data['fields']);
    if (rawFields == null || rawFields.isEmpty) return null;
    final fields = <String, String>{};
    for (final entry in rawFields.entries) {
      final value = entry.value;
      if (value == null) return null;
      fields[entry.key] = value.toString();
    }
    return (action: action, fields: fields);
  }

  /// Alipay APP order string (`alipay.trade.app.pay` signed
  /// orderStr) for the native SDK, parsed defensively because the
  /// server contract landed in parallel (v0.2.41): data may be the
  /// bare string or a map carrying it under orderStr / order_str /
  /// orderInfo / order_info / pay_info. A payload carrying a URL
  /// (website pay / gateway page) is never an orderStr — the phone
  /// must not fall back to web pay — and the Alipay markers must
  /// be present so a half payload never launches the SDK.
  String? get aliOrderStr {
    if (type == -1 || type == 0 || type == 3) return null;
    final data = this.data;
    final raw = switch (data) {
      final String text => text,
      _ => () {
        final map = xboardAsMap(data);
        if (map == null) return '';
        for (final key in const [
          'orderStr',
          'order_str',
          'orderInfo',
          'order_info',
          'pay_info',
        ]) {
          final value = map[key];
          if (value is String && value.isNotEmpty) return value;
        }
        return '';
      }(),
    };
    // A bare payment URL is never an orderStr, but a real signed
    // orderStr legitimately carries notify_url pointing at the
    // gateway domain (pay.open-hubs.com) — rejecting on the domain
    // or '://' anywhere killed every real order (2027-01-01).
    if (raw.isEmpty ||
        raw.startsWith('http://') ||
        raw.startsWith('https://')) {
      return null;
    }
    final lower = raw.toLowerCase();
    final hasMarkers =
        lower.contains('app_id=') &&
        (lower.contains('biz_content=') || lower.contains('sign='));
    return hasMarkers ? raw : null;
  }

  bool get isAlipayApp => aliOrderStr != null;

  bool get isPaid => type == -1;

  bool get isInsufficientBalance => type == 2 && shortfall != null;

  /// Fen still missing when [isInsufficientBalance], else null.
  int? get shortfall {
    final data = xboardAsMap(this.data);
    return data == null ? null : xboardAsNullableInt(data['shortfall']);
  }

  /// Current balance in fen when [isInsufficientBalance], else null.
  int? get balance {
    final data = xboardAsMap(this.data);
    return data == null ? null : xboardAsNullableInt(data['balance']);
  }

  /// Redirect target, type 1 only. A type 0 payload is QR content
  /// (often itself an https URL) and must never be auto-opened as a
  /// payment link.
  String? get paymentUrl {
    if (type != 1) return null;
    final data = this.data;
    if (data is String && data.startsWith('http')) return data;
    if (data is Map<String, Object?>) {
      final url = data['url'] ?? data['link'] ?? data['qrcode'];
      if (url is String && url.startsWith('http')) return url;
    }
    return null;
  }

  bool get isWeChatApp => type == 2 && wxAppParams != null;

  /// WeChat APP launch params, type 2 only; null when any of the
  /// seven fields is missing so a half payload never launches.
  Map<String, String>? get wxAppParams {
    if (type != 2) return null;
    final data = xboardAsMap(this.data);
    if (data == null) return null;
    final params = <String, String>{};
    for (final key in const [
      'appid',
      'partnerid',
      'prepayid',
      'package',
      'noncestr',
      'timestamp',
      'sign',
    ]) {
      final value = data[key];
      final text = value == null ? '' : value.toString();
      if (text.isEmpty) return null;
      params[key] = text;
    }
    if (int.tryParse(params['timestamp']!) == null) return null;
    return params;
  }

  /// QR content, type 0 only.
  String? get paymentCode {
    if (type != 0) return null;
    final data = this.data;
    if (data is String && data.isNotEmpty) return data;
    if (data is Map<String, Object?>) {
      final code = data['qrcode'] ?? data['code'] ?? data['url'];
      if (code is String && code.isNotEmpty) return code;
    }
    return null;
  }
}

class XboardBalanceLog {
  const XboardBalanceLog({
    this.id = 0,
    this.amount = 0,
    this.balanceAfter = 0,
    this.type = '',
    this.tradeNo = '',
    this.remark = '',
    this.createdAt = 0,
  });

  factory XboardBalanceLog.fromJson(Map<String, Object?> json) {
    return XboardBalanceLog(
      id: xboardAsInt(json['id']),
      amount: xboardAsInt(json['amount']),
      balanceAfter: xboardAsInt(json['balance_after']),
      type: xboardAsString(json['type']),
      tradeNo: xboardAsString(json['trade_no']),
      remark: xboardAsString(json['remark']),
      createdAt: xboardAsEpochSeconds(json['created_at']),
    );
  }

  final int id;

  /// Signed fen: positive credits the balance, negative debits it.
  final int amount;
  final int balanceAfter;
  final String type;
  final String tradeNo;
  final String remark;
  final int createdAt;
}

class XboardBalanceInfo {
  const XboardBalanceInfo({this.balance = 0, this.logs = const []});

  factory XboardBalanceInfo.fromJson(Map<String, Object?> json) {
    final logs = json['logs'];
    return XboardBalanceInfo(
      balance: xboardAsInt(json['balance']),
      logs: logs is List
          ? [
              for (final item in logs)
                if (xboardAsMap(item) case final map?)
                  XboardBalanceLog.fromJson(map),
            ]
          : const [],
    );
  }

  /// Current balance in fen.
  final int balance;
  final List<XboardBalanceLog> logs;
}

/// Support ticket categories the panel accepts on
/// POST /api/v1/user/tickets; labels are the Chinese names shown in
/// the client (连接/充值/账号/其他).
const xboardTicketCategories = ['connection', 'recharge', 'account', 'other'];

String xboardTicketCategoryLabel(String category) {
  return switch (category) {
    'connection' || '连接' => '连接',
    'recharge' || '充值' => '充值',
    'account' || '账号' => '账号',
    'other' || '其他' => '其他',
    _ => category,
  };
}

String xboardTicketStatusLabel(XboardTicket ticket) {
  if (ticket.statusLabel.isNotEmpty) return ticket.statusLabel;
  return switch (ticket.statusText) {
    'open' || 'pending' || '待处理' || '开启' => '待处理',
    'replied' || 'answered' || '已回复' => '已回复',
    'closed' || 'resolved' || '已关闭' || '已解决' => '已关闭',
    '' => ticket.status >= 2 ? '已关闭' : '待处理',
    _ => ticket.statusText,
  };
}

class XboardTicketMessage {
  const XboardTicketMessage({
    required this.id,
    this.message = '',
    this.isMe = false,
    this.createdAt = 0,
  });

  factory XboardTicketMessage.fromJson(Map<String, Object?> json) {
    final sender = xboardAsString(
      json['sender_type'] ?? json['role'] ?? json['from'] ?? json['sender'],
    ).toLowerCase();
    final isAdmin =
        xboardAsBool(json['is_admin']) ||
        xboardAsBool(json['from_admin']) ||
        sender == 'admin' ||
        sender == 'support' ||
        sender == '客服';
    final isMe =
        !isAdmin &&
        (xboardAsBool(json['is_me']) ||
            xboardAsBool(json['isMe']) ||
            sender == 'user' ||
            sender == 'me' ||
            sender == 'customer' ||
            sender == '用户');
    return XboardTicketMessage(
      id: xboardAsInt(json['id']),
      message: xboardAsString(
        json['message'] ?? json['content'] ?? json['body'],
      ),
      isMe: isMe,
      createdAt: xboardAsEpochSeconds(json['created_at']),
    );
  }

  final int id;
  final String message;
  final bool isMe;
  final int createdAt;
}

class XboardTicket {
  const XboardTicket({
    required this.id,
    this.subject = '',
    this.category = 'other',
    this.level = 0,
    this.status = 0,
    this.statusText = '',
    this.statusLabel = '',
    this.content = '',
    this.createdAt = 0,
    this.updatedAt = 0,
    this.messages = const [],
  });

  factory XboardTicket.fromJson(Map<String, Object?> json) {
    final rawMessages = json['replies'] ?? json['messages'] ?? json['message'];
    final messages = rawMessages is List
        ? [
            for (final item in rawMessages)
              if (xboardAsMap(item) case final map?)
                XboardTicketMessage.fromJson(map),
          ]
        : const <XboardTicketMessage>[];
    final content = xboardAsString(json['content'] ?? json['body']);
    final rawStatus = json['status'];
    return XboardTicket(
      id: xboardAsInt(json['id']),
      subject: xboardAsString(json['subject'] ?? json['title']),
      category: xboardAsString(json['category'], 'other'),
      level: xboardAsInt(json['level']),
      status: xboardAsInt(rawStatus),
      statusText: rawStatus is String ? rawStatus : '',
      statusLabel: xboardAsString(json['status_label'] ?? json['statusLabel']),
      content: content,
      createdAt: xboardAsEpochSeconds(json['created_at']),
      updatedAt: xboardAsEpochSeconds(json['updated_at']),
      messages: messages.isEmpty && content.isNotEmpty
          ? [
              XboardTicketMessage(
                id: 0,
                message: content,
                isMe: true,
                createdAt: xboardAsEpochSeconds(json['created_at']),
              ),
            ]
          : messages,
    );
  }

  final int id;
  final String subject;
  final String category;
  final int level;
  final int status;
  final String statusText;
  final String statusLabel;
  final String content;
  final int createdAt;
  final int updatedAt;
  final List<XboardTicketMessage> messages;

  bool get isClosed =>
      statusText == 'closed' ||
      statusText == 'resolved' ||
      statusText == '已关闭' ||
      statusText == '已解决' ||
      (statusText.isEmpty && status >= 2);
}

class XboardInviteCode {
  const XboardInviteCode({this.code = '', this.status = 0, this.createdAt = 0});

  factory XboardInviteCode.fromJson(Map<String, Object?> json) {
    return XboardInviteCode(
      code: xboardAsString(json['code']),
      status: xboardAsInt(json['status']),
      createdAt: xboardAsInt(json['created_at']),
    );
  }

  final String code;
  final int status;
  final int createdAt;
}

class XboardInviteInfo {
  const XboardInviteInfo({
    this.codes = const [],
    this.invitedCount = 0,
    this.commissionTotal = 0,
    this.commissionPending = 0,
    this.commissionRate = 0,
    this.commissionAvailable = 0,
  });

  factory XboardInviteInfo.fromJson(Map<String, Object?> json) {
    final codes = json['codes'];
    final stat = json['stat'];
    return XboardInviteInfo(
      codes: codes is List
          ? [
              for (final item in codes)
                if (item is Map<String, Object?>)
                  XboardInviteCode.fromJson(item),
            ]
          : const [],
      invitedCount: stat is List && stat.isNotEmpty ? xboardAsInt(stat[0]) : 0,
      commissionTotal: stat is List && stat.length > 1
          ? xboardAsInt(stat[1])
          : 0,
      commissionPending: stat is List && stat.length > 2
          ? xboardAsInt(stat[2])
          : 0,
      commissionRate: stat is List && stat.length > 3
          ? xboardAsInt(stat[3])
          : 0,
      commissionAvailable: stat is List && stat.length > 4
          ? xboardAsInt(stat[4])
          : 0,
    );
  }

  final List<XboardInviteCode> codes;
  final int invitedCount;
  final int commissionTotal;
  final int commissionPending;
  final int commissionRate;
  final int commissionAvailable;
}

class XboardVpnUsageDay {
  const XboardVpnUsageDay({
    this.date = '',
    this.upload,
    this.download,
    this.totalOnly,
  });

  factory XboardVpnUsageDay.fromJson(Map<String, Object?> json) {
    // The panel daily rows carry {date,total}; u/d arrive with the split.
    // Keep the split null when absent so the UI shows the total instead
    // of a fabricated 0/0.
    final hasSplit = json['u'] != null || json['d'] != null;
    return XboardVpnUsageDay(
      date: xboardAsString(json['date']),
      upload: hasSplit ? xboardAsInt(json['u']) : null,
      download: hasSplit ? xboardAsInt(json['d']) : null,
      totalOnly: hasSplit ? null : xboardAsNullableInt(json['total']),
    );
  }

  final String date;
  final int? upload;
  final int? download;
  final int? totalOnly;

  bool get hasSplit => upload != null || download != null;

  int get total => totalOnly ?? (upload ?? 0) + (download ?? 0);
}

/// Own VPN usage from `GET /api/v1/user/stat/vpnUsage`, the same endpoint
/// the personal center's traffic page reads. `quota`/`remaining` are null
/// when the plan is unlimited. The per-node split is [XboardVpnUsageByNode].
class XboardVpnUsage {
  const XboardVpnUsage({
    this.today = 0,
    this.month = 0,
    this.last7d = 0,
    this.last30d = 0,
    this.cycleUsed = 0,
    this.quota,
    this.remaining,
    this.plan = '',
    this.expiredAt = 0,
    this.daily = const [],
  });

  factory XboardVpnUsage.fromJson(Map<String, Object?> json) {
    final daily = json['daily'];
    return XboardVpnUsage(
      today: xboardAsInt(json['today']),
      month: xboardAsInt(json['month']),
      last7d: xboardAsInt(json['last7d']),
      last30d: xboardAsInt(json['last30d']),
      cycleUsed: xboardAsInt(json['cycle_used']),
      quota: xboardAsNullableInt(json['quota']),
      remaining: xboardAsNullableInt(json['remaining']),
      plan: xboardAsString(json['plan']),
      expiredAt: xboardAsEpochSeconds(json['expired_at']),
      daily: [
        if (daily is List)
          for (final item in daily)
            if (xboardAsMap(item) case final map?)
              XboardVpnUsageDay.fromJson(map),
      ],
    );
  }

  final int today;
  final int month;
  final int last7d;
  final int last30d;
  final int cycleUsed;
  final int? quota;
  final int? remaining;
  final String plan;
  final int expiredAt;
  final List<XboardVpnUsageDay> daily;

  bool get unlimited => quota == null || quota == 0;

  double? get usedFraction {
    final quota = this.quota;
    if (quota == null || quota <= 0) return null;
    return (cycleUsed / quota).clamp(0.0, 1.0).toDouble();
  }
}

/// One node's share of own VPN usage; `hasData` false means no report covered it.
class XboardVpnUsageNode {
  const XboardVpnUsageNode({
    this.id = 0,
    this.name = '',
    this.type = '',
    this.upload = 0,
    this.download = 0,
    this.total = 0,
    this.hasData = false,
  });

  factory XboardVpnUsageNode.fromJson(Map<String, Object?> json) {
    return XboardVpnUsageNode(
      id: xboardAsInt(json['id']),
      name: xboardAsString(json['name']),
      type: xboardAsString(json['type']),
      upload: xboardAsInt(json['upload']),
      download: xboardAsInt(json['download']),
      total: xboardAsInt(json['total']),
      hasData: xboardAsBool(json['has_data']),
    );
  }

  final int id;
  final String name;
  final String type;
  final int upload;
  final int download;
  final int total;
  final bool hasData;
}

class XboardVpnUsageByNode {
  const XboardVpnUsageByNode({
    this.range = '',
    this.total = 0,
    this.reportedNodes = 0,
    this.nodes = const [],
  });

  factory XboardVpnUsageByNode.fromJson(Map<String, Object?> json) {
    final nodes = json['nodes'];
    return XboardVpnUsageByNode(
      range: xboardAsString(json['range']),
      total: xboardAsInt(json['total']),
      reportedNodes: xboardAsInt(json['reported_nodes']),
      nodes: [
        if (nodes is List)
          for (final item in nodes)
            if (xboardAsMap(item) case final map?)
              XboardVpnUsageNode.fromJson(map),
      ],
    );
  }

  final String range;
  final int total;
  final int reportedNodes;
  final List<XboardVpnUsageNode> nodes;
}

class XboardAppConfig {
  const XboardAppConfig({
    this.appName = '',
    this.features = const {},
    this.currency = 'CNY',
    this.currencySymbol = '¥',
    this.registerEnabled = true,
    this.inviteEnabled = true,
    this.ticketEnabled = true,
    this.commissionEnabled = true,
    this.trafficLogEnabled = true,
    this.couponEnabled = true,
  });

  factory XboardAppConfig.fromJson(Map<String, Object?> json) {
    final features = json['features'];
    bool feature(String name, [bool fallback = true]) {
      if (features is Map<String, Object?>) {
        final value = features[name];
        if (value != null) return xboardAsBool(value, fallback);
      }
      return fallback;
    }

    return XboardAppConfig(
      appName: xboardAsString(
        json['app_name'] ??
            (json['app_info'] is Map
                ? (json['app_info'] as Map)['app_name']
                : null),
      ),
      features: features is Map<String, Object?>
          ? {for (final e in features.entries) e.key: xboardAsBool(e.value)}
          : const {},
      currency: xboardAsString(json['currency'], 'CNY'),
      currencySymbol: xboardAsString(json['currency_symbol'], '¥'),
      registerEnabled: feature('register'),
      inviteEnabled: feature('invite'),
      ticketEnabled: feature('ticket'),
      commissionEnabled: feature('commission'),
      trafficLogEnabled: feature('traffic_log'),
      couponEnabled: feature('coupon'),
    );
  }

  final String appName;
  final Map<String, bool> features;
  final String currency;
  final String currencySymbol;
  final bool registerEnabled;
  final bool inviteEnabled;
  final bool ticketEnabled;
  final bool commissionEnabled;
  final bool trafficLogEnabled;
  final bool couponEnabled;
}

class XboardAnnouncement {
  const XboardAnnouncement({
    this.id = 0,
    this.title = '',
    this.content = '',
    this.createdAt = 0,
  });

  factory XboardAnnouncement.fromJson(Map<String, Object?> json) {
    return XboardAnnouncement(
      id: xboardAsInt(json['id']),
      title: xboardAsString(json['title']),
      content: xboardAsString(json['content'] ?? json['body']),
      createdAt: xboardAsEpochSeconds(json['created_at'] ?? json['updated_at']),
    );
  }

  final int id;
  final String title;
  final String content;
  final int createdAt;
}

class XboardDevice {
  const XboardDevice({
    this.id = '',
    this.name = '',
    this.platform = '',
    this.lastSeenAt = 0,
    this.current = false,
  });

  factory XboardDevice.fromJson(Map<String, Object?> json) {
    return XboardDevice(
      id: xboardAsString(json['id'] ?? json['device_id']),
      name: xboardAsString(json['name'] ?? json['device_name']),
      platform: xboardAsString(json['platform'] ?? json['os']),
      lastSeenAt: xboardAsEpochSeconds(
        json['last_seen_at'] ?? json['last_active_at'] ?? json['updated_at'],
      ),
      current: xboardAsBool(json['current'] ?? json['is_current']),
    );
  }

  final String id;
  final String name;
  final String platform;
  final int lastSeenAt;
  final bool current;
}

/// The aggregated client bootstrap payload. Every field is optional on the
/// wire: a partial payload still yields what it carries, and the caller
/// falls back to the individual endpoints for the rest.
class XboardBootstrap {
  const XboardBootstrap({
    this.email = '',
    this.planName = '',
    this.groupName = '',
    this.expiredAt = 0,
    this.transferEnable = 0,
    this.upload = 0,
    this.download = 0,
    this.deviceLimit,
    this.subscriptionStatus = '',
    this.subscriptionExpiredAt = 0,
    this.trafficExhausted = false,
    this.nodes = const [],
    this.scenarios = const [],
    this.announcements = const [],
    this.devices = const [],
    this.serverGroups,
    this.service = const {},
    this.trial,
    this.balanceCents,
    this.pricing,
    this.accountStatus = '',
    this.rechargeMinCents,
    this.billingState,
  });

  factory XboardBootstrap.fromJson(Map<String, Object?> json) {
    final user = xboardAsMap(json['user']) ?? const <String, Object?>{};
    final subscription =
        xboardAsMap(json['subscription']) ?? const <String, Object?>{};
    final account = xboardAsMap(json['account']) ?? const <String, Object?>{};
    final service = xboardAsMap(json['service']) ?? const <String, Object?>{};
    List<Map<String, Object?>> mapsOf(Object? value) {
      if (value is! List) return const [];
      return [for (final item in value) ?xboardAsMap(item)];
    }

    return XboardBootstrap(
      email: xboardAsString(user['email']),
      planName: xboardAsString(user['plan_name'] ?? subscription['plan_name']),
      groupName: xboardGroupNameOf(user).isNotEmpty
          ? xboardGroupNameOf(user)
          : xboardGroupNameOf(subscription),
      expiredAt: xboardAsEpochSeconds(user['expired_at']),
      transferEnable: xboardAsInt(
        user['transfer_enable'] ?? subscription['transfer_enable'],
      ),
      upload: xboardAsInt(user['u'] ?? subscription['u']),
      download: xboardAsInt(user['d'] ?? subscription['d']),
      deviceLimit: xboardAsNullableInt(
        user['device_limit'] ?? subscription['device_limit'],
      ),
      subscriptionStatus: xboardAsString(
        account['status'] ?? subscription['status'],
      ),
      subscriptionExpiredAt: xboardAsEpochSeconds(subscription['expired_at']),
      trafficExhausted: xboardAsBool(subscription['traffic_exhausted']),
      nodes: [
        for (final item in mapsOf(json['nodes'])) XboardNode.fromJson(item),
      ],
      scenarios: [
        for (final item in mapsOf(json['scenarios']))
          XboardScenario.fromJson(item),
      ],
      announcements: [
        for (final item in mapsOf(json['announcements']))
          XboardAnnouncement.fromJson(item),
      ],
      devices: [
        for (final item in mapsOf(json['devices'] ?? service['devices']))
          XboardDevice.fromJson(item),
      ],
      serverGroups: XboardServerGroups.fromBootstrapValue(json['groups']),
      service: service,
      trial:
          XboardTrialInfo.fromJson(account) ??
          XboardTrialInfo.fromJson(json) ??
          XboardTrialInfo.fromJson(user) ??
          XboardTrialInfo.fromJson(subscription),
      balanceCents: xboardAsNullableInt(
        account['balance_cents'] ??
            user['balance_cents'] ??
            user['balance'] ??
            json['balance'] ??
            subscription['balance_cents'] ??
            subscription['balance'],
      ),
      accountStatus: xboardAsString(
        account['status'] ?? subscription['status'],
      ),
      rechargeMinCents: xboardAsNullableInt(
        account['recharge_min_cents'] ?? subscription['recharge_min_cents'],
      ),
      pricing: XboardPricing.fromJson(json),
      billingState: XboardBillingState.fromJson(
        json['billing_state'] ?? account['billing_state'],
      ),
    );
  }

  final String email;
  final String planName;
  final String groupName;
  final int expiredAt;
  final int transferEnable;
  final int upload;
  final int download;
  final int? deviceLimit;
  final String subscriptionStatus;
  final int subscriptionExpiredAt;
  final bool trafficExhausted;
  final List<XboardNode> nodes;
  final List<XboardScenario> scenarios;
  final List<XboardAnnouncement> announcements;
  final List<XboardDevice> devices;
  final XboardServerGroups? serverGroups;
  final Map<String, Object?> service;
  final XboardTrialInfo? trial;
  final int? balanceCents;
  final XboardPricing? pricing;

  /// active | trial | insufficient_balance | banned (v0.2.2 account
  /// status; empty on an older panel).
  final String accountStatus;
  final int? rechargeMinCents;
  final XboardBillingState? billingState;

  bool get hasUser => email.isNotEmpty || planName.isNotEmpty;
}

/// One overseas app / scene from the panel bootstrap: which proxy group it
/// routes through and which regions it excludes. Display metadata only.
class XboardScenario {
  const XboardScenario({
    this.key = '',
    this.group,
    this.ai = false,
    this.excludedRegions = const [],
    this.preferredRegions = const [],
  });

  factory XboardScenario.fromJson(Map<String, Object?> json) {
    List<String> stringsOf(Object? value) {
      if (value is! List) return const [];
      return [for (final item in value) xboardAsString(item)];
    }

    final group = xboardAsString(json['group']);
    return XboardScenario(
      key: xboardAsString(json['key']),
      group: group.isEmpty ? null : group,
      ai: xboardAsBool(json['ai']),
      excludedRegions: stringsOf(json['excluded_regions']),
      preferredRegions: stringsOf(json['preferred_regions']),
    );
  }

  final String key;
  final String? group;
  final bool ai;
  final List<String> excludedRegions;
  final List<String> preferredRegions;
}

/// AI amounts are CNY cents end to end; this is [formatCents] under the
/// name the AI screens use so no screen invents its own conversion.
String formatCnyCents(int cents) => formatCents(cents);

class XboardAiEntitlement {
  const XboardAiEntitlement({
    this.planName = '',
    this.quotaCents = 0,
    this.usedCents = 0,
    this.reservedCents = 0,
    this.extraQuotaCents = 0,
    this.remainingCents = 0,
    this.keyLimit = 0,
    this.concurrency = 0,
    this.rpm = 0,
    this.expiresAt = 0,
  });

  factory XboardAiEntitlement.fromJson(Map<String, Object?> json) {
    final quota = xboardAsInt(json['quota_cny_cents']);
    final extra = xboardAsInt(json['extra_quota_cny_cents']);
    final used = xboardAsInt(json['used_cny_cents']);
    final reserved = xboardAsInt(json['reserved_cny_cents']);
    final remaining = json['remaining_cny_cents'];
    return XboardAiEntitlement(
      planName: xboardAsString(json['plan_name']),
      quotaCents: quota,
      usedCents: used,
      reservedCents: reserved,
      extraQuotaCents: extra,
      remainingCents: remaining == null
          ? quota + extra - used - reserved
          : xboardAsInt(remaining),
      keyLimit: xboardAsInt(json['key_limit']),
      concurrency: xboardAsInt(json['concurrency']),
      rpm: xboardAsInt(json['rpm']),
      expiresAt: xboardAsEpochSeconds(json['expires_at']),
    );
  }

  final String planName;
  final int quotaCents;
  final int usedCents;
  final int reservedCents;
  final int extraQuotaCents;
  final int remainingCents;
  final int keyLimit;
  final int concurrency;
  final int rpm;
  final int expiresAt;

  int get totalCents => quotaCents + extraQuotaCents;

  double get usedFraction {
    if (totalCents <= 0) return 0;
    return ((usedCents + reservedCents) / totalCents)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  /// 0 none, 80/95 near the end, 100 exhausted. Judged on what is left
  /// (remaining/total), and an expired cycle whose only balance is an
  /// add-on pack never warns: the pack is fresh money, not a dwindling
  /// cycle quota.
  int quotaWarningLevel({DateTime? now}) {
    if (remainingCents <= 0) return 100;
    final expired =
        expiresAt > 0 &&
        expiresAt * 1000 < (now ?? DateTime.now()).millisecondsSinceEpoch;
    if (expired && remainingCents <= extraQuotaCents) return 0;
    if (totalCents <= 0) return 0;
    final remainingFraction = remainingCents / totalCents;
    if (remainingFraction <= 0.05) return 95;
    if (remainingFraction <= 0.2) return 80;
    return 0;
  }

  DateTime? get expireDate {
    return expiresAt > 0
        ? DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000)
        : null;
  }
}

/// Default sampling parameters the panel ships per model
/// (`default_params`); a missing block falls back to the panel defaults.
class XboardAiDefaultParams {
  const XboardAiDefaultParams({
    this.temperature = 0.7,
    this.topP = 1.0,
    this.maxOutputTokens = 0,
  });

  factory XboardAiDefaultParams.fromJson(Map<String, Object?> json) {
    return XboardAiDefaultParams(
      temperature: xboardAsDouble(json['temperature'], 0.7),
      topP: xboardAsDouble(json['top_p'], 1.0),
      maxOutputTokens: xboardAsInt(json['max_output_tokens']),
    );
  }

  final double temperature;
  final double topP;
  final int maxOutputTokens;
}

class XboardAiModel {
  const XboardAiModel({
    required this.id,
    this.provider = '',
    this.company = '',
    this.name = '',
    this.category = '',
    this.tagline = '',
    this.isFeatured = false,
    this.featuredSort = 0,
    this.contextLength = 0,
    this.maxOutputTokens = 0,
    this.capabilities = const [],
    this.capabilityLabels = const [],
    this.priceTier = '',
    this.aliases = const [],
    this.promptPrice,
    this.completionPrice,
    this.promptPriceCnyPer1m,
    this.completionPriceCnyPer1m,
    this.defaultParams = const XboardAiDefaultParams(),
    this.endpoints = const [],
    this.intelligenceIndex,
    this.openSource,
    this.boardRank = 0,
    this.modelGroup = '',
    this.groupRank = 0,
    this.firstTokenMs,
    this.requiresVpn,
    this.vpnScene = '',
  });

  factory XboardAiModel.fromJson(Map<String, Object?> json) {
    final id = xboardAsString(json['id']);
    final params = xboardAsMap(json['default_params']);
    final maxOutput = xboardAsInt(json['max_output_tokens']);
    return XboardAiModel(
      id: id,
      provider: xboardAsString(json['provider']),
      company: xboardAsString(json['company']),
      name: xboardAsString(json['name'], id),
      category: xboardAsString(json['category'] ?? json['kind']),
      tagline: xboardAsString(json['tagline']),
      isFeatured: xboardAsBool(json['is_featured']),
      featuredSort: xboardAsInt(json['featured_sort']),
      contextLength: xboardAsInt(json['context_length']),
      maxOutputTokens: maxOutput,
      capabilities: xboardAsStringList(json['capabilities']),
      capabilityLabels: xboardAsStringList(json['capability_labels']),
      priceTier: xboardAsString(json['price_tier']),
      aliases: xboardAsStringList(json['aliases']),
      promptPrice: xboardAsNullableDouble(json['prompt_price']),
      completionPrice: xboardAsNullableDouble(json['completion_price']),
      promptPriceCnyPer1m: xboardAsNullableDouble(
        json['prompt_price_cny_per_1m'],
      ),
      completionPriceCnyPer1m: xboardAsNullableDouble(
        json['completion_price_cny_per_1m'],
      ),
      defaultParams: params == null
          ? XboardAiDefaultParams(maxOutputTokens: maxOutput)
          : XboardAiDefaultParams.fromJson(params),
      endpoints: xboardAsStringList(json['endpoints']),
      intelligenceIndex: xboardAsNullableDouble(
        json['intelligence_index'] ?? json['intelligence'] ?? json['index'],
      ),
      openSource:
          json['is_open_source'] == null &&
              json['open_source'] == null &&
              json['open_weights'] == null
          ? null
          : xboardAsBool(
              json['is_open_source'] ??
                  json['open_source'] ??
                  json['open_weights'],
            ),
      boardRank: xboardAsInt(json['board_rank'] ?? json['rank']),
      // 方案九第4/6项： category group from the panel's 12-hour model
      // sync (top / open / free), its rank inside the group, and the
      // probed first-token latency. Several key spellings are read so
      // the client works whichever the panel ships.
      modelGroup: xboardAsString(
        json['model_group'] ??
            json['group'] ??
            json['category_group'] ??
            json['model_category'] ??
            // 方案十： the synced `category` field itself carries
            // top / open / free when it is one of those spellings.
            (const {'top', 'open', 'free', '顶级', '开源', '免费'}.contains(
                  xboardAsString(json['category']).trim().toLowerCase(),
                )
                ? json['category']
                : null),
      ),
      groupRank: xboardAsInt(
        json['group_rank'] ?? json['category_rank'] ?? json['group_sort'],
      ),
      requiresVpn: json['requires_vpn'] == null && json['need_vpn'] == null
          ? null
          : xboardAsBool(json['requires_vpn'] ?? json['need_vpn']),
      vpnScene: xboardAsString(json['vpn_scene'] ?? json['scene']),
      firstTokenMs: xboardAsNullableDouble(
        json['first_token_ms'] ??
            json['ttft_ms'] ??
            json['first_token_latency_ms'] ??
            json['latency_ms'],
      )?.round(),
    );
  }

  final String id;
  final String provider;

  /// Display company from the panel (OpenAI, 通义千问（阿里）, …); empty on
  /// panels that predate the featured groups.
  final String company;
  final String name;
  final String category;

  /// One-line positioning （旗舰推理/均衡全能/快速便宜） from the panel.
  final String tagline;
  final bool isFeatured;
  final int featuredSort;
  final int contextLength;
  final int maxOutputTokens;
  final List<String> capabilities;

  /// Panel-rendered capability labels （视觉/工具调用/推理/流式）.
  final List<String> capabilityLabels;
  final String priceTier;
  final List<String> aliases;

  /// OpenRouter upstream price in USD per token, as the panel stores it;
  /// null when the panel did not report one.
  final double? promptPrice;
  final double? completionPrice;

  /// CNY per million tokens at the panel settlement rate; null on old
  /// panels, where the upstream price is shown instead.
  final double? promptPriceCnyPer1m;
  final double? completionPriceCnyPer1m;
  final XboardAiDefaultParams defaultParams;

  /// Artificial Analysis intelligence index from the daily board sync;
  /// null on panels that predate the board.
  final double? intelligenceIndex;

  /// Open-weights flag from the board; null when unreported.
  final bool? openSource;
  final int boardRank;

  /// API endpoints this model answers on (`chat/completions`, …).
  final List<String> endpoints;

  /// 方案九 category group as synced by the panel: `top` （顶级）,
  /// `open` （开源） or `free` （免费）; empty on older panels, where
  /// the client classifies locally.
  final String modelGroup;

  /// Rank inside [modelGroup] (1 = best); 0 when unreported.
  final int groupRank;

  /// Probed first-token latency in milliseconds from the panel's
  /// model sync; null when unprobed.
  final int? firstTokenMs;

  /// 方案十二第6项： panel annotation that this model only works
  /// through a valid VPN node; null when unannotated (judge by
  /// actual connectivity, never by name).
  final bool? requiresVpn;
  final String vpnScene;

  bool get isEmbedding =>
      category.toLowerCase().contains('embed') ||
      capabilities.any((item) => item.toLowerCase().contains('embed'));

  bool get supportsVision => capabilities.any(
    (item) => item == 'image' || item.toLowerCase().contains('vision'),
  );

  bool get supportsTools => capabilities.contains('tools');

  bool get supportsReasoning => capabilities.contains('reasoning');

  bool matches(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    return id.toLowerCase().contains(needle) ||
        name.toLowerCase().contains(needle) ||
        provider.toLowerCase().contains(needle) ||
        company.toLowerCase().contains(needle) ||
        aliases.any((alias) => alias.toLowerCase().contains(needle));
  }
}

/// One company group of featured models (`featured_models`); an empty
/// [models] list means the panel has not synced that company yet.
class XboardAiFeaturedGroup {
  const XboardAiFeaturedGroup({
    this.provider = '',
    this.company = '',
    this.models = const [],
  });

  factory XboardAiFeaturedGroup.fromJson(Map<String, Object?> json) {
    final models = json['models'];
    return XboardAiFeaturedGroup(
      provider: xboardAsString(json['provider']),
      company: xboardAsString(json['company']),
      models: models is List
          ? [
              for (final item in models)
                if (xboardAsMap(item) case final map?)
                  XboardAiModel.fromJson(map),
            ]
          : const [],
    );
  }

  final String provider;
  final String company;
  final List<XboardAiModel> models;
}

/// One recommended AI app (`app_recommendations`) with per-platform
/// official download URLs; a null URL means no official build there.
class XboardAiAppRecommendation {
  const XboardAiAppRecommendation({
    this.slug = '',
    this.name = '',
    this.company = '',
    this.tagline = '',
    this.iconUrl,
    this.downloads = const {},
    this.regionNote = '',
    this.sceneKey = '',
    this.sort = 0,
  });

  factory XboardAiAppRecommendation.fromJson(Map<String, Object?> json) {
    final downloads = xboardAsMap(json['downloads']);
    String? urlOf(String platform) {
      final nested = downloads?[platform];
      final flat = json['${platform}_url'];
      final value = nested ?? flat;
      if (value is String && value.isNotEmpty) return value;
      return null;
    }

    return XboardAiAppRecommendation(
      slug: xboardAsString(json['slug']),
      name: xboardAsString(json['name']),
      company: xboardAsString(json['company']),
      tagline: xboardAsString(json['tagline']),
      iconUrl: urlOf('icon'),
      downloads: {
        for (final platform in aiAppPlatforms) platform: ?urlOf(platform),
      },
      regionNote: xboardAsString(json['region_note']),
      sceneKey: xboardAsString(json['scene_key']),
      sort: xboardAsInt(json['sort']),
    );
  }

  final String slug;
  final String name;
  final String company;
  final String tagline;
  final String? iconUrl;

  /// Platform key (`ios`/`android`/`windows`/`macos`/`web`) to URL.
  final Map<String, String> downloads;
  final String regionNote;

  /// Scene the download/open action switches to (`ai.chatgpt`, …).
  final String sceneKey;
  final int sort;
}

/// Download platforms in display order.
const aiAppPlatforms = ['ios', 'android', 'windows', 'macos', 'web'];

/// Panel chat switches (`chat_settings`).
class XboardAiChatSettings {
  const XboardAiChatSettings({
    this.imageInputEnabled = true,
    this.defaultModel,
    this.defaultMode = 'auto_free',
    this.defaultModelSource = '',
    this.defaultModelNotice,
  });

  factory XboardAiChatSettings.fromJson(Map<String, Object?> json) {
    final model = json['default_model'];
    final rule = xboardAsMap(json['default_model_rule']);
    final source = xboardAsString(json['default_model_source']);
    final notice = json['default_model_notice'];
    return XboardAiChatSettings(
      imageInputEnabled: xboardAsBool(json['image_input_enabled'], true),
      defaultModel: model is String && model.isNotEmpty ? model : null,
      defaultMode: xboardAsString(
        json['default_mode'] ??
            json['default_model_mode'] ??
            rule?['mode'] ??
            (source == 'specified' ? 'specified' : null),
        'auto_free',
      ),
      defaultModelSource: source,
      defaultModelNotice: notice is String && notice.isNotEmpty ? notice : null,
    );
  }

  final bool imageInputEnabled;

  /// Model id or stable alias the panel falls back to, when configured.
  final String? defaultModel;

  /// 方案十一 1.10: `auto_free` (default) picks an available free
  /// model; `specified` pins [defaultModel] as the panel default.
  final String defaultMode;
  final String defaultModelSource;
  final String? defaultModelNotice;

  bool get defaultSpecified =>
      defaultMode == 'specified' || defaultMode == 'manual';
}

class XboardAiKey {
  const XboardAiKey({
    required this.id,
    this.name = '',
    this.keyPrefix = '',
    this.secret = '',
    this.monthlySubquotaCents,
    this.usedCents = 0,
    this.remainingCents,
    this.allowedModels = const [],
    this.enabled = true,
    this.lastUsedAt = 0,
    this.expiresAt = 0,
    this.createdAt = 0,
  });

  factory XboardAiKey.fromJson(Map<String, Object?> json) {
    return XboardAiKey(
      id: xboardAsInt(json['id']),
      name: xboardAsString(json['name']),
      keyPrefix: xboardAsString(json['key_prefix']),
      secret: xboardAsString(json['secret'] ?? json['api_key']),
      monthlySubquotaCents: xboardAsNullableInt(
        json['monthly_subquota_cny_cents'],
      ),
      usedCents: xboardAsInt(json['used_cny_cents']),
      remainingCents: xboardAsNullableInt(json['remaining_cny_cents']),
      allowedModels: xboardAsStringList(json['allowed_models']),
      enabled: xboardAsBool(json['enabled'], true),
      lastUsedAt: xboardAsEpochSeconds(json['last_used_at']),
      expiresAt: xboardAsEpochSeconds(json['expires_at']),
      createdAt: xboardAsEpochSeconds(json['created_at']),
    );
  }

  final int id;
  final String name;
  final String keyPrefix;

  /// Full key, permanently shown in the key list (plan3 item 9). The
  /// panel must return it in the overview `keys[]` as `secret` (or
  /// `api_key`); empty on panels that still only return it once at
  /// creation, where the list falls back to [keyPrefix].
  final String secret;
  final int? monthlySubquotaCents;
  final int usedCents;
  final int? remainingCents;
  final List<String> allowedModels;
  final bool enabled;
  final int lastUsedAt;
  final int expiresAt;

  /// Epoch seconds; 0 when the panel did not report a creation time.
  final int createdAt;
}

/// A freshly created key: [secret] is shown once and never stored.
class XboardAiCreatedKey {
  const XboardAiCreatedKey({required this.key, required this.secret});

  factory XboardAiCreatedKey.fromJson(Map<String, Object?> json) {
    final nested = xboardAsMap(json['key']);
    return XboardAiCreatedKey(
      key: XboardAiKey.fromJson(nested ?? json),
      secret: xboardAsString(json['secret'] ?? json['api_key']),
    );
  }

  final XboardAiKey key;
  final String secret;
}

class XboardAiUsageBucket {
  const XboardAiUsageBucket({
    this.label = '',
    this.costCents = 0,
    this.requestCount = 0,
  });

  factory XboardAiUsageBucket.fromJson(
    Map<String, Object?> json, [
    String fallbackLabel = '',
  ]) {
    return XboardAiUsageBucket(
      label: xboardAsString(
        json['model'] ?? json['key_name'] ?? json['name'] ?? json['id'],
        fallbackLabel,
      ),
      costCents: xboardAsInt(
        json['cost_cny_cents'] ?? json['month_cost_cny_cents'],
      ),
      requestCount: xboardAsInt(json['request_count']),
    );
  }

  final String label;
  final int costCents;
  final int requestCount;
}

List<XboardAiUsageBucket> xboardAiUsageBuckets(Object? value) {
  if (value is List) {
    return [
      for (final item in value)
        if (xboardAsMap(item) case final map?)
          XboardAiUsageBucket.fromJson(map),
    ];
  }
  final map = xboardAsMap(value);
  if (map != null) {
    return [
      for (final entry in map.entries)
        if (xboardAsMap(entry.value) case final bucket?)
          XboardAiUsageBucket.fromJson(bucket, entry.key)
        else
          XboardAiUsageBucket(
            label: entry.key,
            costCents: xboardAsInt(entry.value),
          ),
    ];
  }
  return const [];
}

class XboardAiUsageSummary {
  const XboardAiUsageSummary({
    this.monthCostCents = 0,
    this.requestCount = 0,
    this.byModel = const [],
    this.byKey = const [],
  });

  factory XboardAiUsageSummary.fromJson(Map<String, Object?> json) {
    final nested = xboardAsMap(json['usage_summary']) ?? json;
    return XboardAiUsageSummary(
      monthCostCents: xboardAsInt(nested['month_cost_cny_cents']),
      requestCount: xboardAsInt(nested['request_count']),
      byModel: xboardAiUsageBuckets(nested['by_model']),
      byKey: xboardAiUsageBuckets(nested['by_key']),
    );
  }

  final int monthCostCents;
  final int requestCount;
  final List<XboardAiUsageBucket> byModel;
  final List<XboardAiUsageBucket> byKey;
}

/// 应用助手（`assistants`）：预设（preset:x）与自建（user:{id}）统一形态，
/// 对话时以 [id] 引用，服务端注入系统提示与默认参数。
class XboardAiAssistant {
  const XboardAiAssistant({
    required this.id,
    this.name = '',
    this.description = '',
    this.systemPrompt = '',
    this.modelId,
    this.temperature,
    this.topP,
    this.maxTokens,
    this.isPreset = false,
  });

  factory XboardAiAssistant.fromJson(Map<String, Object?> json) {
    final modelId = json['model_id'];
    return XboardAiAssistant(
      id: xboardAsString(json['id']),
      name: xboardAsString(json['name']),
      description: xboardAsString(json['description']),
      systemPrompt: xboardAsString(json['system_prompt']),
      modelId: modelId is String && modelId.isNotEmpty ? modelId : null,
      temperature: xboardAsNullableDouble(json['temperature']),
      topP: xboardAsNullableDouble(json['top_p']),
      maxTokens: xboardAsNullableInt(json['max_tokens']),
      isPreset: xboardAsBool(json['is_preset']),
    );
  }

  final String id;
  final String name;
  final String description;
  final String systemPrompt;
  final String? modelId;
  final double? temperature;
  final double? topP;
  final int? maxTokens;
  final bool isPreset;

  int? get userId =>
      id.startsWith('user:') ? int.tryParse(id.substring(5)) : null;
}

/// 跨会话记忆条目（`memories`）。
class XboardAiMemory {
  const XboardAiMemory({required this.id, this.content = '', this.source = ''});

  factory XboardAiMemory.fromJson(Map<String, Object?> json) {
    return XboardAiMemory(
      id: xboardAsInt(json['id']),
      content: xboardAsString(json['content']),
      source: xboardAsString(json['source']),
    );
  }

  final int id;
  final String content;
  final String source;
}

/// 对话设置（`chat_setting`）：记忆开关与自定义指令。
class XboardAiChatSetting {
  const XboardAiChatSetting({
    this.memoryEnabled = true,
    this.customInstruction,
    this.webSearchEnabled,
    this.autoConnectEnabled,
  });

  factory XboardAiChatSetting.fromJson(Map<String, Object?> json) {
    final instruction = json['custom_instruction'];
    return XboardAiChatSetting(
      memoryEnabled: xboardAsBool(json['memory_enabled'], true),
      customInstruction: instruction is String && instruction.isNotEmpty
          ? instruction
          : null,
      webSearchEnabled: json['web_search_enabled'] == null
          ? null
          : xboardAsBool(json['web_search_enabled'], true),
      // 服务端字段 auto_vpn_enabled（方案12）；旧 auto_connect_enabled 兜底
      autoConnectEnabled:
          (json['auto_vpn_enabled'] ?? json['auto_connect_enabled']) == null
          ? null
          : xboardAsBool(
              json['auto_vpn_enabled'] ?? json['auto_connect_enabled'],
              true,
            ),
    );
  }

  final bool memoryEnabled;
  final String? customInstruction;

  /// 方案十二第4/6项 per-account switches, synced across devices;
  /// null when the panel has no stored value (default on).
  final bool? webSearchEnabled;
  final bool? autoConnectEnabled;
}

/// 工具开关与定价（`tools`）：联网搜索/图片生成，价格为人民币分。
class XboardAiTools {
  const XboardAiTools({
    this.webSearchEnabled = true,
    this.webSearchPriceCents = 16,
    this.imageGenerationEnabled = true,
    this.imageModel = '',
    this.imagePriceCents = 35,
    this.webSearchDefaultEnabled = true,
    this.webSearchMaxSources = 0,
    this.autoConnectMaxAttempts = 3,
  });

  factory XboardAiTools.fromJson(Map<String, Object?> json) {
    return XboardAiTools(
      webSearchEnabled: xboardAsBool(json['web_search_enabled'], true),
      webSearchPriceCents: xboardAsInt(json['web_search_price_cents'], 16),
      imageGenerationEnabled: xboardAsBool(
        json['image_generation_enabled'],
        true,
      ),
      imageModel: xboardAsString(json['image_model']),
      imagePriceCents: xboardAsInt(json['image_price_cents'], 35),
      webSearchDefaultEnabled: xboardAsBool(
        json['web_search_default_enabled'],
        true,
      ),
      // 服务端 overview.tools：web_search_max_results / auto_vpn_max_attempts
      webSearchMaxSources: xboardAsInt(
        json['web_search_max_results'] ?? json['web_search_max_sources'],
      ),
      autoConnectMaxAttempts: xboardAsInt(
        json['auto_vpn_max_attempts'] ?? json['auto_connect_max_attempts'],
        3,
      ),
    );
  }

  final bool webSearchEnabled;
  final int webSearchPriceCents;
  final bool imageGenerationEnabled;
  final String imageModel;
  final int imagePriceCents;

  /// 方案十二第4项 panel defaults: web switch default state and the
  /// per-search source cap (0 = panel decides).
  final bool webSearchDefaultEnabled;
  final int webSearchMaxSources;

  /// 方案十二第6项： bounded auto-connect attempts (default 3).
  final int autoConnectMaxAttempts;
}

class XboardAiOverview {
  const XboardAiOverview({
    this.entitlement,
    this.models = const [],
    this.featuredGroups = const [],
    this.appRecommendations = const [],
    this.recommendations,
    this.chatSettings = const XboardAiChatSettings(),
    this.sceneModels = const {},
    this.keys = const [],
    this.usageSummary = const XboardAiUsageSummary(),
    this.aiBaseUrl = '',
    this.assistants = const [],
    this.memories = const [],
    this.chatSetting = const XboardAiChatSetting(),
    this.tools = const XboardAiTools(),
    this.pricing,
    this.modelCategories = const {},
  });

  factory XboardAiOverview.fromJson(Map<String, Object?> json) {
    final entitlement = xboardAsMap(json['entitlement']);
    final models = json['models'];
    final featured = json['featured_models'];
    final apps = json['app_recommendations'];
    final chatSettings = xboardAsMap(json['chat_settings']);
    final sceneModels = json['scene_models'];
    final keys = json['keys'];
    final usage = xboardAsMap(json['usage_summary']);
    final assistants = json['assistants'];
    final memories = json['memories'];
    final chatSetting = xboardAsMap(json['chat_setting']);
    final tools = xboardAsMap(json['tools']);
    return XboardAiOverview(
      entitlement: entitlement == null
          ? null
          : XboardAiEntitlement.fromJson(entitlement),
      models: models is List
          ? [
              for (final item in models)
                if (xboardAsMap(item) case final map?)
                  XboardAiModel.fromJson(map),
            ]
          : const [],
      featuredGroups: featured is List
          ? [
              for (final item in featured)
                if (xboardAsMap(item) case final map?)
                  XboardAiFeaturedGroup.fromJson(map),
            ]
          : const [],
      appRecommendations: apps is List
          ? [
              for (final item in apps)
                if (xboardAsMap(item) case final map?)
                  XboardAiAppRecommendation.fromJson(map),
            ]
          : const [],
      recommendations: xboardAiRecommendationsFromJson(json['recommendations']),
      chatSettings: chatSettings == null
          ? const XboardAiChatSettings()
          : XboardAiChatSettings.fromJson(chatSettings),
      sceneModels: sceneModels is Map
          ? {
              for (final entry in sceneModels.entries)
                if (entry.value is List)
                  entry.key.toString(): [
                    for (final id in entry.value as List)
                      if (id is String) id,
                  ],
            }
          : const {},
      keys: keys is List
          ? [
              for (final item in keys)
                if (xboardAsMap(item) case final map?)
                  XboardAiKey.fromJson(map),
            ]
          : const [],
      usageSummary: usage == null
          ? const XboardAiUsageSummary()
          : XboardAiUsageSummary.fromJson(usage),
      aiBaseUrl: xboardAsString(json['ai_base_url']),
      assistants: assistants is List
          ? [
              for (final item in assistants)
                if (xboardAsMap(item) case final map?)
                  XboardAiAssistant.fromJson(map),
            ]
          : const [],
      memories: memories is List
          ? [
              for (final item in memories)
                if (xboardAsMap(item) case final map?)
                  XboardAiMemory.fromJson(map),
            ]
          : const [],
      chatSetting: chatSetting == null
          ? const XboardAiChatSetting()
          : XboardAiChatSetting.fromJson(chatSetting),
      tools: tools == null
          ? const XboardAiTools()
          : XboardAiTools.fromJson(tools),
      pricing: XboardPricing.fromJson(json),
      modelCategories: xboardAiModelCategories(json['model_categories']),
    );
  }

  final XboardAiEntitlement? entitlement;
  final List<XboardAiModel> models;

  /// Seven-company featured groups; empty on panels before v0.1.20, where
  /// the client groups the catalog by provider itself.
  final List<XboardAiFeaturedGroup> featuredGroups;
  final List<XboardAiAppRecommendation> appRecommendations;
  final List<XboardAiRecommendation>? recommendations;
  final XboardAiChatSettings chatSettings;

  /// Panel scene -> preferred model ids/aliases, already resolved to catalog
  /// ids server-side; empty when the panel predates the mapping.
  final Map<String, List<String>> sceneModels;
  final List<XboardAiKey> keys;
  final XboardAiUsageSummary usageSummary;
  final String aiBaseUrl;

  /// 应用助手（预设+自建）、跨会话记忆、对话设置与工具定价（v0.2.0 阶段2）；
  /// 旧面板不下发时为空/默认，界面据此降级。
  final List<XboardAiAssistant> assistants;
  final List<XboardAiMemory> memories;
  final XboardAiChatSetting chatSetting;
  final XboardAiTools tools;
  final XboardPricing? pricing;

  /// Category key (`top`/`open`/`free`) to its synced models, when the
  /// panel ships `model_categories`; empty on older panels, where the
  /// internal-app model pool is classified from [models] locally.
  final Map<String, List<XboardAiModel>> modelCategories;

  XboardAiAssistant? assistantById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final assistant in assistants) {
      if (assistant.id == id) return assistant;
    }
    return null;
  }

  bool get hasEntitlement => entitlement != null;

  List<XboardAiModel> get chatModels {
    return [
      for (final model in models)
        if (!model.isEmbedding) model,
    ];
  }

  XboardAiModel? modelById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final model in chatModels) {
      if (model.id == id || model.aliases.contains(id)) return model;
    }
    return null;
  }
}

class XboardAiChatMessage {
  const XboardAiChatMessage({
    required this.role,
    required this.content,
    this.imageDataUri,
    this.toolNote,
    this.sources = const [],
    this.webSearchUsed = false,
    this.modelCostCents,
    this.webCostCents,
  });

  final String role;
  final String content;

  /// 方案十二第4项： sources actually retrieved for this reply, in
  /// citation order; empty when no web search ran.
  final List<XboardAiAppSource> sources;
  final bool webSearchUsed;

  /// 分列扣费（人民币分） as settled by the panel; null unreported.
  final int? modelCostCents;
  final int? webCostCents;

  /// 工具过程折叠说明（联网搜索/图片生成等），仅本地展示，不发给模型。
  final String? toolNote;

  /// `data:image/...;base64,...` for an attached picture, sent as an
  /// OpenAI `image_url` content part the gateway forwards upstream.
  final String? imageDataUri;

  Map<String, Object?> toJson() {
    final image = imageDataUri;
    if (image == null || image.isEmpty) {
      return {'role': role, 'content': content};
    }
    return {
      'role': role,
      'content': [
        if (content.isNotEmpty) {'type': 'text', 'text': content},
        {
          'type': 'image_url',
          'image_url': {'url': image},
        },
      ],
    };
  }
}

/// Reads assistant text from an OpenAI-shaped reply or a plain
/// `{content}` body; empty when neither shape is present.
String xboardAiChatContent(Map<String, Object?> json) {
  final content = json['content'];
  if (content is String && content.isNotEmpty) return content;
  final choices = json['choices'];
  if (choices is List && choices.isNotEmpty) {
    final choice = xboardAsMap(choices.first);
    final message = xboardAsMap(choice?['message']);
    final text = message?['content'] ?? choice?['text'];
    if (text is String) return text;
    if (text is List) {
      return [
        for (final part in text)
          if (xboardAsMap(part) case final map?) xboardAsString(map['text']),
      ].join();
    }
  }
  return '';
}

/// One day of settled AI usage (`usage-summary` daily rows, zero-filled
/// server-side so charts can plot them as-is).
class XboardAiUsageDay {
  const XboardAiUsageDay({
    this.date = '',
    this.costCents = 0,
    this.requests = 0,
    this.promptTokens = 0,
    this.completionTokens = 0,
  });

  factory XboardAiUsageDay.fromJson(Map<String, Object?> json) {
    return XboardAiUsageDay(
      date: xboardAsString(json['date']),
      costCents: xboardAsInt(json['cost_cents']),
      requests: xboardAsInt(json['requests']),
      promptTokens: xboardAsInt(json['prompt_tokens']),
      completionTokens: xboardAsInt(json['completion_tokens']),
    );
  }

  final String date;
  final int costCents;
  final int requests;
  final int promptTokens;
  final int completionTokens;

  int get totalTokens => promptTokens + completionTokens;
}

/// A usage slice (by model or by source) with its share of the window.
class XboardAiUsageSlice {
  const XboardAiUsageSlice({
    this.key = '',
    this.label = '',
    this.costCents = 0,
    this.requests = 0,
    this.totalTokens = 0,
    this.sharePercent = 0,
  });

  factory XboardAiUsageSlice.fromJson(Map<String, Object?> json) {
    return XboardAiUsageSlice(
      key: xboardAsString(json['model_id'] ?? json['source']),
      label: xboardAsString(json['name'] ?? json['label']),
      costCents: xboardAsInt(json['cost_cents']),
      requests: xboardAsInt(json['requests']),
      totalTokens: xboardAsInt(json['total_tokens']),
      sharePercent: xboardAsDouble(json['share_percent']),
    );
  }

  final String key;
  final String label;
  final int costCents;
  final int requests;
  final int totalTokens;
  final double sharePercent;
}

/// Quota block of `usage-summary`, including the add-on pack.
class XboardAiUsageQuota {
  const XboardAiUsageQuota({
    this.active = false,
    this.planName,
    this.quotaCents = 0,
    this.usedCents = 0,
    this.reservedCents = 0,
    this.totalCents = 0,
    this.totalUsedCents = 0,
    this.remainingCents = 0,
    this.usedPercent = 0,
    this.alertLevel = 'normal',
    this.periodEnd = 0,
    this.addonTotalCents = 0,
    this.addonUsedCents = 0,
    this.addonRemainingCents = 0,
    this.addonExpiresAt = 0,
  });

  factory XboardAiUsageQuota.fromJson(Map<String, Object?> json) {
    final addon = xboardAsMap(json['addon']) ?? const {};
    final planName = json['plan_name'];
    return XboardAiUsageQuota(
      active: xboardAsBool(json['active']),
      planName: planName is String && planName.isNotEmpty ? planName : null,
      quotaCents: xboardAsInt(json['quota_cents']),
      usedCents: xboardAsInt(json['used_cents']),
      reservedCents: xboardAsInt(json['reserved_cents']),
      totalCents: xboardAsInt(json['total_cents']),
      totalUsedCents: xboardAsInt(json['total_used_cents']),
      remainingCents: xboardAsInt(json['remaining_cents']),
      usedPercent: xboardAsDouble(json['used_percent']),
      alertLevel: xboardAsString(json['alert_level'], 'normal'),
      periodEnd: xboardAsEpochSeconds(json['period_end']),
      addonTotalCents: xboardAsInt(addon['total_cents']),
      addonUsedCents: xboardAsInt(addon['used_cents']),
      addonRemainingCents: xboardAsInt(addon['remaining_cents']),
      addonExpiresAt: xboardAsEpochSeconds(addon['expires_at']),
    );
  }

  final bool active;
  final String? planName;
  final int quotaCents;
  final int usedCents;
  final int reservedCents;
  final int totalCents;
  final int totalUsedCents;
  final int remainingCents;
  final double usedPercent;

  /// `normal` below 80% used, `warning` at 80%, `critical` at 95%.
  final String alertLevel;
  final int periodEnd;
  final int addonTotalCents;
  final int addonUsedCents;
  final int addonRemainingCents;
  final int addonExpiresAt;

  double get usedFraction {
    if (totalCents <= 0) return 0;
    return (totalUsedCents / totalCents).clamp(0.0, 1.0).toDouble();
  }
}

/// A month aggregate in `month_compare`.
class XboardAiUsageMonth {
  const XboardAiUsageMonth({
    this.month = '',
    this.costCents = 0,
    this.requests = 0,
    this.totalTokens = 0,
  });

  factory XboardAiUsageMonth.fromJson(Map<String, Object?> json) {
    return XboardAiUsageMonth(
      month: xboardAsString(json['month']),
      costCents: xboardAsInt(json['cost_cents']),
      requests: xboardAsInt(json['requests']),
      totalTokens: xboardAsInt(json['total_tokens']),
    );
  }

  final String month;
  final int costCents;
  final int requests;
  final int totalTokens;
}

/// Full `GET /api/v1/user/ai/usage-summary` payload for the charts page.
class XboardAiUsageDetail {
  const XboardAiUsageDetail({
    this.days = 30,
    this.from = '',
    this.to = '',
    this.quota = const XboardAiUsageQuota(),
    this.totalCostCents = 0,
    this.totalRequests = 0,
    this.totalPromptTokens = 0,
    this.totalCompletionTokens = 0,
    this.daily = const [],
    this.byModel = const [],
    this.bySource = const [],
    this.forecastAvgDailyCents = 0,
    this.forecastDays,
    this.forecastExhaustDate,
    this.thisMonth = const XboardAiUsageMonth(),
    this.lastMonthSamePeriod = const XboardAiUsageMonth(),
    this.lastMonthTotal = const XboardAiUsageMonth(),
    this.monthChangePercent,
  });

  factory XboardAiUsageDetail.fromJson(Map<String, Object?> json) {
    List<T> rows<T>(Object? value, T Function(Map<String, Object?>) parse) {
      if (value is! List) return const [];
      return [
        for (final item in value)
          if (xboardAsMap(item) case final map?) parse(map),
      ];
    }

    final totals = xboardAsMap(json['totals']) ?? const {};
    final forecast = xboardAsMap(json['forecast']) ?? const {};
    final compare = xboardAsMap(json['month_compare']) ?? const {};
    final exhaust = forecast['estimated_exhaust_date'];
    return XboardAiUsageDetail(
      days: xboardAsInt(json['days'], 30),
      from: xboardAsString(json['from']),
      to: xboardAsString(json['to']),
      quota: XboardAiUsageQuota.fromJson(
        xboardAsMap(json['quota']) ?? const {},
      ),
      totalCostCents: xboardAsInt(totals['cost_cents']),
      totalRequests: xboardAsInt(totals['requests']),
      totalPromptTokens: xboardAsInt(totals['prompt_tokens']),
      totalCompletionTokens: xboardAsInt(totals['completion_tokens']),
      daily: rows(json['daily'], XboardAiUsageDay.fromJson),
      byModel: rows(json['by_model'], XboardAiUsageSlice.fromJson),
      bySource: rows(json['by_source'], XboardAiUsageSlice.fromJson),
      forecastAvgDailyCents: xboardAsInt(forecast['avg_daily_cost_cents']),
      forecastDays: xboardAsNullableInt(forecast['estimated_days']),
      forecastExhaustDate: exhaust is String && exhaust.isNotEmpty
          ? exhaust
          : null,
      thisMonth: XboardAiUsageMonth.fromJson(
        xboardAsMap(compare['this_month']) ?? const {},
      ),
      lastMonthSamePeriod: XboardAiUsageMonth.fromJson(
        xboardAsMap(compare['last_month_same_period']) ?? const {},
      ),
      lastMonthTotal: XboardAiUsageMonth.fromJson(
        xboardAsMap(compare['last_month_total']) ?? const {},
      ),
      monthChangePercent: xboardAsNullableDouble(compare['change_percent']),
    );
  }

  final int days;
  final String from;
  final String to;
  final XboardAiUsageQuota quota;
  final int totalCostCents;
  final int totalRequests;
  final int totalPromptTokens;
  final int totalCompletionTokens;
  final List<XboardAiUsageDay> daily;
  final List<XboardAiUsageSlice> byModel;

  /// `chat` (built-in chat) and `api_key` (virtual keys), always both.
  final List<XboardAiUsageSlice> bySource;
  final int forecastAvgDailyCents;

  /// Estimated days the remaining quota lasts at the last-7-day burn;
  /// null when there was no recent spend to extrapolate from.
  final int? forecastDays;
  final String? forecastExhaustDate;
  final XboardAiUsageMonth thisMonth;
  final XboardAiUsageMonth lastMonthSamePeriod;
  final XboardAiUsageMonth lastMonthTotal;
  final double? monthChangePercent;
}

/// Parses overview `model_categories` in either shipped shape: a map
/// of category to model list, or a list of `{category, models}` rows.
/// Model entries may be full model objects or bare id strings.
Map<String, List<XboardAiModel>> xboardAiModelCategories(Object? value) {
  List<XboardAiModel> modelsOf(Object? raw) => [
    if (raw is List)
      for (final item in raw)
        if (xboardAsMap(item) case final map?)
          XboardAiModel.fromJson(map)
        else if (item is String && item.isNotEmpty)
          XboardAiModel(id: item, name: item),
  ];
  final result = <String, List<XboardAiModel>>{};
  final map = xboardAsMap(value);
  if (map != null) {
    for (final entry in map.entries) {
      final models = modelsOf(entry.value);
      if (models.isNotEmpty) result[entry.key] = models;
    }
    return result;
  }
  if (value is List) {
    for (final item in value) {
      final row = xboardAsMap(item);
      if (row == null) continue;
      final category = xboardAsString(
        row['category'] ?? row['key'] ?? row['group'],
      );
      final models = modelsOf(row['models'] ?? row['items']);
      if (category.isNotEmpty && models.isNotEmpty) {
        result[category] = models;
      }
    }
  }
  return result;
}

/// One model row inside an internal app's selector: the panel marks
/// which of the ten pooled models the app may run on.
class XboardAiAppModel {
  const XboardAiAppModel({
    required this.id,
    this.name = '',
    this.category = '',
    this.allowed = false,
    this.priceHint = '',
    this.supportsImage = false,
  });

  factory XboardAiAppModel.fromJson(Map<String, Object?> json) {
    final id = xboardAsString(json['id'] ?? json['model'] ?? json['model_id']);
    return XboardAiAppModel(
      id: id,
      name: xboardAsString(json['name'] ?? json['label'], id),
      category: xboardAsString(
        json['category'] ?? json['group'] ?? json['model_group'],
      ),
      allowed: xboardAsBool(json['allowed'] ?? json['enabled']),
      priceHint: xboardAsString(
        json['price_hint'] ?? json['price'] ?? json['pricing_hint'],
      ),
      supportsImage:
          xboardAsBool(
            json['supports_image'] ?? json['supports_vision'] ?? json['vision'],
          ) ||
          xboardAsStringList(json['capabilities']).any(
            (item) => item == 'image' || item.toLowerCase().contains('vision'),
          ),
    );
  }

  final String id;
  final String name;

  /// `top` / `open` / `free` (panel spellings normalized by the pool).
  final String category;
  final bool allowed;
  final String priceHint;

  /// 方案十一 1.8/1.9: image-input capability, for greying models
  /// that cannot take an uploaded picture.
  final bool supportsImage;

  XboardAiAppModel copyWith({
    bool? allowed,
    String? category,
    bool? supportsImage,
  }) {
    return XboardAiAppModel(
      id: id,
      name: name,
      category: category ?? this.category,
      allowed: allowed ?? this.allowed,
      priceHint: priceHint,
      supportsImage: supportsImage ?? this.supportsImage,
    );
  }
}

/// One OpenHubs internal AI app (`GET /api/v1/user/ai/apps`): image,
/// search, translate, learn, ppt, data, skydive. No external entries
/// exist in this shape by design.
class XboardAiInternalApp {
  const XboardAiInternalApp({
    required this.key,
    this.name = '',
    this.description = '',
    this.icon = '',
    this.sort = 0,
    this.enabled = true,
    this.desktopOnly = false,
    this.placeholder = '',
    this.defaultModel = '',
    this.models = const [],
    this.config = const {},
    this.slogan = '',
    this.recommended = true,
    this.recommendSort = 0,
    this.defaultMode = 'auto_free',
    this.defaultModelSource = '',
    this.defaultModelNotice,
    this.freeModelAvailable = true,
    this.releasedAt = 0,
    this.keywords = const [],
    this.requiresVpn,
    this.vpnScene = '',
    this.vpnScenes = const [],
    this.vpnNodeScope = const [],
    this.usageCount = 0,
    this.lastUsedAt = 0,
    this.programType = 'builtin',
    this.isBuiltin = true,
    this.programWelcome = '',
    this.category = '',
    this.categoryLabel = '',
    this.featured = false,
  });

  factory XboardAiInternalApp.fromJson(Map<String, Object?> json) {
    final models = json['models'];
    return XboardAiInternalApp(
      key: xboardAsString(json['key'] ?? json['id'] ?? json['slug']),
      name: xboardAsString(json['name'] ?? json['title']),
      description: xboardAsString(
        json['description'] ?? json['desc'] ?? json['subtitle'],
      ),
      icon: xboardAsString(json['icon']),
      sort: xboardAsInt(json['sort'] ?? json['order']),
      enabled: json['enabled'] == null
          ? true
          : xboardAsBool(json['enabled'], true),
      desktopOnly: xboardAsBool(json['desktop_only'] ?? json['desktopOnly']),
      placeholder: xboardAsString(json['placeholder'] ?? json['hint']),
      defaultModel: xboardAsString(
        json['default_model'] ?? json['defaultModel'],
      ),
      models: models is List
          ? [
              for (final item in models)
                if (xboardAsMap(item) case final map?)
                  XboardAiAppModel.fromJson(map),
            ]
          : const [],
      config: xboardAsMap(json['config']) ?? const {},
      slogan: xboardAsString(
        json['slogan'] ??
            json['tagline'] ??
            (xboardAsMap(json['config']))?['slogan'],
      ),
      recommended: json['recommended'] == null
          ? ((xboardAsMap(json['config']))?['recommended'] != false)
          : xboardAsBool(json['recommended'], true),
      recommendSort: xboardAsInt(
        json['recommend_sort'] ??
            (xboardAsMap(json['config']))?['recommend_sort'],
      ),
      defaultMode: xboardAsString(
        json['default_mode'] ?? (xboardAsMap(json['config']))?['default_mode'],
        'auto_free',
      ),
      defaultModelSource: xboardAsString(json['default_model_source']),
      defaultModelNotice:
          json['default_model_notice'] is String &&
              (json['default_model_notice'] as String).isNotEmpty
          ? json['default_model_notice'] as String
          : null,
      freeModelAvailable: json['free_model_available'] == null
          ? true
          : xboardAsBool(json['free_model_available'], true),
      // 服务端下发 launched_at（方案12排序）；旧字段兜底
      releasedAt: xboardAsEpochMs(
        json['launched_at'] ??
            json['released_at'] ??
            json['published_at'] ??
            json['created_at'] ??
            (xboardAsMap(json['config']))?['released_at'],
      ),
      keywords: xboardAsStringList(
        json['search_keywords'] ??
            json['keywords'] ??
            (xboardAsMap(json['config']))?['keywords'],
      ),
      requiresVpn:
          json['requires_vpn'] == null &&
              (xboardAsMap(json['config']))?['requires_vpn'] == null
          ? null
          : xboardAsBool(
              json['requires_vpn'] ??
                  (xboardAsMap(json['config']))?['requires_vpn'],
            ),
      // 服务端下发 vpn_scenes 列表 + vpn_node_scope（方案12第6项）
      vpnScene: xboardAsString(
        json['vpn_scene'] ??
            json['scene'] ??
            (xboardAsStringList(json['vpn_scenes']).firstOrNull) ??
            (xboardAsMap(json['config']))?['vpn_scene'],
      ),
      vpnScenes: xboardAsStringList(json['vpn_scenes']),
      vpnNodeScope: xboardAsStringList(json['vpn_node_scope']),
      usageCount: xboardAsInt(
        json['use_count'] ?? json['usage_count'] ?? json['my_usage_count'],
      ),
      lastUsedAt: xboardAsEpochMs(json['last_used_at']),
      // 方案2第6项 应用仓库化：程序类型与公开程序定义
      programType: xboardAsString(json['program_type'], 'builtin'),
      isBuiltin: json['is_builtin'] == null
          ? xboardAsString(json['program_type'], 'builtin') == 'builtin'
          : xboardAsBool(json['is_builtin'], true),
      programWelcome: xboardAsString(
        (xboardAsMap(json['program']))?['welcome'],
      ),
      category: xboardAsString(
        json['category'] ?? (xboardAsMap(json['config']))?['category'],
      ),
      categoryLabel: xboardAsString(
        json['category_label'] ??
            (xboardAsMap(json['config']))?['category_label'],
      ),
      featured: xboardAsBool(
        json['featured'] ?? (xboardAsMap(json['config']))?['featured'],
      ),
    );
  }

  final String key;
  final String name;
  final String description;
  final String icon;
  final int sort;
  final bool enabled;
  final bool desktopOnly;
  final String placeholder;
  final String defaultModel;
  final List<XboardAiAppModel> models;
  final Map<String, Object?> config;

  /// 方案十一 1.11: 「为你推荐」宣传语；空则用客户端拟定文案。
  final String slogan;
  final bool recommended;
  final int recommendSort;
  final String defaultMode;
  final String defaultModelSource;
  final String? defaultModelNotice;
  final bool freeModelAvailable;

  /// 方案十二第3项： shelf/release time (epoch ms, 0 unreported)
  /// drives the initial newest-first order.
  final int releasedAt;

  /// 方案十二第7项 search keywords from the panel.
  final List<String> keywords;

  /// 方案十二第6项 VPN annotation; null = judge by connectivity.
  final bool? requiresVpn;
  final String vpnScene;
  final List<String> vpnScenes;
  final List<String> vpnNodeScope;

  /// This account's usage of the app as the panel reports it.
  final int usageCount;
  final int lastUsedAt;

  /// 方案2第6项： builtin = 内置应用（专属页），chat = 后台手工
  /// 添加的通用对话程序（服务端按 system_prompt 真运行）。
  final String programType;
  final bool isBuiltin;
  final String programWelcome;

  /// AI应用加速器分类 slug（work/culture/health/travel/shopping/
  /// home/fun）与中文名、精选位，后台 config 下发。
  final String category;
  final String categoryLabel;
  final bool featured;

  bool get isGenericChat => programType == 'chat';

  XboardAiInternalApp copyWith({
    String? name,
    String? description,
    String? placeholder,
    List<XboardAiAppModel>? models,
    String? defaultModel,
    String? slogan,
    int? releasedAt,
    List<String>? keywords,
    bool? requiresVpn,
    String? vpnScene,
    List<String>? vpnScenes,
    List<String>? vpnNodeScope,
    int? usageCount,
    int? lastUsedAt,
    String? category,
    String? categoryLabel,
    bool? featured,
    String? programType,
    String? programWelcome,
  }) {
    return XboardAiInternalApp(
      key: key,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon,
      sort: sort,
      enabled: enabled,
      desktopOnly: desktopOnly,
      placeholder: placeholder ?? this.placeholder,
      defaultModel: defaultModel ?? this.defaultModel,
      models: models ?? this.models,
      config: config,
      slogan: slogan ?? this.slogan,
      recommended: recommended,
      recommendSort: recommendSort,
      defaultMode: defaultMode,
      defaultModelSource: defaultModelSource,
      defaultModelNotice: defaultModelNotice,
      freeModelAvailable: freeModelAvailable,
      releasedAt: releasedAt ?? this.releasedAt,
      keywords: keywords ?? this.keywords,
      requiresVpn: requiresVpn ?? this.requiresVpn,
      vpnScene: vpnScene ?? this.vpnScene,
      vpnScenes: vpnScenes ?? this.vpnScenes,
      vpnNodeScope: vpnNodeScope ?? this.vpnNodeScope,
      usageCount: usageCount ?? this.usageCount,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      programType: programType ?? this.programType,
      isBuiltin: isBuiltin,
      programWelcome: programWelcome ?? this.programWelcome,
      category: category ?? this.category,
      categoryLabel: categoryLabel ?? this.categoryLabel,
      featured: featured ?? this.featured,
    );
  }
}

/// 角色形象包（AI应用加速器）：余额购买，购买后可换助手形象/名字/语气。
class XboardAiPersonaPack {
  const XboardAiPersonaPack({
    required this.key,
    this.name = '',
    this.description = '',
    this.icon = '',
    this.priceCents = 0,
    this.assistantName = '',
    this.owned = false,
    this.active = false,
  });

  factory XboardAiPersonaPack.fromJson(Map<String, Object?> json) {
    return XboardAiPersonaPack(
      key: xboardAsString(json['key']),
      name: xboardAsString(json['name']),
      description: xboardAsString(json['description']),
      icon: xboardAsString(json['icon']),
      priceCents: xboardAsInt(json['price_cents']),
      assistantName: xboardAsString(json['assistant_name']),
      owned: xboardAsBool(json['owned']),
      active: xboardAsBool(json['active']),
    );
  }

  final String key;
  final String name;
  final String description;
  final String icon;
  final int priceCents;
  final String assistantName;
  final bool owned;
  final bool active;
}

class XboardAiRecommendation {
  const XboardAiRecommendation({
    required this.key,
    this.name = '',
    this.slogan = '',
    this.icon = '',
    this.desktopOnly = false,
    this.recommendSort = 0,
    this.releasedAt = 0,
    this.keywords = const [],
    this.line = '',
    this.usageCount = 0,
    this.lastUsedAt = 0,
  });

  factory XboardAiRecommendation.fromJson(Map<String, Object?> json) {
    // 服务端推荐下发 line=「应用名：宣传语」+ launched_at/use_count/
    // last_used_at/search_keywords（方案12第2/3项）
    final line = xboardAsString(json['line']);
    var slogan = xboardAsString(json['slogan'] ?? json['tagline']);
    if (slogan.isEmpty && line.contains('：')) {
      slogan = line.substring(line.indexOf('：') + 1).trim();
    }
    return XboardAiRecommendation(
      key: xboardAsString(json['action_value'] ?? json['key'] ?? json['slug']),
      name: xboardAsString(json['name']),
      slogan: slogan,
      icon: xboardAsString(json['icon']),
      desktopOnly: xboardAsBool(json['desktop_only']),
      recommendSort: xboardAsInt(json['recommend_sort']),
      releasedAt: xboardAsEpochMs(
        json['launched_at'] ??
            json['released_at'] ??
            json['published_at'] ??
            json['created_at'],
      ),
      keywords: xboardAsStringList(json['search_keywords'] ?? json['keywords']),
      line: line,
      usageCount: xboardAsInt(json['use_count'] ?? json['usage_count']),
      lastUsedAt: xboardAsEpochMs(json['last_used_at']),
    );
  }

  final String key;
  final String name;
  final String slogan;
  final String icon;
  final bool desktopOnly;
  final int recommendSort;
  final int releasedAt;
  final List<String> keywords;
  final String line;
  final int usageCount;
  final int lastUsedAt;
}

List<XboardAiRecommendation>? xboardAiRecommendationsFromJson(Object? raw) {
  if (raw is! List) return null;
  return [
    for (final item in raw)
      if (xboardAsMap(item) case final map?)
        XboardAiRecommendation.fromJson(map),
  ];
}

/// The internal-app list payload with the account facts the list page
/// needs for its trial/balance notes.
class XboardAiAppsResult {
  const XboardAiAppsResult({
    this.apps = const [],
    this.balanceCents,
    this.trialLocked = false,
    this.recommendations,
    this.defaultModel = '',
    this.defaultModelSource = '',
    this.defaultModelNotice,
    this.usage = const {},
  });

  factory XboardAiAppsResult.fromJson(Map<String, Object?> json) {
    final apps = json['apps'] ?? json['items'] ?? json['list'];
    return XboardAiAppsResult(
      apps: apps is List
          ? [
              for (final item in apps)
                if (xboardAsMap(item) case final map?)
                  XboardAiInternalApp.fromJson(map),
            ]
          : const [],
      balanceCents: xboardAsNullableInt(
        json['balance_cents'] ?? json['balance'],
      ),
      trialLocked: xboardAsBool(json['trial_locked'] ?? json['trialLocked']),
      recommendations: xboardAiRecommendationsFromJson(json['recommendations']),
      defaultModel: xboardAsString(json['default_model']),
      defaultModelSource: xboardAsString(json['default_model_source']),
      defaultModelNotice:
          json['default_model_notice'] is String &&
              (json['default_model_notice'] as String).isNotEmpty
          ? json['default_model_notice'] as String
          : null,
      usage: xboardAiAppUsageFromJson(
        json['usage_stats'] ?? json['usage'] ?? json['app_usage'],
      ),
    );
  }

  final List<XboardAiInternalApp> apps;
  final int? balanceCents;
  final bool trialLocked;
  final List<XboardAiRecommendation>? recommendations;
  final String defaultModel;
  final String defaultModelSource;
  final String? defaultModelNotice;

  /// 方案十二第3项 per-account usage by app key, when the panel
  /// ships it beside the list instead of on each app row.
  final Map<String, ({int count, int lastUsedAt})> usage;
}

/// Usage payload shapes: a map keyed by app key, or a list of
/// `{key, count, last_used_at}` rows.
Map<String, ({int count, int lastUsedAt})> xboardAiAppUsageFromJson(
  Object? raw,
) {
  final usage = <String, ({int count, int lastUsedAt})>{};
  void add(String key, Map<String, Object?> row) {
    if (key.isEmpty) return;
    usage[key] = (
      count: xboardAsInt(
        row['use_count'] ?? row['count'] ?? row['usage_count'] ?? row['uses'],
      ),
      lastUsedAt: xboardAsEpochMs(row['last_used_at'] ?? row['lastUsedAt']),
    );
  }

  if (raw is List) {
    for (final item in raw) {
      final row = xboardAsMap(item);
      if (row != null) {
        add(xboardAsString(row['key'] ?? row['app_key'] ?? row['slug']), row);
      }
    }
  } else if (xboardAsMap(raw) case final map?) {
    for (final entry in map.entries) {
      final row = xboardAsMap(entry.value);
      if (row != null) {
        add(entry.key, row);
      } else if (entry.value is num) {
        usage[entry.key] = (count: (entry.value as num).toInt(), lastUsedAt: 0);
      }
    }
  }
  return usage;
}

class XboardAiAppSource {
  const XboardAiAppSource({
    this.title = '',
    this.site = '',
    this.url = '',
    this.publishedAt = '',
    this.excerpt = '',
  });

  factory XboardAiAppSource.fromJson(Map<String, Object?> json) {
    return XboardAiAppSource(
      title: xboardAsString(json['title'] ?? json['name']),
      site: xboardAsString(json['site'] ?? json['source'] ?? json['domain']),
      url: xboardAsString(json['url'] ?? json['link']),
      publishedAt: xboardAsString(
        json['published_at'] ?? json['publishedAt'] ?? json['date'],
      ),
      excerpt: xboardAsString(
        json['excerpt'] ?? json['snippet'] ?? json['summary'],
      ),
    );
  }

  final String title;
  final String site;
  final String url;
  final String publishedAt;
  final String excerpt;

  Map<String, Object?> toJson() => {
    'title': title,
    'site': site,
    'url': url,
    'published_at': publishedAt,
    'excerpt': excerpt,
  };
}

class XboardAiAppSlide {
  const XboardAiAppSlide({
    this.title = '',
    this.points = const [],
    this.notes = '',
  });

  factory XboardAiAppSlide.fromJson(Map<String, Object?> json) {
    return XboardAiAppSlide(
      title: xboardAsString(json['title'] ?? json['heading']),
      points: xboardAsStringList(
        json['points'] ?? json['bullets'] ?? json['content'],
      ),
      notes: xboardAsString(json['notes'] ?? json['speaker_notes']),
    );
  }

  final String title;
  final List<String> points;
  final String notes;

  Map<String, Object?> toJson() => {
    'title': title,
    'points': points,
    'notes': notes,
  };

  XboardAiAppSlide copyWith({
    String? title,
    List<String>? points,
    String? notes,
  }) {
    return XboardAiAppSlide(
      title: title ?? this.title,
      points: points ?? this.points,
      notes: notes ?? this.notes,
    );
  }
}

/// One internal-app run (`POST .../apps/{key}/run`): the structured
/// result every app page renders from.
class XboardAiAppRunResult {
  const XboardAiAppRunResult({
    this.appKey = '',
    this.model = '',
    this.costCents = 0,
    this.historyId = 0,
    this.text = '',
    this.images = const [],
    this.sources = const [],
    this.outline = const [],
    this.slides = const [],
    this.extra = const {},
    this.modelCostCents,
    this.webCostCents,
  });

  factory XboardAiAppRunResult.fromJson(Map<String, Object?> json) {
    final result = xboardAsMap(json['result']) ?? json;
    List<XboardAiAppSlide> slidesOf(Object? raw) => [
      if (raw is List)
        for (final item in raw)
          if (xboardAsMap(item) case final map?) XboardAiAppSlide.fromJson(map),
    ];
    final images = result['images'];
    final sources = result['sources'];
    return XboardAiAppRunResult(
      appKey: xboardAsString(json['app_key'] ?? json['appKey']),
      model: xboardAsString(json['model']),
      costCents: xboardAsInt(json['cost_cents'] ?? result['cost_cents']),
      historyId: xboardAsInt(json['history_id'] ?? json['historyId']),
      text: xboardAsString(result['text'] ?? result['content']),
      images: images is List
          ? [
              for (final item in images)
                if (item is String && item.isNotEmpty) item,
            ]
          : const [],
      sources: sources is List
          ? [
              for (final item in sources)
                if (xboardAsMap(item) case final map?)
                  XboardAiAppSource.fromJson(map),
            ]
          : const [],
      outline: slidesOf(result['outline']),
      slides: slidesOf(result['slides']),
      extra: xboardAsMap(result['extra']) ?? const {},
      modelCostCents: xboardAsNullableInt(
        json['model_cost_cents'] ?? result['model_cost_cents'],
      ),
      webCostCents: xboardAsNullableInt(
        json['web_cost_cents'] ??
            json['search_cost_cents'] ??
            result['web_cost_cents'] ??
            result['search_cost_cents'],
      ),
    );
  }

  final String appKey;
  final String model;
  final int costCents;
  final int historyId;
  final String text;
  final List<String> images;
  final List<XboardAiAppSource> sources;
  final List<XboardAiAppSlide> outline;
  final List<XboardAiAppSlide> slides;
  final Map<String, Object?> extra;

  /// 分列扣费（人民币分）; null when the panel only reports a total.
  final int? modelCostCents;
  final int? webCostCents;
}

class XboardAiAppHistoryItem {
  const XboardAiAppHistoryItem({
    required this.id,
    this.title = '',
    this.model = '',
    this.costCents = 0,
    this.createdAt = '',
    this.result,
    this.input = '',
    this.images = const [],
  });

  factory XboardAiAppHistoryItem.fromJson(Map<String, Object?> json) {
    final result = xboardAsMap(json['result']);
    return XboardAiAppHistoryItem(
      id: xboardAsInt(json['id']),
      title: xboardAsString(json['title'] ?? json['input'] ?? json['prompt']),
      model: xboardAsString(json['model']),
      costCents: xboardAsInt(json['cost_cents']),
      createdAt: xboardAsString(json['created_at'] ?? json['createdAt']),
      result: result == null
          ? null
          : XboardAiAppRunResult.fromJson({...json, 'result': result}),
      input: xboardAsString(json['input'] ?? json['prompt'] ?? json['title']),
      images: [
        for (final image in xboardAsStringList(json['images'] ?? json['image']))
          if (image.isNotEmpty) image,
      ],
    );
  }

  final int id;
  final String title;
  final String model;
  final int costCents;
  final String createdAt;
  final XboardAiAppRunResult? result;

  /// Original question and attached pictures, for migrating the old
  /// 联网搜索 history into chat sessions （方案十二第4项）.
  final String input;
  final List<String> images;
}
