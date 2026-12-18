import 'package:shtong/common/app_localizations.dart';
import 'package:shtong/common/zh_hant_text.dart';
import 'package:shtong/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('load resolves accessors for every supported locale', () async {
    for (final locale in AppLocalizations.supportedLocales) {
      final appLocalizations = loadAppLocalizations(locale);

      expect(currentAppLocalizations.localeName, appLocalizations.localeName);
      expect(appLocalizations.dashboard, isNotEmpty);
      expect(appLocalizations.proxies, isNotEmpty);
      expect(appLocalizations.settings, isNotEmpty);
      expect(appLocalizations.secondsCount(30), contains('30'));
      expect(appLocalizations.geoUpdated('geoip'), contains('geoip'));
    }
  });

  test('delegate recognizes only supported locales', () {
    expect(AppLocalizations.delegate.isSupported(const Locale('en')), isTrue);
    expect(AppLocalizations.delegate.isSupported(const Locale('de')), isFalse);
    expect(
      AppLocalizations.delegate.shouldReload(AppLocalizations.delegate),
      isFalse,
    );
  });

  test('traditional Chinese systems resolve to zh-Hant', () {
    const hant = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');
    expect(normalizeAppLocale(const Locale('zh', 'HK')), hant);
    expect(normalizeAppLocale(const Locale('zh', 'TW')), hant);
    expect(normalizeAppLocale(const Locale('zh', 'MO')), hant);
    expect(normalizeAppLocale(hant), hant);
    expect(normalizeAppLocale(const Locale('zh', 'CN')), const Locale('zh'));
    expect(
      normalizeAppLocale(
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      ),
      const Locale('zh'),
    );
    expect(normalizeAppLocale(const Locale('de')), const Locale('en'));
    expect(resolveAppLocale(const Locale('zh', 'HK'), const []), hant);
    expect(getLocaleForString('zh_Hant'), hant);
    expect(getLocaleForString(hant.toString()), hant);
    expect(getLocaleForString('zh_HK'), hant);
    expect(getLocaleForString(null), isNull);
    expect(
      basicLocaleListResolution([hant], AppLocalizations.supportedLocales),
      hant,
    );
  });

  test('zh-Hant text uses Hong Kong wording', () {
    final hant = loadAppLocalizations(
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    );
    expect(isTraditionalChinese, isTrue);
    expect(hant.settings, '設定');
    expect(hant.zhHant, '中文繁體');
    expect(hant.disclaimerPrivacyTitle, contains('私隱'));
    expect(hant.authInsufficientBalance, contains('增值'));
    expect(localizeZh('客户端使用手册'), '客戶端使用手冊');
    expect(localizeZh('请先登录后再使用'), '請先登入後再使用');
    expect(localizeZh('连接核心未启动，请先一键连接后再操作'), '連接核心未啟動，請先一鍵連接後再操作');
    expect(localizeZh('余额为零，充值后可新增密钥'), '餘額爲零，增值後可新增密鑰');
    expect(localizeZh('默认模型'), '預設模型');
    expect(localizeZh('试用期 Token 功能锁定，充值后开通'), '試用期 Token 功能鎖定，增值後開通');
    expect(localizeZh('为你推荐'), '爲你推薦');
    expect(localizeZh('名称 / 地区'), '名稱 / 地區');
    expect(localizeZh('取消优选'), '取消優選');
    expect(localizeZh('恢复自动'), '恢復自動');
    expect(localizeZh('已手动指定'), '已手動指定');
    expect(localizeZh('输入 ¥1.00/百万'), '輸入 ¥1.00/百萬');
    loadAppLocalizations(const Locale('zh'));
    expect(isTraditionalChinese, isFalse);
    expect(localizeZh('客户端使用手册'), '客户端使用手册');
  });
}
