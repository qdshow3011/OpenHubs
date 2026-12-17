import 'package:shtong/common/app_flavor.dart';
import 'package:shtong/common/zh_hant_text.dart';
import 'package:shtong/enum/enum.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/color.dart';

import 'app_localizations.dart';

extension PageLabelL10n on PageLabel {
  String get label => labelFor(isMobile: false);

  /// Menu labels are unified across phone and desktop since v0.1.20;
  /// [isMobile] is kept for call-site compatibility.
  String labelFor({required bool isMobile}) {
    final appLocalizations = currentAppLocalizations;
    // 方案十二第5项 menu: 首页 is the AI chat, 联网 the VPN page,
    // 应用 the app list, 我的 carries the old config/rules content.
    return switch (this) {
      PageLabel.dashboard =>
        isPureVpnFlavor ? appLocalizations.navHome : appLocalizations.navConnect,
      PageLabel.data =>
        currentLocale.languageCode == 'zh' ? localizeZh('数据') : 'Data',
      PageLabel.proxies => appLocalizations.navNodeConfig,
      PageLabel.profiles => appLocalizations.profiles,
      PageLabel.tools => appLocalizations.navSystemSettings,
      PageLabel.ai => appLocalizations.navHome,
      PageLabel.apps => appLocalizations.navApps,
      PageLabel.config => isPureVpnFlavor
          ? (currentLocale.languageCode == 'zh'
                ? localizeZh('导入节点')
                : 'Import Nodes')
          : appLocalizations.navConfig,
      PageLabel.mine => appLocalizations.navMine,
      PageLabel.userCenter => appLocalizations.navUserCenter,
      PageLabel.account => appLocalizations.xboardAccount,
      PageLabel.logs => appLocalizations.logs,
      PageLabel.requests => appLocalizations.requests,
      PageLabel.resources => appLocalizations.resources,
      PageLabel.dns => appLocalizations.dnsQueries,
    };
  }
}

extension UpdateChannelL10n on UpdateChannel {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      UpdateChannel.stable => appLocalizations.updateChannelStable,
      UpdateChannel.pre => appLocalizations.updateChannelPre,
    };
  }
}

extension DnsQueryInitiatorL10n on DnsQueryInitiator {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      DnsQueryInitiator.app => appLocalizations.app,
      DnsQueryInitiator.rule => appLocalizations.rule,
      DnsQueryInitiator.direct => appLocalizations.direct,
      DnsQueryInitiator.proxy => appLocalizations.proxies,
      DnsQueryInitiator.other => appLocalizations.other,
    };
  }
}

extension ModeL10n on Mode {
  /// Plain-language mode names. The underlying [Mode] values, and therefore
  /// the core behavior, are unchanged: rule is smart routing, global sends
  /// everything through the node, and direct uses no node.
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      Mode.rule => appLocalizations.modeSmartRouting,
      Mode.global => appLocalizations.modeGlobalProxy,
      Mode.direct => appLocalizations.modeDirectConnection,
    };
  }

  String get description {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      Mode.rule => appLocalizations.modeSmartRoutingDesc,
      Mode.global => appLocalizations.modeGlobalProxyDesc,
      Mode.direct => appLocalizations.modeDirectConnectionDesc,
    };
  }
}

extension ProxiesTypeL10n on ProxiesType {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      ProxiesType.tab => appLocalizations.tab,
      ProxiesType.list => appLocalizations.list,
    };
  }
}

extension ProxyCardTypeL10n on ProxyCardType {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      ProxyCardType.loose => appLocalizations.loose,
      ProxyCardType.standard => appLocalizations.standard,
      ProxyCardType.compact => appLocalizations.compact,
    };
  }
}

extension HotActionL10n on HotAction {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      HotAction.start => appLocalizations.actionStart,
      HotAction.view => appLocalizations.actionView,
      HotAction.mode => appLocalizations.actionMode,
      HotAction.proxy => appLocalizations.actionProxy,
      HotAction.tun => appLocalizations.actionTun,
      HotAction.ruleMode => appLocalizations.actionRuleMode,
      HotAction.globalMode => appLocalizations.actionGlobalMode,
      HotAction.directMode => appLocalizations.actionDirectMode,
      HotAction.delayTest => appLocalizations.actionDelayTest,
      HotAction.updateProfiles => appLocalizations.actionUpdateProfiles,
      HotAction.copyEnv => appLocalizations.copyEnvVar,
      HotAction.exit => appLocalizations.exit,
    };
  }
}

