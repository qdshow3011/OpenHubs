import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shtong/features/xboard/scheme3.dart';
import 'package:shtong/features/xboard/scheme4.dart';

void main() {
  group('parseAccount', () {
    test('domestic phone defaults to +86', () {
      final id = parseAccount('13800138000');
      expect(id.kind, AccountKind.phone);
      expect(id.normalized, '+8613800138000');
      expect(id.isValid, isTrue);
      expect(id.masked, contains('****'));
    });
    test('international phone keeps E.164', () {
      expect(parseAccount('+852 9123-4567').normalized, '+85291234567');
    });
    test('email', () {
      final id = parseAccount(' a@b.com ');
      expect(id.kind, AccountKind.email);
      expect(id.masked, 'a@b.com');
    });
    test('invalid cases', () {
      expect(parseAccount('').error, isNotNull);
      expect(parseAccount('a@b').kind, AccountKind.invalid);
      expect(parseAccount('a@@b.com').kind, AccountKind.invalid);
      expect(parseAccount('@b.com').kind, AccountKind.invalid);
      expect(parseAccount('12345').error, contains('手机号格式不正确'));
      expect(parseAccount('+012345678').kind, AccountKind.invalid);
    });
  });

  group('recovery', () {
    test('notice from server or fallback', () {
      expect(recoveryNotice({'notice': ' x '}), 'x');
      expect(recoveryNotice(null), contains('尚未开通'));
      expect(recoveryNotice({'notice': ' '}), contains('尚未开通'));
    });
    test('code enabled by kind', () {
      expect(recoveryCodeEnabled(null, AccountKind.phone), isFalse);
      expect(
        recoveryCodeEnabled({'sms_enabled': true}, AccountKind.phone),
        isTrue,
      );
      expect(
        recoveryCodeEnabled({'email_enabled': true}, AccountKind.email),
        isTrue,
      );
      expect(
        recoveryCodeEnabled({'sms_enabled': true}, AccountKind.invalid),
        isFalse,
      );
    });
    test('auth error notice', () {
      expect(authErrorNotice('HTTP 503', isRegister: true), contains('维护'));
      expect(
        authErrorNotice('phone_exists', isRegister: true),
        contains('手机号'),
      );
      expect(
        authErrorNotice('email_exists', isRegister: false),
        contains('邮箱'),
      );
      expect(authErrorNotice('other', isRegister: false), 'other');
    });
  });

  group('ApiHostFailover', () {
    test('primary to backup and back', () {
      final f = ApiHostFailover();
      final uri = Uri.parse('https://www.getopenhubs.com/api');
      expect(f.activeHost, ApiHostFailover.primaryHost);
      expect(f.rewrite(uri).host, ApiHostFailover.primaryHost);
      expect(f.markPrimaryFailed(uri), isTrue);
      expect(f.onBackup, isTrue);
      expect(f.rewrite(uri).host, ApiHostFailover.backupHost);
      expect(f.markPrimaryFailed(uri), isFalse);
      f.markSuccess();
      expect(f.markActiveFailed(uri), isTrue);
      expect(f.onBackup, isFalse);
      expect(f.markActiveFailed(uri), isTrue);
      expect(f.onBackup, isTrue);
    });
    test('custom host untouched', () {
      final f = ApiHostFailover();
      final uri = Uri.parse('https://example.com/api');
      expect(f.rewrite(uri), uri);
      expect(f.markPrimaryFailed(uri), isFalse);
      expect(f.markActiveFailed(uri), isFalse);
    });
  });

  group('deduper etag timing', () {
    test('deduper shares in-flight', () async {
      final d = RequestDeduper();
      var calls = 0;
      Future<int> task() async {
        calls++;
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return 7;
      }

      final a = d.run('k', task);
      final b = d.run('k', task);
      expect(d.inFlightCount, 1);
      expect(await a, 7);
      expect(await b, 7);
      expect(calls, 1);
    });
    test('etag cache', () {
      final c = EtagCache();
      expect(c.isEmpty, isTrue);
      c.store('k', null, 'v');
      c.store('k', '', 'v');
      expect(c.isEmpty, isTrue);
      c.store('k', 'e1', 'body');
      expect(c.etagOf('k'), 'e1');
      expect(c.bodyOf('k'), 'body');
      expect(c.etagOf('missing'), isNull);
    });
    test('timing log summary and export', () {
      final log = ApiTimingLog(capacity: 3);
      expect(log.summary().count, 0);
      log.record('/a', 200, 10, 100);
      log.record('/b', 500, 30, 200);
      log.record('/c', 302, 20, 50);
      log.record('/d', 200, 40, 60);
      expect(log.entries.length, 3);
      final s = log.summary();
      expect(s.count, 3);
      expect(s.ok, 2);
      expect(log.exportText(), contains('api timing count=3'));
    });
  });

  group('alipay orderStr issues', () {
    String orderStr(Map<String, Object?> biz, {Map<String, String>? extra}) {
      final fields = {
        'app_id': '1234567890123456',
        'method': 'alipay.trade.app.pay',
        'sign': 'abc',
        'biz_content': jsonEncode(biz),
        ...?extra,
      };
      return fields.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');
    }

    test('valid passes, trade no mismatch not killed', () {
      final s = orderStr({
        'out_trade_no': 'KE123',
        'total_amount': '1.00',
        'subject': 'OpenHubs',
        'product_code': 'QUICK_MSECURITY_PAY',
      });
      expect(
        alipayOrderStrIssues(
          s,
          expectedAmountCents: 100,
          expectedTradeNo: 'OH9',
        ),
        isNull,
      );
    });
    test('issues listed', () {
      expect(alipayOrderStrIssues(''), ['order_str']);
      final bad = orderStr(
        {'total_amount': 'x'},
        extra: {'app_id': '1', 'method': 'x', 'sign': ''},
      );
      final issues = alipayOrderStrIssues(bad)!;
      expect(issues, containsAll(['app_id', 'method', 'sign']));
      expect(issues, contains('biz_content.out_trade_no'));
      expect(issues, contains('biz_content.total_amount'));
      expect(issues, contains('biz_content.subject'));
      expect(issues, contains('biz_content.product_code'));
    });
    test('amount mismatch and bad biz', () {
      final s = orderStr({
        'out_trade_no': 'T1',
        'total_amount': '2.00',
        'subject': 's',
        'product_code': 'p',
      });
      expect(
        alipayOrderStrIssues(s, expectedAmountCents: 100),
        contains('biz_content.total_amount_mismatch'),
      );
      expect(
        alipayOrderStrIssues('app_id=1234567890123456&biz_content=notjson'),
        contains('biz_content'),
      );
      expect(alipayOrderStrIssues('brokenpair&app_id=%zz'), isNotNull);
    });
  });

  group('import grading', () {
    test('messages and gate', () {
      expect(importFailureMessage(ImportFailure.formatUnknown), contains('格式'));
      expect(
        importFailureMessage(ImportFailure.validateFailed, detail: 'bad'),
        contains('bad'),
      );
      expect(
        importFailureMessage(ImportFailure.validateFailed),
        contains('校验'),
      );
      expect(importFailureMessage(ImportFailure.tooLarge), contains('10MB'));
      expect(importFailureMessage(ImportFailure.readFailed), contains('读取'));
      expect(importFileGate('a.exe', 10), ImportFailure.formatUnknown);
      expect(
        importFileGate('a.yaml', importMaxBytes + 1),
        ImportFailure.tooLarge,
      );
      expect(importFileGate('a.yml', 0), ImportFailure.readFailed);
      expect(importFileGate('a.zip', 10), isNull);
    });
    test('preview counts nodes and groups', () {
      final preview = importPreviewOf('''
proxies:
  - name: HK1
  - name: JP1
proxy-groups:
  - name: Auto
  - name: Manual
rules:
  - MATCH,Auto
''');
      expect(preview.nodeCount, 2);
      expect(preview.groupNames, ['Auto', 'Manual']);
      expect(importPreviewOf('').nodeCount, 0);
    });
    test('label source suffix', () {
      expect(importLabelWithSource('A', {'B'}), 'A');
      expect(importLabelWithSource('A', {'A'}), 'A（手动导入）');
      expect(importLabelWithSource('A', {'A', 'A（手动导入）'}), 'A（手动导入2）');
    });
    test('source labels', () {
      expect(profileSourceLabel(ProfileSource.accountSubscription), '账号权限组订阅');
      expect(profileSourceLabel(ProfileSource.manualLink), '手动链接');
      expect(profileSourceLabel(ProfileSource.manualFile), '手动文件');
      expect(profileSourceLabel(ProfileSource.custom), '自定义');
    });
    test('account subscription url', () {
      expect(
        isAccountSubscriptionUrl('https://www.getopenhubs.com/s/abc'),
        isTrue,
      );
      expect(
        isAccountSubscriptionUrl('https://api2.getopenhubs.com/sub?token=x'),
        isTrue,
      );
      expect(isAccountSubscriptionUrl('https://example.com/s/abc'), isFalse);
      expect(isAccountSubscriptionUrl('https://www.getopenhubs.com/'), isFalse);
      expect(isAccountSubscriptionUrl('not a url'), isFalse);
    });
  });

  group('startup and groups failure', () {
    test('startup action', () {
      expect(
        startupAutoAction(
          authed: false,
          manualDisconnected: false,
          accountStatus: 'active',
          knownNodeCount: 1,
        ),
        StartupAutoAction.loginFirst,
      );
      expect(
        startupAutoAction(
          authed: true,
          manualDisconnected: true,
          accountStatus: 'active',
          knownNodeCount: 1,
        ),
        StartupAutoAction.respectManualDisconnect,
      );
      expect(
        startupAutoAction(
          authed: true,
          manualDisconnected: false,
          accountStatus: 'banned',
          knownNodeCount: 1,
        ),
        StartupAutoAction.accountBlocked,
      );
      expect(
        startupAutoAction(
          authed: true,
          manualDisconnected: false,
          accountStatus: 'insufficient_balance',
          knownNodeCount: 0,
        ),
        StartupAutoAction.accountBlocked,
      );
      expect(
        startupAutoAction(
          authed: true,
          manualDisconnected: false,
          accountStatus: 'active',
          knownNodeCount: 0,
        ),
        StartupAutoAction.autoConnect,
      );
    });
    test('blocked notices', () {
      expect(
        startupBlockedNotice(StartupAutoAction.loginFirst, ''),
        contains('登录'),
      );
      expect(
        startupBlockedNotice(StartupAutoAction.respectManualDisconnect, ''),
        contains('手动断开'),
      );
      expect(
        startupBlockedNotice(StartupAutoAction.accountBlocked, 'banned'),
        contains('停用'),
      );
      expect(
        startupBlockedNotice(StartupAutoAction.accountBlocked, 'x'),
        contains('余额不足'),
      );
      expect(
        startupBlockedNotice(StartupAutoAction.noNodes, ''),
        contains('节点'),
      );
      expect(startupBlockedNotice(StartupAutoAction.autoConnect, ''), '');
    });
    test('groups failure classify and notice', () {
      expect(
        classifyGroupsFailure('x', authed: false),
        GroupsLoadFailure.unauthenticated,
      );
      expect(
        classifyGroupsFailure('HTTP 401', authed: true),
        GroupsLoadFailure.unauthenticated,
      );
      expect(
        classifyGroupsFailure('登录已过期', authed: true),
        GroupsLoadFailure.unauthenticated,
      );
      expect(
        classifyGroupsFailure('HTTP 503', authed: true),
        GroupsLoadFailure.server,
      );
      expect(
        classifyGroupsFailure('timeout', authed: true),
        GroupsLoadFailure.network,
      );
      expect(groupsFailureNotice(GroupsLoadFailure.network), contains('备用入口'));
      expect(
        groupsFailureNotice(GroupsLoadFailure.server, hasCache: true),
        contains('上次数据'),
      );
      expect(
        groupsFailureNotice(GroupsLoadFailure.unauthenticated),
        contains('重新登录'),
      );
    });
    test('login phase text', () {
      expect(loginPhaseText('connecting'), contains('连接'));
      expect(loginPhaseText('authenticating', attempt: 2), contains('第 2 次'));
      expect(loginPhaseText('nodes'), contains('节点'));
      expect(loginPhaseText('syncing'), contains('同步'));
      expect(loginPhaseText('done'), '登录完成');
      expect(loginPhaseText('unknown'), contains('登录'));
    });
  });

  group('scheme4', () {
    test('load and sync gates', () {
      expect(
        shouldLoadSubscriptionNow(authed: true, manualDisconnected: true),
        isTrue,
      );
      expect(
        shouldLoadSubscriptionNow(authed: false, manualDisconnected: false),
        isFalse,
      );
      expect(shouldSyncNow(authed: true, connected: false), isTrue);
      expect(shouldSyncNow(authed: false, connected: true), isFalse);
    });
    test('probe gate and verdict', () {
      expect(probeGate(authed: false, hasNodes: true), ProbeGate.loginFirst);
      expect(probeGate(authed: true, hasNodes: false), ProbeGate.noNodes);
      expect(probeGate(authed: true, hasNodes: true), ProbeGate.run);
      expect(probeGateNotice(ProbeGate.run), '');
      expect(probeGateNotice(ProbeGate.loginFirst), contains('登录'));
      expect(probeGateNotice(ProbeGate.noNodes), contains('节点'));
      expect(
        probeVerdict(measured: 3, hasNodes: true, authed: true).ok,
        isTrue,
      );
      expect(
        probeVerdict(
          measured: 0,
          hasNodes: true,
          authed: true,
          networkOk: false,
        ).text,
        contains('网络不可用'),
      );
      expect(
        probeVerdict(measured: 0, hasNodes: true, authed: true).text,
        contains('未完成'),
      );
      expect(
        probeVerdict(measured: 0, hasNodes: false, authed: true).ok,
        isFalse,
      );
    });
    test('sync status text', () {
      final at = DateTime(2027, 1, 2, 3, 4);
      expect(
        syncStatusText(busy: true, lastSyncAt: null, syncError: null),
        '正在同步…',
      );
      expect(
        syncStatusText(busy: false, lastSyncAt: null, syncError: null),
        contains('尚未同步'),
      );
      expect(
        syncStatusText(busy: false, lastSyncAt: at, syncError: null),
        '最近同步 03:04 成功',
      );
      expect(
        syncStatusText(busy: false, lastSyncAt: null, syncError: '同步失败：x'),
        '同步失败：x',
      );
      expect(
        syncStatusText(busy: false, lastSyncAt: at, syncError: '同步失败：x'),
        contains('其后同步失败'),
      );
      expect(
        syncStatusText(busy: false, lastSyncAt: null, syncError: 'boom'),
        contains('boom'),
      );
      expect(
        syncStatusText(busy: false, lastSyncAt: at, syncError: 'x' * 80),
        contains('…'),
      );
    });
  });
}
