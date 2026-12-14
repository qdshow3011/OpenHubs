import 'package:shtong/common/constant.dart';
import 'package:shtong/common/exception.dart';
import 'package:shtong/common/network_error.dart';
import 'package:shtong/core/desktop/launch_policy.dart';
import 'package:shtong/core/method.dart';
import 'package:shtong/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:prism_ui/l10n.dart';

var _currentLocale = const Locale('en');

AppLocalizations get currentAppLocalizations =>
    lookupAppLocalizations(_currentLocale);

Locale get currentLocale => _currentLocale;

bool get isTraditionalChinese => _currentLocale.scriptCode == 'Hant';

/// Maps a system or stored locale onto a supported one. Traditional
/// Chinese systems (zh-Hant, zh-HK, zh-TW, zh-MO) get zh-Hant; other
/// Chinese systems get Simplified; unsupported languages get English.
Locale normalizeAppLocale(Locale locale) {
  if (locale.languageCode == 'zh') {
    final traditional =
        locale.scriptCode == 'Hant' ||
        const {'HK', 'TW', 'MO'}.contains(locale.countryCode);
    return traditional
        ? const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
        : const Locale('zh');
  }
  return AppLocalizations.delegate.isSupported(locale)
      ? Locale(locale.languageCode)
      : const Locale('en');
}

Locale resolveAppLocale(Locale? locale, Iterable<Locale> supportedLocales) {
  return locale == null ? const Locale('en') : normalizeAppLocale(locale);
}

AppLocalizations loadAppLocalizations(Locale locale) {
  _currentLocale = normalizeAppLocale(locale);
  Intl.defaultLocale = Intl.canonicalizedLocale(_currentLocale.toString());
  return lookupAppLocalizations(_currentLocale);
}

// AppLocalizations.delegate would not move currentAppLocalizations along.
const LocalizationsDelegate<AppLocalizations> appLocalizationsDelegate =
    _AppLocalizationsDelegate();

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.delegate.isSupported(locale);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(loadAppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

class AppUiLocalizations implements UiLocalizations {
  const AppUiLocalizations(this._localizations);

  static const LocalizationsDelegate<UiLocalizations> delegate =
      _AppUiLocalizationsDelegate();

  final AppLocalizations _localizations;

  @override
  String get back => _localizations.back;

  @override
  String get cancel => _localizations.cancel;

  @override
  String get clearSearch => _localizations.clearSearch;

  @override
  String get close => _localizations.close;

  @override
  String get copy => _localizations.copy;

  @override
  String get cut => _localizations.cut;

  @override
  String get hidePassword => _localizations.hidePassword;

  @override
  String get dialog => _localizations.dialog;

  @override
  String get more => _localizations.more;

  @override
  String get noSearchResults => _localizations.noSearchResults;

  @override
  String get paste => _localizations.paste;

  @override
  String get reset => _localizations.reset;

  @override
  String get search => _localizations.search;

  @override
  String get select => _localizations.select;

  @override
  String get selectAll => _localizations.selectAll;

  @override
  String get showLess => _localizations.showLess;

  @override
  String get showMore => _localizations.showMore;

  @override
  String get showPassword => _localizations.showPassword;

  @override
  String get sort => _localizations.sort;

  @override
  String get submit => _localizations.submit;
}

class _AppUiLocalizationsDelegate
    extends LocalizationsDelegate<UiLocalizations> {
  const _AppUiLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.delegate.isSupported(locale);

  @override
  Future<UiLocalizations> load(Locale locale) =>
      SynchronousFuture(AppUiLocalizations(lookupAppLocalizations(locale)));

  @override
  bool shouldReload(_AppUiLocalizationsDelegate old) => false;
}

String? coreLaunchBlockedMessage(
  Object error,
  AppLocalizations appLocalizations,
) {
  if (!isPolicyBlockedLaunch(error)) {
    return null;
  }
  return switch (smartAppControlStateReader()) {
    SmartAppControlState.on || SmartAppControlState.evaluation =>
      appLocalizations.coreBlockedBySmartAppControlTip,
    _ => appLocalizations.coreBlockedByPolicyTip(launchOsError(error)!),
  };
}

String userFacingErrorMessage(Object error, AppLocalizations appLocalizations) {
  return networkErrorMessage(error, appLocalizations) ??
      coreLaunchBlockedMessage(error, appLocalizations) ??
      switch (error) {
        AgeSecretKeyRequiredException() =>
          appLocalizations.ageSecretKeyRequiredTip,
        ReleaseNotVerifiedException() => appLocalizations.updateNotVerified,
        SystemDownloadException() => appLocalizations.updateDownloadFailed,
        CoreMethodException(code: 'rule_set_empty') =>
          appLocalizations.ruleSetEmptyTip,
        CoreMethodException(code: 'rule_set_mixed') =>
          appLocalizations.ruleSetMixedTip,
        CoreMethodException(code: 'rule_set_invalid') =>
          appLocalizations.ruleSetInvalidTip,
        // Internal transport detail (wire method names, extension
        // stage text) never reaches the user (方案七第8项).
        CoreMethodException(code: 'core_unavailable') =>
          appLocalizations.coreNotStartedTip,
        CoreMethodException(:final message) => message,
        _ => error.toString(),
      };
}

String coreSessionLostMessage(
  Object? cause,
  AppLocalizations appLocalizations,
) {
  final reason = cause == null
      ? ''
      : userFacingErrorMessage(cause, appLocalizations);
  return reason.isEmpty
      ? appLocalizations.coreStoppedDesc
      : appLocalizations.coreStoppedWithReason(reason);
}

String delayFailureText(int delay, AppLocalizations appLocalizations) {
  return delay == delayTimedOutValue
      ? appLocalizations.timeout
      : appLocalizations.delayFailed;
}

Locale? getLocaleForString(String? localString) {
  if (localString == null) return null;
  final localSplit = localString.split('_');
  final locale = switch (localSplit.length) {
    1 => Locale(localSplit[0]),
    // A four-letter second part is a script code (zh_Hant), not a country.
    2 when localSplit[1].length == 4 => Locale.fromSubtags(
      languageCode: localSplit[0],
      scriptCode: localSplit[1],
    ),
    2 => Locale(localSplit[0], localSplit[1]),
    3 => Locale.fromSubtags(
      languageCode: localSplit[0],
      scriptCode: localSplit[1],
      countryCode: localSplit[2],
    ),
    _ => null,
  };
  return locale == null ? null : normalizeAppLocale(locale);
}