extension MitmListL10n on MitmList {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      MitmList.hostname => appLocalizations.hostname,
      MitmList.urlRewrite => appLocalizations.urlRewrite,
      MitmList.headerRewrite => appLocalizations.headerRewrite,
      MitmList.bodyRewrite => appLocalizations.bodyRewrite,
      MitmList.mapLocal => appLocalizations.mapLocal,
      MitmList.requestBodyMock => appLocalizations.requestBodyMock,
      MitmList.clientSourceAddress => appLocalizations.clientSourceAddress,
      MitmList.skipVerifyHostname => appLocalizations.skipVerifyHostname,
      MitmList.script => appLocalizations.script,
    };
  }
}

extension RestoreStrategyL10n on RestoreStrategy {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      RestoreStrategy.compatible => appLocalizations.restoreStrategyCompatible,
      RestoreStrategy.override => appLocalizations.restoreStrategyOverride,
    };
  }
}

extension ColorStyleL10n on ColorStyle {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      ColorStyle.vivid => appLocalizations.vividStyle,
      ColorStyle.tinted => appLocalizations.tintedStyle,
      ColorStyle.soft => appLocalizations.softStyle,
      ColorStyle.monochrome => appLocalizations.monochromeScheme,
    };
  }
}

extension LocaleL10n on Locale {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (toString()) {
      'en' => appLocalizations.en,
      'es' => appLocalizations.es,
      'fr' => appLocalizations.fr,
      'ja' => appLocalizations.ja,
      'ko' => appLocalizations.ko,
      'ru' => appLocalizations.ru,
      'zh' => appLocalizations.zhCN,
      'zh_Hant' => appLocalizations.zhHant,
      final code => code,
    };
  }
}

extension ConnectionFailureKindL10n on ConnectionFailureKind {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      ConnectionFailureKind.timeout => appLocalizations.timeout,
      ConnectionFailureKind.refused => appLocalizations.failureRefused,
      ConnectionFailureKind.unreachable => appLocalizations.failureUnreachable,
      ConnectionFailureKind.dns => appLocalizations.failureDns,
      ConnectionFailureKind.handshake => appLocalizations.failureHandshake,
      ConnectionFailureKind.other => appLocalizations.failureOther,
    };
  }
}

extension ConnectionEndReasonL10n on ConnectionEndReason {
  /// Null for [ConnectionEndReason.failed], which the failure itself names.
  String? get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      ConnectionEndReason.local => appLocalizations.connectionEndLocal,
      ConnectionEndReason.remote => appLocalizations.connectionEndRemote,
      ConnectionEndReason.finished => appLocalizations.connectionEndFinished,
      ConnectionEndReason.timeout => appLocalizations.timeout,
      ConnectionEndReason.reset => appLocalizations.connectionEndReset,
      ConnectionEndReason.core => appLocalizations.connectionEndCore,
      ConnectionEndReason.error => appLocalizations.error,
      ConnectionEndReason.failed => null,
    };
  }
}

extension RecordFacetKindL10n on RecordFacetKind {
  String? get title {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      RecordFacetKind.network => appLocalizations.protocol,
      RecordFacetKind.rule => appLocalizations.rule,
      RecordFacetKind.level => appLocalizations.filter,
      RecordFacetKind.mitm ||
      RecordFacetKind.app ||
      RecordFacetKind.proxy ||
      RecordFacetKind.type ||
      RecordFacetKind.initiator ||
      RecordFacetKind.cache ||
      RecordFacetKind.rcode => null,
    };
  }
}

extension ServiceStartFailureL10n on ServiceStartFailure {
  String get label {
    final appLocalizations = currentAppLocalizations;
    return switch (this) {
      ServiceStartFailure.vpnPermission =>
        appLocalizations.vpnPermissionNotGranted,
      ServiceStartFailure.service => appLocalizations.vpnServiceStartFailed,
    };
  }
}
