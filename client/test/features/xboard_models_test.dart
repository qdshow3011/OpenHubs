import 'package:shtong/features/xboard/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('coercion helpers', () {
    test('xboardAsInt accepts ints, nums and numeric strings', () {
      expect(xboardAsInt(3), 3);
      expect(xboardAsInt(3.9), 3);
      expect(xboardAsInt('42'), 42);
      expect(xboardAsInt('nope'), 0);
      expect(xboardAsInt(null, 7), 7);
      expect(xboardAsInt(true, 7), 7);
    });

    test('xboardAsNullableInt keeps absence distinct from zero', () {
      expect(xboardAsNullableInt(null), isNull);
      expect(xboardAsNullableInt(0), 0);
      expect(xboardAsNullableInt(2.5), 2);
      expect(xboardAsNullableInt('5'), 5);
      expect(xboardAsNullableInt('x'), isNull);
      expect(xboardAsNullableInt(true), isNull);
    });

    test('xboardAsString stringifies non-null values', () {
      expect(xboardAsString('a'), 'a');
      expect(xboardAsString(null), '');
      expect(xboardAsString(null, 'fallback'), 'fallback');
      expect(xboardAsString(12), '12');
    });

    test('xboardAsBool accepts bools, nums and flag strings', () {
      expect(xboardAsBool(true), isTrue);
      expect(xboardAsBool(1), isTrue);
      expect(xboardAsBool(0), isFalse);
      expect(xboardAsBool('1'), isTrue);
      expect(xboardAsBool('TRUE'), isTrue);
      expect(xboardAsBool('yes'), isFalse);
      expect(xboardAsBool(null, true), isTrue);
    });

    test('xboardAsStringList splits delimited strings and lists', () {
      expect(xboardAsStringList(['a', 1]), ['a', '1']);
      expect(xboardAsStringList('a, b|c,, '), ['a', 'b', 'c']);
      expect(xboardAsStringList(''), isEmpty);
      expect(xboardAsStringList(null), isEmpty);
      expect(xboardAsStringList(3), isEmpty);
    });

    test('xboardAsDouble accepts nums and numeric strings', () {
      expect(xboardAsDouble(2), 2.0);
      expect(xboardAsDouble('1.5'), 1.5);
      expect(xboardAsDouble('x', 9), 9.0);
      expect(xboardAsDouble(null, 9), 9.0);
    });

    test('xboardAsEpochSeconds normalizes seconds, millis and ISO', () {
      expect(xboardAsEpochSeconds(1700000000), 1700000000);
      expect(xboardAsEpochSeconds(1700000000000), 1700000000);
      expect(xboardAsEpochSeconds('1700000000'), 1700000000);
      expect(xboardAsEpochSeconds('2023-11-14T22:13:20.000Z'), 1700000000);
      expect(xboardAsEpochSeconds('not a date'), 0);
      expect(xboardAsEpochSeconds(''), 0);
      expect(xboardAsEpochSeconds(null), 0);
    });

    test('xboardAsMap rekeys maps and rejects other values', () {
      expect(xboardAsMap({'a': 1}), {'a': 1});
      expect(xboardAsMap({1: 'a'}), {'1': 'a'});
      expect(xboardAsMap('nope'), isNull);
      expect(xboardAsMap(null), isNull);
    });
  });

  group('formatters', () {
    test('formatCents divides fen by 100', () {
      expect(formatCents(0), '¥0.00');
      expect(formatCents(12345), '¥123.45');
      expect(formatCents(100, symbol: r'$'), r'$1.00');
    });

    test('formatBytes scales through units', () {
      expect(formatBytes(0), '0 B');
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1024), '1.00 KB');
      expect(formatBytes(1536), '1.50 KB');
      expect(formatBytes(100 * 1024), '100 KB');
      expect(formatBytes(5 * 1024 * 1024), '5.00 MB');
      expect(formatBytes(2 * 1024 * 1024 * 1024), '2.00 GB');
      expect(formatBytes(3 * 1024 * 1024 * 1024 * 1024), '3.00 TB');
      expect(formatBytes(8 * 1024 * 1024 * 1024 * 1024), '8.00 TB');
    });
  });

  group('plan', () {
    test('parses every price period and flags', () {
      final plan = XboardPlan.fromJson({
        'id': '2',
        'name': 'Pro',
        'content': 'desc',
        'month_price': 1000,
        'quarter_price': 2700,
        'half_year_price': 4800,
        'year_price': 8400,
        'two_year_price': 15000,
        'three_year_price': 21000,
        'onetime_price': 30000,
        'reset_price': 500,
        'transfer_enable': 107374182400,
        'speed_limit': 100,
        'device_limit': 5,
        'reset_traffic_method': 1,
        'show': 1,
        'sell': 0,
        'renew': 'true',
      });
      expect(plan.id, 2);
      expect(plan.content, 'desc');
      expect(plan.priceFor('monthly'), 1000);
      expect(plan.priceFor('quarterly'), 2700);
      expect(plan.priceFor('half_yearly'), 4800);
      expect(plan.priceFor('yearly'), 8400);
      expect(plan.priceFor('two_yearly'), 15000);
      expect(plan.priceFor('three_yearly'), 21000);
      expect(plan.priceFor('onetime'), 30000);
      expect(plan.priceFor('reset_traffic'), 500);
      expect(plan.priceFor('weekly'), isNull);
      expect(plan.availablePeriods, XboardPlan.periodKeys);
      expect(plan.speedLimit, 100);
      expect(plan.deviceLimit, 5);
      expect(plan.resetTrafficMethod, 1);
      expect(plan.show, isTrue);
      expect(plan.sell, isFalse);
      expect(plan.renew, isTrue);
      expect(plan.soldOut, isFalse);
    });

    test('missing prices are unavailable and string capacity is sold out', () {
      final plan = XboardPlan.fromJson({
        'id': 1,
        'name': 'Basic',
        'month_price': 500,
        'capacity_limit': 'sold out',
      });
      expect(plan.availablePeriods, ['monthly']);
      expect(plan.soldOut, isTrue);
      expect(plan.show, isTrue);
      expect(plan.sell, isTrue);
      expect(plan.renew, isTrue);
    });
  });

  group('subscribe and user info', () {
    test('subscribe parses nested plan and derives display values', () {
      final subscribe = XboardSubscribe.fromJson({
        'plan_id': 2,
        'token': 'tok',
        'expired_at': 1893456000,
        'u': 10,
        'd': 20,
        'transfer_enable': 1000,
        'email': 'a@example.com',
        'uuid': 'uuid-1',
        'device_limit': 3,
        'speed_limit': 50,
        'next_reset_at': 1700000000,
        'reset_day': 1,
        'subscribe_url': 'https://example.invalid/sub',
        'plan': {'id': 2, 'name': 'Pro'},
      });
      expect(subscribe.planId, 2);
      expect(subscribe.token, 'tok');
      expect(subscribe.plan?.name, 'Pro');
      expect(subscribe.subscriptionInfo.upload, 10);
      expect(subscribe.subscriptionInfo.download, 20);
      expect(subscribe.subscriptionInfo.total, 1000);
      expect(subscribe.subscriptionInfo.expire, 1893456000);
      expect(
        subscribe.expireDate,
        DateTime.fromMillisecondsSinceEpoch(1893456000 * 1000),
      );
    });

    test('subscribe parses the permission group name, not the plan name', () {
      expect(
        XboardSubscribe.fromJson({
          'group_name': 'kaisheng',
          'plan': {'id': 2, 'name': 'plan-name'},
        }).groupName,
        'kaisheng',
      );
      expect(
        XboardSubscribe.fromJson({
          'group': {'name': 'kaisheng'},
        }).groupName,
        'kaisheng',
      );
      expect(
        XboardSubscribe.fromJson({
          'plan': {'id': 2, 'name': 'plan-name', 'group_name': 'kaisheng'},
        }).groupName,
        'kaisheng',
      );
      expect(
        XboardSubscribe.fromJson({
          'plan': {'id': 2, 'name': 'plan-name'},
        }).groupName,
        '',
      );
      expect(
        XboardBootstrap.fromJson({
          'user': {'group_name': 'kaisheng', 'plan_name': 'plan-name'},
        }).groupName,
        'kaisheng',
      );
    });

    test('subscribe without plan or expiry stays empty', () {
      final subscribe = XboardSubscribe.fromJson({'plan': 'nope'});
      expect(subscribe.plan, isNull);
      expect(subscribe.expireDate, isNull);
      expect(subscribe.subscribeUrl, '');
    });

    test('user info parses balances and ban flag', () {
      final info = XboardUserInfo.fromJson({
        'email': 'a@example.com',
        'transfer_enable': 1000,
        'expired_at': 1893456000,
        'balance': 250,
        'commission_balance': 80,
        'plan_id': 2,
        'uuid': 'uuid-1',
        'last_login_at': 1700000000,
        'created_at': 1600000000,
        'banned': 1,
      });
      expect(info.balance, 250);
      expect(info.commissionBalance, 80);
      expect(info.planId, 2);
      expect(info.lastLoginAt, 1700000000);
      expect(info.createdAt, 1600000000);
      expect(info.banned, isTrue);
      expect(XboardUserInfo.fromJson(const {}).banned, isFalse);
    });
  });

  group('node, payment, order, checkout', () {
    test('node maintenance overrides the online flag', () {
      final node = XboardNode.fromJson({
        'id': 1,
        'type': 'ss',
        'name': 'Tokyo 01',
        'rate': '1.5',
        'tags': ['fast', 'JP'],
        'is_online': true,
        'is_maintenance': true,
        'sort': 2,
        'region': '日本',
        'last_check_at': 1700000000000,
      });
      expect(node.rate, 1.5);
      expect(node.tags, ['fast', 'JP']);
      expect(node.maintenance, isTrue);
      expect(node.isOnline, isFalse);
      expect(node.lastCheckAt, 1700000000);
    });

    test('node defaults rate to 1 when unparsable', () {
      final node = XboardNode.fromJson({'id': 1, 'rate': 'x'});
      expect(node.rate, 1);
      expect(node.isOnline, isFalse);
    });

    test('payment method parses handling fees', () {
      final method = XboardPaymentMethod.fromJson({
        'id': 1,
        'name': 'Alipay',
        'payment': 'alipay',
        'icon': 'icon.png',
        'handling_fee_fixed': 10,
        'handling_fee_percent': 2,
      });
      expect(method.name, 'Alipay');
      expect(method.payment, 'alipay');
      expect(method.icon, 'icon.png');
      expect(method.handlingFeeFixed, 10);
      expect(method.handlingFeePercent, 2);
    });

    test('order parses nested plan and payment', () {
      final order = XboardOrder.fromJson({
        'id': 9,
        'trade_no': 'T1',
        'plan_id': 2,
        'period': 'monthly',
        'total_amount': 1000,
        'handling_amount': 10,
        'balance_amount': 100,
        'type': 2,
        'status': 3,
        'created_at': 1700000000,
        'plan': {'id': 2, 'name': 'Pro'},
        'payment': {'id': 1, 'name': 'Alipay'},
      });
      expect(order.tradeNo, 'T1');
      expect(order.totalAmount, 1000);
      expect(order.handlingAmount, 10);
      expect(order.balanceAmount, 100);
      expect(order.type, 2);
      expect(order.status, 3);
      expect(order.plan?.name, 'Pro');
      expect(order.payment?.name, 'Alipay');
      expect(XboardOrder.fromJson(const {}).type, 1);
      expect(XboardOrder.fromJson({'plan': 1, 'payment': 2}).plan, isNull);
    });

    test('checkout extracts payment url and code from each shape', () {
      expect(
        const XboardCheckoutResult(
          type: 1,
          data: 'https://example.invalid/pay',
        ).paymentUrl,
        'https://example.invalid/pay',
      );
      expect(
        const XboardCheckoutResult(
          type: 1,
          data: {'link': 'https://example.invalid/link'},
        ).paymentUrl,
        'https://example.invalid/link',
      );
      expect(
        const XboardCheckoutResult(
          type: 1,
          data: {'qrcode': 'https://example.invalid/qr'},
        ).paymentUrl,
        'https://example.invalid/qr',
      );
      expect(
        const XboardCheckoutResult(type: 0, data: 'plain-code').paymentUrl,
        isNull,
      );
      expect(
        const XboardCheckoutResult(type: 0, data: 'plain-code').paymentCode,
        'plain-code',
      );
      expect(
        const XboardCheckoutResult(type: 0, data: {'code': 'abc'}).paymentCode,
        'abc',
      );
      expect(
        const XboardCheckoutResult(
          type: 0,
          data: {'qrcode': 'qr-text'},
        ).paymentCode,
        'qr-text',
      );
      expect(const XboardCheckoutResult(type: -1).paymentUrl, isNull);
      expect(const XboardCheckoutResult(type: -1).paymentCode, isNull);
    });

    test('checkout type 2 carries the balance shortfall', () {
      final result = XboardCheckoutResult.fromJson({
        'type': 2,
        'data': {'shortfall': 1234, 'balance': 500},
        'trade_no': 'T9',
      });
      expect(result.isInsufficientBalance, isTrue);
      expect(result.isPaid, isFalse);
      expect(result.shortfall, 1234);
      expect(result.balance, 500);
      expect(result.tradeNo, 'T9');
      expect(result.paymentUrl, isNull);
      expect(result.paymentCode, isNull);
      expect(const XboardCheckoutResult(type: -1).isPaid, isTrue);
      expect(const XboardCheckoutResult(type: -1).shortfall, isNull);
    });

    test('order detail parses balance and shortfall', () {
      final order = XboardOrder.fromJson({
        'id': 9,
        'balance': 500,
        'shortfall': 1234,
      });
      expect(order.balance, 500);
      expect(order.shortfall, 1234);
      expect(XboardOrder.fromJson(const {}).balance, isNull);
      expect(XboardOrder.fromJson(const {}).shortfall, isNull);
    });

    test('balance info parses signed logs', () {
      final info = XboardBalanceInfo.fromJson({
        'balance': 1500,
        'logs': [
          {
            'id': 2,
            'amount': -500,
            'balance_after': 1500,
            'type': 'order',
            'trade_no': 'T1',
            'remark': 'plan',
            'created_at': 1700000000,
          },
          {'id': 1, 'amount': 2000, 'balance_after': 2000, 'type': 1},
          'junk',
        ],
      });
      expect(info.balance, 1500);
      expect(info.logs, hasLength(2));
      expect(info.logs.first.amount, -500);
      expect(info.logs.first.balanceAfter, 1500);
      expect(info.logs.first.tradeNo, 'T1');
      expect(info.logs.last.type, '1');
      expect(XboardBalanceInfo.fromJson(const {}).logs, isEmpty);
    });

    test('yuan input parses to fen and rejects junk', () {
      expect(xboardYuanToCents('50'), 5000);
      expect(xboardYuanToCents('12.3'), 1230);
      expect(xboardYuanToCents(' 12.34 '), 1234);
      expect(xboardYuanToCents('0.01'), 1);
      expect(xboardYuanToCents('0'), isNull);
      expect(xboardYuanToCents('12.345'), isNull);
      expect(xboardYuanToCents('-5'), isNull);
      expect(xboardYuanToCents('abc'), isNull);
      expect(xboardYuanToCents(''), isNull);
      expect(formatSignedCents(500), '+¥5.00');
      expect(formatSignedCents(-123), '-¥1.23');
    });
  });

  group('ticket, invite, traffic log', () {
    test('ticket parses messages and skips junk entries', () {
      final ticket = XboardTicket.fromJson({
        'id': 4,
        'subject': 'Help',
        'level': 1,
        'status': 0,
        'created_at': 1700000000,
        'updated_at': 1700001000,
        'message': [
          {'id': 1, 'message': 'hi', 'is_me': true, 'created_at': 1700000000},
          'junk',
          {'id': 2, 'message': 'reply', 'is_me': 0},
        ],
      });
      expect(ticket.subject, 'Help');
      expect(ticket.messages.length, 2);
      expect(ticket.messages.first.isMe, isTrue);
      expect(ticket.messages.last.isMe, isFalse);
      expect(XboardTicket.fromJson(const {}).messages, isEmpty);
    });

    test('invite parses codes and the positional stat list', () {
      final invite = XboardInviteInfo.fromJson({
        'codes': [
          {'code': 'ABC', 'status': 0, 'created_at': 1700000000},
          'junk',
        ],
        'stat': [3, 1000, 200, 10, 800],
      });
      expect(invite.codes.single.code, 'ABC');
      expect(invite.invitedCount, 3);
      expect(invite.commissionTotal, 1000);
      expect(invite.commissionPending, 200);
      expect(invite.commissionRate, 10);
      expect(invite.commissionAvailable, 800);
      final empty = XboardInviteInfo.fromJson(const {});
      expect(empty.codes, isEmpty);
      expect(empty.invitedCount, 0);
      expect(empty.commissionAvailable, 0);
      final partial = XboardInviteInfo.fromJson({
        'stat': [1],
      });
      expect(partial.invitedCount, 1);
      expect(partial.commissionTotal, 0);
    });

    test('vpn usage parses counters, quota and daily rows', () {
      final usage = XboardVpnUsage.fromJson({
        'today': 3000,
        'month': 90000,
        'cycle_used': 3000,
        'quota': 214748364800,
        'remaining': 214748361800,
        'plan': 'Pro',
        'expired_at': 1799481431,
        'daily': [
          {'date': '2026-12-11', 'total': 3000},
          {'date': '2026-12-10', 'u': 1000, 'd': 2000, 'total': 3000},
          'junk',
        ],
      });
      expect(usage.today, 3000);
      expect(usage.cycleUsed, 3000);
      expect(usage.quota, 214748364800);
      expect(usage.remaining, 214748361800);
      expect(usage.unlimited, isFalse);
      expect(usage.usedFraction, closeTo(3000 / 214748364800, 1e-12));
      // Panel rows are {date,total} today: no fabricated 0/0 split.
      expect(usage.daily.first.total, 3000);
      expect(usage.daily.first.hasSplit, isFalse);
      expect(usage.daily.first.upload, isNull);
      expect(usage.daily.last.hasSplit, isTrue);
      expect(usage.daily.last.upload, 1000);
      expect(usage.daily.last.total, 3000);
    });

    test('quota warning follows remaining over total', () {
      XboardAiEntitlement entitlement({
        int quota = 10000,
        int extra = 0,
        int remaining = 10000,
        int expiresAt = 0,
      }) => XboardAiEntitlement(
        quotaCents: quota,
        extraQuotaCents: extra,
        remainingCents: remaining,
        expiresAt: expiresAt,
      );
      expect(entitlement(remaining: 3000).quotaWarningLevel(), 0);
      expect(entitlement(remaining: 2000).quotaWarningLevel(), 80);
      expect(entitlement(remaining: 500).quotaWarningLevel(), 95);
      expect(entitlement(remaining: 0).quotaWarningLevel(), 100);
      // Expired cycle, only the add-on pack left: no dwindling warning.
      final now = DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000);
      expect(
        entitlement(
          quota: 10000,
          extra: 500,
          remaining: 500,
          expiresAt: 1600000000,
        ).quotaWarningLevel(now: now),
        0,
      );
    });

    test('vpn usage treats a missing quota as unlimited', () {
      final usage = XboardVpnUsage.fromJson({
        'cycle_used': 500,
        'quota': 0,
        'remaining': null,
      });
      expect(usage.unlimited, isTrue);
      expect(usage.usedFraction, isNull);
      final unlimited = XboardVpnUsage.fromJson({'cycle_used': 500});
      expect(unlimited.quota, isNull);
      expect(unlimited.unlimited, isTrue);
      expect(unlimited.usedFraction, isNull);
    });
  });

  group('app config, announcement, device', () {
    test('app config reads feature switches with defaults on', () {
      final config = XboardAppConfig.fromJson({
        'app_name': 'Panel',
        'currency': 'USD',
        'currency_symbol': r'$',
        'features': {'register': false, 'ticket': 0, 'invite': true},
      });
      expect(config.appName, 'Panel');
      expect(config.currency, 'USD');
      expect(config.currencySymbol, r'$');
      expect(config.registerEnabled, isFalse);
      expect(config.ticketEnabled, isFalse);
      expect(config.inviteEnabled, isTrue);
      expect(config.commissionEnabled, isTrue);
      expect(config.trafficLogEnabled, isTrue);
      expect(config.couponEnabled, isTrue);
      expect(config.features['register'], isFalse);
    });

    test('app config falls back to app_info and defaults', () {
      final config = XboardAppConfig.fromJson({
        'app_info': {'app_name': 'Nested'},
      });
      expect(config.appName, 'Nested');
      expect(config.currency, 'CNY');
      expect(config.currencySymbol, '¥');
      expect(config.features, isEmpty);
      expect(const XboardAppConfig().registerEnabled, isTrue);
    });

    test('announcement accepts body and updated_at aliases', () {
      final announcement = XboardAnnouncement.fromJson({
        'id': 7,
        'title': 'Hi',
        'body': 'Body',
        'updated_at': 1700000000000,
      });
      expect(announcement.content, 'Body');
      expect(announcement.createdAt, 1700000000);
    });

    test('device accepts alias fields', () {
      final device = XboardDevice.fromJson({
        'device_id': 'dev-1',
        'device_name': 'Phone',
        'os': 'android',
        'last_active_at': 1700000000,
        'is_current': true,
      });
      expect(device.id, 'dev-1');
      expect(device.name, 'Phone');
      expect(device.platform, 'android');
      expect(device.lastSeenAt, 1700000000);
      expect(device.current, isTrue);
      final byUpdated = XboardDevice.fromJson({'updated_at': 1700000000});
      expect(byUpdated.lastSeenAt, 1700000000);
    });
  });

  group('bootstrap fallbacks', () {
    test('subscription fields fill gaps the user block leaves', () {
      final bootstrap = XboardBootstrap.fromJson({
        'subscription': {
          'plan_name': 'Pro',
          'transfer_enable': 1000,
          'u': 10,
          'd': 20,
          'device_limit': 3,
          'status': 'active',
          'expired_at': 1893456000,
          'traffic_exhausted': true,
        },
        'service': {
          'devices': [
            {'id': 'dev-1', 'current': true},
          ],
        },
      });
      expect(bootstrap.planName, 'Pro');
      expect(bootstrap.transferEnable, 1000);
      expect(bootstrap.upload, 10);
      expect(bootstrap.download, 20);
      expect(bootstrap.deviceLimit, 3);
      expect(bootstrap.subscriptionStatus, 'active');
      expect(bootstrap.subscriptionExpiredAt, 1893456000);
      expect(bootstrap.trafficExhausted, isTrue);
      expect(bootstrap.devices.single.id, 'dev-1');
      expect(bootstrap.hasUser, isTrue);
    });

    test('top-level devices win over service devices', () {
      final bootstrap = XboardBootstrap.fromJson({
        'devices': [
          {'id': 'top'},
        ],
        'service': {
          'devices': [
            {'id': 'nested'},
          ],
        },
      });
      expect(bootstrap.devices.single.id, 'top');
      expect(bootstrap.hasUser, isFalse);
    });
  });
}
