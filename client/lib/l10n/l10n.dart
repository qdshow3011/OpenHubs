import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'l10n_en.dart';
import 'l10n_es.dart';
import 'l10n_fr.dart';
import 'l10n_ja.dart';
import 'l10n_ko.dart';
import 'l10n_ru.dart';
import 'l10n_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('ko'),
    Locale('ru'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @rule.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get rule;

  /// No description provided for @rules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rules;

  /// No description provided for @global.
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get global;

  /// No description provided for @direct.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get direct;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @proxies.
  ///
  /// In en, this message translates to:
  /// **'Proxies'**
  String get proxies;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @profiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get profiles;

  /// No description provided for @tools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get tools;

  /// No description provided for @logs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logs;

  /// No description provided for @resources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get resources;

  /// No description provided for @trafficUsage.
  ///
  /// In en, this message translates to:
  /// **'Traffic usage'**
  String get trafficUsage;

  /// No description provided for @networkSpeed.
  ///
  /// In en, this message translates to:
  /// **'Network speed'**
  String get networkSpeed;

  /// No description provided for @outboundMode.
  ///
  /// In en, this message translates to:
  /// **'Outbound mode'**
  String get outboundMode;

  /// No description provided for @serviceStatus.
  ///
  /// In en, this message translates to:
  /// **'Service status'**
  String get serviceStatus;

  /// No description provided for @serviceRestricted.
  ///
  /// In en, this message translates to:
  /// **'Access restricted'**
  String get serviceRestricted;

  /// No description provided for @serviceAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get serviceAvailable;

  /// No description provided for @serviceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get serviceUnavailable;

  /// No description provided for @serviceFailed.
  ///
  /// In en, this message translates to:
  /// **'Check failed'**
  String get serviceFailed;

  /// No description provided for @serviceDisallowedIsp.
  ///
  /// In en, this message translates to:
  /// **'Disallowed ISP'**
  String get serviceDisallowedIsp;

  /// No description provided for @serviceBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get serviceBlocked;

  /// No description provided for @serviceUnsupportedRegion.
  ///
  /// In en, this message translates to:
  /// **'Region not supported'**
  String get serviceUnsupportedRegion;

  /// No description provided for @serviceOriginalsOnly.
  ///
  /// In en, this message translates to:
  /// **'Originals only'**
  String get serviceOriginalsOnly;

  /// No description provided for @serviceComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get serviceComingSoon;

  /// No description provided for @servicePending.
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get servicePending;

  /// No description provided for @serviceManage.
  ///
  /// In en, this message translates to:
  /// **'Manage services'**
  String get serviceManage;

  /// No description provided for @serviceCheckAll.
  ///
  /// In en, this message translates to:
  /// **'Check all'**
  String get serviceCheckAll;

  /// No description provided for @upload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @usedTraffic.
  ///
  /// In en, this message translates to:
  /// **'Used traffic'**
  String get usedTraffic;

  /// No description provided for @totalTraffic.
  ///
  /// In en, this message translates to:
  /// **'Total traffic'**
  String get totalTraffic;

  /// No description provided for @expireTime.
  ///
  /// In en, this message translates to:
  /// **'Expiration time'**
  String get expireTime;

  /// No description provided for @nullProfileDesc.
  ///
  /// In en, this message translates to:
  /// **'Add a profile to get started'**
  String get nullProfileDesc;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @defaultText.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultText;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @en.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get en;

  /// No description provided for @es.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get es;

  /// No description provided for @fr.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get fr;

  /// No description provided for @ja.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get ja;

  /// No description provided for @ko.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get ko;

  /// No description provided for @ru.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get ru;

  /// No description provided for @zhCN.
  ///
  /// In en, this message translates to:
  /// **'Simplified Chinese'**
  String get zhCN;

  /// No description provided for @zhHant.
  ///
  /// In en, this message translates to:
  /// **'Chinese (Traditional)'**
  String get zhHant;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @extend.
  ///
  /// In en, this message translates to:
  /// **'Extend'**
  String get extend;

  /// No description provided for @runtimeConfig.
  ///
  /// In en, this message translates to:
  /// **'Runtime config'**
  String get runtimeConfig;

  /// No description provided for @allowLan.
  ///
  /// In en, this message translates to:
  /// **'Allow LAN'**
  String get allowLan;

  /// No description provided for @tun.
  ///
  /// In en, this message translates to:
  /// **'TUN'**
  String get tun;

  /// No description provided for @tunDesc.
  ///
  /// In en, this message translates to:
  /// **'TUN works only in administrator mode.'**
  String get tunDesc;

  /// No description provided for @minimizeOnExit.
  ///
  /// In en, this message translates to:
  /// **'Minimize on exit'**
  String get minimizeOnExit;

  /// No description provided for @autoLaunch.
  ///
  /// In en, this message translates to:
  /// **'Auto launch'**
  String get autoLaunch;

  /// No description provided for @silentLaunch.
  ///
  /// In en, this message translates to:
  /// **'Silent launch'**
  String get silentLaunch;

  /// No description provided for @autoRun.
  ///
  /// In en, this message translates to:
  /// **'Connect on launch'**
  String get autoRun;

  /// No description provided for @autoRunDesc.
  ///
  /// In en, this message translates to:
  /// **'Connect on launch starts the proxy when the app opens.'**
  String get autoRunDesc;

  /// No description provided for @logcat.
  ///
  /// In en, this message translates to:
  /// **'Logcat'**
  String get logcat;

  /// No description provided for @logcatDesc.
  ///
  /// In en, this message translates to:
  /// **'Turning off Logcat hides the logs entry.'**
  String get logcatDesc;

  /// No description provided for @autoCheckUpdate.
  ///
  /// In en, this message translates to:
  /// **'Auto check for updates'**
  String get autoCheckUpdate;

  /// No description provided for @updateChannel.
  ///
  /// In en, this message translates to:
  /// **'Update channel'**
  String get updateChannel;

  /// No description provided for @updateChannelStable.
  ///
  /// In en, this message translates to:
  /// **'Stable'**
  String get updateChannelStable;

  /// No description provided for @updateChannelPre.
  ///
  /// In en, this message translates to:
  /// **'Prerelease'**
  String get updateChannelPre;

  /// No description provided for @checkCertificate.
  ///
  /// In en, this message translates to:
  /// **'Verify TLS certificates'**
  String get checkCertificate;

  /// No description provided for @checkCertificateDesc.
  ///
  /// In en, this message translates to:
  /// **'With TLS verification off, subscriptions and backups are open to man-in-the-middle attacks.'**
  String get checkCertificateDesc;

  /// No description provided for @accessControl.
  ///
  /// In en, this message translates to:
  /// **'Access control'**
  String get accessControl;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @seconds.
  ///
  /// In en, this message translates to:
  /// **'seconds'**
  String get seconds;

  /// No description provided for @qrcode.
  ///
  /// In en, this message translates to:
  /// **'QR code'**
  String get qrcode;

  /// No description provided for @qrcodeDesc.
  ///
  /// In en, this message translates to:
  /// **'Scan a QR code to obtain a profile'**
  String get qrcodeDesc;

  /// No description provided for @url.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get url;

  /// No description provided for @link.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get link;

  /// No description provided for @file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @profileNameNullValidationDesc.
  ///
  /// In en, this message translates to:
  /// **'Please enter the profile name'**
  String get profileNameNullValidationDesc;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @profileUrlNullValidationDesc.
  ///
  /// In en, this message translates to:
  /// **'Please enter the profile URL'**
  String get profileUrlNullValidationDesc;

  /// No description provided for @profileUrlInvalidValidationDesc.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid profile URL'**
  String get profileUrlInvalidValidationDesc;

  /// No description provided for @autoUpdate.
  ///
  /// In en, this message translates to:
  /// **'Auto update'**
  String get autoUpdate;

  /// No description provided for @autoUpdateInterval.
  ///
  /// In en, this message translates to:
  /// **'Auto-update interval'**
  String get autoUpdateInterval;

  /// No description provided for @profileAutoUpdateIntervalNullValidationDesc.
  ///
  /// In en, this message translates to:
  /// **'Please enter the auto-update interval'**
  String get profileAutoUpdateIntervalNullValidationDesc;

  /// No description provided for @profileAutoUpdateIntervalInvalidValidationDesc.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid interval'**
  String get profileAutoUpdateIntervalInvalidValidationDesc;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme mode'**
  String get themeMode;

  /// No description provided for @themeColor.
  ///
  /// In en, this message translates to:
  /// **'Theme color'**
  String get themeColor;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @auto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get auto;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @importFromLink.
  ///
  /// In en, this message translates to:
  /// **'Import from link'**
  String get importFromLink;

  /// No description provided for @sendFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Send from phone'**
  String get sendFromPhone;

  /// No description provided for @sendFromPhoneTip.
  ///
  /// In en, this message translates to:
  /// **'Scan the code with your phone\'s camera and paste the link on the page that opens. Both devices need to be on the same network.'**
  String get sendFromPhoneTip;

  /// No description provided for @sendFromPhoneNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'This device is not connected to a local network'**
  String get sendFromPhoneNoNetwork;

  /// No description provided for @sendFromPhonePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Receiving a link from your phone needs the Nearby devices permission, which lets BestHubs reach the local network. Turn it on in the app\'s settings.'**
  String get sendFromPhonePermissionDenied;

  /// No description provided for @sendFromPhonePageTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a link to BestHubs'**
  String get sendFromPhonePageTitle;

  /// No description provided for @sendFromPhonePageHint.
  ///
  /// In en, this message translates to:
  /// **'Subscription link or proxy share link'**
  String get sendFromPhonePageHint;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @sendFromPhonePageSent.
  ///
  /// In en, this message translates to:
  /// **'Sent. Confirm the import on the other device.'**
  String get sendFromPhonePageSent;

  /// No description provided for @sendFromPhoneConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Import the link from your phone?'**
  String get sendFromPhoneConfirmTitle;

  /// No description provided for @shareQrcodeTip.
  ///
  /// In en, this message translates to:
  /// **'Scan with BestHubs on another device to import this profile.'**
  String get shareQrcodeTip;

  /// No description provided for @qrcodeTooLongTip.
  ///
  /// In en, this message translates to:
  /// **'This link is too long for a QR code. Use Copy link instead.'**
  String get qrcodeTooLongTip;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @createProfileFromUrlTip.
  ///
  /// In en, this message translates to:
  /// **'Do you want to create a profile from {url}?'**
  String createProfileFromUrlTip(Object url);

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @pleaseUploadValidQrcode.
  ///
  /// In en, this message translates to:
  /// **'Please upload a valid QR code'**
  String get pleaseUploadValidQrcode;

  /// No description provided for @blacklistMode.
  ///
  /// In en, this message translates to:
  /// **'Blacklist mode'**
  String get blacklistMode;

  /// No description provided for @whitelistMode.
  ///
  /// In en, this message translates to:
  /// **'Whitelist mode'**
  String get whitelistMode;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @cancelSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get cancelSelectAll;

  /// No description provided for @appAccessControl.
  ///
  /// In en, this message translates to:
  /// **'App access control'**
  String get appAccessControl;

  /// No description provided for @accessControlAllowDesc.
  ///
  /// In en, this message translates to:
  /// **'Only selected apps go through the VPN'**
  String get accessControlAllowDesc;

  /// No description provided for @accessControlNotAllowDesc.
  ///
  /// In en, this message translates to:
  /// **'Selected apps are excluded from the VPN'**
  String get accessControlNotAllowDesc;

  /// No description provided for @accessControlDisabledDesc.
  ///
  /// In en, this message translates to:
  /// **'App access control is disabled'**
  String get accessControlDisabledDesc;

  /// No description provided for @accessControlSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} selected}}'**
  String accessControlSelectedCount(num count);

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @logLevel.
  ///
  /// In en, this message translates to:
  /// **'Log level'**
  String get logLevel;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get show;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @systemProxy.
  ///
  /// In en, this message translates to:
  /// **'System proxy'**
  String get systemProxy;

  /// No description provided for @safeMode.
  ///
  /// In en, this message translates to:
  /// **'Safe mode'**
  String get safeMode;

  /// No description provided for @safeModeAppTitle.
  ///
  /// In en, this message translates to:
  /// **'{appName} (Safe mode)'**
  String safeModeAppTitle(Object appName);

  /// No description provided for @project.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get project;

  /// No description provided for @core.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get core;

  /// No description provided for @tabAnimation.
  ///
  /// In en, this message translates to:
  /// **'Tab animation'**
  String get tabAnimation;

  /// No description provided for @desc.
  ///
  /// In en, this message translates to:
  /// **'A multi-platform proxy client based on ClashMeta, simple and easy to use, open-source and ad-free.'**
  String get desc;

  /// No description provided for @startVpn.
  ///
  /// In en, this message translates to:
  /// **'Starting VPN…'**
  String get startVpn;

  /// No description provided for @stopVpn.
  ///
  /// In en, this message translates to:
  /// **'Stopping VPN…'**
  String get stopVpn;

  /// No description provided for @localNetworkDeniedTip.
  ///
  /// In en, this message translates to:
  /// **'Local network permission denied: using the gvisor stack, LAN is unreachable.'**
  String get localNetworkDeniedTip;

  /// No description provided for @compatible.
  ///
  /// In en, this message translates to:
  /// **'Compatibility mode'**
  String get compatible;

  /// No description provided for @notSelectedTip.
  ///
  /// In en, this message translates to:
  /// **'The current proxy group cannot be selected'**
  String get notSelectedTip;

  /// No description provided for @changeProxyFailedTip.
  ///
  /// In en, this message translates to:
  /// **'Failed to switch proxy; the previous selection has been restored'**
  String get changeProxyFailedTip;

  /// No description provided for @changeProxyFailedNotMember.
  ///
  /// In en, this message translates to:
  /// **'Node \"{proxy}\" is not in the \"{group}\" group, so the switch was not applied and the previous selection has been restored. Sync the subscription or pick another node.'**
  String changeProxyFailedNotMember(Object proxy, Object group);

  /// No description provided for @changeProxyFailedGroupMissing.
  ///
  /// In en, this message translates to:
  /// **'Group \"{group}\" no longer exists, so the switch was not applied and the previous selection has been restored. Sync the subscription and try again.'**
  String changeProxyFailedGroupMissing(Object group);

  /// No description provided for @changeProxyFailedWithReason.
  ///
  /// In en, this message translates to:
  /// **'Failed to switch proxy ({reason}); the previous selection has been restored'**
  String changeProxyFailedWithReason(Object reason);

  /// No description provided for @databaseWriteFailedTip.
  ///
  /// In en, this message translates to:
  /// **'Failed to save the change; it has been rolled back'**
  String get databaseWriteFailedTip;

  /// No description provided for @tip.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get tip;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @backupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup successful'**
  String get backupSuccess;

  /// No description provided for @noInfo.
  ///
  /// In en, this message translates to:
  /// **'No info'**
  String get noInfo;

  /// No description provided for @pleaseBindWebDAV.
  ///
  /// In en, this message translates to:
  /// **'Please bind WebDAV'**
  String get pleaseBindWebDAV;

  /// No description provided for @bind.
  ///
  /// In en, this message translates to:
  /// **'Bind'**
  String get bind;

  /// No description provided for @connectivity.
  ///
  /// In en, this message translates to:
  /// **'Connectivity: '**
  String get connectivity;

  /// No description provided for @webDAVConfiguration.
  ///
  /// In en, this message translates to:
  /// **'WebDAV configuration'**
  String get webDAVConfiguration;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @addressTip.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid WebDAV address'**
  String get addressTip;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @authentication.
  ///
  /// In en, this message translates to:
  /// **'Authentication'**
  String get authentication;

  /// No description provided for @authenticationSystemProxyDesc.
  ///
  /// In en, this message translates to:
  /// **'The system proxy is not applied while authentication is on.'**
  String get authenticationSystemProxyDesc;

  /// No description provided for @checkUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkUpdate;

  /// No description provided for @discoverNewVersion.
  ///
  /// In en, this message translates to:
  /// **'New version found'**
  String get discoverNewVersion;

  /// No description provided for @checkUpdateError.
  ///
  /// In en, this message translates to:
  /// **'The app is already up to date'**
  String get checkUpdateError;

  /// No description provided for @goDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get goDownload;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get country;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @allowBypass.
  ///
  /// In en, this message translates to:
  /// **'Allow apps to bypass VPN'**
  String get allowBypass;

  /// No description provided for @externalController.
  ///
  /// In en, this message translates to:
  /// **'External controller'**
  String get externalController;

  /// No description provided for @externalControllerDesc.
  ///
  /// In en, this message translates to:
  /// **'The external controller listens on port 9090.'**
  String get externalControllerDesc;

  /// No description provided for @externalControllerSecret.
  ///
  /// In en, this message translates to:
  /// **'External controller secret'**
  String get externalControllerSecret;

  /// No description provided for @ipv6Desc.
  ///
  /// In en, this message translates to:
  /// **'IPv6 traffic is received only while IPv6 is on.'**
  String get ipv6Desc;

  /// No description provided for @app.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get app;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @startupAndBackground.
  ///
  /// In en, this message translates to:
  /// **'Startup and background'**
  String get startupAndBackground;

  /// No description provided for @logsAndDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Logs and diagnostics'**
  String get logsAndDiagnostics;

  /// No description provided for @userAgent.
  ///
  /// In en, this message translates to:
  /// **'User-Agent'**
  String get userAgent;

  /// No description provided for @unifiedDelay.
  ///
  /// In en, this message translates to:
  /// **'Unified delay'**
  String get unifiedDelay;

  /// No description provided for @tcpConcurrent.
  ///
  /// In en, this message translates to:
  /// **'TCP concurrent'**
  String get tcpConcurrent;

  /// No description provided for @geodataLoader.
  ///
  /// In en, this message translates to:
  /// **'Geo low-memory mode'**
  String get geodataLoader;

  /// No description provided for @requests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requests;

  /// No description provided for @recentRequests.
  ///
  /// In en, this message translates to:
  /// **'Recent requests'**
  String get recentRequests;

  /// No description provided for @alwaysFindProcess.
  ///
  /// In en, this message translates to:
  /// **'Always find process'**
  String get alwaysFindProcess;

  /// No description provided for @init.
  ///
  /// In en, this message translates to:
  /// **'Init'**
  String get init;

  /// No description provided for @infiniteTime.
  ///
  /// In en, this message translates to:
  /// **'Never expires'**
  String get infiniteTime;

  /// No description provided for @connections.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get connections;

  /// No description provided for @liveConnections.
  ///
  /// In en, this message translates to:
  /// **'Live connections'**
  String get liveConnections;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @closeActiveConnections.
  ///
  /// In en, this message translates to:
  /// **'Close all active connections'**
  String get closeActiveConnections;

  /// No description provided for @closeActiveConnectionsTip.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active connection will close.} other{{count} active connections will close.}} Apps using them reconnect on their own, though downloads and calls in progress may drop.'**
  String closeActiveConnectionsTip(int count);

  /// No description provided for @connectionsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get connectionsAll;

  /// No description provided for @connectionsActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get connectionsActive;

  /// No description provided for @connectionsFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get connectionsFailed;

  /// No description provided for @connectionsDecrypted.
  ///
  /// In en, this message translates to:
  /// **'Decrypted'**
  String get connectionsDecrypted;

  /// No description provided for @connectionRuleGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global mode'**
  String get connectionRuleGlobal;

  /// No description provided for @connectionRuleNone.
  ///
  /// In en, this message translates to:
  /// **'No rule'**
  String get connectionRuleNone;

  /// No description provided for @failureRefused.
  ///
  /// In en, this message translates to:
  /// **'Refused'**
  String get failureRefused;

  /// No description provided for @failureUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Unreachable'**
  String get failureUnreachable;

  /// No description provided for @failureDns.
  ///
  /// In en, this message translates to:
  /// **'DNS failed'**
  String get failureDns;

  /// No description provided for @dnsNoSuchDomain.
  ///
  /// In en, this message translates to:
  /// **'No such domain'**
  String get dnsNoSuchDomain;

  /// No description provided for @dnsServerFailure.
  ///
  /// In en, this message translates to:
  /// **'The upstream failed'**
  String get dnsServerFailure;

  /// No description provided for @dnsRefused.
  ///
  /// In en, this message translates to:
  /// **'Refused by the upstream'**
  String get dnsRefused;

  /// No description provided for @dnsTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Query timed out'**
  String get dnsTimedOut;

  /// No description provided for @dnsBlockedByRule.
  ///
  /// In en, this message translates to:
  /// **'Blocked by a rule'**
  String get dnsBlockedByRule;

  /// No description provided for @failureHandshake.
  ///
  /// In en, this message translates to:
  /// **'Handshake failed'**
  String get failureHandshake;

  /// No description provided for @failureOther.
  ///
  /// In en, this message translates to:
  /// **'Other error'**
  String get failureOther;

  /// No description provided for @connectionClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get connectionClosed;

  /// No description provided for @timeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get timeline;

  /// No description provided for @connectionInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get connectionInfo;

  /// No description provided for @decryption.
  ///
  /// In en, this message translates to:
  /// **'Decryption'**
  String get decryption;

  /// No description provided for @connectionRuleIndex.
  ///
  /// In en, this message translates to:
  /// **'#{number}'**
  String connectionRuleIndex(Object number);

  /// No description provided for @handshake.
  ///
  /// In en, this message translates to:
  /// **'Handshake'**
  String get handshake;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @mitmCertificateRefused.
  ///
  /// In en, this message translates to:
  /// **'Certificate refused'**
  String get mitmCertificateRefused;

  /// No description provided for @connectionEndLocal.
  ///
  /// In en, this message translates to:
  /// **'Closed locally'**
  String get connectionEndLocal;

  /// No description provided for @connectionEndRemote.
  ///
  /// In en, this message translates to:
  /// **'Closed by the remote'**
  String get connectionEndRemote;

  /// No description provided for @connectionEndFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get connectionEndFinished;

  /// No description provided for @connectionEndReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get connectionEndReset;

  /// No description provided for @connectionEndCore.
  ///
  /// In en, this message translates to:
  /// **'Closed by the Core'**
  String get connectionEndCore;

  /// No description provided for @fakeIpMapping.
  ///
  /// In en, this message translates to:
  /// **'fake-ip mapping'**
  String get fakeIpMapping;

  /// No description provided for @dnsFromHosts.
  ///
  /// In en, this message translates to:
  /// **'From hosts'**
  String get dnsFromHosts;

  /// No description provided for @condition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get condition;

  /// No description provided for @addCondition.
  ///
  /// In en, this message translates to:
  /// **'Add condition'**
  String get addCondition;

  /// No description provided for @conditionField.
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get conditionField;

  /// No description provided for @conditionContains.
  ///
  /// In en, this message translates to:
  /// **'Contains'**
  String get conditionContains;

  /// No description provided for @conditionEquals.
  ///
  /// In en, this message translates to:
  /// **'Equals'**
  String get conditionEquals;

  /// No description provided for @conditionTip.
  ///
  /// In en, this message translates to:
  /// **'Conditions on one field match any of them, on different fields all. Search takes the same form, as in host:github.com -app:chrome.'**
  String get conditionTip;

  /// No description provided for @conditionNotContains.
  ///
  /// In en, this message translates to:
  /// **'Excludes'**
  String get conditionNotContains;

  /// No description provided for @conditionNotEquals.
  ///
  /// In en, this message translates to:
  /// **'Not equal'**
  String get conditionNotEquals;

  /// No description provided for @editCondition.
  ///
  /// In en, this message translates to:
  /// **'Edit condition'**
  String get editCondition;

  /// No description provided for @conditionValuesIn.
  ///
  /// In en, this message translates to:
  /// **'{field} in the list'**
  String conditionValuesIn(String field);

  /// No description provided for @conditionShows.
  ///
  /// In en, this message translates to:
  /// **'Connections shown: {count}'**
  String conditionShows(String count);

  /// No description provided for @conditionRows.
  ///
  /// In en, this message translates to:
  /// **'Any in a row, every row'**
  String get conditionRows;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @conditionOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get conditionOr;

  /// No description provided for @selectConnection.
  ///
  /// In en, this message translates to:
  /// **'Select a connection'**
  String get selectConnection;

  /// No description provided for @selectConnectionHint.
  ///
  /// In en, this message translates to:
  /// **'Its timeline, HTTP requests and connection details appear here'**
  String get selectConnectionHint;

  /// No description provided for @selectDnsQuery.
  ///
  /// In en, this message translates to:
  /// **'Select a query'**
  String get selectDnsQuery;

  /// No description provided for @selectDnsQueryHint.
  ///
  /// In en, this message translates to:
  /// **'Its answers, upstream and related connections appear here'**
  String get selectDnsQueryHint;

  /// No description provided for @relatedConnections.
  ///
  /// In en, this message translates to:
  /// **'Related connections'**
  String get relatedConnections;

  /// No description provided for @upstream.
  ///
  /// In en, this message translates to:
  /// **'Upstream'**
  String get upstream;

  /// No description provided for @dnsQueryFields.
  ///
  /// In en, this message translates to:
  /// **'Query'**
  String get dnsQueryFields;

  /// No description provided for @dnsQueryAskedBy.
  ///
  /// In en, this message translates to:
  /// **'Asked by {initiator}'**
  String dnsQueryAskedBy(String initiator);

  /// No description provided for @dnsConditionTip.
  ///
  /// In en, this message translates to:
  /// **'Conditions on one field match any of them, on different fields all.'**
  String get dnsConditionTip;

  /// No description provided for @dnsConditionValuesIn.
  ///
  /// In en, this message translates to:
  /// **'{field} in the list'**
  String dnsConditionValuesIn(String field);

  /// No description provided for @dnsConditionShows.
  ///
  /// In en, this message translates to:
  /// **'Queries shown: {count}'**
  String dnsConditionShows(String count);

  /// No description provided for @connectionPath.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get connectionPath;

  /// No description provided for @processPath.
  ///
  /// In en, this message translates to:
  /// **'Process path'**
  String get processPath;

  /// No description provided for @proxyNode.
  ///
  /// In en, this message translates to:
  /// **'Node'**
  String get proxyNode;

  /// No description provided for @closingTime.
  ///
  /// In en, this message translates to:
  /// **'Closed at'**
  String get closingTime;

  /// No description provided for @processUid.
  ///
  /// In en, this message translates to:
  /// **'UID {uid}'**
  String processUid(int uid);

  /// No description provided for @onlyThisApp.
  ///
  /// In en, this message translates to:
  /// **'Only this app'**
  String get onlyThisApp;

  /// No description provided for @onlyThisDomain.
  ///
  /// In en, this message translates to:
  /// **'Only this domain'**
  String get onlyThisDomain;

  /// No description provided for @hideThisHost.
  ///
  /// In en, this message translates to:
  /// **'Hide this host'**
  String get hideThisHost;

  /// No description provided for @copySummary.
  ///
  /// In en, this message translates to:
  /// **'Copy summary'**
  String get copySummary;

  /// No description provided for @copyDomain.
  ///
  /// In en, this message translates to:
  /// **'Copy domain'**
  String get copyDomain;

  /// No description provided for @copyAnswers.
  ///
  /// In en, this message translates to:
  /// **'Copy answers'**
  String get copyAnswers;

  /// No description provided for @viewHttp.
  ///
  /// In en, this message translates to:
  /// **'View HTTP'**
  String get viewHttp;

  /// No description provided for @inbound.
  ///
  /// In en, this message translates to:
  /// **'Inbound'**
  String get inbound;

  /// No description provided for @intranetIP.
  ///
  /// In en, this message translates to:
  /// **'Intranet IP'**
  String get intranetIP;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @cut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get cut;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @clipboardWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t copy to the clipboard. The selection may be too large'**
  String get clipboardWriteFailed;

  /// No description provided for @paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get paste;

  /// No description provided for @testUrl.
  ///
  /// In en, this message translates to:
  /// **'Test URL'**
  String get testUrl;

  /// No description provided for @delayTestTimeout.
  ///
  /// In en, this message translates to:
  /// **'Delay test timeout'**
  String get delayTestTimeout;

  /// No description provided for @sync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get sync;

  /// No description provided for @exclude.
  ///
  /// In en, this message translates to:
  /// **'Hide from recent tasks'**
  String get exclude;

  /// No description provided for @compact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get compact;

  /// No description provided for @tab.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get tab;

  /// No description provided for @list.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get list;

  /// No description provided for @delay.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get delay;

  /// No description provided for @style.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get style;

  /// No description provided for @size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get size;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @columns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get columns;

  /// No description provided for @proxyGroup.
  ///
  /// In en, this message translates to:
  /// **'Proxy group'**
  String get proxyGroup;

  /// No description provided for @go.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get go;

  /// No description provided for @externalLink.
  ///
  /// In en, this message translates to:
  /// **'External link'**
  String get externalLink;

  /// No description provided for @otherContributors.
  ///
  /// In en, this message translates to:
  /// **'Other contributors'**
  String get otherContributors;

  /// No description provided for @appIconDesign.
  ///
  /// In en, this message translates to:
  /// **'App icon design'**
  String get appIconDesign;

  /// No description provided for @autoCloseConnections.
  ///
  /// In en, this message translates to:
  /// **'Auto close connections'**
  String get autoCloseConnections;

  /// No description provided for @onlyStatisticsProxy.
  ///
  /// In en, this message translates to:
  /// **'Only count proxy traffic'**
  String get onlyStatisticsProxy;

  /// No description provided for @showNotificationStopAction.
  ///
  /// In en, this message translates to:
  /// **'Stop button in notification'**
  String get showNotificationStopAction;

  /// No description provided for @pureBlackMode.
  ///
  /// In en, this message translates to:
  /// **'Pure black mode'**
  String get pureBlackMode;

  /// No description provided for @sidebar.
  ///
  /// In en, this message translates to:
  /// **'Sidebar'**
  String get sidebar;

  /// No description provided for @backgroundBlur.
  ///
  /// In en, this message translates to:
  /// **'Background blur'**
  String get backgroundBlur;

  /// No description provided for @liquidGlass.
  ///
  /// In en, this message translates to:
  /// **'Liquid Glass'**
  String get liquidGlass;

  /// No description provided for @keepAliveIntervalDesc.
  ///
  /// In en, this message translates to:
  /// **'TCP keep-alive interval'**
  String get keepAliveIntervalDesc;

  /// No description provided for @entries.
  ///
  /// In en, this message translates to:
  /// **' entries'**
  String get entries;

  /// No description provided for @local.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get local;

  /// No description provided for @remote.
  ///
  /// In en, this message translates to:
  /// **'Remote'**
  String get remote;

  /// No description provided for @mode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get mode;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @action.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get action;

  /// No description provided for @intelligentSelected.
  ///
  /// In en, this message translates to:
  /// **'Smart selection'**
  String get intelligentSelected;

  /// No description provided for @clipboardImport.
  ///
  /// In en, this message translates to:
  /// **'Import from clipboard'**
  String get clipboardImport;

  /// No description provided for @clipboardNoPackageNames.
  ///
  /// In en, this message translates to:
  /// **'No package names found in the clipboard'**
  String get clipboardNoPackageNames;

  /// No description provided for @clipboardExport.
  ///
  /// In en, this message translates to:
  /// **'Export to clipboard'**
  String get clipboardExport;

  /// No description provided for @layout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get layout;

  /// No description provided for @tight.
  ///
  /// In en, this message translates to:
  /// **'Tight'**
  String get tight;

  /// No description provided for @standard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get standard;

  /// No description provided for @ultra.
  ///
  /// In en, this message translates to:
  /// **'Ultra'**
  String get ultra;

  /// No description provided for @loose.
  ///
  /// In en, this message translates to:
  /// **'Loose'**
  String get loose;

  /// No description provided for @profilesSort.
  ///
  /// In en, this message translates to:
  /// **'Sort profiles'**
  String get profilesSort;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @runTime.
  ///
  /// In en, this message translates to:
  /// **'Run time'**
  String get runTime;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @key.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get key;

  /// No description provided for @value.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get value;

  /// No description provided for @options.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get options;

  /// No description provided for @enabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @loopback.
  ///
  /// In en, this message translates to:
  /// **'UWP loopback exemption'**
  String get loopback;

  /// No description provided for @providers.
  ///
  /// In en, this message translates to:
  /// **'External resources'**
  String get providers;

  /// No description provided for @proxyProviders.
  ///
  /// In en, this message translates to:
  /// **'Proxy providers'**
  String get proxyProviders;

  /// No description provided for @ruleProviders.
  ///
  /// In en, this message translates to:
  /// **'Rule providers'**
  String get ruleProviders;

  /// No description provided for @providerUrlTip.
  ///
  /// In en, this message translates to:
  /// **'Only remote providers are supported'**
  String get providerUrlTip;

  /// No description provided for @ruleSetEmptyTip.
  ///
  /// In en, this message translates to:
  /// **'The rule set has no usable entries'**
  String get ruleSetEmptyTip;

  /// No description provided for @ruleSetMixedTip.
  ///
  /// In en, this message translates to:
  /// **'The rule set mixes domains and IP ranges, so its type cannot be told'**
  String get ruleSetMixedTip;

  /// No description provided for @ruleSetInvalidTip.
  ///
  /// In en, this message translates to:
  /// **'This mrs file cannot be read'**
  String get ruleSetInvalidTip;

  /// No description provided for @subscriptionInfo.
  ///
  /// In en, this message translates to:
  /// **'Subscription info'**
  String get subscriptionInfo;

  /// No description provided for @server.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get server;

  /// No description provided for @ntpInterval.
  ///
  /// In en, this message translates to:
  /// **'Sync interval (minutes)'**
  String get ntpInterval;

  /// No description provided for @dialerProxy.
  ///
  /// In en, this message translates to:
  /// **'Dialer proxy'**
  String get dialerProxy;

  /// No description provided for @writeToSystem.
  ///
  /// In en, this message translates to:
  /// **'Write to system'**
  String get writeToSystem;

  /// No description provided for @writeToSystemDesc.
  ///
  /// In en, this message translates to:
  /// **'Write to system has no effect on Android.'**
  String get writeToSystemDesc;

  /// No description provided for @sniffer.
  ///
  /// In en, this message translates to:
  /// **'Sniffer'**
  String get sniffer;

  /// No description provided for @overrideDestination.
  ///
  /// In en, this message translates to:
  /// **'Override destination'**
  String get overrideDestination;

  /// No description provided for @forceDnsMapping.
  ///
  /// In en, this message translates to:
  /// **'Force DNS mapping'**
  String get forceDnsMapping;

  /// No description provided for @parsePureIp.
  ///
  /// In en, this message translates to:
  /// **'Parse pure IP'**
  String get parsePureIp;

  /// No description provided for @forceDomain.
  ///
  /// In en, this message translates to:
  /// **'Force domains'**
  String get forceDomain;

  /// No description provided for @forceDomainDesc.
  ///
  /// In en, this message translates to:
  /// **'Force domains are sniffed too; other connections that already have a domain are left alone.'**
  String get forceDomainDesc;

  /// No description provided for @skipDomain.
  ///
  /// In en, this message translates to:
  /// **'Skip domains'**
  String get skipDomain;

  /// No description provided for @skipSrcAddress.
  ///
  /// In en, this message translates to:
  /// **'Skip source addresses'**
  String get skipSrcAddress;

  /// No description provided for @skipDstAddress.
  ///
  /// In en, this message translates to:
  /// **'Skip destination addresses'**
  String get skipDstAddress;

  /// No description provided for @sniffProtocols.
  ///
  /// In en, this message translates to:
  /// **'Protocols'**
  String get sniffProtocols;

  /// No description provided for @ports.
  ///
  /// In en, this message translates to:
  /// **'Ports'**
  String get ports;

  /// No description provided for @overrideEntries.
  ///
  /// In en, this message translates to:
  /// **'Override entries'**
  String get overrideEntries;

  /// No description provided for @addOverrideEntry.
  ///
  /// In en, this message translates to:
  /// **'Add override entry'**
  String get addOverrideEntry;

  /// No description provided for @dnsOverrideDesc.
  ///
  /// In en, this message translates to:
  /// **'Added entries replace the DNS of URL and file profiles.'**
  String get dnsOverrideDesc;

  /// No description provided for @settingEntries.
  ///
  /// In en, this message translates to:
  /// **'settings'**
  String get settingEntries;

  /// No description provided for @addSettingEntry.
  ///
  /// In en, this message translates to:
  /// **'Add setting'**
  String get addSettingEntry;

  /// No description provided for @profileSettingsDesc.
  ///
  /// In en, this message translates to:
  /// **'Applies to this profile only; anything not added uses its default.'**
  String get profileSettingsDesc;

  /// No description provided for @healthCheck.
  ///
  /// In en, this message translates to:
  /// **'Health check'**
  String get healthCheck;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard the changes?'**
  String get discardChanges;

  /// No description provided for @quickEdit.
  ///
  /// In en, this message translates to:
  /// **'Quick edit'**
  String get quickEdit;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @statusDesc.
  ///
  /// In en, this message translates to:
  /// **'With DNS off, the system DNS is used.'**
  String get statusDesc;

  /// No description provided for @respectRules.
  ///
  /// In en, this message translates to:
  /// **'Respect rules'**
  String get respectRules;

  /// No description provided for @respectRulesDesc.
  ///
  /// In en, this message translates to:
  /// **'Respect rules needs a Proxy Server Nameserver.'**
  String get respectRulesDesc;

  /// No description provided for @dnsMode.
  ///
  /// In en, this message translates to:
  /// **'DNS mode'**
  String get dnsMode;

  /// No description provided for @fakeipRange.
  ///
  /// In en, this message translates to:
  /// **'Fake-IP range'**
  String get fakeipRange;

  /// No description provided for @fakeipFilter.
  ///
  /// In en, this message translates to:
  /// **'Fake-IP filter'**
  String get fakeipFilter;

  /// No description provided for @useHosts.
  ///
  /// In en, this message translates to:
  /// **'Use hosts'**
  String get useHosts;

  /// No description provided for @useSystemHosts.
  ///
  /// In en, this message translates to:
  /// **'Use system hosts'**
  String get useSystemHosts;

  /// No description provided for @fallbackFilter.
  ///
  /// In en, this message translates to:
  /// **'Fallback filter'**
  String get fallbackFilter;

  /// No description provided for @domain.
  ///
  /// In en, this message translates to:
  /// **'Domain'**
  String get domain;

  /// No description provided for @listenRoutingMark.
  ///
  /// In en, this message translates to:
  /// **'Listen routing mark'**
  String get listenRoutingMark;

  /// No description provided for @listenRoutingMarkDesc.
  ///
  /// In en, this message translates to:
  /// **'Listen routing mark works only on Linux.'**
  String get listenRoutingMarkDesc;

  /// No description provided for @ipv6Timeout.
  ///
  /// In en, this message translates to:
  /// **'IPv6 timeout (ms)'**
  String get ipv6Timeout;

  /// No description provided for @cacheAlgorithm.
  ///
  /// In en, this message translates to:
  /// **'Cache algorithm'**
  String get cacheAlgorithm;

  /// No description provided for @cacheMaxSize.
  ///
  /// In en, this message translates to:
  /// **'Cache size'**
  String get cacheMaxSize;

  /// No description provided for @fakeipRange6.
  ///
  /// In en, this message translates to:
  /// **'Fake-IP range (IPv6)'**
  String get fakeipRange6;

  /// No description provided for @fakeipFilterMode.
  ///
  /// In en, this message translates to:
  /// **'Fake-IP filter mode'**
  String get fakeipFilterMode;

  /// No description provided for @fakeipTtl.
  ///
  /// In en, this message translates to:
  /// **'Fake-IP TTL'**
  String get fakeipTtl;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @actionView.
  ///
  /// In en, this message translates to:
  /// **'Show/Hide'**
  String get actionView;

  /// No description provided for @actionStart.
  ///
  /// In en, this message translates to:
  /// **'Start/Stop'**
  String get actionStart;

  /// No description provided for @actionMode.
  ///
  /// In en, this message translates to:
  /// **'Switch mode'**
  String get actionMode;

  /// No description provided for @actionProxy.
  ///
  /// In en, this message translates to:
  /// **'System proxy'**
  String get actionProxy;

  /// No description provided for @actionTun.
  ///
  /// In en, this message translates to:
  /// **'TUN'**
  String get actionTun;

  /// No description provided for @actionRuleMode.
  ///
  /// In en, this message translates to:
  /// **'Rule mode'**
  String get actionRuleMode;

  /// No description provided for @actionGlobalMode.
  ///
  /// In en, this message translates to:
  /// **'Global mode'**
  String get actionGlobalMode;

  /// No description provided for @actionDirectMode.
  ///
  /// In en, this message translates to:
  /// **'Direct mode'**
  String get actionDirectMode;

  /// No description provided for @actionDelayTest.
  ///
  /// In en, this message translates to:
  /// **'Test all delays'**
  String get actionDelayTest;

  /// No description provided for @actionUpdateProfiles.
  ///
  /// In en, this message translates to:
  /// **'Update profiles'**
  String get actionUpdateProfiles;

  /// No description provided for @disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Disclaimer'**
  String get disclaimer;

  /// No description provided for @disclaimerDesc.
  ///
  /// In en, this message translates to:
  /// **'Before using BestHubs (\"the Software\"), please read this statement carefully and make sure you understand it. Tapping \"Agree\" means you have read and understood what follows. If you do not want to continue, tap \"Exit\".'**
  String get disclaimerDesc;

  /// No description provided for @disclaimerSoftwareTitle.
  ///
  /// In en, this message translates to:
  /// **'Nature of the software'**
  String get disclaimerSoftwareTitle;

  /// No description provided for @disclaimerSoftwareContent.
  ///
  /// In en, this message translates to:
  /// **'The Software is an open-source network proxy client built on the Clash.Meta (mihomo) core. It only provides local tooling such as configuration management, rule-based routing, and traffic forwarding.'**
  String get disclaimerSoftwareContent;

  /// No description provided for @disclaimerNoServiceStatement.
  ///
  /// In en, this message translates to:
  /// **'The Software itself does not provide any proxy server, node, subscription, or network access service, and has no partnership, agency, or guarantee relationship with any provider of such services.'**
  String get disclaimerNoServiceStatement;

  /// No description provided for @disclaimerUsageTitle.
  ///
  /// In en, this message translates to:
  /// **'About use'**
  String get disclaimerUsageTitle;

  /// No description provided for @disclaimerUsageContent.
  ///
  /// In en, this message translates to:
  /// **'Any commercial activity anyone carries out with the Software, including paid distribution, bundled sales, or use as part of a commercial service, is unrelated to the Software\'s developers, who do not endorse, support, or guarantee it.\n\nYou are responsible for complying with the laws where you live, and you bear the consequences of any unlawful use of the Software.'**
  String get disclaimerUsageContent;

  /// No description provided for @disclaimerResponsibilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Your responsibility'**
  String get disclaimerResponsibilityTitle;

  /// No description provided for @disclaimerResponsibilityContent.
  ///
  /// In en, this message translates to:
  /// **'You are responsible for making sure that using the Software is lawful where you live, and you alone bear the legal responsibility for everything you do with it and its consequences.\n\nThe subscriptions, nodes, and configurations you import are your own choice. Whether their source is lawful, their content is safe, and their service is reliable is a matter between you and their providers.'**
  String get disclaimerResponsibilityContent;

  /// No description provided for @disclaimerThirdPartyTitle.
  ///
  /// In en, this message translates to:
  /// **'Third-party content'**
  String get disclaimerThirdPartyTitle;

  /// No description provided for @disclaimerThirdPartyContent.
  ///
  /// In en, this message translates to:
  /// **'Subscription links, configuration files, rule sets, scripts, external resources, and external links are all provided by third parties. The developers cannot and do not review or guarantee their legality, accuracy, security, or availability.\n\nAny data leak, financial loss, account ban, or other loss caused by third-party content is to be settled between you and the third party; the developers bear no responsibility for it.'**
  String get disclaimerThirdPartyContent;

  /// No description provided for @disclaimerWarrantyTitle.
  ///
  /// In en, this message translates to:
  /// **'No warranty'**
  String get disclaimerWarrantyTitle;

  /// No description provided for @disclaimerWarrantyContent.
  ///
  /// In en, this message translates to:
  /// **'The Software is provided \"as is\" and \"as available\", without warranty of any kind, express or implied, including but not limited to warranties of merchantability, fitness for a particular purpose, non-infringement, uninterrupted availability, freedom from errors, or freedom from security vulnerabilities.\n\nThe developers do not guarantee that the Software will meet your needs or that it will run without interruption or error.'**
  String get disclaimerWarrantyContent;

  /// No description provided for @disclaimerLiabilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Limitation of liability'**
  String get disclaimerLiabilityTitle;

  /// No description provided for @disclaimerLiabilityContent.
  ///
  /// In en, this message translates to:
  /// **'To the maximum extent permitted by applicable law, neither the developers nor any contributor shall be liable for any direct, indirect, incidental, special, punitive, or consequential damages arising from the use of or inability to use the Software, including but not limited to data loss, device damage, network failures, business interruption, lost profits, or any resulting legal dispute, even if advised of the possibility of such damages.'**
  String get disclaimerLiabilityContent;

  /// No description provided for @disclaimerPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Data collection and privacy'**
  String get disclaimerPrivacyTitle;

  /// No description provided for @disclaimerPrivacyContent.
  ///
  /// In en, this message translates to:
  /// **'The Software does not collect or upload your subscription URLs, node details, configuration content, visited websites, connection records, traffic content, or logs. This data stays on your device and the developers have no access to it.\n\nThe Software only reaches the network when you use a feature that needs it, such as fetching the subscription URL you provided when updating a profile, or contacting GitHub when checking for updates.\n\nThe Software includes no analytics or crash reporting service on any platform.'**
  String get disclaimerPrivacyContent;

  /// No description provided for @disclaimerLicenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Open-source license'**
  String get disclaimerLicenseTitle;

  /// No description provided for @disclaimerLicenseContent.
  ///
  /// In en, this message translates to:
  /// **'The Software is open source under the GPL-3.0 license. Under that license you may run, study, modify, and distribute it; when you distribute the Software or a modified version, you must provide its source code under GPL-3.0 as well and keep the original copyright notices.\n\nThird-party components in the Software, including the Clash.Meta core, follow their own licenses. The original authors are not responsible for any problem arising from versions modified or distributed by others.'**
  String get disclaimerLicenseContent;

  /// No description provided for @disclaimerChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes to this statement'**
  String get disclaimerChangesTitle;

  /// No description provided for @disclaimerChangesContent.
  ///
  /// In en, this message translates to:
  /// **'This statement may be revised in later releases; each release carries the version that applies to it.'**
  String get disclaimerChangesContent;

  /// No description provided for @disclaimerAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Relation to the open-source license'**
  String get disclaimerAcceptTitle;

  /// No description provided for @disclaimerAcceptContent.
  ///
  /// In en, this message translates to:
  /// **'This statement explains the nature, risks, and responsibilities of using the Software. It is not an additional term beyond GPL-3.0 and does not limit any right that license grants you, including to run, copy, modify, and distribute the Software. Where the two differ, GPL-3.0 prevails.'**
  String get disclaimerAcceptContent;

  /// No description provided for @disclaimerRestateTitle.
  ///
  /// In en, this message translates to:
  /// **'Restate the statement'**
  String get disclaimerRestateTitle;

  /// No description provided for @disclaimerRestateTip.
  ///
  /// In en, this message translates to:
  /// **'To confirm you understand, enter the following statement in full in the field below:'**
  String get disclaimerRestateTip;

  /// No description provided for @disclaimerRestateHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the statement above'**
  String get disclaimerRestateHint;

  /// No description provided for @disclaimerRestateMismatch.
  ///
  /// In en, this message translates to:
  /// **'Does not match the statement'**
  String get disclaimerRestateMismatch;

  /// No description provided for @disclaimerAcknowledgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm the statement'**
  String get disclaimerAcknowledgeTitle;

  /// No description provided for @disclaimerAcknowledgeTip.
  ///
  /// In en, this message translates to:
  /// **'To confirm you understand, read the following statement and check the box below:'**
  String get disclaimerAcknowledgeTip;

  /// No description provided for @disclaimerAcknowledgeLabel.
  ///
  /// In en, this message translates to:
  /// **'I have read and understand this statement'**
  String get disclaimerAcknowledgeLabel;

  /// No description provided for @agree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get agree;

  /// No description provided for @hotkeyManagement.
  ///
  /// In en, this message translates to:
  /// **'Hotkey management'**
  String get hotkeyManagement;

  /// No description provided for @hotkeyDesc.
  ///
  /// In en, this message translates to:
  /// **'Global hotkeys work even while the window is hidden. Tap an action to record its key combination.'**
  String get hotkeyDesc;

  /// No description provided for @hotkeyNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get hotkeyNotSet;

  /// No description provided for @pressKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Press a key combination'**
  String get pressKeyboard;

  /// No description provided for @hotkeyNeedsModifier.
  ///
  /// In en, this message translates to:
  /// **'Include at least one of {modifiers}'**
  String hotkeyNeedsModifier(Object modifiers);

  /// No description provided for @hotkeyConflictWith.
  ///
  /// In en, this message translates to:
  /// **'Already used by “{action}”. Saving moves it here.'**
  String hotkeyConflictWith(Object action);

  /// No description provided for @hotkeyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not registered, it may be taken by another app'**
  String get hotkeyUnavailable;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @noNetwork.
  ///
  /// In en, this message translates to:
  /// **'No network'**
  String get noNetwork;

  /// No description provided for @exportLogs.
  ///
  /// In en, this message translates to:
  /// **'Export logs'**
  String get exportLogs;

  /// No description provided for @exportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Export successful'**
  String get exportSuccess;

  /// No description provided for @iconStyle.
  ///
  /// In en, this message translates to:
  /// **'Icon style'**
  String get iconStyle;

  /// No description provided for @iconStyleFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled'**
  String get iconStyleFilled;

  /// No description provided for @iconStylePlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get iconStylePlain;

  /// No description provided for @iconStyleHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get iconStyleHidden;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @hideTimeoutProxies.
  ///
  /// In en, this message translates to:
  /// **'Hide timed-out proxies'**
  String get hideTimeoutProxies;

  /// No description provided for @stackMode.
  ///
  /// In en, this message translates to:
  /// **'Stack mode'**
  String get stackMode;

  /// No description provided for @network.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get network;

  /// No description provided for @bypassDomain.
  ///
  /// In en, this message translates to:
  /// **'Bypass domains'**
  String get bypassDomain;

  /// No description provided for @pacMode.
  ///
  /// In en, this message translates to:
  /// **'PAC mode'**
  String get pacMode;

  /// No description provided for @pacScript.
  ///
  /// In en, this message translates to:
  /// **'PAC script'**
  String get pacScript;

  /// No description provided for @bypassDomainDesc.
  ///
  /// In en, this message translates to:
  /// **'Bypass domains apply only while the system proxy is on.'**
  String get bypassDomainDesc;

  /// No description provided for @bypassLocalWindowsOnly.
  ///
  /// In en, this message translates to:
  /// **'Windows only: host names without a dot'**
  String get bypassLocalWindowsOnly;

  /// No description provided for @resetTip.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reset?'**
  String get resetTip;

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get noData;

  /// No description provided for @fontFamily.
  ///
  /// In en, this message translates to:
  /// **'Font family'**
  String get fontFamily;

  /// No description provided for @installedFonts.
  ///
  /// In en, this message translates to:
  /// **'Installed fonts'**
  String get installedFonts;

  /// No description provided for @toggle.
  ///
  /// In en, this message translates to:
  /// **'Toggle'**
  String get toggle;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @routeAddress.
  ///
  /// In en, this message translates to:
  /// **'Route addresses'**
  String get routeAddress;

  /// No description provided for @interfaceNameMode.
  ///
  /// In en, this message translates to:
  /// **'Outbound interface'**
  String get interfaceNameMode;

  /// No description provided for @interfaceNameModeClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get interfaceNameModeClear;

  /// No description provided for @interfaceNameModeFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow config'**
  String get interfaceNameModeFollow;

  /// No description provided for @interfaceNameModeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get interfaceNameModeCustom;

  /// No description provided for @interfaceName.
  ///
  /// In en, this message translates to:
  /// **'Interface name'**
  String get interfaceName;

  /// No description provided for @copyEnvVar.
  ///
  /// In en, this message translates to:
  /// **'Copy environment variables'**
  String get copyEnvVar;

  /// No description provided for @memoryInfo.
  ///
  /// In en, this message translates to:
  /// **'Memory info'**
  String get memoryInfo;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @releaseMemory.
  ///
  /// In en, this message translates to:
  /// **'Release memory'**
  String get releaseMemory;

  /// No description provided for @memoryCoreHeapInuse.
  ///
  /// In en, this message translates to:
  /// **'Heap in use'**
  String get memoryCoreHeapInuse;

  /// No description provided for @memoryCoreHeapIdle.
  ///
  /// In en, this message translates to:
  /// **'Heap idle'**
  String get memoryCoreHeapIdle;

  /// No description provided for @memoryCoreStack.
  ///
  /// In en, this message translates to:
  /// **'Goroutine stacks'**
  String get memoryCoreStack;

  /// No description provided for @memoryCoreRuntime.
  ///
  /// In en, this message translates to:
  /// **'Runtime overhead'**
  String get memoryCoreRuntime;

  /// No description provided for @memoryCoreNotRunning.
  ///
  /// In en, this message translates to:
  /// **'Core is not running'**
  String get memoryCoreNotRunning;

  /// No description provided for @memoryAppResident.
  ///
  /// In en, this message translates to:
  /// **'Resident memory'**
  String get memoryAppResident;

  /// No description provided for @memoryAppShared.
  ///
  /// In en, this message translates to:
  /// **'App & shared'**
  String get memoryAppShared;

  /// No description provided for @memoryEstimateDesc.
  ///
  /// In en, this message translates to:
  /// **'Estimated from process resident memory; it may differ from what the system reports.'**
  String get memoryEstimateDesc;

  /// No description provided for @memoryEstimateSharedDesc.
  ///
  /// In en, this message translates to:
  /// **'The Core runs inside the app process. Its share is estimated from runtime stats, and the rest counts as app and shared memory.'**
  String get memoryEstimateSharedDesc;

  /// No description provided for @memoryReleased.
  ///
  /// In en, this message translates to:
  /// **'Memory released'**
  String get memoryReleased;

  /// No description provided for @memoryReleasedSize.
  ///
  /// In en, this message translates to:
  /// **'Released {size}'**
  String memoryReleasedSize(Object size);

  /// No description provided for @releaseMemoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to release memory'**
  String get releaseMemoryFailed;

  /// No description provided for @dialog.
  ///
  /// In en, this message translates to:
  /// **'Dialog'**
  String get dialog;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @fileIsUpdate.
  ///
  /// In en, this message translates to:
  /// **'The file has been modified. Save the changes?'**
  String get fileIsUpdate;

  /// No description provided for @profileHasUpdate.
  ///
  /// In en, this message translates to:
  /// **'The profile has been modified. Turn off auto update?'**
  String get profileHasUpdate;

  /// No description provided for @hasCacheChange.
  ///
  /// In en, this message translates to:
  /// **'Cache the changes?'**
  String get hasCacheChange;

  /// No description provided for @copySuccess.
  ///
  /// In en, this message translates to:
  /// **'Copied successfully'**
  String get copySuccess;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @exportFile.
  ///
  /// In en, this message translates to:
  /// **'Export file'**
  String get exportFile;

  /// No description provided for @cacheCorrupt.
  ///
  /// In en, this message translates to:
  /// **'The cache is corrupted. Clear it?'**
  String get cacheCorrupt;

  /// No description provided for @detectionTip.
  ///
  /// In en, this message translates to:
  /// **'Relies on a third-party API; for reference only'**
  String get detectionTip;

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @redo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// No description provided for @lineWrap.
  ///
  /// In en, this message translates to:
  /// **'Word wrap'**
  String get lineWrap;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @advancedConfig.
  ///
  /// In en, this message translates to:
  /// **'Advanced configuration'**
  String get advancedConfig;

  /// No description provided for @addRule.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get addRule;

  /// No description provided for @content.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get content;

  /// No description provided for @ruleTarget.
  ///
  /// In en, this message translates to:
  /// **'Rule target'**
  String get ruleTarget;

  /// No description provided for @exitDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get exitDefault;

  /// No description provided for @customExit.
  ///
  /// In en, this message translates to:
  /// **'Custom exit'**
  String get customExit;

  /// No description provided for @inputExitName.
  ///
  /// In en, this message translates to:
  /// **'Enter the exit name'**
  String get inputExitName;

  /// No description provided for @scriptFailed.
  ///
  /// In en, this message translates to:
  /// **'The script failed'**
  String get scriptFailed;

  /// No description provided for @sourceIp.
  ///
  /// In en, this message translates to:
  /// **'Source IP'**
  String get sourceIp;

  /// No description provided for @noResolve.
  ///
  /// In en, this message translates to:
  /// **'Don\'t resolve IP'**
  String get noResolve;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save the changes?'**
  String get saveChanges;

  /// No description provided for @applyNow.
  ///
  /// In en, this message translates to:
  /// **'Apply now'**
  String get applyNow;

  /// No description provided for @applied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get applied;

  /// No description provided for @cannotSave.
  ///
  /// In en, this message translates to:
  /// **'Can\'t save'**
  String get cannotSave;

  /// No description provided for @navigationBarStyle.
  ///
  /// In en, this message translates to:
  /// **'Bottom bar'**
  String get navigationBarStyle;

  /// No description provided for @floating.
  ///
  /// In en, this message translates to:
  /// **'Floating'**
  String get floating;

  /// No description provided for @docked.
  ///
  /// In en, this message translates to:
  /// **'Docked'**
  String get docked;

  /// No description provided for @slide.
  ///
  /// In en, this message translates to:
  /// **'Slide'**
  String get slide;

  /// No description provided for @fade.
  ///
  /// In en, this message translates to:
  /// **'Fade'**
  String get fade;

  /// No description provided for @pureBlack.
  ///
  /// In en, this message translates to:
  /// **'Pure black'**
  String get pureBlack;

  /// No description provided for @customColor.
  ///
  /// In en, this message translates to:
  /// **'Custom color'**
  String get customColor;

  /// No description provided for @colorStyle.
  ///
  /// In en, this message translates to:
  /// **'Color style'**
  String get colorStyle;

  /// No description provided for @grid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get grid;

  /// No description provided for @spectrum.
  ///
  /// In en, this message translates to:
  /// **'Spectrum'**
  String get spectrum;

  /// No description provided for @sliders.
  ///
  /// In en, this message translates to:
  /// **'Sliders'**
  String get sliders;

  /// No description provided for @hue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get hue;

  /// No description provided for @saturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get saturation;

  /// No description provided for @brightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get brightness;

  /// No description provided for @hex.
  ///
  /// In en, this message translates to:
  /// **'Hex'**
  String get hex;

  /// No description provided for @monochromeScheme.
  ///
  /// In en, this message translates to:
  /// **'Monochrome'**
  String get monochromeScheme;

  /// No description provided for @vividStyle.
  ///
  /// In en, this message translates to:
  /// **'Vivid'**
  String get vividStyle;

  /// No description provided for @tintedStyle.
  ///
  /// In en, this message translates to:
  /// **'Tinted'**
  String get tintedStyle;

  /// No description provided for @softStyle.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get softStyle;

  /// No description provided for @developerMode.
  ///
  /// In en, this message translates to:
  /// **'Developer mode'**
  String get developerMode;

  /// No description provided for @developerModeEnableTip.
  ///
  /// In en, this message translates to:
  /// **'Developer mode is enabled.'**
  String get developerModeEnableTip;

  /// No description provided for @messageTest.
  ///
  /// In en, this message translates to:
  /// **'Message test'**
  String get messageTest;

  /// No description provided for @messageTestTip.
  ///
  /// In en, this message translates to:
  /// **'This is a message.'**
  String get messageTestTip;

  /// No description provided for @crashTest.
  ///
  /// In en, this message translates to:
  /// **'Crash test'**
  String get crashTest;

  /// No description provided for @crashDetected.
  ///
  /// In en, this message translates to:
  /// **'Crash detected'**
  String get crashDetected;

  /// No description provided for @crashDetectedTip.
  ///
  /// In en, this message translates to:
  /// **'The app failed to finish launching twice in a row. To break the loop, the profile {name} has been deselected and automatic setup was skipped. You can select it again at any time.'**
  String crashDetectedTip(Object name);

  /// No description provided for @launchInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Launch did not finish'**
  String get launchInterrupted;

  /// No description provided for @launchInterruptedTip.
  ///
  /// In en, this message translates to:
  /// **'The app exited unexpectedly while it was starting up last time. Automatic setup was skipped for this launch; you can start it manually to retry.'**
  String get launchInterruptedTip;

  /// No description provided for @clearData.
  ///
  /// In en, this message translates to:
  /// **'Clear data'**
  String get clearData;

  /// No description provided for @textScale.
  ///
  /// In en, this message translates to:
  /// **'Text scaling'**
  String get textScale;

  /// No description provided for @textScalePreview.
  ///
  /// In en, this message translates to:
  /// **'Text in the app will look like this'**
  String get textScalePreview;

  /// No description provided for @followSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get followSystem;

  /// No description provided for @internet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get internet;

  /// No description provided for @systemApp.
  ///
  /// In en, this message translates to:
  /// **'System apps'**
  String get systemApp;

  /// No description provided for @noNetworkApp.
  ///
  /// In en, this message translates to:
  /// **'No-network apps'**
  String get noNetworkApp;

  /// No description provided for @restoreStrategy.
  ///
  /// In en, this message translates to:
  /// **'Restore strategy'**
  String get restoreStrategy;

  /// No description provided for @restoreStrategyOverride.
  ///
  /// In en, this message translates to:
  /// **'Override'**
  String get restoreStrategyOverride;

  /// No description provided for @restoreStrategyCompatible.
  ///
  /// In en, this message translates to:
  /// **'Compatible'**
  String get restoreStrategyCompatible;

  /// No description provided for @logsTest.
  ///
  /// In en, this message translates to:
  /// **'Logs test'**
  String get logsTest;

  /// No description provided for @emptyTip.
  ///
  /// In en, this message translates to:
  /// **'{label} cannot be empty'**
  String emptyTip(Object label);

  /// No description provided for @urlTip.
  ///
  /// In en, this message translates to:
  /// **'{label} must be a URL'**
  String urlTip(Object label);

  /// No description provided for @invalidLinkTip.
  ///
  /// In en, this message translates to:
  /// **'Not a subscription link or a proxy share link'**
  String get invalidLinkTip;

  /// No description provided for @numberTip.
  ///
  /// In en, this message translates to:
  /// **'{label} must be a number'**
  String numberTip(Object label);

  /// No description provided for @numberRangeTip.
  ///
  /// In en, this message translates to:
  /// **'{label} must be between {min} and {max}'**
  String numberRangeTip(Object label, Object min, Object max);

  /// No description provided for @interval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get interval;

  /// No description provided for @existsTip.
  ///
  /// In en, this message translates to:
  /// **'{label} already exists'**
  String existsTip(Object label);

  /// No description provided for @maxLengthTip.
  ///
  /// In en, this message translates to:
  /// **'{label} must be at most {max} characters'**
  String maxLengthTip(Object label, Object max);

  /// No description provided for @singleImport.
  ///
  /// In en, this message translates to:
  /// **'Single import'**
  String get singleImport;

  /// No description provided for @batchImport.
  ///
  /// In en, this message translates to:
  /// **'Batch import'**
  String get batchImport;

  /// No description provided for @batchUrlInputTip.
  ///
  /// In en, this message translates to:
  /// **'One URL per line'**
  String get batchUrlInputTip;

  /// No description provided for @batchLinkInputTip.
  ///
  /// In en, this message translates to:
  /// **'One link per line'**
  String get batchLinkInputTip;

  /// No description provided for @batchPreviewTip.
  ///
  /// In en, this message translates to:
  /// **'{count} to add, {skipped} skipped as existing'**
  String batchPreviewTip(Object count, Object skipped);

  /// No description provided for @lineIssueTip.
  ///
  /// In en, this message translates to:
  /// **'Line {line}: {message}'**
  String lineIssueTip(Object line, Object message);

  /// No description provided for @singleValueTip.
  ///
  /// In en, this message translates to:
  /// **'{label} must be a single item'**
  String singleValueTip(Object label);

  /// No description provided for @deleteTip.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this {label}?'**
  String deleteTip(Object label);

  /// No description provided for @deleteMultipTip.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete the selected {label}?'**
  String deleteMultipTip(Object label);

  /// No description provided for @nullTip.
  ///
  /// In en, this message translates to:
  /// **'No {label} yet'**
  String nullTip(Object label);

  /// No description provided for @script.
  ///
  /// In en, this message translates to:
  /// **'Script'**
  String get script;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @unnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed'**
  String get unnamed;

  /// No description provided for @pleaseEnterScriptName.
  ///
  /// In en, this message translates to:
  /// **'Please enter a script name'**
  String get pleaseEnterScriptName;

  /// No description provided for @mixedPort.
  ///
  /// In en, this message translates to:
  /// **'Mixed port'**
  String get mixedPort;

  /// No description provided for @socksPort.
  ///
  /// In en, this message translates to:
  /// **'SOCKS port'**
  String get socksPort;

  /// No description provided for @redirPort.
  ///
  /// In en, this message translates to:
  /// **'Redir port'**
  String get redirPort;

  /// No description provided for @tproxyPort.
  ///
  /// In en, this message translates to:
  /// **'TProxy port'**
  String get tproxyPort;

  /// No description provided for @portTip.
  ///
  /// In en, this message translates to:
  /// **'{label} must be between 1024 and 49151'**
  String portTip(Object label);

  /// No description provided for @portConflictTip.
  ///
  /// In en, this message translates to:
  /// **'Please enter a different port'**
  String get portConflictTip;

  /// No description provided for @import.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get import;

  /// No description provided for @importFile.
  ///
  /// In en, this message translates to:
  /// **'Import from file'**
  String get importFile;

  /// No description provided for @importUrl.
  ///
  /// In en, this message translates to:
  /// **'Import from URL'**
  String get importUrl;

  /// No description provided for @startFromScratch.
  ///
  /// In en, this message translates to:
  /// **'Start from scratch'**
  String get startFromScratch;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'{label} details'**
  String details(Object label);

  /// No description provided for @creationTime.
  ///
  /// In en, this message translates to:
  /// **'Creation time'**
  String get creationTime;

  /// No description provided for @process.
  ///
  /// In en, this message translates to:
  /// **'Process'**
  String get process;

  /// No description provided for @host.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get host;

  /// No description provided for @destination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destination;

  /// No description provided for @destinationGeoIP.
  ///
  /// In en, this message translates to:
  /// **'Destination GeoIP'**
  String get destinationGeoIP;

  /// No description provided for @destinationIPASN.
  ///
  /// In en, this message translates to:
  /// **'Destination IP ASN'**
  String get destinationIPASN;

  /// No description provided for @specialProxy.
  ///
  /// In en, this message translates to:
  /// **'Special proxy'**
  String get specialProxy;

  /// No description provided for @specialRules.
  ///
  /// In en, this message translates to:
  /// **'Special rules'**
  String get specialRules;

  /// No description provided for @remoteDestination.
  ///
  /// In en, this message translates to:
  /// **'Remote destination'**
  String get remoteDestination;

  /// No description provided for @networkType.
  ///
  /// In en, this message translates to:
  /// **'Network type'**
  String get networkType;

  /// No description provided for @proxyChains.
  ///
  /// In en, this message translates to:
  /// **'Proxy chain'**
  String get proxyChains;

  /// No description provided for @log.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get log;

  /// No description provided for @connection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connection;

  /// No description provided for @request.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get request;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @disconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get disconnected;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connecting;

  /// No description provided for @restartCoreTip.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to restart the core?'**
  String get restartCoreTip;

  /// No description provided for @forceRestartCoreTip.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to force restart the core?'**
  String get forceRestartCoreTip;

  /// No description provided for @dnsHijacking.
  ///
  /// In en, this message translates to:
  /// **'DNS hijacking'**
  String get dnsHijacking;

  /// No description provided for @coreStatus.
  ///
  /// In en, this message translates to:
  /// **'Core status'**
  String get coreStatus;

  /// No description provided for @appendSystemDns.
  ///
  /// In en, this message translates to:
  /// **'Append system DNS'**
  String get appendSystemDns;

  /// No description provided for @editRule.
  ///
  /// In en, this message translates to:
  /// **'Edit rule'**
  String get editRule;

  /// No description provided for @addedRules.
  ///
  /// In en, this message translates to:
  /// **'Added rules'**
  String get addedRules;

  /// No description provided for @addedRulesAfterScript.
  ///
  /// In en, this message translates to:
  /// **'Inserted after the script runs, ahead of the profile\'s rules'**
  String get addedRulesAfterScript;

  /// No description provided for @controlGlobalAddedRules.
  ///
  /// In en, this message translates to:
  /// **'Control global added rules'**
  String get controlGlobalAddedRules;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickActions;

  /// No description provided for @rulePresetBlockQuic.
  ///
  /// In en, this message translates to:
  /// **'Block QUIC'**
  String get rulePresetBlockQuic;

  /// No description provided for @rulePresetBlockStun.
  ///
  /// In en, this message translates to:
  /// **'Block STUN'**
  String get rulePresetBlockStun;

  /// No description provided for @rulePresetBlockDot.
  ///
  /// In en, this message translates to:
  /// **'Block DNS over TLS'**
  String get rulePresetBlockDot;

  /// No description provided for @rulePresetBlockLoopback.
  ///
  /// In en, this message translates to:
  /// **'Block proxy loopback'**
  String get rulePresetBlockLoopback;

  /// No description provided for @rulePresetSystemServicesDirect.
  ///
  /// In en, this message translates to:
  /// **'Apple and Microsoft direct'**
  String get rulePresetSystemServicesDirect;

  /// No description provided for @rulePresetBittorrentDirect.
  ///
  /// In en, this message translates to:
  /// **'BitTorrent direct'**
  String get rulePresetBittorrentDirect;

  /// No description provided for @rulePresetLanDirect.
  ///
  /// In en, this message translates to:
  /// **'LAN direct'**
  String get rulePresetLanDirect;

  /// No description provided for @extendScript.
  ///
  /// In en, this message translates to:
  /// **'Extend script'**
  String get extendScript;

  /// No description provided for @goToConfigureScript.
  ///
  /// In en, this message translates to:
  /// **'Go to script configuration'**
  String get goToConfigureScript;

  /// No description provided for @goToConfigureAddedRules.
  ///
  /// In en, this message translates to:
  /// **'Go to added rules configuration'**
  String get goToConfigureAddedRules;

  /// No description provided for @editGlobalRules.
  ///
  /// In en, this message translates to:
  /// **'Edit global rules'**
  String get editGlobalRules;

  /// No description provided for @confirmForceCrashCore.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to force crash the core?'**
  String get confirmForceCrashCore;

  /// No description provided for @confirmClearAllData.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear all data?'**
  String get confirmClearAllData;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @yearsAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year ago} other{{count} years ago}}'**
  String yearsAgo(num count);

  /// No description provided for @monthsAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month ago} other{{count} months ago}}'**
  String monthsAgo(num count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String daysAgo(num count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String hoursAgo(num count);

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String minutesAgo(num count);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @yearsAgoShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count}y ago}}'**
  String yearsAgoShort(num count);

  /// No description provided for @monthsAgoShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count}mo ago}}'**
  String monthsAgoShort(num count);

  /// No description provided for @daysAgoShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count}d ago}}'**
  String daysAgoShort(num count);

  /// No description provided for @hoursAgoShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count}h ago}}'**
  String hoursAgoShort(num count);

  /// No description provided for @minutesAgoShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count}m ago}}'**
  String minutesAgoShort(num count);

  /// No description provided for @noLongerRemind.
  ///
  /// In en, this message translates to:
  /// **'Don\'t remind me again'**
  String get noLongerRemind;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @vpnConfigChangeDetected.
  ///
  /// In en, this message translates to:
  /// **'VPN settings changed. Tap to restart'**
  String get vpnConfigChangeDetected;

  /// No description provided for @restart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// No description provided for @speedStatistics.
  ///
  /// In en, this message translates to:
  /// **'Speed statistics'**
  String get speedStatistics;

  /// No description provided for @resetPageChangesTip.
  ///
  /// In en, this message translates to:
  /// **'This page has changes. Are you sure you want to reset?'**
  String get resetPageChangesTip;

  /// No description provided for @customProfile.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customProfile;

  /// No description provided for @customResources.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customResources;

  /// No description provided for @unknownNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Unknown network error'**
  String get unknownNetworkError;

  /// No description provided for @backupFromNewerVersion.
  ///
  /// In en, this message translates to:
  /// **'This backup comes from a newer version of the app. Update the app before restoring it'**
  String get backupFromNewerVersion;

  /// No description provided for @networkTimeoutError.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Check your network or proxy, then try again'**
  String get networkTimeoutError;

  /// No description provided for @networkHostLookupError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t resolve the server address. Check that the URL is correct and DNS is working'**
  String get networkHostLookupError;

  /// No description provided for @monochromeIcon.
  ///
  /// In en, this message translates to:
  /// **'Monochrome icon'**
  String get monochromeIcon;

  /// No description provided for @networkConnectionError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect to the server. Check your network connection or proxy settings'**
  String get networkConnectionError;

  /// No description provided for @networkTlsError.
  ///
  /// In en, this message translates to:
  /// **'Secure connection failed. The server\'s certificate may be invalid, or the connection is being intercepted'**
  String get networkTlsError;

  /// No description provided for @networkCancelledError.
  ///
  /// In en, this message translates to:
  /// **'The request was cancelled'**
  String get networkCancelledError;

  /// No description provided for @networkAccessDeniedError.
  ///
  /// In en, this message translates to:
  /// **'The server denied access (HTTP {code}). The link may have expired, or the credentials are wrong'**
  String networkAccessDeniedError(Object code);

  /// No description provided for @networkNotFoundError.
  ///
  /// In en, this message translates to:
  /// **'Nothing was found at this address (HTTP {code}). Check that the URL is correct'**
  String networkNotFoundError(Object code);

  /// No description provided for @networkRateLimitedError.
  ///
  /// In en, this message translates to:
  /// **'Too many requests (HTTP 429). Wait a moment and try again'**
  String get networkRateLimitedError;

  /// No description provided for @networkServerError.
  ///
  /// In en, this message translates to:
  /// **'The server ran into a problem (HTTP {code}). Try again later'**
  String networkServerError(Object code);

  /// No description provided for @networkBadResponseError.
  ///
  /// In en, this message translates to:
  /// **'The server rejected the request (HTTP {code})'**
  String networkBadResponseError(Object code);

  /// No description provided for @networkRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Network request failed: {detail}'**
  String networkRequestFailed(Object detail);

  /// No description provided for @invalidBackupFile.
  ///
  /// In en, this message translates to:
  /// **'Invalid backup file'**
  String get invalidBackupFile;

  /// No description provided for @pruneCache.
  ///
  /// In en, this message translates to:
  /// **'Prune cache'**
  String get pruneCache;

  /// No description provided for @backupAndRestore.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backupAndRestore;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Restore successful'**
  String get restoreSuccess;

  /// No description provided for @restoreOnlyConfig.
  ///
  /// In en, this message translates to:
  /// **'Restore profiles only'**
  String get restoreOnlyConfig;

  /// No description provided for @restoreAllData.
  ///
  /// In en, this message translates to:
  /// **'Restore all data'**
  String get restoreAllData;

  /// No description provided for @addProfile.
  ///
  /// In en, this message translates to:
  /// **'Add profile'**
  String get addProfile;

  /// No description provided for @delayTest.
  ///
  /// In en, this message translates to:
  /// **'Delay test'**
  String get delayTest;

  /// No description provided for @proxyGroupEmpty.
  ///
  /// In en, this message translates to:
  /// **'Proxy group is empty'**
  String get proxyGroupEmpty;

  /// No description provided for @confirmExitWindow.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to exit the current window?'**
  String get confirmExitWindow;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @maxFailedTimes.
  ///
  /// In en, this message translates to:
  /// **'Max failures'**
  String get maxFailedTimes;

  /// No description provided for @testInterval.
  ///
  /// In en, this message translates to:
  /// **'Test interval'**
  String get testInterval;

  /// No description provided for @excludeFilter.
  ///
  /// In en, this message translates to:
  /// **'Exclude filter'**
  String get excludeFilter;

  /// No description provided for @expectedStatus.
  ///
  /// In en, this message translates to:
  /// **'Expected status'**
  String get expectedStatus;

  /// No description provided for @strategy.
  ///
  /// In en, this message translates to:
  /// **'Strategy'**
  String get strategy;

  /// No description provided for @tolerance.
  ///
  /// In en, this message translates to:
  /// **'Tolerance'**
  String get tolerance;

  /// No description provided for @inputProxyGroupName.
  ///
  /// In en, this message translates to:
  /// **'Enter the proxy group name'**
  String get inputProxyGroupName;

  /// No description provided for @helperCorruptTip.
  ///
  /// In en, this message translates to:
  /// **'Helper service unavailable; TUN mode cannot be enabled. Reinstall BestHubs to restore it.'**
  String get helperCorruptTip;

  /// No description provided for @tunAuthorizationFailed.
  ///
  /// In en, this message translates to:
  /// **'TUN could not be authorized, so it was turned off.'**
  String get tunAuthorizationFailed;

  /// No description provided for @sudoPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your password for sudo'**
  String get sudoPasswordTitle;

  /// No description provided for @coreBlockedByPolicyTip.
  ///
  /// In en, this message translates to:
  /// **'Windows refused to run BestHubsCore.exe (error {code}). An app control policy such as Smart App Control or AppLocker blocks unsigned programs; allow BestHubs in that policy or turn it off, then try again.'**
  String coreBlockedByPolicyTip(Object code);

  /// No description provided for @coreBlockedBySmartAppControlTip.
  ///
  /// In en, this message translates to:
  /// **'Windows Smart App Control blocked BestHubsCore.exe because it is not signed. Open Windows Security → App & browser control → Smart App Control settings, choose Off, then start BestHubs again. Smart App Control cannot be turned back on without reinstalling Windows.'**
  String get coreBlockedBySmartAppControlTip;

  /// No description provided for @hideFromList.
  ///
  /// In en, this message translates to:
  /// **'Hide from list'**
  String get hideFromList;

  /// No description provided for @testWhenUsed.
  ///
  /// In en, this message translates to:
  /// **'Test when used'**
  String get testWhenUsed;

  /// No description provided for @disableUDP.
  ///
  /// In en, this message translates to:
  /// **'Disable UDP'**
  String get disableUDP;

  /// No description provided for @confirmDeleteProxyGroup.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this proxy group?'**
  String get confirmDeleteProxyGroup;

  /// No description provided for @ruleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Rule is empty'**
  String get ruleEmpty;

  /// No description provided for @inputRuleContent.
  ///
  /// In en, this message translates to:
  /// **'Enter the rule content'**
  String get inputRuleContent;

  /// No description provided for @ruleSet.
  ///
  /// In en, this message translates to:
  /// **'Rule set'**
  String get ruleSet;

  /// No description provided for @selectRuleSet.
  ///
  /// In en, this message translates to:
  /// **'Please select a rule set'**
  String get selectRuleSet;

  /// No description provided for @splitStrategy.
  ///
  /// In en, this message translates to:
  /// **'Split strategy'**
  String get splitStrategy;

  /// No description provided for @selectSplitStrategy.
  ///
  /// In en, this message translates to:
  /// **'Please select a split strategy'**
  String get selectSplitStrategy;

  /// No description provided for @noResolveHostname.
  ///
  /// In en, this message translates to:
  /// **'Don\'t resolve hostname'**
  String get noResolveHostname;

  /// No description provided for @matchSourceIp.
  ///
  /// In en, this message translates to:
  /// **'Match source IP'**
  String get matchSourceIp;

  /// No description provided for @basicInfo.
  ///
  /// In en, this message translates to:
  /// **'Basic info'**
  String get basicInfo;

  /// No description provided for @additionalParameters.
  ///
  /// In en, this message translates to:
  /// **'Additional parameters'**
  String get additionalParameters;

  /// No description provided for @proxyType.
  ///
  /// In en, this message translates to:
  /// **'Proxy type'**
  String get proxyType;

  /// No description provided for @basicStrategy.
  ///
  /// In en, this message translates to:
  /// **'Basic strategies'**
  String get basicStrategy;

  /// No description provided for @editProxy.
  ///
  /// In en, this message translates to:
  /// **'Edit proxy'**
  String get editProxy;

  /// No description provided for @addNodes.
  ///
  /// In en, this message translates to:
  /// **'Add nodes'**
  String get addNodes;

  /// No description provided for @addProxyGroup.
  ///
  /// In en, this message translates to:
  /// **'Add proxy group'**
  String get addProxyGroup;

  /// No description provided for @editProxyGroup.
  ///
  /// In en, this message translates to:
  /// **'Edit proxy group'**
  String get editProxyGroup;

  /// No description provided for @iconUrl.
  ///
  /// In en, this message translates to:
  /// **'Icon URL'**
  String get iconUrl;

  /// No description provided for @iconRecords.
  ///
  /// In en, this message translates to:
  /// **'Icon records'**
  String get iconRecords;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @ruleActionDomainDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the full domain'**
  String get ruleActionDomainDesc;

  /// No description provided for @ruleActionDomainSuffixDesc.
  ///
  /// In en, this message translates to:
  /// **'Match a domain suffix'**
  String get ruleActionDomainSuffixDesc;

  /// No description provided for @ruleActionDomainKeywordDesc.
  ///
  /// In en, this message translates to:
  /// **'Match a domain keyword'**
  String get ruleActionDomainKeywordDesc;

  /// No description provided for @ruleActionDomainRegexDesc.
  ///
  /// In en, this message translates to:
  /// **'Match a domain regex'**
  String get ruleActionDomainRegexDesc;

  /// No description provided for @ruleActionDomainWildcardDesc.
  ///
  /// In en, this message translates to:
  /// **'Wildcard match; only * and ? are supported'**
  String get ruleActionDomainWildcardDesc;

  /// No description provided for @ruleActionGeositeDesc.
  ///
  /// In en, this message translates to:
  /// **'Match domains in Geosite'**
  String get ruleActionGeositeDesc;

  /// No description provided for @ruleActionIpCidrDesc.
  ///
  /// In en, this message translates to:
  /// **'Match an IP address range'**
  String get ruleActionIpCidrDesc;

  /// No description provided for @ruleActionIpCidr6Desc.
  ///
  /// In en, this message translates to:
  /// **'Match an IP address range; IP-CIDR6 is just an alias'**
  String get ruleActionIpCidr6Desc;

  /// No description provided for @ruleActionIpSuffixDesc.
  ///
  /// In en, this message translates to:
  /// **'Match an IP suffix range'**
  String get ruleActionIpSuffixDesc;

  /// No description provided for @ruleActionIpAsnDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the IP\'s ASN'**
  String get ruleActionIpAsnDesc;

  /// No description provided for @ruleActionGeoipDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the IP\'s country code'**
  String get ruleActionGeoipDesc;

  /// No description provided for @ruleActionSrcGeoipDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the source IP\'s country code'**
  String get ruleActionSrcGeoipDesc;

  /// No description provided for @ruleActionSrcIpAsnDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the source IP\'s ASN'**
  String get ruleActionSrcIpAsnDesc;

  /// No description provided for @ruleActionSrcIpCidrDesc.
  ///
  /// In en, this message translates to:
  /// **'Match a source IP address range'**
  String get ruleActionSrcIpCidrDesc;

  /// No description provided for @ruleActionSrcIpSuffixDesc.
  ///
  /// In en, this message translates to:
  /// **'Match a source IP suffix range'**
  String get ruleActionSrcIpSuffixDesc;

  /// No description provided for @ruleActionDstPortDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the destination port range'**
  String get ruleActionDstPortDesc;

  /// No description provided for @ruleActionSrcPortDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the source port range'**
  String get ruleActionSrcPortDesc;

  /// No description provided for @ruleActionInPortDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the inbound port'**
  String get ruleActionInPortDesc;

  /// No description provided for @ruleActionInTypeDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the inbound type'**
  String get ruleActionInTypeDesc;

  /// No description provided for @ruleActionInUserDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the inbound username; separate multiple usernames with /'**
  String get ruleActionInUserDesc;

  /// No description provided for @ruleActionInNameDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the inbound name'**
  String get ruleActionInNameDesc;

  /// No description provided for @ruleActionRematchNameDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the rematch name; separate multiple names with /'**
  String get ruleActionRematchNameDesc;

  /// No description provided for @ruleActionProcessPathDesc.
  ///
  /// In en, this message translates to:
  /// **'Match by the full process path'**
  String get ruleActionProcessPathDesc;

  /// No description provided for @ruleActionProcessPathRegexDesc.
  ///
  /// In en, this message translates to:
  /// **'Match by process path regex'**
  String get ruleActionProcessPathRegexDesc;

  /// No description provided for @ruleActionProcessPathWildcardDesc.
  ///
  /// In en, this message translates to:
  /// **'Match by process path wildcard; only * and ? are supported'**
  String get ruleActionProcessPathWildcardDesc;

  /// No description provided for @ruleActionProcessNameDesc.
  ///
  /// In en, this message translates to:
  /// **'Match by process name; matches the package name on Android'**
  String get ruleActionProcessNameDesc;

  /// No description provided for @ruleActionProcessNameRegexDesc.
  ///
  /// In en, this message translates to:
  /// **'Match by process name regex; matches the package name on Android'**
  String get ruleActionProcessNameRegexDesc;

  /// No description provided for @ruleActionProcessNameWildcardDesc.
  ///
  /// In en, this message translates to:
  /// **'Match by process name wildcard; only * and ? are supported'**
  String get ruleActionProcessNameWildcardDesc;

  /// No description provided for @ruleActionUidDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the Linux user ID'**
  String get ruleActionUidDesc;

  /// No description provided for @ruleActionNetworkDesc.
  ///
  /// In en, this message translates to:
  /// **'Match TCP or UDP'**
  String get ruleActionNetworkDesc;

  /// No description provided for @ruleActionDscpDesc.
  ///
  /// In en, this message translates to:
  /// **'Match the DSCP mark (tproxy UDP inbound only)'**
  String get ruleActionDscpDesc;

  /// No description provided for @ruleActionRuleSetDesc.
  ///
  /// In en, this message translates to:
  /// **'Reference a rule set; requires rule-providers'**
  String get ruleActionRuleSetDesc;

  /// No description provided for @ruleActionAndDesc.
  ///
  /// In en, this message translates to:
  /// **'Logical rule AND'**
  String get ruleActionAndDesc;

  /// No description provided for @ruleActionOrDesc.
  ///
  /// In en, this message translates to:
  /// **'Logical rule OR'**
  String get ruleActionOrDesc;

  /// No description provided for @ruleActionNotDesc.
  ///
  /// In en, this message translates to:
  /// **'Logical rule NOT'**
  String get ruleActionNotDesc;

  /// No description provided for @ruleActionSubRuleDesc.
  ///
  /// In en, this message translates to:
  /// **'Match into a sub-rule; mind the parentheses'**
  String get ruleActionSubRuleDesc;

  /// No description provided for @ruleActionMatchDesc.
  ///
  /// In en, this message translates to:
  /// **'Match all requests, no conditions needed'**
  String get ruleActionMatchDesc;

  /// No description provided for @contentNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Content cannot be empty'**
  String get contentNotEmpty;

  /// No description provided for @splitStrategyNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Split strategy cannot be empty'**
  String get splitStrategyNotEmpty;

  /// No description provided for @timeout.
  ///
  /// In en, this message translates to:
  /// **'Timeout'**
  String get timeout;

  /// No description provided for @delayFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get delayFailed;

  /// No description provided for @invalidSubRule.
  ///
  /// In en, this message translates to:
  /// **'{subRule} is an invalid SUB_RULE'**
  String invalidSubRule(Object subRule);

  /// No description provided for @invalidPolicy.
  ///
  /// In en, this message translates to:
  /// **'{target} is an invalid policy'**
  String invalidPolicy(Object target);

  /// No description provided for @invalidProxyProvider.
  ///
  /// In en, this message translates to:
  /// **'{providerName} is an invalid proxy provider'**
  String invalidProxyProvider(Object providerName);

  /// No description provided for @invalidRuleSet.
  ///
  /// In en, this message translates to:
  /// **'{ruleSet} is an invalid rule set'**
  String invalidRuleSet(Object ruleSet);

  /// No description provided for @invalidNetworkContent.
  ///
  /// In en, this message translates to:
  /// **'Only tcp or udp is supported'**
  String get invalidNetworkContent;

  /// No description provided for @invalidRangeContent.
  ///
  /// In en, this message translates to:
  /// **'Enter numbers or ranges such as 80 or 8000-9000, separated by /'**
  String get invalidRangeContent;

  /// No description provided for @invalidDscpContent.
  ///
  /// In en, this message translates to:
  /// **'A DSCP mark cannot exceed 63'**
  String get invalidDscpContent;

  /// No description provided for @invalidCidrContent.
  ///
  /// In en, this message translates to:
  /// **'Enter an IP range in CIDR form such as 192.168.0.0/16'**
  String get invalidCidrContent;

  /// No description provided for @invalidPortRangeContent.
  ///
  /// In en, this message translates to:
  /// **'Enter a port or a range such as 443 or 8000-9000'**
  String get invalidPortRangeContent;

  /// No description provided for @invalidHostContent.
  ///
  /// In en, this message translates to:
  /// **'Enter a domain or an IP address'**
  String get invalidHostContent;

  /// No description provided for @invalidListenContent.
  ///
  /// In en, this message translates to:
  /// **'Enter an address and port such as 0.0.0.0:1053'**
  String get invalidListenContent;

  /// No description provided for @invalidProxy.
  ///
  /// In en, this message translates to:
  /// **'{proxyName} is an invalid proxy'**
  String invalidProxy(Object proxyName);

  /// No description provided for @locationPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Location permission required'**
  String get locationPermissionRequired;

  /// No description provided for @locationPermissionGuide.
  ///
  /// In en, this message translates to:
  /// **'1. Open System Settings > Privacy & Security\n2. Choose Location Services\n3. Find and check {appName} in the list\n\nWhen you are done, return to the app to continue. Thank you for your cooperation.'**
  String locationPermissionGuide(Object appName);

  /// No description provided for @prerequisites.
  ///
  /// In en, this message translates to:
  /// **'Prerequisites'**
  String get prerequisites;

  /// No description provided for @ignoreBatteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Ignore battery optimization'**
  String get ignoreBatteryOptimization;

  /// No description provided for @locationPermission.
  ///
  /// In en, this message translates to:
  /// **'Location permission'**
  String get locationPermission;

  /// No description provided for @locationPermissionDesc.
  ///
  /// In en, this message translates to:
  /// **'The system requires location permission to read the Wi-Fi name. On Android choose \"Allow all the time\", otherwise the Wi-Fi name cannot be read while the app is in the background.'**
  String get locationPermissionDesc;

  /// No description provided for @excludeSsids.
  ///
  /// In en, this message translates to:
  /// **'Exclude SSIDs'**
  String get excludeSsids;

  /// No description provided for @excludeSsidsDesc.
  ///
  /// In en, this message translates to:
  /// **'When connected to Wi-Fi with an excluded SSID, the app\'s running state switches automatically.'**
  String get excludeSsidsDesc;

  /// No description provided for @ssidsEmpty.
  ///
  /// In en, this message translates to:
  /// **'SSIDs are empty'**
  String get ssidsEmpty;

  /// No description provided for @onDemand.
  ///
  /// In en, this message translates to:
  /// **'On demand'**
  String get onDemand;

  /// No description provided for @locationPermissionDeniedMessage.
  ///
  /// In en, this message translates to:
  /// **'Location permission was denied, so the current Wi-Fi name cannot be read. Please enable location permission manually in system settings.'**
  String get locationPermissionDeniedMessage;

  /// No description provided for @addSsid.
  ///
  /// In en, this message translates to:
  /// **'Add SSID'**
  String get addSsid;

  /// No description provided for @editSsid.
  ///
  /// In en, this message translates to:
  /// **'Edit SSID'**
  String get editSsid;

  /// No description provided for @authorized.
  ///
  /// In en, this message translates to:
  /// **'Authorized'**
  String get authorized;

  /// No description provided for @tapToAuthorize.
  ///
  /// In en, this message translates to:
  /// **'Tap to authorize'**
  String get tapToAuthorize;

  /// No description provided for @suspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended…'**
  String get suspended;

  /// No description provided for @resourceUpdateInterval.
  ///
  /// In en, this message translates to:
  /// **'Auto-update interval'**
  String get resourceUpdateInterval;

  /// No description provided for @resourceUpdateIntervalTip.
  ///
  /// In en, this message translates to:
  /// **'The auto-update interval must be greater than 0'**
  String get resourceUpdateIntervalTip;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get hours;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutes;

  /// No description provided for @geoResources.
  ///
  /// In en, this message translates to:
  /// **'Geo'**
  String get geoResources;

  /// No description provided for @geoSkipped.
  ///
  /// In en, this message translates to:
  /// **'{name} is already up to date'**
  String geoSkipped(Object name);

  /// No description provided for @geoUpdated.
  ///
  /// In en, this message translates to:
  /// **'{name} updated'**
  String geoUpdated(Object name);

  /// No description provided for @secondsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 second} other{{count} seconds}}'**
  String secondsCount(num count);

  /// No description provided for @proxiesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 proxy} other{{label} proxies}}'**
  String proxiesCount(num count, Object label);

  /// No description provided for @rulesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 rule} other{{label} rules}}'**
  String rulesCount(num count, Object label);

  /// No description provided for @proxyGroupsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 proxy group} other{{label} proxy groups}}'**
  String proxyGroupsCount(num count, Object label);

  /// No description provided for @changelogBreaking.
  ///
  /// In en, this message translates to:
  /// **'Breaking changes'**
  String get changelogBreaking;

  /// No description provided for @changelogFeatures.
  ///
  /// In en, this message translates to:
  /// **'New features'**
  String get changelogFeatures;

  /// No description provided for @changelogFixes.
  ///
  /// In en, this message translates to:
  /// **'Bug fixes'**
  String get changelogFixes;

  /// No description provided for @changelogPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get changelogPerformance;

  /// No description provided for @changelogReverts.
  ///
  /// In en, this message translates to:
  /// **'Reverts'**
  String get changelogReverts;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @minimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimize;

  /// No description provided for @maximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get maximize;

  /// No description provided for @unmaximize.
  ///
  /// In en, this message translates to:
  /// **'Restore down'**
  String get unmaximize;

  /// No description provided for @pinWindow.
  ///
  /// In en, this message translates to:
  /// **'Pin window'**
  String get pinWindow;

  /// No description provided for @unpinWindow.
  ///
  /// In en, this message translates to:
  /// **'Unpin window'**
  String get unpinWindow;

  /// No description provided for @exitFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get exitFullScreen;

  /// No description provided for @torch.
  ///
  /// In en, this message translates to:
  /// **'Flashlight'**
  String get torch;

  /// No description provided for @pickFromAlbum.
  ///
  /// In en, this message translates to:
  /// **'Choose from album'**
  String get pickFromAlbum;

  /// No description provided for @scrollToSelected.
  ///
  /// In en, this message translates to:
  /// **'Scroll to selected'**
  String get scrollToSelected;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get showMore;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get showLess;

  /// No description provided for @previousMatch.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get previousMatch;

  /// No description provided for @nextMatch.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get nextMatch;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No matching results'**
  String get noSearchResults;

  /// No description provided for @noActiveConnections.
  ///
  /// In en, this message translates to:
  /// **'No active connections'**
  String get noActiveConnections;

  /// No description provided for @noFailedConnections.
  ///
  /// In en, this message translates to:
  /// **'No failed connections'**
  String get noFailedConnections;

  /// No description provided for @noFailedDnsQueries.
  ///
  /// In en, this message translates to:
  /// **'No failed DNS queries'**
  String get noFailedDnsQueries;

  /// No description provided for @noCachedDnsQueries.
  ///
  /// In en, this message translates to:
  /// **'No DNS queries answered from cache'**
  String get noCachedDnsQueries;

  /// No description provided for @noFailedHttpRequests.
  ///
  /// In en, this message translates to:
  /// **'No failed HTTP requests'**
  String get noFailedHttpRequests;

  /// No description provided for @noRewrittenHttpRequests.
  ///
  /// In en, this message translates to:
  /// **'No rewritten HTTP requests'**
  String get noRewrittenHttpRequests;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @authorize.
  ///
  /// In en, this message translates to:
  /// **'Authorize'**
  String get authorize;

  /// No description provided for @installedAppsPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'App list permission required'**
  String get installedAppsPermissionRequired;

  /// No description provided for @installedAppsPermissionDesc.
  ///
  /// In en, this message translates to:
  /// **'This system hides the installed app list until the permission is granted. Authorize it to configure the per-app proxy.'**
  String get installedAppsPermissionDesc;

  /// No description provided for @installedAppsPermissionDeniedMessage.
  ///
  /// In en, this message translates to:
  /// **'The app list permission was denied, so installed apps cannot be listed. Please grant it manually in system settings.'**
  String get installedAppsPermissionDeniedMessage;

  /// No description provided for @outboundIp.
  ///
  /// In en, this message translates to:
  /// **'Outbound IP'**
  String get outboundIp;

  /// No description provided for @ipAddress.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get ipAddress;

  /// No description provided for @ipQualityLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get ipQualityLevel;

  /// No description provided for @ipQualityGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get ipQualityGood;

  /// No description provided for @ipQualityNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get ipQualityNormal;

  /// No description provided for @ipQualityRisky.
  ///
  /// In en, this message translates to:
  /// **'Risky'**
  String get ipQualityRisky;

  /// No description provided for @ipType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get ipType;

  /// No description provided for @ipTypeResidential.
  ///
  /// In en, this message translates to:
  /// **'Residential'**
  String get ipTypeResidential;

  /// No description provided for @ipTypeMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile network'**
  String get ipTypeMobile;

  /// No description provided for @ipTypeBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get ipTypeBusiness;

  /// No description provided for @ipTypeHosting.
  ///
  /// In en, this message translates to:
  /// **'Data center'**
  String get ipTypeHosting;

  /// No description provided for @ipFlags.
  ///
  /// In en, this message translates to:
  /// **'Flags'**
  String get ipFlags;

  /// No description provided for @ipFlagProxy.
  ///
  /// In en, this message translates to:
  /// **'Proxy'**
  String get ipFlagProxy;

  /// No description provided for @ipFlagVpn.
  ///
  /// In en, this message translates to:
  /// **'VPN'**
  String get ipFlagVpn;

  /// No description provided for @ipFlagTor.
  ///
  /// In en, this message translates to:
  /// **'Tor'**
  String get ipFlagTor;

  /// No description provided for @ipFlagAbuser.
  ///
  /// In en, this message translates to:
  /// **'Abuse history'**
  String get ipFlagAbuser;

  /// No description provided for @ipOrganization.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get ipOrganization;

  /// No description provided for @ipAsn.
  ///
  /// In en, this message translates to:
  /// **'ASN'**
  String get ipAsn;

  /// No description provided for @ipQualitySource.
  ///
  /// In en, this message translates to:
  /// **'Answered by'**
  String get ipQualitySource;

  /// No description provided for @ipQualitySources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get ipQualitySources;

  /// No description provided for @ipQualityFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t determine the IP type'**
  String get ipQualityFailed;

  /// No description provided for @ipQualityRetry.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get ipQualityRetry;

  /// No description provided for @ipSourceNoType.
  ///
  /// In en, this message translates to:
  /// **'No type'**
  String get ipSourceNoType;

  /// No description provided for @ipSourceRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Rate limited'**
  String get ipSourceRateLimited;

  /// No description provided for @ipSourceIpMismatch.
  ///
  /// In en, this message translates to:
  /// **'Different outbound IP'**
  String get ipSourceIpMismatch;

  /// No description provided for @hideIp.
  ///
  /// In en, this message translates to:
  /// **'Hide IP'**
  String get hideIp;

  /// No description provided for @editorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Editor unavailable'**
  String get editorUnavailable;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @replaceAll.
  ///
  /// In en, this message translates to:
  /// **'Replace all'**
  String get replaceAll;

  /// No description provided for @cameraPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Camera permission required'**
  String get cameraPermissionRequired;

  /// No description provided for @cameraPermissionDesc.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access in system settings to scan QR codes, or choose a QR code image from the album.'**
  String get cameraPermissionDesc;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable'**
  String get cameraUnavailable;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @invalidProfileQrcode.
  ///
  /// In en, this message translates to:
  /// **'This QR code doesn\'t contain a profile link'**
  String get invalidProfileQrcode;

  /// No description provided for @dnsQueries.
  ///
  /// In en, this message translates to:
  /// **'DNS queries'**
  String get dnsQueries;

  /// No description provided for @recordType.
  ///
  /// In en, this message translates to:
  /// **'Record type'**
  String get recordType;

  /// No description provided for @answers.
  ///
  /// In en, this message translates to:
  /// **'Answers'**
  String get answers;

  /// No description provided for @responseCode.
  ///
  /// In en, this message translates to:
  /// **'Response code'**
  String get responseCode;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @initiator.
  ///
  /// In en, this message translates to:
  /// **'Initiator'**
  String get initiator;

  /// No description provided for @cache.
  ///
  /// In en, this message translates to:
  /// **'Cache'**
  String get cache;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @nonTextProviderFile.
  ///
  /// In en, this message translates to:
  /// **'This external resource is not a text file'**
  String get nonTextProviderFile;

  /// No description provided for @addCustomProxy.
  ///
  /// In en, this message translates to:
  /// **'Add proxy'**
  String get addCustomProxy;

  /// No description provided for @definitionNotMap.
  ///
  /// In en, this message translates to:
  /// **'The configuration must be a YAML mapping with a name and a type'**
  String get definitionNotMap;

  /// No description provided for @ruleTextInvalid.
  ///
  /// In en, this message translates to:
  /// **'The rule must start with a supported type, such as DOMAIN,example.com,DIRECT'**
  String get ruleTextInvalid;

  /// No description provided for @ruleListInvalid.
  ///
  /// In en, this message translates to:
  /// **'The rules must be a YAML list with one rule per item, such as - DOMAIN,example.com,DIRECT'**
  String get ruleListInvalid;

  /// No description provided for @shareLinksInvalid.
  ///
  /// In en, this message translates to:
  /// **'No proxy could be read from the links'**
  String get shareLinksInvalid;

  /// No description provided for @shareLinkUnreadable.
  ///
  /// In en, this message translates to:
  /// **'No proxy could be read from {link}'**
  String shareLinkUnreadable(Object link);

  /// No description provided for @proxiesProfileLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} and others ({count} proxies)'**
  String proxiesProfileLabel(Object name, Object count);

  /// No description provided for @singleShareLinkOnly.
  ///
  /// In en, this message translates to:
  /// **'Enter one link here; edit several from the quick edit of the list'**
  String get singleShareLinkOnly;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @emptyFallback.
  ///
  /// In en, this message translates to:
  /// **'Empty fallback'**
  String get emptyFallback;

  /// No description provided for @defaultSelected.
  ///
  /// In en, this message translates to:
  /// **'Default selection'**
  String get defaultSelected;

  /// No description provided for @hashByInUser.
  ///
  /// In en, this message translates to:
  /// **'Hash by inbound user'**
  String get hashByInUser;

  /// No description provided for @appProxiesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No local proxies'**
  String get appProxiesEmpty;

  /// No description provided for @nodes.
  ///
  /// In en, this message translates to:
  /// **'Nodes'**
  String get nodes;

  /// No description provided for @localProxies.
  ///
  /// In en, this message translates to:
  /// **'Local proxies'**
  String get localProxies;

  /// No description provided for @customIssueEmptyName.
  ///
  /// In en, this message translates to:
  /// **'The name is empty'**
  String get customIssueEmptyName;

  /// No description provided for @customIssueReservedName.
  ///
  /// In en, this message translates to:
  /// **'{name} is a built-in policy name and cannot be used here'**
  String customIssueReservedName(Object name);

  /// No description provided for @customIssueDuplicateName.
  ///
  /// In en, this message translates to:
  /// **'The name {name} is already used by another proxy or proxy group'**
  String customIssueDuplicateName(Object name);

  /// No description provided for @customIssueCoreRejected.
  ///
  /// In en, this message translates to:
  /// **'The core cannot parse this proxy: {message}'**
  String customIssueCoreRejected(Object message);

  /// No description provided for @customIssueMissingProxies.
  ///
  /// In en, this message translates to:
  /// **'These proxies or policies do not exist: {names}'**
  String customIssueMissingProxies(Object names);

  /// No description provided for @customIssueMissingProviders.
  ///
  /// In en, this message translates to:
  /// **'These proxy providers do not exist: {names}'**
  String customIssueMissingProviders(Object names);

  /// No description provided for @customIssueNoProxySource.
  ///
  /// In en, this message translates to:
  /// **'No proxies or proxy providers are selected, so the core rejects this group'**
  String get customIssueNoProxySource;

  /// No description provided for @customIssueGroupLoop.
  ///
  /// In en, this message translates to:
  /// **'Proxy groups reference each other in a loop: {path}'**
  String customIssueGroupLoop(Object path);

  /// No description provided for @customIssueInvalidEmptyFallback.
  ///
  /// In en, this message translates to:
  /// **'The empty fallback must be a proxy, but {name} does not exist or is a proxy group'**
  String customIssueInvalidEmptyFallback(Object name);

  /// No description provided for @customIssueInvalidFilter.
  ///
  /// In en, this message translates to:
  /// **'{name} is not a valid regex: {message}'**
  String customIssueInvalidFilter(Object name, Object message);

  /// No description provided for @customIssueMissingDialer.
  ///
  /// In en, this message translates to:
  /// **'The dialer proxy {name} does not exist'**
  String customIssueMissingDialer(Object name);

  /// No description provided for @customIssueDialerLoop.
  ///
  /// In en, this message translates to:
  /// **'{proxy} dials through {target}, which leads back to {proxy}, so the dial loops'**
  String customIssueDialerLoop(Object proxy, Object target);

  /// No description provided for @dialerProxyLoopStopped.
  ///
  /// In en, this message translates to:
  /// **'Dialing through {name} leads back to the proxy that uses it, so the connection was stopped'**
  String dialerProxyLoopStopped(Object name);

  /// No description provided for @customIssuesSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} items have problems, and applying this profile may fail'**
  String customIssuesSummary(Object count);

  /// No description provided for @providerInUse.
  ///
  /// In en, this message translates to:
  /// **'{label} is still used by {profiles}, which will not work properly once it is deleted. Are you sure you want to delete it?'**
  String providerInUse(Object label, Object profiles);

  /// No description provided for @proxyGroupInUse.
  ///
  /// In en, this message translates to:
  /// **'{label} is still named by rules, proxy groups, dialer proxies, DNS or NTP in this profile, which stop working once it is deleted. Are you sure you want to delete it?'**
  String proxyGroupInUse(Object label);

  /// No description provided for @proxiesRemovedTip.
  ///
  /// In en, this message translates to:
  /// **'These proxies will be deleted: {removed}. A line whose name changed counts as a new proxy, and custom profiles naming the deleted ones will flag them as missing. Apply anyway?'**
  String proxiesRemovedTip(Object removed);

  /// No description provided for @proxiesReplacedTip.
  ///
  /// In en, this message translates to:
  /// **'These proxies will be deleted: {removed}. These will be added: {added}. A line whose name changed counts as a new proxy, and custom profiles naming the deleted ones will flag them as missing. Apply anyway?'**
  String proxiesReplacedTip(Object removed, Object added);

  /// No description provided for @fontSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get fontSize;

  /// No description provided for @large.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get large;

  /// No description provided for @extraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get extraLarge;

  /// No description provided for @switchProfile.
  ///
  /// In en, this message translates to:
  /// **'Switch profile'**
  String get switchProfile;

  /// No description provided for @lastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get lastUpdated;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @label.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get label;

  /// No description provided for @regex.
  ///
  /// In en, this message translates to:
  /// **'Regex'**
  String get regex;

  /// No description provided for @matchCase.
  ///
  /// In en, this message translates to:
  /// **'Match case'**
  String get matchCase;

  /// No description provided for @iconSets.
  ///
  /// In en, this message translates to:
  /// **'Icon sets'**
  String get iconSets;

  /// No description provided for @invalidIconSet.
  ///
  /// In en, this message translates to:
  /// **'Not a valid icon set'**
  String get invalidIconSet;

  /// No description provided for @recommendedIcons.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get recommendedIcons;

  /// No description provided for @localImage.
  ///
  /// In en, this message translates to:
  /// **'Local image'**
  String get localImage;

  /// No description provided for @iconSetsEmptyTip.
  ///
  /// In en, this message translates to:
  /// **'No icon sets yet. Add them in Custom profile resources → Icon sets'**
  String get iconSetsEmptyTip;

  /// No description provided for @outbound.
  ///
  /// In en, this message translates to:
  /// **'Outbound'**
  String get outbound;

  /// No description provided for @strictRoute.
  ///
  /// In en, this message translates to:
  /// **'Strict route'**
  String get strictRoute;

  /// No description provided for @congestionController.
  ///
  /// In en, this message translates to:
  /// **'TCP congestion control'**
  String get congestionController;

  /// No description provided for @congestionControllerDesc.
  ///
  /// In en, this message translates to:
  /// **'TCP congestion control works only with the mips stack.'**
  String get congestionControllerDesc;

  /// No description provided for @routeExcludeAddress.
  ///
  /// In en, this message translates to:
  /// **'Route exclude addresses'**
  String get routeExcludeAddress;

  /// No description provided for @keepAliveIdle.
  ///
  /// In en, this message translates to:
  /// **'TCP keep-alive idle'**
  String get keepAliveIdle;

  /// No description provided for @disableKeepAlive.
  ///
  /// In en, this message translates to:
  /// **'Disable TCP keep-alive'**
  String get disableKeepAlive;

  /// No description provided for @routingMark.
  ///
  /// In en, this message translates to:
  /// **'Routing mark'**
  String get routingMark;

  /// No description provided for @strictRouteDesc.
  ///
  /// In en, this message translates to:
  /// **'With IPv6 off, strict route also blocks this device’s IPv6 connections.'**
  String get strictRouteDesc;

  /// No description provided for @initFailed.
  ///
  /// In en, this message translates to:
  /// **'Startup failed'**
  String get initFailed;

  /// No description provided for @initFailedTip.
  ///
  /// In en, this message translates to:
  /// **'BestHubs ran into an error while starting and can\'t continue. Copy the details to report the problem. If it keeps happening, clearing the data usually lets the app start again.'**
  String get initFailedTip;

  /// No description provided for @errorDetails.
  ///
  /// In en, this message translates to:
  /// **'Error details'**
  String get errorDetails;

  /// No description provided for @stackTrace.
  ///
  /// In en, this message translates to:
  /// **'Stack trace'**
  String get stackTrace;

  /// No description provided for @clearDataAndExitTip.
  ///
  /// In en, this message translates to:
  /// **'This deletes all profiles, settings, and local data, then closes the app. Open it again to start fresh.'**
  String get clearDataAndExitTip;

  /// No description provided for @clearDataFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t clear the data: {detail}'**
  String clearDataFailed(Object detail);

  /// No description provided for @bypassPrivateRoute.
  ///
  /// In en, this message translates to:
  /// **'Bypass private addresses'**
  String get bypassPrivateRoute;

  /// No description provided for @disableIcmpForwarding.
  ///
  /// In en, this message translates to:
  /// **'Disable ICMP forwarding'**
  String get disableIcmpForwarding;

  /// No description provided for @disableIcmpForwardingDesc.
  ///
  /// In en, this message translates to:
  /// **'With ICMP forwarding disabled, ping no longer shows the real latency.'**
  String get disableIcmpForwardingDesc;

  /// No description provided for @excludeInterface.
  ///
  /// In en, this message translates to:
  /// **'Excluded interfaces'**
  String get excludeInterface;

  /// No description provided for @includeInterface.
  ///
  /// In en, this message translates to:
  /// **'Included interfaces'**
  String get includeInterface;

  /// No description provided for @includeInterfaceDesc.
  ///
  /// In en, this message translates to:
  /// **'Once set, excluded interfaces no longer apply.'**
  String get includeInterfaceDesc;

  /// No description provided for @includeUid.
  ///
  /// In en, this message translates to:
  /// **'Included user IDs'**
  String get includeUid;

  /// No description provided for @excludeUid.
  ///
  /// In en, this message translates to:
  /// **'Excluded user IDs'**
  String get excludeUid;

  /// No description provided for @excludeSrcPort.
  ///
  /// In en, this message translates to:
  /// **'Excluded source ports'**
  String get excludeSrcPort;

  /// No description provided for @excludeDstPort.
  ///
  /// In en, this message translates to:
  /// **'Excluded destination ports'**
  String get excludeDstPort;

  /// No description provided for @udpTimeout.
  ///
  /// In en, this message translates to:
  /// **'UDP timeout'**
  String get udpTimeout;

  /// No description provided for @udpTimeoutDesc.
  ///
  /// In en, this message translates to:
  /// **'The UDP timeout is in seconds and works only with the gvisor, system and mixed stacks.'**
  String get udpTimeoutDesc;

  /// No description provided for @dnsHijackDesc.
  ///
  /// In en, this message translates to:
  /// **'Without this entry, TUN hijacks every DNS query to port 53 (any:53).'**
  String get dnsHijackDesc;

  /// No description provided for @tunOverrideDesc.
  ///
  /// In en, this message translates to:
  /// **'Added entries override every profile; a custom profile’s own entries win.'**
  String get tunOverrideDesc;

  /// No description provided for @generalOverrideDesc.
  ///
  /// In en, this message translates to:
  /// **'Added entries replace every profile’s own setting.'**
  String get generalOverrideDesc;

  /// No description provided for @profileTunSettingsDesc.
  ///
  /// In en, this message translates to:
  /// **'For this profile only; wins over the TUN overrides in network settings.'**
  String get profileTunSettingsDesc;

  /// No description provided for @settingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 setting} other{{count} settings}}'**
  String settingsCount(num count);

  /// No description provided for @sectionsInEffect.
  ///
  /// In en, this message translates to:
  /// **'{count} in effect'**
  String sectionsInEffect(Object count);

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemsCount(num count);

  /// No description provided for @additionalPrefix.
  ///
  /// In en, this message translates to:
  /// **'Name prefix'**
  String get additionalPrefix;

  /// No description provided for @additionalSuffix.
  ///
  /// In en, this message translates to:
  /// **'Name suffix'**
  String get additionalSuffix;

  /// No description provided for @skipCertVerify.
  ///
  /// In en, this message translates to:
  /// **'Skip certificate verification'**
  String get skipCertVerify;

  /// No description provided for @ipVersion.
  ///
  /// In en, this message translates to:
  /// **'IP version'**
  String get ipVersion;

  /// No description provided for @addFilters.
  ///
  /// In en, this message translates to:
  /// **'Add filters'**
  String get addFilters;

  /// No description provided for @failedItem.
  ///
  /// In en, this message translates to:
  /// **'{label}: {message}'**
  String failedItem(Object label, Object message);

  /// No description provided for @failedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items failed. Tap to view'**
  String failedCount(Object count);

  /// No description provided for @importConfigInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file is not a config that can be imported'**
  String get importConfigInvalid;

  /// No description provided for @importConfigReplaceTip.
  ///
  /// In en, this message translates to:
  /// **'Importing replaces the proxy groups, rules and settings this profile has now'**
  String get importConfigReplaceTip;

  /// No description provided for @networkName.
  ///
  /// In en, this message translates to:
  /// **'Network name'**
  String get networkName;

  /// No description provided for @networkSecret.
  ///
  /// In en, this message translates to:
  /// **'Network secret'**
  String get networkSecret;

  /// No description provided for @peers.
  ///
  /// In en, this message translates to:
  /// **'Peers'**
  String get peers;

  /// No description provided for @virtualIpv4.
  ///
  /// In en, this message translates to:
  /// **'Virtual IPv4'**
  String get virtualIpv4;

  /// No description provided for @hostname.
  ///
  /// In en, this message translates to:
  /// **'Hostname'**
  String get hostname;

  /// No description provided for @exitNodes.
  ///
  /// In en, this message translates to:
  /// **'Exit nodes'**
  String get exitNodes;

  /// No description provided for @cipher.
  ///
  /// In en, this message translates to:
  /// **'Cipher'**
  String get cipher;

  /// No description provided for @protocol.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get protocol;

  /// No description provided for @protocolParam.
  ///
  /// In en, this message translates to:
  /// **'Protocol parameter'**
  String get protocolParam;

  /// No description provided for @obfs.
  ///
  /// In en, this message translates to:
  /// **'Obfuscation'**
  String get obfs;

  /// No description provided for @obfsParam.
  ///
  /// In en, this message translates to:
  /// **'Obfuscation parameter'**
  String get obfsParam;

  /// No description provided for @obfsPassword.
  ///
  /// In en, this message translates to:
  /// **'Obfuscation password'**
  String get obfsPassword;

  /// No description provided for @obfsMode.
  ///
  /// In en, this message translates to:
  /// **'Obfuscation mode'**
  String get obfsMode;

  /// No description provided for @obfsHost.
  ///
  /// In en, this message translates to:
  /// **'Obfuscation host'**
  String get obfsHost;

  /// No description provided for @plugin.
  ///
  /// In en, this message translates to:
  /// **'Plugin'**
  String get plugin;

  /// No description provided for @pluginMode.
  ///
  /// In en, this message translates to:
  /// **'Plugin mode'**
  String get pluginMode;

  /// No description provided for @pluginHost.
  ///
  /// In en, this message translates to:
  /// **'Plugin host'**
  String get pluginHost;

  /// No description provided for @pluginPath.
  ///
  /// In en, this message translates to:
  /// **'Plugin path'**
  String get pluginPath;

  /// No description provided for @pluginUsername.
  ///
  /// In en, this message translates to:
  /// **'Plugin username'**
  String get pluginUsername;

  /// No description provided for @pluginPassword.
  ///
  /// In en, this message translates to:
  /// **'Plugin password'**
  String get pluginPassword;

  /// No description provided for @pluginCipher.
  ///
  /// In en, this message translates to:
  /// **'Plugin cipher'**
  String get pluginCipher;

  /// No description provided for @privateKey.
  ///
  /// In en, this message translates to:
  /// **'Private key'**
  String get privateKey;

  /// No description provided for @publicKey.
  ///
  /// In en, this message translates to:
  /// **'Public key'**
  String get publicKey;

  /// No description provided for @privateKeyPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Private key passphrase'**
  String get privateKeyPassphrase;

  /// No description provided for @preSharedKey.
  ///
  /// In en, this message translates to:
  /// **'Pre-shared key'**
  String get preSharedKey;

  /// No description provided for @secretKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get secretKey;

  /// No description provided for @transport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get transport;

  /// No description provided for @uploadBandwidth.
  ///
  /// In en, this message translates to:
  /// **'Upload bandwidth'**
  String get uploadBandwidth;

  /// No description provided for @downloadBandwidth.
  ///
  /// In en, this message translates to:
  /// **'Download bandwidth'**
  String get downloadBandwidth;

  /// No description provided for @protocolVersion.
  ///
  /// In en, this message translates to:
  /// **'Protocol version'**
  String get protocolVersion;

  /// No description provided for @portHopping.
  ///
  /// In en, this message translates to:
  /// **'Port hopping'**
  String get portHopping;

  /// No description provided for @hopInterval.
  ///
  /// In en, this message translates to:
  /// **'Hop interval'**
  String get hopInterval;

  /// No description provided for @congestionControl.
  ///
  /// In en, this message translates to:
  /// **'Congestion control'**
  String get congestionControl;

  /// No description provided for @udpRelayMode.
  ///
  /// In en, this message translates to:
  /// **'UDP relay mode'**
  String get udpRelayMode;

  /// No description provided for @allowedIps.
  ///
  /// In en, this message translates to:
  /// **'Allowed IPs'**
  String get allowedIps;

  /// No description provided for @remoteDnsResolve.
  ///
  /// In en, this message translates to:
  /// **'Remote DNS resolution'**
  String get remoteDnsResolve;

  /// No description provided for @clientFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Client fingerprint'**
  String get clientFingerprint;

  /// No description provided for @requestHeaders.
  ///
  /// In en, this message translates to:
  /// **'Request headers'**
  String get requestHeaders;

  /// No description provided for @transportHeaders.
  ///
  /// In en, this message translates to:
  /// **'{transport} Headers'**
  String transportHeaders(Object transport);

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @ageSecretKey.
  ///
  /// In en, this message translates to:
  /// **'Age secret key'**
  String get ageSecretKey;

  /// No description provided for @ageEncryptedProfile.
  ///
  /// In en, this message translates to:
  /// **'Encrypted profile'**
  String get ageEncryptedProfile;

  /// No description provided for @ageSecretKeyRequiredTip.
  ///
  /// In en, this message translates to:
  /// **'This profile is encrypted with age and needs an age secret key to decrypt'**
  String get ageSecretKeyRequiredTip;

  /// No description provided for @currentOutboundDesc.
  ///
  /// In en, this message translates to:
  /// **'Holds the start button and can\'t be removed'**
  String get currentOutboundDesc;

  /// No description provided for @running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get running;

  /// No description provided for @root.
  ///
  /// In en, this message translates to:
  /// **'Root'**
  String get root;

  /// No description provided for @notRunning.
  ///
  /// In en, this message translates to:
  /// **'Not running'**
  String get notRunning;

  /// No description provided for @trafficPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak {value}'**
  String trafficPeak(Object value);

  /// No description provided for @trafficTotal.
  ///
  /// In en, this message translates to:
  /// **'Total {value}'**
  String trafficTotal(Object value);

  /// No description provided for @ipQualityShort.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get ipQualityShort;

  /// No description provided for @ipTypeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown type'**
  String get ipTypeUnknown;

  /// No description provided for @tapIconToRetry.
  ///
  /// In en, this message translates to:
  /// **'Tap the icon to retry'**
  String get tapIconToRetry;

  /// No description provided for @networkTakeover.
  ///
  /// In en, this message translates to:
  /// **'Traffic takeover'**
  String get networkTakeover;

  /// No description provided for @portValue.
  ///
  /// In en, this message translates to:
  /// **'Port {port}'**
  String portValue(Object port);

  /// No description provided for @serviceAbnormalCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 issue} other{{count} issues}}'**
  String serviceAbnormalCount(num count);

  /// No description provided for @serviceAllAvailable.
  ///
  /// In en, this message translates to:
  /// **'All available'**
  String get serviceAllAvailable;

  /// No description provided for @serviceShownOnDashboard.
  ///
  /// In en, this message translates to:
  /// **'Shown on the dashboard'**
  String get serviceShownOnDashboard;

  /// No description provided for @groupTimeoutCount.
  ///
  /// In en, this message translates to:
  /// **'{count} timed out'**
  String groupTimeoutCount(Object count);

  /// No description provided for @groupCountUnit.
  ///
  /// In en, this message translates to:
  /// **'groups'**
  String get groupCountUnit;

  /// No description provided for @groupCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group} other{{count} groups}}'**
  String groupCount(num count);

  /// No description provided for @proxyGroupsAfterStart.
  ///
  /// In en, this message translates to:
  /// **'Groups show up here once the core starts'**
  String get proxyGroupsAfterStart;

  /// No description provided for @usedShort.
  ///
  /// In en, this message translates to:
  /// **'used'**
  String get usedShort;

  /// No description provided for @profileUpdatedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String profileUpdatedAt(Object time);

  /// No description provided for @profileExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}, {days, plural, =1{1 day} other{{days} days}} left'**
  String profileExpiresIn(Object date, num days);

  /// No description provided for @profileDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day left} other{{days} days left}}'**
  String profileDaysLeft(num days);

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @outboundExit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get outboundExit;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @traffic.
  ///
  /// In en, this message translates to:
  /// **'Traffic'**
  String get traffic;

  /// No description provided for @totalDownload.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get totalDownload;

  /// No description provided for @totalUpload.
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get totalUpload;

  /// No description provided for @initiatorShort.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get initiatorShort;

  /// No description provided for @result.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get result;

  /// No description provided for @elapsed.
  ///
  /// In en, this message translates to:
  /// **'Took'**
  String get elapsed;

  /// No description provided for @connectionStats.
  ///
  /// In en, this message translates to:
  /// **'Connection stats'**
  String get connectionStats;

  /// No description provided for @connectionStatsDesc.
  ///
  /// In en, this message translates to:
  /// **'Live connections, recent requests and DNS queries'**
  String get connectionStatsDesc;

  /// No description provided for @memoryInfoDesc.
  ///
  /// In en, this message translates to:
  /// **'Memory the app and the core use'**
  String get memoryInfoDesc;

  /// No description provided for @editDashboard.
  ///
  /// In en, this message translates to:
  /// **'Edit dashboard'**
  String get editDashboard;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @dashboardAddableSection.
  ///
  /// In en, this message translates to:
  /// **'Available to add'**
  String get dashboardAddableSection;

  /// No description provided for @customImportDroppedSubRules.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 SUB-RULE rule was dropped, since custom profiles do not support sub-rules} other{{label} SUB-RULE rules were dropped, since custom profiles do not support sub-rules}}'**
  String customImportDroppedSubRules(num count, Object label);

  /// No description provided for @autoInclude.
  ///
  /// In en, this message translates to:
  /// **'Auto-include'**
  String get autoInclude;

  /// No description provided for @allReferencedProxies.
  ///
  /// In en, this message translates to:
  /// **'All referenced proxies'**
  String get allReferencedProxies;

  /// No description provided for @allReferencedProxyProviders.
  ///
  /// In en, this message translates to:
  /// **'All referenced proxy providers'**
  String get allReferencedProxyProviders;

  /// No description provided for @clearDnsCache.
  ///
  /// In en, this message translates to:
  /// **'Clear DNS cache'**
  String get clearDnsCache;

  /// No description provided for @dnsCacheCleared.
  ///
  /// In en, this message translates to:
  /// **'DNS cache cleared'**
  String get dnsCacheCleared;

  /// No description provided for @clearDnsCacheFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear DNS cache'**
  String get clearDnsCacheFailed;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @preferred.
  ///
  /// In en, this message translates to:
  /// **'Preferred'**
  String get preferred;

  /// No description provided for @addToLocalProxies.
  ///
  /// In en, this message translates to:
  /// **'Add to local proxies'**
  String get addToLocalProxies;

  /// No description provided for @addedToLocalProxies.
  ///
  /// In en, this message translates to:
  /// **'Added {name} to local proxies'**
  String addedToLocalProxies(Object name);

  /// No description provided for @alreadyInLocalProxies.
  ///
  /// In en, this message translates to:
  /// **'{name} is already in local proxies'**
  String alreadyInLocalProxies(Object name);

  /// No description provided for @mitm.
  ///
  /// In en, this message translates to:
  /// **'MITM'**
  String get mitm;

  /// No description provided for @httpsDecryption.
  ///
  /// In en, this message translates to:
  /// **'HTTPS decryption'**
  String get httpsDecryption;

  /// No description provided for @httpCapture.
  ///
  /// In en, this message translates to:
  /// **'HTTP capture'**
  String get httpCapture;

  /// No description provided for @httpCaptureNoHosts.
  ///
  /// In en, this message translates to:
  /// **'Nothing is recorded until hosts are added under Hostname.'**
  String get httpCaptureNoHosts;

  /// No description provided for @httpCaptureLimit.
  ///
  /// In en, this message translates to:
  /// **'Maximum records'**
  String get httpCaptureLimit;

  /// No description provided for @httpCaptureMemoryOnly.
  ///
  /// In en, this message translates to:
  /// **'Kept in memory only'**
  String get httpCaptureMemoryOnly;

  /// No description provided for @httpRequests.
  ///
  /// In en, this message translates to:
  /// **'HTTP requests'**
  String get httpRequests;

  /// No description provided for @httpRequestCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 HTTP request} other{{count} HTTP requests}}'**
  String httpRequestCount(int count);

  /// No description provided for @latestHttpRequest.
  ///
  /// In en, this message translates to:
  /// **'Latest {request}'**
  String latestHttpRequest(String request);

  /// No description provided for @httpRequestsMissing.
  ///
  /// In en, this message translates to:
  /// **'Requests made before capture was on, or since cleared, are not listed.'**
  String get httpRequestsMissing;

  /// No description provided for @noHttpRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests yet'**
  String get noHttpRequests;

  /// No description provided for @noHttpRequestsHint.
  ///
  /// In en, this message translates to:
  /// **'This connection is decrypted, and the HTTP requests on it will appear here'**
  String get noHttpRequestsHint;

  /// No description provided for @httpRequestCleared.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer kept'**
  String get httpRequestCleared;

  /// No description provided for @httpCaptureOff.
  ///
  /// In en, this message translates to:
  /// **'Capture is off'**
  String get httpCaptureOff;

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgress;

  /// No description provided for @method.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get method;

  /// No description provided for @originalUrl.
  ///
  /// In en, this message translates to:
  /// **'Original URL'**
  String get originalUrl;

  /// No description provided for @httpTiming.
  ///
  /// In en, this message translates to:
  /// **'Timing'**
  String get httpTiming;

  /// No description provided for @httpWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get httpWaiting;

  /// No description provided for @httpReceiving.
  ///
  /// In en, this message translates to:
  /// **'Receiving'**
  String get httpReceiving;

  /// No description provided for @requestBody.
  ///
  /// In en, this message translates to:
  /// **'Request body'**
  String get requestBody;

  /// No description provided for @response.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get response;

  /// No description provided for @responseBody.
  ///
  /// In en, this message translates to:
  /// **'Response body'**
  String get responseBody;

  /// No description provided for @responseHeaders.
  ///
  /// In en, this message translates to:
  /// **'Response headers'**
  String get responseHeaders;

  /// No description provided for @matchedRules.
  ///
  /// In en, this message translates to:
  /// **'Matched rules'**
  String get matchedRules;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @copyAsBase64.
  ///
  /// In en, this message translates to:
  /// **'Copy as Base64'**
  String get copyAsBase64;

  /// No description provided for @copyAsCurl.
  ///
  /// In en, this message translates to:
  /// **'Copy as cURL'**
  String get copyAsCurl;

  /// No description provided for @closeConnection.
  ///
  /// In en, this message translates to:
  /// **'Close connection'**
  String get closeConnection;

  /// No description provided for @copyHost.
  ///
  /// In en, this message translates to:
  /// **'Copy host'**
  String get copyHost;

  /// No description provided for @copyDestination.
  ///
  /// In en, this message translates to:
  /// **'Copy destination'**
  String get copyDestination;

  /// No description provided for @copyRequest.
  ///
  /// In en, this message translates to:
  /// **'Copy request'**
  String get copyRequest;

  /// No description provided for @copyResponse.
  ///
  /// In en, this message translates to:
  /// **'Copy response'**
  String get copyResponse;

  /// No description provided for @copyResponseBody.
  ///
  /// In en, this message translates to:
  /// **'Copy response body'**
  String get copyResponseBody;

  /// No description provided for @httpBodyProtobufGuess.
  ///
  /// In en, this message translates to:
  /// **'Read as Protobuf without its schema: field numbers only, and the types are guesses.'**
  String get httpBodyProtobufGuess;

  /// No description provided for @exportHar.
  ///
  /// In en, this message translates to:
  /// **'Export HAR'**
  String get exportHar;

  /// No description provided for @mitmAddRejectRule.
  ///
  /// In en, this message translates to:
  /// **'Add a reject rule'**
  String get mitmAddRejectRule;

  /// No description provided for @mitmAddMapLocalRule.
  ///
  /// In en, this message translates to:
  /// **'Add a map local rule'**
  String get mitmAddMapLocalRule;

  /// No description provided for @httpExportPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Contains private data'**
  String get httpExportPrivateTitle;

  /// No description provided for @httpExportPrivate.
  ///
  /// In en, this message translates to:
  /// **'A request can carry cookies, tokens, passwords and form contents. Check what you share, and with whom.'**
  String get httpExportPrivate;

  /// No description provided for @mitmRuleCopiedForStash.
  ///
  /// In en, this message translates to:
  /// **'This module is a Stash override, so the rule was copied for you to add by hand.'**
  String get mitmRuleCopiedForStash;

  /// No description provided for @binaryData.
  ///
  /// In en, this message translates to:
  /// **'Binary data'**
  String get binaryData;

  /// No description provided for @httpBodyNotKept.
  ///
  /// In en, this message translates to:
  /// **'Not recorded while memory was short.'**
  String get httpBodyNotKept;

  /// No description provided for @httpBodyTruncated.
  ///
  /// In en, this message translates to:
  /// **'Only the start of this body was recorded.'**
  String get httpBodyTruncated;

  /// No description provided for @httpBodyUndecoded.
  ///
  /// In en, this message translates to:
  /// **'Could not decode {encoding}, so this is the data as it was sent.'**
  String httpBodyUndecoded(Object encoding);

  /// No description provided for @mitmEnableTip.
  ///
  /// In en, this message translates to:
  /// **'BestHubs will be able to read everything sent to the decrypted hosts, cookies and passwords included. Turn this on only for hosts you mean to rewrite.'**
  String get mitmEnableTip;

  /// No description provided for @generateCertificate.
  ///
  /// In en, this message translates to:
  /// **'Generate certificate'**
  String get generateCertificate;

  /// No description provided for @regenerateCertificate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate certificate'**
  String get regenerateCertificate;

  /// No description provided for @regenerateCertificateTip.
  ///
  /// In en, this message translates to:
  /// **'The new certificate replaces the current one, which BestHubs takes out of this device\'s trusted roots where it can. Every other device that trusts the current one has to install the new one.'**
  String get regenerateCertificateTip;

  /// No description provided for @exportCertificate.
  ///
  /// In en, this message translates to:
  /// **'Export certificate'**
  String get exportCertificate;

  /// No description provided for @installCertificate.
  ///
  /// In en, this message translates to:
  /// **'Install to system'**
  String get installCertificate;

  /// No description provided for @installCertificateSuccess.
  ///
  /// In en, this message translates to:
  /// **'Certificate installed'**
  String get installCertificateSuccess;

  /// No description provided for @validUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String validUntil(Object date);

  /// No description provided for @mitmCertificateExportTip.
  ///
  /// In en, this message translates to:
  /// **'Export it and trust it on the devices you want to decrypt.'**
  String get mitmCertificateExportTip;

  /// No description provided for @mitmTrustReady.
  ///
  /// In en, this message translates to:
  /// **'Trusted'**
  String get mitmTrustReady;

  /// No description provided for @mitmTrustUntrusted.
  ///
  /// In en, this message translates to:
  /// **'Not fully trusted'**
  String get mitmTrustUntrusted;

  /// No description provided for @mitmTrustNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get mitmTrustNotInstalled;

  /// No description provided for @mitmTrustChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get mitmTrustChecking;

  /// No description provided for @mitmCertificateAndroidReadyTip.
  ///
  /// In en, this message translates to:
  /// **'Only apps that trust user certificates, mostly browsers, are decrypted.'**
  String get mitmCertificateAndroidReadyTip;

  /// No description provided for @mitmAndroidRootDesc.
  ///
  /// In en, this message translates to:
  /// **'Without root, only apps that trust user certificates are decrypted.'**
  String get mitmAndroidRootDesc;

  /// No description provided for @mitmCertificateLinuxTip.
  ///
  /// In en, this message translates to:
  /// **'Flatpak browsers need the exported certificate imported by hand.'**
  String get mitmCertificateLinuxTip;

  /// No description provided for @mitmCertutilMissing.
  ///
  /// In en, this message translates to:
  /// **'Chrome and Firefox keep their own certificate stores, which need certutil: {command}'**
  String mitmCertutilMissing(Object command);

  /// No description provided for @mitmMissingStores.
  ///
  /// In en, this message translates to:
  /// **'Not yet in: {stores}'**
  String mitmMissingStores(Object stores);

  /// No description provided for @httpRequestsReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the requests'**
  String get httpRequestsReadFailed;

  /// No description provided for @requestBodyReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the request body'**
  String get requestBodyReadFailed;

  /// No description provided for @responseBodyReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the response body'**
  String get responseBodyReadFailed;

  /// No description provided for @mitmGrpcOverLimit.
  ///
  /// In en, this message translates to:
  /// **'Inflates past {size} MB; shown compressed'**
  String mitmGrpcOverLimit(Object size);

  /// No description provided for @mitmUntrustedStores.
  ///
  /// In en, this message translates to:
  /// **'Installed but not trusted in: {stores}'**
  String mitmUntrustedStores(Object stores);

  /// No description provided for @mitmSystemStoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Adding the certificate to the system\'s trusted roots failed'**
  String get mitmSystemStoreFailed;

  /// No description provided for @mitmRootUntilReboot.
  ///
  /// In en, this message translates to:
  /// **'No Magisk, KernelSU or APatch was found to keep the certificate. Install it again after the device restarts.'**
  String get mitmRootUntilReboot;

  /// No description provided for @mitmRootPendingReboot.
  ///
  /// In en, this message translates to:
  /// **'The certificate takes effect after the device restarts.'**
  String get mitmRootPendingReboot;

  /// No description provided for @mitmInstallSystemCaTip.
  ///
  /// In en, this message translates to:
  /// **'Root was found, so the certificate goes into the system\'s trusted certificates as a BestHubs MITM CA module for Magisk, KernelSU or APatch. Every app on this device will then trust it, and anyone holding its private key could decrypt this device\'s HTTPS traffic. To undo it, regenerate the certificate or remove the module in the root manager and restart. If root is denied, it is installed as a user certificate instead.'**
  String get mitmInstallSystemCaTip;

  /// No description provided for @mitmInstallUserCaTip.
  ///
  /// In en, this message translates to:
  /// **'No root was found, so the certificate can only be installed as a user certificate. Only apps that trust user certificates, mostly browsers, are decrypted; other apps fail on the hosts you list, so leave those hosts out. On Android 11 and later you finish the install yourself in system settings.'**
  String get mitmInstallUserCaTip;

  /// No description provided for @mitmCertificateSavedTip.
  ///
  /// In en, this message translates to:
  /// **'Saved {fileName} to Downloads. Install it in Settings under Security › Encryption & credentials › Install a certificate › CA certificate.'**
  String mitmCertificateSavedTip(Object fileName);

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @mitmRemoveOldCertificateTip.
  ///
  /// In en, this message translates to:
  /// **'Remove the old certificate, {name}, in Settings under Security › Encryption & credentials › Trusted credentials › User, then install the new one.'**
  String mitmRemoveOldCertificateTip(Object name);

  /// No description provided for @mitmOldCertificateLeftTip.
  ///
  /// In en, this message translates to:
  /// **'The old certificate, {name}, could not be removed. Remove it from the trusted roots yourself.'**
  String mitmOldCertificateLeftTip(Object name);

  /// No description provided for @mitmOldSystemCertificateLeftTip.
  ///
  /// In en, this message translates to:
  /// **'The old certificate, {name}, is still among the system\'s trusted CAs. Allow BestHubs root access in your root manager and regenerate, or remove the BestHubs MITM CA module there and restart.'**
  String mitmOldSystemCertificateLeftTip(Object name);

  /// No description provided for @removeCertificate.
  ///
  /// In en, this message translates to:
  /// **'Remove certificate'**
  String get removeCertificate;

  /// No description provided for @removeCertificateSuccess.
  ///
  /// In en, this message translates to:
  /// **'Certificate removed'**
  String get removeCertificateSuccess;

  /// No description provided for @mitmSystemStoreRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Removing the certificate from the system\'s trusted roots failed'**
  String get mitmSystemStoreRemoveFailed;

  /// No description provided for @mitmRemoveInSettings.
  ///
  /// In en, this message translates to:
  /// **'Remove in Settings'**
  String get mitmRemoveInSettings;

  /// No description provided for @mitmRemoveUserCertificateTip.
  ///
  /// In en, this message translates to:
  /// **'Android doesn\'t let apps remove user certificates. Remove {name} in Settings under Security › Encryption & credentials › Trusted credentials › User.'**
  String mitmRemoveUserCertificateTip(Object name);

  /// No description provided for @mitmCannotRemove.
  ///
  /// In en, this message translates to:
  /// **'Can\'t remove'**
  String get mitmCannotRemove;

  /// No description provided for @mitmRemoveSystemCertificateTip.
  ///
  /// In en, this message translates to:
  /// **'The BestHubs MITM CA root module added the certificate to the system. Allow BestHubs root access in your root manager and try again, or remove the module there and restart.'**
  String get mitmRemoveSystemCertificateTip;

  /// No description provided for @mitmDecryptHost.
  ///
  /// In en, this message translates to:
  /// **'Decrypt this host'**
  String get mitmDecryptHost;

  /// No description provided for @mitmDecryptHostTip.
  ///
  /// In en, this message translates to:
  /// **'Add {host} to the hostname list? BestHubs can then read what is sent to it, cookies and passwords included.'**
  String mitmDecryptHostTip(Object host);

  /// No description provided for @mitmClientRefusedCertificate.
  ///
  /// In en, this message translates to:
  /// **'The client refused the certificate. Install the CA, or exclude this host if the app pins its certificate.'**
  String get mitmClientRefusedCertificate;

  /// No description provided for @mitmExcludeHost.
  ///
  /// In en, this message translates to:
  /// **'Exclude from decryption'**
  String get mitmExcludeHost;

  /// No description provided for @mitmExcludeHostTip.
  ///
  /// In en, this message translates to:
  /// **'Add -{host} to the top of the hostname list? The host is then never decrypted.'**
  String mitmExcludeHostTip(Object host);

  /// No description provided for @urlRewrite.
  ///
  /// In en, this message translates to:
  /// **'URL rewrite'**
  String get urlRewrite;

  /// No description provided for @headerRewrite.
  ///
  /// In en, this message translates to:
  /// **'Header rewrite'**
  String get headerRewrite;

  /// No description provided for @bodyRewrite.
  ///
  /// In en, this message translates to:
  /// **'Body rewrite'**
  String get bodyRewrite;

  /// No description provided for @mapLocal.
  ///
  /// In en, this message translates to:
  /// **'Map local'**
  String get mapLocal;

  /// No description provided for @requestBodyMock.
  ///
  /// In en, this message translates to:
  /// **'Request body mock'**
  String get requestBodyMock;

  /// No description provided for @clientSourceAddress.
  ///
  /// In en, this message translates to:
  /// **'Client addresses'**
  String get clientSourceAddress;

  /// No description provided for @skipVerifyHostname.
  ///
  /// In en, this message translates to:
  /// **'Hosts without certificate checks'**
  String get skipVerifyHostname;

  /// No description provided for @mitmModules.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get mitmModules;

  /// No description provided for @mitmModule.
  ///
  /// In en, this message translates to:
  /// **'Module'**
  String get mitmModule;

  /// No description provided for @mitmModuleInvalid.
  ///
  /// In en, this message translates to:
  /// **'This is not a Surge module, a Loon plugin, a Quantumult X snippet or a Stash override'**
  String get mitmModuleInvalid;

  /// No description provided for @arguments.
  ///
  /// In en, this message translates to:
  /// **'Arguments'**
  String get arguments;

  /// No description provided for @mitmRoutingRules.
  ///
  /// In en, this message translates to:
  /// **'Routing rules'**
  String get mitmRoutingRules;

  /// No description provided for @mitmIgnoredLines.
  ///
  /// In en, this message translates to:
  /// **'Ignored lines'**
  String get mitmIgnoredLines;

  /// No description provided for @mitmModuleRulesDesc.
  ///
  /// In en, this message translates to:
  /// **'Matched before the profile’s rules.'**
  String get mitmModuleRulesDesc;

  /// No description provided for @mitmRequestRulesDesc.
  ///
  /// In en, this message translates to:
  /// **'URL-REGEX and USER-AGENT rules run as URL rewrites, on HTTPS only for listed hosts.'**
  String get mitmRequestRulesDesc;

  /// No description provided for @mitmModuleSystemTip.
  ///
  /// In en, this message translates to:
  /// **'Written for {system}; some lines may not match apps on this device.'**
  String mitmModuleSystemTip(Object system);

  /// No description provided for @mitmModuleRequirementTip.
  ///
  /// In en, this message translates to:
  /// **'The module requires {requirement}, which this device does not meet; it may not work as intended.'**
  String mitmModuleRequirementTip(Object requirement);

  /// No description provided for @mitmExitModules.
  ///
  /// In en, this message translates to:
  /// **'From modules: {modules}'**
  String mitmExitModules(Object modules);

  /// No description provided for @mitmModuleRiskTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on this module?'**
  String get mitmModuleRiskTitle;

  /// No description provided for @mitmNetworkRisk.
  ///
  /// In en, this message translates to:
  /// **'While on, it overrides these network settings.'**
  String get mitmNetworkRisk;

  /// No description provided for @mitmSkipVerifyRisk.
  ///
  /// In en, this message translates to:
  /// **'Turning it on stops checking the certificates of these hosts\' servers, so a server posing as one of them goes unnoticed: {hosts}'**
  String mitmSkipVerifyRisk(Object hosts);

  /// No description provided for @mitmClientSourceRisk.
  ///
  /// In en, this message translates to:
  /// **'It decrypts only for these clients: {addresses}. With TUN on, this device\'s apps reach BestHubs from the TUN\'s address, so they may be left out.'**
  String mitmClientSourceRisk(Object addresses);

  /// No description provided for @mitmClientSourceTunTip.
  ///
  /// In en, this message translates to:
  /// **'With TUN on, include its address to decrypt this device’s apps.'**
  String get mitmClientSourceTunTip;

  /// No description provided for @mitmNetworkChanges.
  ///
  /// In en, this message translates to:
  /// **'Network settings'**
  String get mitmNetworkChanges;

  /// No description provided for @mitmChangeReplace.
  ///
  /// In en, this message translates to:
  /// **'Replaced with {values}'**
  String mitmChangeReplace(Object values);

  /// No description provided for @mitmChangeInsert.
  ///
  /// In en, this message translates to:
  /// **'Adds {values} first'**
  String mitmChangeInsert(Object values);

  /// No description provided for @mitmChangeAppend.
  ///
  /// In en, this message translates to:
  /// **'Adds {values}'**
  String mitmChangeAppend(Object values);

  /// No description provided for @mitmChangeOverridesYours.
  ///
  /// In en, this message translates to:
  /// **'Goes over your setting'**
  String get mitmChangeOverridesYours;

  /// No description provided for @mitmChangeReplacedBy.
  ///
  /// In en, this message translates to:
  /// **'Overridden by the module {module}'**
  String mitmChangeReplacedBy(Object module);

  /// No description provided for @mitmSkipSection.
  ///
  /// In en, this message translates to:
  /// **'The [{section}] section is not supported'**
  String mitmSkipSection(Object section);

  /// No description provided for @mitmSkipSetting.
  ///
  /// In en, this message translates to:
  /// **'This setting is not supported'**
  String get mitmSkipSetting;

  /// No description provided for @mitmSkipScriptType.
  ///
  /// In en, this message translates to:
  /// **'This script type is not supported'**
  String get mitmSkipScriptType;

  /// No description provided for @mitmSkipRule.
  ///
  /// In en, this message translates to:
  /// **'This rule type is not supported'**
  String get mitmSkipRule;

  /// No description provided for @mitmSkipHttpRulePolicy.
  ///
  /// In en, this message translates to:
  /// **'URL-REGEX and USER-AGENT rules only take a REJECT policy'**
  String get mitmSkipHttpRulePolicy;

  /// No description provided for @mitmSkipFinalRule.
  ///
  /// In en, this message translates to:
  /// **'Module rules go first, so a final rule would hide every rule after it'**
  String get mitmSkipFinalRule;

  /// No description provided for @mitmSkipDeviceRule.
  ///
  /// In en, this message translates to:
  /// **'This rule needs device or network details BestHubs cannot read'**
  String get mitmSkipDeviceRule;

  /// No description provided for @mitmSkipRequirement.
  ///
  /// In en, this message translates to:
  /// **'This line’s requirement is not met on this device'**
  String get mitmSkipRequirement;

  /// No description provided for @mitmSkipManagedCa.
  ///
  /// In en, this message translates to:
  /// **'BestHubs manages the CA certificate; a module cannot change it'**
  String get mitmSkipManagedCa;

  /// No description provided for @mitmSkipProxies.
  ///
  /// In en, this message translates to:
  /// **'A module cannot change proxies or proxy groups'**
  String get mitmSkipProxies;

  /// No description provided for @mitmSkipAppOnly.
  ///
  /// In en, this message translates to:
  /// **'A feature of the app this was written for that BestHubs does not have'**
  String get mitmSkipAppOnly;

  /// No description provided for @mitmSkipReflect.
  ///
  /// In en, this message translates to:
  /// **'BestHubs cannot send packets back to their sender'**
  String get mitmSkipReflect;

  /// No description provided for @mitmSkipConditional.
  ///
  /// In en, this message translates to:
  /// **'Conditional rewrites are not supported'**
  String get mitmSkipConditional;

  /// No description provided for @mitmSkipSkipVerifyAll.
  ///
  /// In en, this message translates to:
  /// **'Certificate checks are not turned off for every host'**
  String get mitmSkipSkipVerifyAll;

  /// No description provided for @mitmSkipRelativeData.
  ///
  /// In en, this message translates to:
  /// **'The file this line names is not attached; use a URL or attach it'**
  String get mitmSkipRelativeData;

  /// No description provided for @mitmSkipNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Its file has not been downloaded'**
  String get mitmSkipNotDownloaded;

  /// No description provided for @mitmSkipUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This line cannot be read'**
  String get mitmSkipUnreadable;

  /// No description provided for @mitmAddLocalFile.
  ///
  /// In en, this message translates to:
  /// **'Add a local file'**
  String get mitmAddLocalFile;

  /// No description provided for @mitmNewModule.
  ///
  /// In en, this message translates to:
  /// **'New module'**
  String get mitmNewModule;

  /// No description provided for @mitmAttachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get mitmAttachments;

  /// No description provided for @mitmAttachmentsDesc.
  ///
  /// In en, this message translates to:
  /// **'Lines refer to attachments by file name, as in script-path=a.js.'**
  String get mitmAttachmentsDesc;

  /// No description provided for @mitmFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is larger than {size} MB'**
  String mitmFileTooLarge(Object size);

  /// No description provided for @mitmSkipDisabled.
  ///
  /// In en, this message translates to:
  /// **'Turned off by an argument'**
  String get mitmSkipDisabled;

  /// No description provided for @mitmSkipEvent.
  ///
  /// In en, this message translates to:
  /// **'This event is not supported'**
  String get mitmSkipEvent;

  /// No description provided for @mitmRunScript.
  ///
  /// In en, this message translates to:
  /// **'Run now'**
  String get mitmRunScript;

  /// No description provided for @mitmScriptCron.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get mitmScriptCron;

  /// No description provided for @mitmScriptEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get mitmScriptEvent;

  /// No description provided for @mitmScriptGeneric.
  ///
  /// In en, this message translates to:
  /// **'Generic'**
  String get mitmScriptGeneric;

  /// No description provided for @mitmExcluded.
  ///
  /// In en, this message translates to:
  /// **'Excluded'**
  String get mitmExcluded;

  /// No description provided for @mitmScriptNoOutput.
  ///
  /// In en, this message translates to:
  /// **'The script finished without output'**
  String get mitmScriptNoOutput;

  /// No description provided for @mitmScriptRiskTitle.
  ///
  /// In en, this message translates to:
  /// **'Run this module\'s scripts?'**
  String get mitmScriptRiskTitle;

  /// No description provided for @mitmModulesTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'Modules turned off'**
  String get mitmModulesTurnedOff;

  /// No description provided for @mitmModuleTurnedOffDesc.
  ///
  /// In en, this message translates to:
  /// **'An update to {name} brought scripts or network changes you have not agreed to'**
  String mitmModuleTurnedOffDesc(Object name);

  /// No description provided for @mitmModulesTurnedOffDesc.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} modules got updates with scripts or network changes you have not agreed to}}'**
  String mitmModulesTurnedOffDesc(num count);

  /// No description provided for @mitmScriptRisk.
  ///
  /// In en, this message translates to:
  /// **'Its scripts read and change the traffic of the hosts they match, cookies and tokens included, and can send requests of their own. Turn it on only if you trust where it comes from. Once on, its updates take effect without asking again.'**
  String get mitmScriptRisk;

  /// No description provided for @mitmModuleUnreadableRisk.
  ///
  /// In en, this message translates to:
  /// **'The module file could not be read, so what it changes is unknown. Turn it on only if you trust where it comes from.'**
  String get mitmModuleUnreadableRisk;

  /// No description provided for @skipServerCertVerify.
  ///
  /// In en, this message translates to:
  /// **'Skip server certificate verification'**
  String get skipServerCertVerify;

  /// No description provided for @blockQuic.
  ///
  /// In en, this message translates to:
  /// **'Block QUIC'**
  String get blockQuic;

  /// No description provided for @http2.
  ///
  /// In en, this message translates to:
  /// **'HTTP/2'**
  String get http2;

  /// No description provided for @decryptUntrusted.
  ///
  /// In en, this message translates to:
  /// **'Decrypt without local trust'**
  String get decryptUntrusted;

  /// No description provided for @invalidOfCount.
  ///
  /// In en, this message translates to:
  /// **'{invalid} of {total} invalid'**
  String invalidOfCount(Object invalid, Object total);

  /// No description provided for @batchLineInputTip.
  ///
  /// In en, this message translates to:
  /// **'One item per line'**
  String get batchLineInputTip;

  /// No description provided for @downloadingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Downloading update'**
  String get downloadingUpdate;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get updateFailed;

  /// No description provided for @updateDownloadTest.
  ///
  /// In en, this message translates to:
  /// **'Update download test'**
  String get updateDownloadTest;

  /// No description provided for @liveStatusTest.
  ///
  /// In en, this message translates to:
  /// **'Live status cards test'**
  String get liveStatusTest;

  /// No description provided for @updateDownloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Downloading the update. Follow its progress on the dashboard.'**
  String get updateDownloadStarted;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Update ready'**
  String get updateReady;

  /// No description provided for @updateReadyTip.
  ///
  /// In en, this message translates to:
  /// **'The update has downloaded. Tap to install it.'**
  String get updateReadyTip;

  /// No description provided for @stopUpdateDownloadTip.
  ///
  /// In en, this message translates to:
  /// **'Stop downloading the update?'**
  String get stopUpdateDownloadTip;

  /// No description provided for @forceRestartCoreAsk.
  ///
  /// In en, this message translates to:
  /// **'Force restart the core?'**
  String get forceRestartCoreAsk;

  /// No description provided for @forceRestartCoreAskDesc.
  ///
  /// In en, this message translates to:
  /// **'Connections in progress will drop'**
  String get forceRestartCoreAskDesc;

  /// No description provided for @stopUpdateDownloadDesc.
  ///
  /// In en, this message translates to:
  /// **'What has downloaded is deleted'**
  String get stopUpdateDownloadDesc;

  /// No description provided for @stopDownload.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopDownload;

  /// No description provided for @updateInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'The update could not be installed. You can download it from the release page instead.'**
  String get updateInstallFailed;

  /// No description provided for @updateNotVerified.
  ///
  /// In en, this message translates to:
  /// **'The downloaded update could not be verified.'**
  String get updateNotVerified;

  /// No description provided for @updateRestartTip.
  ///
  /// In en, this message translates to:
  /// **'BestHubs closes to install the update and opens again when it is done.'**
  String get updateRestartTip;

  /// No description provided for @updateDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The update could not be downloaded.'**
  String get updateDownloadFailed;

  /// No description provided for @updateFileMissing.
  ///
  /// In en, this message translates to:
  /// **'The update file is not in the release. Download it from the release page.'**
  String get updateFileMissing;

  /// No description provided for @defaultNameserverDesc.
  ///
  /// In en, this message translates to:
  /// **'Resolves the hostnames of the other DNS servers. Use IP addresses only.'**
  String get defaultNameserverDesc;

  /// No description provided for @nameserverDesc.
  ///
  /// In en, this message translates to:
  /// **'The default DNS servers, such as 223.5.5.5, tls://1.1.1.1 or https://dns.google/dns-query.'**
  String get nameserverDesc;

  /// No description provided for @fallbackDesc.
  ///
  /// In en, this message translates to:
  /// **'Used instead of Nameserver when the fallback filter treats its answer as polluted.'**
  String get fallbackDesc;

  /// No description provided for @proxyServerNameserverDesc.
  ///
  /// In en, this message translates to:
  /// **'Resolves proxy server hostnames only.'**
  String get proxyServerNameserverDesc;

  /// No description provided for @proxyServerNameserverPolicyDesc.
  ///
  /// In en, this message translates to:
  /// **'Matching proxy server hostnames use the DNS server given here instead of Proxy Server Nameserver.'**
  String get proxyServerNameserverPolicyDesc;

  /// No description provided for @directNameserverDesc.
  ///
  /// In en, this message translates to:
  /// **'Resolves domains for connections that go direct.'**
  String get directNameserverDesc;

  /// No description provided for @nameserverPolicyDesc.
  ///
  /// In en, this message translates to:
  /// **'Matching domains use the DNS server given here instead of Nameserver and Fallback.'**
  String get nameserverPolicyDesc;

  /// No description provided for @fakeipFilterDesc.
  ///
  /// In en, this message translates to:
  /// **'These domains get real IPs instead of Fake-IPs. In whitelist mode, only they get Fake-IPs.'**
  String get fakeipFilterDesc;

  /// No description provided for @fallbackFilterGeositeDesc.
  ///
  /// In en, this message translates to:
  /// **'Domains in these GeoSite categories are resolved by Fallback directly.'**
  String get fallbackFilterGeositeDesc;

  /// No description provided for @fallbackFilterIpcidrDesc.
  ///
  /// In en, this message translates to:
  /// **'When Nameserver returns an IP in these ranges, the Fallback answer is used.'**
  String get fallbackFilterIpcidrDesc;

  /// No description provided for @fallbackFilterDomainDesc.
  ///
  /// In en, this message translates to:
  /// **'These domains are resolved by Fallback directly.'**
  String get fallbackFilterDomainDesc;

  /// No description provided for @liveStatus.
  ///
  /// In en, this message translates to:
  /// **'Live status'**
  String get liveStatus;

  /// No description provided for @coreStopped.
  ///
  /// In en, this message translates to:
  /// **'Core stopped'**
  String get coreStopped;

  /// No description provided for @coreStoppedDesc.
  ///
  /// In en, this message translates to:
  /// **'The app lost its connection to the core'**
  String get coreStoppedDesc;

  /// No description provided for @coreStoppedWithReason.
  ///
  /// In en, this message translates to:
  /// **'The app lost its connection to the core: {reason}'**
  String coreStoppedWithReason(Object reason);

  /// No description provided for @mixedPortReset.
  ///
  /// In en, this message translates to:
  /// **'The mixed port cannot be {value}, so it was set back to {port}'**
  String mixedPortReset(Object value, Object port);

  /// No description provided for @restartCore.
  ///
  /// In en, this message translates to:
  /// **'Restart core'**
  String get restartCore;

  /// No description provided for @installUpdate.
  ///
  /// In en, this message translates to:
  /// **'Install update'**
  String get installUpdate;

  /// No description provided for @liveStatusPosition.
  ///
  /// In en, this message translates to:
  /// **'{index} of {count}'**
  String liveStatusPosition(Object index, Object count);

  /// No description provided for @coreStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting core'**
  String get coreStarting;

  /// No description provided for @coreStartingDesc.
  ///
  /// In en, this message translates to:
  /// **'Connecting to the core'**
  String get coreStartingDesc;

  /// No description provided for @coreRunning.
  ///
  /// In en, this message translates to:
  /// **'Core running'**
  String get coreRunning;

  /// No description provided for @coreRunningDesc.
  ///
  /// In en, this message translates to:
  /// **'The app is connected to the core'**
  String get coreRunningDesc;

  /// No description provided for @forceRestartCore.
  ///
  /// In en, this message translates to:
  /// **'Force restart'**
  String get forceRestartCore;

  /// No description provided for @vpnPermissionNotGranted.
  ///
  /// In en, this message translates to:
  /// **'VPN permission was not granted, so the VPN did not start. An always-on VPN set for another app also blocks it.'**
  String get vpnPermissionNotGranted;

  /// No description provided for @vpnServiceStartFailed.
  ///
  /// In en, this message translates to:
  /// **'The VPN service could not start.'**
  String get vpnServiceStartFailed;

  /// No description provided for @requestPath.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get requestPath;

  /// No description provided for @statusCode.
  ///
  /// In en, this message translates to:
  /// **'Status code'**
  String get statusCode;

  /// No description provided for @contentKind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get contentKind;

  /// No description provided for @httpRewritten.
  ///
  /// In en, this message translates to:
  /// **'Rewritten'**
  String get httpRewritten;

  /// No description provided for @httpAnswerReject.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get httpAnswerReject;

  /// No description provided for @httpAnswerRedirect.
  ///
  /// In en, this message translates to:
  /// **'Redirected'**
  String get httpAnswerRedirect;

  /// No description provided for @httpAnswerScript.
  ///
  /// In en, this message translates to:
  /// **'Script response'**
  String get httpAnswerScript;

  /// No description provided for @httpBodyText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get httpBodyText;

  /// No description provided for @httpBodyImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get httpBodyImage;

  /// No description provided for @regexReplace.
  ///
  /// In en, this message translates to:
  /// **'Regex replace'**
  String get regexReplace;

  /// No description provided for @owningConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get owningConnection;

  /// No description provided for @selectHttpRequest.
  ///
  /// In en, this message translates to:
  /// **'Select a request'**
  String get selectHttpRequest;

  /// No description provided for @selectHttpRequestHint.
  ///
  /// In en, this message translates to:
  /// **'Its request, response and timing appear here'**
  String get selectHttpRequestHint;

  /// No description provided for @httpConditionShows.
  ///
  /// In en, this message translates to:
  /// **'Requests shown: {count}'**
  String httpConditionShows(String count);

  /// No description provided for @httpConditionValuesIn.
  ///
  /// In en, this message translates to:
  /// **'{field} in the list'**
  String httpConditionValuesIn(String field);

  /// No description provided for @httpConditionTip.
  ///
  /// In en, this message translates to:
  /// **'Conditions on one field match any of them, on different fields all.'**
  String get httpConditionTip;

  /// No description provided for @xboard.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get xboard;

  /// No description provided for @xboardPanelUrl.
  ///
  /// In en, this message translates to:
  /// **'Service URL'**
  String get xboardPanelUrl;

  /// No description provided for @xboardPanelUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://panel.example.com'**
  String get xboardPanelUrlHint;

  /// No description provided for @xboardEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get xboardEmail;

  /// No description provided for @xboardPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get xboardPassword;

  /// No description provided for @xboardLogin.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get xboardLogin;

  /// No description provided for @xboardRegister.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get xboardRegister;

  /// No description provided for @xboardForgetPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get xboardForgetPassword;

  /// No description provided for @xboardLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get xboardLogout;

  /// No description provided for @xboardNotLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'Not logged in'**
  String get xboardNotLoggedIn;

  /// No description provided for @xboardAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get xboardAccount;

  /// No description provided for @xboardTraffic.
  ///
  /// In en, this message translates to:
  /// **'Traffic'**
  String get xboardTraffic;

  /// No description provided for @xboardTrafficLog.
  ///
  /// In en, this message translates to:
  /// **'Traffic log'**
  String get xboardTrafficLog;

  /// No description provided for @xboardVpnUsage.
  ///
  /// In en, this message translates to:
  /// **'VPN usage'**
  String get xboardVpnUsage;

  /// No description provided for @xboardVpnUsageCycle.
  ///
  /// In en, this message translates to:
  /// **'Used this cycle'**
  String get xboardVpnUsageCycle;

  /// No description provided for @xboardVpnUsageDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily usage, last 30 days'**
  String get xboardVpnUsageDaily;

  /// No description provided for @xboardVpnUsageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load usage stats'**
  String get xboardVpnUsageLoadFailed;

  /// No description provided for @xboardVpnUsageMonth.
  ///
  /// In en, this message translates to:
  /// **'Used this month'**
  String get xboardVpnUsageMonth;

  /// No description provided for @xboardVpnUsageByNode.
  ///
  /// In en, this message translates to:
  /// **'By node, last 30 days'**
  String get xboardVpnUsageByNode;

  /// No description provided for @xboardVpnUsageNoNodeData.
  ///
  /// In en, this message translates to:
  /// **'No node reported usage yet'**
  String get xboardVpnUsageNoNodeData;

  /// No description provided for @xboardVpnUsageRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get xboardVpnUsageRemaining;

  /// No description provided for @xboardVpnUsageToday.
  ///
  /// In en, this message translates to:
  /// **'Used today'**
  String get xboardVpnUsageToday;

  /// No description provided for @xboardVpnUsageUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get xboardVpnUsageUnlimited;

  /// No description provided for @xboardDeviceLimit.
  ///
  /// In en, this message translates to:
  /// **'Device limit'**
  String get xboardDeviceLimit;

  /// No description provided for @xboardSpeedLimit.
  ///
  /// In en, this message translates to:
  /// **'Speed limit'**
  String get xboardSpeedLimit;

  /// No description provided for @xboardBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get xboardBalance;

  /// No description provided for @xboardCommissionBalance.
  ///
  /// In en, this message translates to:
  /// **'Commission balance'**
  String get xboardCommissionBalance;

  /// No description provided for @xboardRecharge.
  ///
  /// In en, this message translates to:
  /// **'Recharge'**
  String get xboardRecharge;

  /// No description provided for @xboardRechargeAmount.
  ///
  /// In en, this message translates to:
  /// **'Recharge amount'**
  String get xboardRechargeAmount;

  /// No description provided for @xboardCustomAmount.
  ///
  /// In en, this message translates to:
  /// **'Custom amount'**
  String get xboardCustomAmount;

  /// No description provided for @xboardInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get xboardInvalidAmount;

  /// No description provided for @xboardBalanceLogs.
  ///
  /// In en, this message translates to:
  /// **'Balance history'**
  String get xboardBalanceLogs;

  /// No description provided for @xboardBalanceLogsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No balance history yet'**
  String get xboardBalanceLogsEmpty;

  /// No description provided for @xboardBalancePay.
  ///
  /// In en, this message translates to:
  /// **'Pay with balance'**
  String get xboardBalancePay;

  /// No description provided for @xboardBalanceInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Insufficient balance'**
  String get xboardBalanceInsufficient;

  /// No description provided for @xboardShortfall.
  ///
  /// In en, this message translates to:
  /// **'Shortfall'**
  String get xboardShortfall;

  /// No description provided for @xboardRechargeShortfall.
  ///
  /// In en, this message translates to:
  /// **'Recharge the shortfall'**
  String get xboardRechargeShortfall;

  /// No description provided for @xboardContinueBalancePay.
  ///
  /// In en, this message translates to:
  /// **'Continue with balance payment'**
  String get xboardContinueBalancePay;

  /// No description provided for @xboardPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get xboardPlan;

  /// No description provided for @xboardNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No plan'**
  String get xboardNoPlan;

  /// No description provided for @xboardPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get xboardPlans;

  /// No description provided for @xboardBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get xboardBuy;

  /// No description provided for @xboardPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get xboardPeriod;

  /// No description provided for @xboardPeriodMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get xboardPeriodMonthly;

  /// No description provided for @xboardPeriodQuarterly.
  ///
  /// In en, this message translates to:
  /// **'Quarterly'**
  String get xboardPeriodQuarterly;

  /// No description provided for @xboardPeriodHalfYearly.
  ///
  /// In en, this message translates to:
  /// **'Half-yearly'**
  String get xboardPeriodHalfYearly;

  /// No description provided for @xboardPeriodYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get xboardPeriodYearly;

  /// No description provided for @xboardPeriodTwoYearly.
  ///
  /// In en, this message translates to:
  /// **'2 years'**
  String get xboardPeriodTwoYearly;

  /// No description provided for @xboardPeriodThreeYearly.
  ///
  /// In en, this message translates to:
  /// **'3 years'**
  String get xboardPeriodThreeYearly;

  /// No description provided for @xboardPeriodOnetime.
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get xboardPeriodOnetime;

  /// No description provided for @xboardPeriodResetTraffic.
  ///
  /// In en, this message translates to:
  /// **'Traffic reset'**
  String get xboardPeriodResetTraffic;

  /// No description provided for @xboardSoldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get xboardSoldOut;

  /// No description provided for @xboardOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get xboardOrders;

  /// No description provided for @xboardOrderStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending payment'**
  String get xboardOrderStatusPending;

  /// No description provided for @xboardOrderStatusProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get xboardOrderStatusProcessing;

  /// No description provided for @xboardOrderStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get xboardOrderStatusCancelled;

  /// No description provided for @xboardOrderStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get xboardOrderStatusCompleted;

  /// No description provided for @xboardOrderStatusCredited.
  ///
  /// In en, this message translates to:
  /// **'Credited'**
  String get xboardOrderStatusCredited;

  /// No description provided for @xboardOrderPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get xboardOrderPay;

  /// No description provided for @xboardOrderCheck.
  ///
  /// In en, this message translates to:
  /// **'Check status'**
  String get xboardOrderCheck;

  /// No description provided for @xboardOrderCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get xboardOrderCancel;

  /// No description provided for @xboardOrderPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get xboardOrderPaid;

  /// No description provided for @xboardOrderUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get xboardOrderUnpaid;

  /// No description provided for @xboardPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get xboardPaymentMethod;

  /// No description provided for @xboardOpenPayment.
  ///
  /// In en, this message translates to:
  /// **'Open payment page'**
  String get xboardOpenPayment;

  /// No description provided for @xboardCopyPaymentLink.
  ///
  /// In en, this message translates to:
  /// **'Copy payment link'**
  String get xboardCopyPaymentLink;

  /// No description provided for @xboardNodes.
  ///
  /// In en, this message translates to:
  /// **'Nodes'**
  String get xboardNodes;

  /// No description provided for @xboardServerGroups.
  ///
  /// In en, this message translates to:
  /// **'Configure node groups'**
  String get xboardServerGroups;

  /// No description provided for @xboardServerGroupsHint.
  ///
  /// In en, this message translates to:
  /// **'Expand a group and tick the nodes to use; more than one group is allowed, and none means no nodes. Saving refreshes the subscription.'**
  String get xboardServerGroupsHint;

  /// No description provided for @xboardServerGroupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No node groups available'**
  String get xboardServerGroupsEmpty;

  /// No description provided for @xboardServerGroupsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load node groups. Try again later.'**
  String get xboardServerGroupsLoadFailed;

  /// No description provided for @xboardServerGroupsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved; subscription refreshed'**
  String get xboardServerGroupsSaved;

  /// No description provided for @xboardServerGroupsSavedRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Saved, but the subscription refresh failed. Refresh it manually.'**
  String get xboardServerGroupsSavedRefreshFailed;

  /// No description provided for @xboardServerGroupsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed. Try again later.'**
  String get xboardServerGroupsSaveFailed;

  /// No description provided for @xboardServerGroupsNoNodes.
  ///
  /// In en, this message translates to:
  /// **'No nodes in this group'**
  String get xboardServerGroupsNoNodes;

  /// No description provided for @xboardLoginNodeSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Node sync did not finish. Your existing nodes are kept; try again later.'**
  String get xboardLoginNodeSyncFailed;

  /// No description provided for @xboardNodeOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get xboardNodeOnline;

  /// No description provided for @xboardNodeOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get xboardNodeOffline;

  /// No description provided for @xboardNodeMetaOnly.
  ///
  /// In en, this message translates to:
  /// **'Node connection details come from the subscription; this list shows status only.'**
  String get xboardNodeMetaOnly;

  /// No description provided for @xboardNodesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No nodes yet — sync and try again.'**
  String get xboardNodesEmpty;

  /// No description provided for @xboardTickets.
  ///
  /// In en, this message translates to:
  /// **'Tickets'**
  String get xboardTickets;

  /// No description provided for @xboardTicketNew.
  ///
  /// In en, this message translates to:
  /// **'New ticket'**
  String get xboardTicketNew;

  /// No description provided for @xboardTicketSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get xboardTicketSubject;

  /// No description provided for @xboardTicketMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get xboardTicketMessage;

  /// No description provided for @xboardTicketReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get xboardTicketReply;

  /// No description provided for @xboardTicketClose.
  ///
  /// In en, this message translates to:
  /// **'Close ticket'**
  String get xboardTicketClose;

  /// No description provided for @xboardTicketOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get xboardTicketOpen;

  /// No description provided for @xboardTicketClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get xboardTicketClosed;

  /// No description provided for @xboardTicketEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tickets yet'**
  String get xboardTicketEmpty;

  /// No description provided for @xboardTicketLevelLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get xboardTicketLevelLow;

  /// No description provided for @xboardTicketLevelMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get xboardTicketLevelMedium;

  /// No description provided for @xboardTicketLevelHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get xboardTicketLevelHigh;

  /// No description provided for @xboardInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get xboardInvite;

  /// No description provided for @xboardInviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get xboardInviteCode;

  /// No description provided for @xboardInviteGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate code'**
  String get xboardInviteGenerate;

  /// No description provided for @xboardInviteInvited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get xboardInviteInvited;

  /// No description provided for @xboardInviteCommission.
  ///
  /// In en, this message translates to:
  /// **'Commission'**
  String get xboardInviteCommission;

  /// No description provided for @xboardInviteRate.
  ///
  /// In en, this message translates to:
  /// **'Commission rate'**
  String get xboardInviteRate;

  /// No description provided for @xboardInviteCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get xboardInviteCopy;

  /// No description provided for @xboardImportSubscription.
  ///
  /// In en, this message translates to:
  /// **'Import subscription'**
  String get xboardImportSubscription;

  /// No description provided for @xboardImportSubscriptionDesc.
  ///
  /// In en, this message translates to:
  /// **'Add the panel subscription as a profile.'**
  String get xboardImportSubscriptionDesc;

  /// No description provided for @xboardImported.
  ///
  /// In en, this message translates to:
  /// **'Subscription imported'**
  String get xboardImported;

  /// No description provided for @xboardEmailCode.
  ///
  /// In en, this message translates to:
  /// **'Email code'**
  String get xboardEmailCode;

  /// No description provided for @xboardSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get xboardSendCode;

  /// No description provided for @xboardInviteCodeOptional.
  ///
  /// In en, this message translates to:
  /// **'Invite code (optional)'**
  String get xboardInviteCodeOptional;

  /// No description provided for @xboardNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get xboardNewPassword;

  /// No description provided for @xboardResetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get xboardResetPassword;

  /// No description provided for @xboardRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get xboardRefresh;

  /// No description provided for @xboardTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get xboardTotal;

  /// No description provided for @xboardHandlingFee.
  ///
  /// In en, this message translates to:
  /// **'Handling fee'**
  String get xboardHandlingFee;

  /// No description provided for @xboardOrderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order no.'**
  String get xboardOrderNumber;

  /// No description provided for @xboardCreatedAt.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get xboardCreatedAt;

  /// No description provided for @xboardLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Log in to the panel first'**
  String get xboardLoginRequired;

  /// No description provided for @xboardPanelRequired.
  ///
  /// In en, this message translates to:
  /// **'Set the panel URL first'**
  String get xboardPanelRequired;

  /// No description provided for @xboardInvalidPanelUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid service URL, starting with http:// or https://'**
  String get xboardInvalidPanelUrl;

  /// No description provided for @xboardUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get xboardUnlimited;

  /// No description provided for @xboardGuestPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans (guest)'**
  String get xboardGuestPlans;

  /// No description provided for @xboardRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get xboardRate;

  /// No description provided for @xboardLastCheck.
  ///
  /// In en, this message translates to:
  /// **'Last check'**
  String get xboardLastCheck;

  /// No description provided for @xboardSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get xboardSend;

  /// No description provided for @xboardLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get xboardLevel;

  /// No description provided for @xboardYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get xboardYou;

  /// No description provided for @xboardAdmin.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get xboardAdmin;

  /// No description provided for @xboardConfirmLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out of the panel? The subscription profile stays.'**
  String get xboardConfirmLogout;

  /// No description provided for @xboardResetSubscription.
  ///
  /// In en, this message translates to:
  /// **'Reset subscription'**
  String get xboardResetSubscription;

  /// No description provided for @xboardResetSubscriptionTip.
  ///
  /// In en, this message translates to:
  /// **'Resetting invalidates the current subscription link immediately.'**
  String get xboardResetSubscriptionTip;

  /// No description provided for @xboardLoggedInAs.
  ///
  /// In en, this message translates to:
  /// **'Logged in as {email}'**
  String xboardLoggedInAs(String email);

  /// No description provided for @xboardResetDay.
  ///
  /// In en, this message translates to:
  /// **'Resets in {days} days'**
  String xboardResetDay(String days);

  /// No description provided for @xboardPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get xboardPasswordTooShort;

  /// No description provided for @xboardConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get xboardConfirmPassword;

  /// No description provided for @xboardPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get xboardPasswordMismatch;

  /// No description provided for @xboardOrderStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get xboardOrderStatus;

  /// No description provided for @quickConnect.
  ///
  /// In en, this message translates to:
  /// **'Quick connect'**
  String get quickConnect;

  /// No description provided for @quickConnectDesc.
  ///
  /// In en, this message translates to:
  /// **'Account, mode, current node and diagnostics in one place'**
  String get quickConnectDesc;

  /// No description provided for @modeSmartRouting.
  ///
  /// In en, this message translates to:
  /// **'Smart routing'**
  String get modeSmartRouting;

  /// No description provided for @modeSmartRoutingDesc.
  ///
  /// In en, this message translates to:
  /// **'Only traffic that needs the proxy uses a node; the rest goes direct.'**
  String get modeSmartRoutingDesc;

  /// No description provided for @modeGlobalProxy.
  ///
  /// In en, this message translates to:
  /// **'Global proxy'**
  String get modeGlobalProxy;

  /// No description provided for @modeGlobalProxyDesc.
  ///
  /// In en, this message translates to:
  /// **'All traffic uses the selected node.'**
  String get modeGlobalProxyDesc;

  /// No description provided for @modeDirectConnection.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get modeDirectConnection;

  /// No description provided for @modeDirectConnectionDesc.
  ///
  /// In en, this message translates to:
  /// **'No proxy node is used.'**
  String get modeDirectConnectionDesc;

  /// No description provided for @manualSelection.
  ///
  /// In en, this message translates to:
  /// **'Manual selection'**
  String get manualSelection;

  /// No description provided for @manualSelectionDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick a node yourself.'**
  String get manualSelectionDesc;

  /// No description provided for @currentSelection.
  ///
  /// In en, this message translates to:
  /// **'{group} · {node}'**
  String currentSelection(String group, String node);

  /// No description provided for @noCurrentNode.
  ///
  /// In en, this message translates to:
  /// **'No current node yet'**
  String get noCurrentNode;

  /// No description provided for @accountSummarySignedOut.
  ///
  /// In en, this message translates to:
  /// **'Not signed in. Sign in to import your subscription.'**
  String get accountSummarySignedOut;

  /// No description provided for @accountSummaryNoPlan.
  ///
  /// In en, this message translates to:
  /// **'Signed in, but no active plan was found.'**
  String get accountSummaryNoPlan;

  /// No description provided for @accountSummaryPlan.
  ///
  /// In en, this message translates to:
  /// **'{plan} · {remaining} left · expires {expire}'**
  String accountSummaryPlan(String plan, String remaining, String expire);

  /// No description provided for @quickImportOrUpdate.
  ///
  /// In en, this message translates to:
  /// **'Import / update subscription'**
  String get quickImportOrUpdate;

  /// No description provided for @quickLoginToImport.
  ///
  /// In en, this message translates to:
  /// **'Sign in to import'**
  String get quickLoginToImport;

  /// No description provided for @diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get diagnostics;

  /// No description provided for @diagnosticsDesc.
  ///
  /// In en, this message translates to:
  /// **'Panel, subscription, node, DNS, takeover and local ports'**
  String get diagnosticsDesc;

  /// No description provided for @diagnosticPanel.
  ///
  /// In en, this message translates to:
  /// **'Panel'**
  String get diagnosticPanel;

  /// No description provided for @diagnosticSubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get diagnosticSubscription;

  /// No description provided for @diagnosticNodeDelay.
  ///
  /// In en, this message translates to:
  /// **'Current node delay'**
  String get diagnosticNodeDelay;

  /// No description provided for @diagnosticDns.
  ///
  /// In en, this message translates to:
  /// **'DNS'**
  String get diagnosticDns;

  /// No description provided for @diagnosticTakeover.
  ///
  /// In en, this message translates to:
  /// **'System proxy / TUN'**
  String get diagnosticTakeover;

  /// No description provided for @diagnosticLocalPorts.
  ///
  /// In en, this message translates to:
  /// **'Local ports'**
  String get diagnosticLocalPorts;

  /// No description provided for @diagnosticReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get diagnosticReady;

  /// No description provided for @diagnosticAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get diagnosticAttention;

  /// No description provided for @diagnosticUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get diagnosticUnknown;

  /// No description provided for @diagnosticPanelReady.
  ///
  /// In en, this message translates to:
  /// **'Signed in to the panel'**
  String get diagnosticPanelReady;

  /// No description provided for @diagnosticPanelLogin.
  ///
  /// In en, this message translates to:
  /// **'Panel is set, but you are not signed in'**
  String get diagnosticPanelLogin;

  /// No description provided for @diagnosticPanelMissingUrl.
  ///
  /// In en, this message translates to:
  /// **'No panel address is set'**
  String get diagnosticPanelMissingUrl;

  /// No description provided for @diagnosticSubscriptionReady.
  ///
  /// In en, this message translates to:
  /// **'A subscription profile is available'**
  String get diagnosticSubscriptionReady;

  /// No description provided for @diagnosticSubscriptionMissing.
  ///
  /// In en, this message translates to:
  /// **'No subscription profile yet'**
  String get diagnosticSubscriptionMissing;

  /// No description provided for @diagnosticDelayValue.
  ///
  /// In en, this message translates to:
  /// **'{delay} ms'**
  String diagnosticDelayValue(String delay);

  /// No description provided for @diagnosticDelayUnknown.
  ///
  /// In en, this message translates to:
  /// **'Run a delay test to check this node'**
  String get diagnosticDelayUnknown;

  /// No description provided for @diagnosticDelayTimeout.
  ///
  /// In en, this message translates to:
  /// **'The last delay test timed out'**
  String get diagnosticDelayTimeout;

  /// No description provided for @diagnosticDnsOn.
  ///
  /// In en, this message translates to:
  /// **'DNS handling is on'**
  String get diagnosticDnsOn;

  /// No description provided for @diagnosticDnsOff.
  ///
  /// In en, this message translates to:
  /// **'DNS handling is off'**
  String get diagnosticDnsOff;

  /// No description provided for @diagnosticTakeoverValue.
  ///
  /// In en, this message translates to:
  /// **'System proxy {systemProxy} · TUN {tun}'**
  String diagnosticTakeoverValue(String systemProxy, String tun);

  /// No description provided for @diagnosticPortsValue.
  ///
  /// In en, this message translates to:
  /// **'HTTP/SOCKS5 {mixed} · SOCKS {socks}'**
  String diagnosticPortsValue(String mixed, String socks);

  /// No description provided for @diagnosticNextLogin.
  ///
  /// In en, this message translates to:
  /// **'Next: sign in to the panel.'**
  String get diagnosticNextLogin;

  /// No description provided for @diagnosticNextImport.
  ///
  /// In en, this message translates to:
  /// **'Next: import or update the subscription.'**
  String get diagnosticNextImport;

  /// No description provided for @diagnosticNextStart.
  ///
  /// In en, this message translates to:
  /// **'Next: start the connection, then check again.'**
  String get diagnosticNextStart;

  /// No description provided for @diagnosticNextDelayTest.
  ///
  /// In en, this message translates to:
  /// **'Next: run a delay test or pick another node.'**
  String get diagnosticNextDelayTest;

  /// No description provided for @diagnosticNextTakeover.
  ///
  /// In en, this message translates to:
  /// **'Next: turn on system proxy or TUN if apps should use the proxy.'**
  String get diagnosticNextTakeover;

  /// No description provided for @diagnosticNextDns.
  ///
  /// In en, this message translates to:
  /// **'Next: turn DNS handling on if names fail to resolve.'**
  String get diagnosticNextDns;

  /// No description provided for @diagnosticNextAllGood.
  ///
  /// In en, this message translates to:
  /// **'Everything checked looks ready.'**
  String get diagnosticNextAllGood;

  /// No description provided for @favoriteProxy.
  ///
  /// In en, this message translates to:
  /// **'Favorite node'**
  String get favoriteProxy;

  /// No description provided for @unfavoriteProxy.
  ///
  /// In en, this message translates to:
  /// **'Remove favorite'**
  String get unfavoriteProxy;

  /// No description provided for @favorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favorite;

  /// No description provided for @recentUse.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentUse;

  /// No description provided for @proxyRate.
  ///
  /// In en, this message translates to:
  /// **'Rate {rate}×'**
  String proxyRate(String rate);

  /// No description provided for @sortRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get sortRecommended;

  /// No description provided for @sortByDelay.
  ///
  /// In en, this message translates to:
  /// **'By delay'**
  String get sortByDelay;

  /// No description provided for @sortByRate.
  ///
  /// In en, this message translates to:
  /// **'By rate'**
  String get sortByRate;

  /// No description provided for @autoSelectNode.
  ///
  /// In en, this message translates to:
  /// **'Auto select'**
  String get autoSelectNode;

  /// No description provided for @nodeMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get nodeMaintenance;

  /// No description provided for @nodeNotInSubscription.
  ///
  /// In en, this message translates to:
  /// **'Not in subscription yet; sync to use it'**
  String get nodeNotInSubscription;

  /// No description provided for @nodeRateTrafficHint.
  ///
  /// In en, this message translates to:
  /// **'Higher rate deducts more traffic: 1 GB on a 2x node counts as 2 GB.'**
  String get nodeRateTrafficHint;

  /// No description provided for @nodesEmptySignedOut.
  ///
  /// In en, this message translates to:
  /// **'Not signed in. Sign in or register and nodes will sync here automatically.'**
  String get nodesEmptySignedOut;

  /// No description provided for @nodesEmptyNoPlan.
  ///
  /// In en, this message translates to:
  /// **'Signed in, but no active plan. Buy a plan and nodes will appear automatically.'**
  String get nodesEmptyNoPlan;

  /// No description provided for @nodesEmptyNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Subscription has not synced yet. Refresh to retry, or sync again from the account page.'**
  String get nodesEmptyNotSynced;

  /// No description provided for @nodesEmptyNoNodes.
  ///
  /// In en, this message translates to:
  /// **'No nodes available from the server right now. Refresh later or contact support.'**
  String get nodesEmptyNoNodes;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'Sync failed. Check your network and retry.'**
  String get syncFailedRetry;

  /// No description provided for @configSyncDone.
  ///
  /// In en, this message translates to:
  /// **'Synced at {time}: {nodes} nodes, {groups} proxy groups'**
  String configSyncDone(String time, int nodes, int groups);

  /// No description provided for @configSyncOtherProfile.
  ///
  /// In en, this message translates to:
  /// **'Subscription updated, but another profile is in use. Switch to the panel subscription on the profiles page.'**
  String get configSyncOtherProfile;

  /// No description provided for @syncingAccount.
  ///
  /// In en, this message translates to:
  /// **'Syncing account and subscription…'**
  String get syncingAccount;

  /// No description provided for @subscriptionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your plan has expired. Renew to keep using it.'**
  String get subscriptionExpired;

  /// No description provided for @subscriptionTrafficExhausted.
  ///
  /// In en, this message translates to:
  /// **'Traffic is used up. Renew or reset traffic to continue.'**
  String get subscriptionTrafficExhausted;

  /// No description provided for @subscriptionDeviceLimit.
  ///
  /// In en, this message translates to:
  /// **'Too many devices online. Sign out another device.'**
  String get subscriptionDeviceLimit;

  /// No description provided for @announcements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get announcements;

  /// No description provided for @announcementsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No announcements'**
  String get announcementsEmpty;

  /// No description provided for @devices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devices;

  /// No description provided for @devicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No device records'**
  String get devicesEmpty;

  /// No description provided for @devicesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This panel does not provide a device list; check the panel website.'**
  String get devicesUnavailable;

  /// No description provided for @deviceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove device'**
  String get deviceRemove;

  /// No description provided for @currentDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get currentDevice;

  /// No description provided for @advancedPanelSettings.
  ///
  /// In en, this message translates to:
  /// **'Advanced (panel address)'**
  String get advancedPanelSettings;

  /// No description provided for @panelPresetHint.
  ///
  /// In en, this message translates to:
  /// **'The service address is preset; changing it can break sign-in.'**
  String get panelPresetHint;

  /// No description provided for @registerOrLogin.
  ///
  /// In en, this message translates to:
  /// **'Register / Sign in'**
  String get registerOrLogin;

  /// No description provided for @goBuyPlan.
  ///
  /// In en, this message translates to:
  /// **'Buy a plan'**
  String get goBuyPlan;

  /// No description provided for @updateSubscription.
  ///
  /// In en, this message translates to:
  /// **'Update subscription'**
  String get updateSubscription;

  /// No description provided for @featureHub.
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get featureHub;

  /// No description provided for @localPortsCopy.
  ///
  /// In en, this message translates to:
  /// **'Local ports (tap to copy)'**
  String get localPortsCopy;

  /// No description provided for @httpSocksPort.
  ///
  /// In en, this message translates to:
  /// **'HTTP / SOCKS5 mixed port'**
  String get httpSocksPort;

  /// No description provided for @tunPermissionHint.
  ///
  /// In en, this message translates to:
  /// **'TUN takes over all traffic; the system will ask for admin or VPN permission. Allow it in system settings if it fails.'**
  String get tunPermissionHint;

  /// No description provided for @customRulesDns.
  ///
  /// In en, this message translates to:
  /// **'Custom rules / DNS'**
  String get customRulesDns;

  /// No description provided for @realtimeLogsConnections.
  ///
  /// In en, this message translates to:
  /// **'Live logs / connections / DNS queries'**
  String get realtimeLogsConnections;

  /// No description provided for @autoFailover.
  ///
  /// In en, this message translates to:
  /// **'Auto best / failover'**
  String get autoFailover;

  /// No description provided for @autoFailoverDesc.
  ///
  /// In en, this message translates to:
  /// **'Auto groups in the subscription pick by delay and fail over; you can also auto-pick a node now.'**
  String get autoFailoverDesc;

  /// No description provided for @bootAutoConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect on boot'**
  String get bootAutoConnect;

  /// No description provided for @reconnectNetwork.
  ///
  /// In en, this message translates to:
  /// **'Reconnect / network change'**
  String get reconnectNetwork;

  /// No description provided for @reconnectNetworkDesc.
  ///
  /// In en, this message translates to:
  /// **'On network change the core is notified and rebuilds connections; after sleep, refresh diagnostics or reconnect if needed.'**
  String get reconnectNetworkDesc;

  /// No description provided for @exitStatus.
  ///
  /// In en, this message translates to:
  /// **'Exit status'**
  String get exitStatus;

  /// No description provided for @notYetSupported.
  ///
  /// In en, this message translates to:
  /// **'Not available in this version'**
  String get notYetSupported;

  /// No description provided for @nodeSelected.
  ///
  /// In en, this message translates to:
  /// **'Node selected'**
  String get nodeSelected;

  /// No description provided for @accountEntries.
  ///
  /// In en, this message translates to:
  /// **'Nodes / Account / Settings / Diagnostics'**
  String get accountEntries;

  /// No description provided for @overseasAppSelection.
  ///
  /// In en, this message translates to:
  /// **'Overseas app selection'**
  String get overseasAppSelection;

  /// No description provided for @overseasScenarioGeneral.
  ///
  /// In en, this message translates to:
  /// **'General overseas / browsing'**
  String get overseasScenarioGeneral;

  /// No description provided for @overseasScenarioAi.
  ///
  /// In en, this message translates to:
  /// **'AI apps'**
  String get overseasScenarioAi;

  /// No description provided for @overseasScenarioStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streaming / video'**
  String get overseasScenarioStreaming;

  /// No description provided for @overseasScenarioSocial.
  ///
  /// In en, this message translates to:
  /// **'Social / messaging'**
  String get overseasScenarioSocial;

  /// No description provided for @overseasScenarioHint.
  ///
  /// In en, this message translates to:
  /// **'AI apps exclude Hong Kong, Macao and mainland nodes; unknown regions are skipped'**
  String get overseasScenarioHint;

  /// No description provided for @overseasScenarioNoEligible.
  ///
  /// In en, this message translates to:
  /// **'No eligible node; nothing switched, so no Hong Kong/Macao node is used by mistake'**
  String get overseasScenarioNoEligible;

  /// No description provided for @overseasScenarioManualExcluded.
  ///
  /// In en, this message translates to:
  /// **'That node cannot serve the current AI app; connected as general overseas instead'**
  String get overseasScenarioManualExcluded;

  /// No description provided for @aiModels.
  ///
  /// In en, this message translates to:
  /// **'AI models'**
  String get aiModels;

  /// No description provided for @aiLoginFirst.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your BestHubs account first'**
  String get aiLoginFirst;

  /// No description provided for @aiLoginFirstDesc.
  ///
  /// In en, this message translates to:
  /// **'AI quota, models and app keys belong to your BestHubs account.'**
  String get aiLoginFirstDesc;

  /// No description provided for @aiGoAccount.
  ///
  /// In en, this message translates to:
  /// **'Go to account'**
  String get aiGoAccount;

  /// No description provided for @aiNoEntitlement.
  ///
  /// In en, this message translates to:
  /// **'No AI plan yet'**
  String get aiNoEntitlement;

  /// No description provided for @aiNoEntitlementDesc.
  ///
  /// In en, this message translates to:
  /// **'Choose an AI-only plan or a combo plan. VPN is not required for AI-only.'**
  String get aiNoEntitlementDesc;

  /// No description provided for @aiViewPlans.
  ///
  /// In en, this message translates to:
  /// **'View AI and combo plans'**
  String get aiViewPlans;

  /// No description provided for @aiQuota.
  ///
  /// In en, this message translates to:
  /// **'AI quota'**
  String get aiQuota;

  /// No description provided for @aiRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get aiRemaining;

  /// No description provided for @aiUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get aiUsed;

  /// No description provided for @aiReserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get aiReserved;

  /// No description provided for @aiExtraQuota.
  ///
  /// In en, this message translates to:
  /// **'Extra quota'**
  String get aiExtraQuota;

  /// No description provided for @aiKeyLimit.
  ///
  /// In en, this message translates to:
  /// **'App keys'**
  String get aiKeyLimit;

  /// No description provided for @aiConcurrency.
  ///
  /// In en, this message translates to:
  /// **'Concurrency'**
  String get aiConcurrency;

  /// No description provided for @aiExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get aiExpires;

  /// No description provided for @aiVpnTraffic.
  ///
  /// In en, this message translates to:
  /// **'VPN traffic'**
  String get aiVpnTraffic;

  /// No description provided for @aiModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get aiModel;

  /// No description provided for @aiModelSearch.
  ///
  /// In en, this message translates to:
  /// **'Search models'**
  String get aiModelSearch;

  /// No description provided for @aiModelsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No models available'**
  String get aiModelsEmpty;

  /// No description provided for @aiChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get aiChat;

  /// No description provided for @aiChatHint.
  ///
  /// In en, this message translates to:
  /// **'Ask anything'**
  String get aiChatHint;

  /// No description provided for @aiChatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get aiChatSend;

  /// No description provided for @aiChatEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pick a model and start chatting. History stays on this device only.'**
  String get aiChatEmpty;

  /// No description provided for @aiChatYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get aiChatYou;

  /// No description provided for @aiChatAssistant.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get aiChatAssistant;

  /// No description provided for @aiChatFailed.
  ///
  /// In en, this message translates to:
  /// **'Chat failed'**
  String get aiChatFailed;

  /// No description provided for @aiConnectApps.
  ///
  /// In en, this message translates to:
  /// **'Connect other apps'**
  String get aiConnectApps;

  /// No description provided for @aiNewKey.
  ///
  /// In en, this message translates to:
  /// **'New app key'**
  String get aiNewKey;

  /// No description provided for @aiKeyName.
  ///
  /// In en, this message translates to:
  /// **'App name'**
  String get aiKeyName;

  /// No description provided for @aiKeyNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Cursor'**
  String get aiKeyNameHint;

  /// No description provided for @aiKeySubquota.
  ///
  /// In en, this message translates to:
  /// **'Monthly sub-quota (CNY, optional)'**
  String get aiKeySubquota;

  /// No description provided for @aiKeyCreate.
  ///
  /// In en, this message translates to:
  /// **'Create key'**
  String get aiKeyCreate;

  /// No description provided for @aiKeyCreatedOnce.
  ///
  /// In en, this message translates to:
  /// **'Copy it now: the full key is shown only once.'**
  String get aiKeyCreatedOnce;

  /// No description provided for @aiBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get aiBaseUrl;

  /// No description provided for @aiApiKey.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get aiApiKey;

  /// No description provided for @aiCopyConfig.
  ///
  /// In en, this message translates to:
  /// **'Copy full config'**
  String get aiCopyConfig;

  /// No description provided for @aiCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get aiCopied;

  /// No description provided for @aiKeysEmpty.
  ///
  /// In en, this message translates to:
  /// **'No app keys yet'**
  String get aiKeysEmpty;

  /// No description provided for @aiKeyEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get aiKeyEnabled;

  /// No description provided for @aiKeyDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get aiKeyDisabled;

  /// No description provided for @aiKeyEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get aiKeyEnable;

  /// No description provided for @aiKeyDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get aiKeyDisable;

  /// No description provided for @aiKeyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get aiKeyDelete;

  /// No description provided for @aiKeyLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get aiKeyLastUsed;

  /// No description provided for @aiUsage.
  ///
  /// In en, this message translates to:
  /// **'Usage this month'**
  String get aiUsage;

  /// No description provided for @aiUsageCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get aiUsageCost;

  /// No description provided for @aiUsageRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get aiUsageRequests;

  /// No description provided for @aiUsageByModel.
  ///
  /// In en, this message translates to:
  /// **'By model'**
  String get aiUsageByModel;

  /// No description provided for @aiUsageByKey.
  ///
  /// In en, this message translates to:
  /// **'By app key'**
  String get aiUsageByKey;

  /// No description provided for @aiLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load AI info. Pull refresh to retry.'**
  String get aiLoadFailed;

  /// No description provided for @aiPlanTypeVpn.
  ///
  /// In en, this message translates to:
  /// **'VPN only'**
  String get aiPlanTypeVpn;

  /// No description provided for @aiPlanTypeAi.
  ///
  /// In en, this message translates to:
  /// **'AI only'**
  String get aiPlanTypeAi;

  /// No description provided for @aiPlanTypeCombo.
  ///
  /// In en, this message translates to:
  /// **'Combo'**
  String get aiPlanTypeCombo;

  /// No description provided for @aiPlanQuota.
  ///
  /// In en, this message translates to:
  /// **'AI quota / month'**
  String get aiPlanQuota;

  /// No description provided for @aiContextLength.
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get aiContextLength;

  /// No description provided for @navLinkVpn.
  ///
  /// In en, this message translates to:
  /// **'One-tap'**
  String get navLinkVpn;

  /// No description provided for @navNodeConfig.
  ///
  /// In en, this message translates to:
  /// **'Node settings'**
  String get navNodeConfig;

  /// No description provided for @navSelectModel.
  ///
  /// In en, this message translates to:
  /// **'AI Apps'**
  String get navSelectModel;

  /// No description provided for @appDisplayTitle.
  ///
  /// In en, this message translates to:
  /// **'BestHubs'**
  String get appDisplayTitle;

  /// No description provided for @navUserCenter.
  ///
  /// In en, this message translates to:
  /// **'User Center'**
  String get navUserCenter;

  /// No description provided for @navSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'System settings'**
  String get navSystemSettings;

  /// No description provided for @aiSectionModelSelect.
  ///
  /// In en, this message translates to:
  /// **'Choose a model'**
  String get aiSectionModelSelect;

  /// No description provided for @aiSectionModelApps.
  ///
  /// In en, this message translates to:
  /// **'Model apps'**
  String get aiSectionModelApps;

  /// No description provided for @aiSectionOneClick.
  ///
  /// In en, this message translates to:
  /// **'One-click setup'**
  String get aiSectionOneClick;

  /// No description provided for @aiTabModelsDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick a model from the server catalog and try it in the built-in chat.'**
  String get aiTabModelsDesc;

  /// No description provided for @aiTabAppsDesc.
  ///
  /// In en, this message translates to:
  /// **'Create virtual keys and share your monthly quota with each app.'**
  String get aiTabAppsDesc;

  /// No description provided for @aiTabOneClickDesc.
  ///
  /// In en, this message translates to:
  /// **'Copy a ready-made config and paste it into your favorite app to connect.'**
  String get aiTabOneClickDesc;

  /// No description provided for @aiModelDetailCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy note'**
  String get aiModelDetailCopy;

  /// No description provided for @aiModelDetailUsage.
  ///
  /// In en, this message translates to:
  /// **'How to use'**
  String get aiModelDetailUsage;

  /// No description provided for @aiModelDetailPrice.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get aiModelDetailPrice;

  /// No description provided for @aiModelDetailRank.
  ///
  /// In en, this message translates to:
  /// **'Directory rank'**
  String get aiModelDetailRank;

  /// No description provided for @aiModelDetailContext.
  ///
  /// In en, this message translates to:
  /// **'Context length'**
  String get aiModelDetailContext;

  /// No description provided for @aiModelDetailCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Capabilities'**
  String get aiModelDetailCapabilities;

  /// No description provided for @aiModelDetailInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get aiModelDetailInput;

  /// No description provided for @aiModelDetailOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get aiModelDetailOutput;

  /// No description provided for @aiModelDetailPerMillion.
  ///
  /// In en, this message translates to:
  /// **'per million tokens'**
  String get aiModelDetailPerMillion;

  /// No description provided for @aiModelDetailUpstreamPrice.
  ///
  /// In en, this message translates to:
  /// **'OpenRouter upstream price'**
  String get aiModelDetailUpstreamPrice;

  /// No description provided for @aiModelDetailNoPrice.
  ///
  /// In en, this message translates to:
  /// **'Unpriced'**
  String get aiModelDetailNoPrice;

  /// No description provided for @aiModelDetailFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get aiModelDetailFree;

  /// No description provided for @aiModelDetailUseChat.
  ///
  /// In en, this message translates to:
  /// **'Select this model on this page to chat with it directly'**
  String get aiModelDetailUseChat;

  /// No description provided for @aiModelDetailUseApps.
  ///
  /// In en, this message translates to:
  /// **'Other apps: choose OpenAI Compatible and fill in the Base URL, a new app key and the model ID'**
  String get aiModelDetailUseApps;

  /// No description provided for @aiModelDetailUseOneClick.
  ///
  /// In en, this message translates to:
  /// **'Pick a template on the One-click tab to copy a ready-made config'**
  String get aiModelDetailUseOneClick;

  /// No description provided for @aiModelDetailProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get aiModelDetailProvider;

  /// No description provided for @aiModelDetailModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get aiModelDetailModel;

  /// No description provided for @aiModelDetailTier.
  ///
  /// In en, this message translates to:
  /// **'Price tier'**
  String get aiModelDetailTier;

  /// No description provided for @aiOneClickDesc.
  ///
  /// In en, this message translates to:
  /// **'Copy a template and paste it into the app. Without a newly created key a placeholder is used; replace it with your app key.'**
  String get aiOneClickDesc;

  /// No description provided for @aiDefaultModel.
  ///
  /// In en, this message translates to:
  /// **'Default model'**
  String get aiDefaultModel;

  /// No description provided for @aiSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'AI settings'**
  String get aiSettingsSection;

  /// No description provided for @aiSettingBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'AI base URL'**
  String get aiSettingBaseUrl;

  /// No description provided for @aiSettingDefaultModel.
  ///
  /// In en, this message translates to:
  /// **'AI default model'**
  String get aiSettingDefaultModel;

  /// No description provided for @aiSettingCatalog.
  ///
  /// In en, this message translates to:
  /// **'AI model catalog'**
  String get aiSettingCatalog;

  /// No description provided for @aiSettingKeys.
  ///
  /// In en, this message translates to:
  /// **'AI app keys'**
  String get aiSettingKeys;

  /// No description provided for @aiSettingUsage.
  ///
  /// In en, this message translates to:
  /// **'AI usage and quota'**
  String get aiSettingUsage;

  /// No description provided for @aiSettingOneClick.
  ///
  /// In en, this message translates to:
  /// **'AI one-click setup'**
  String get aiSettingOneClick;

  /// No description provided for @scenePickDone.
  ///
  /// In en, this message translates to:
  /// **'Picked node {node} and model {model} for {scenario}'**
  String scenePickDone(String node, String model, String scenario);

  /// No description provided for @sceneModelPicked.
  ///
  /// In en, this message translates to:
  /// **'Picked model {model}'**
  String sceneModelPicked(String model);

  /// No description provided for @sceneReasonMapping.
  ///
  /// In en, this message translates to:
  /// **'Scene recommendation'**
  String get sceneReasonMapping;

  /// No description provided for @sceneReasonTask.
  ///
  /// In en, this message translates to:
  /// **'Task preference'**
  String get sceneReasonTask;

  /// No description provided for @sceneReasonProvider.
  ///
  /// In en, this message translates to:
  /// **'Same-vendor model'**
  String get sceneReasonProvider;

  /// No description provided for @sceneReasonCheapest.
  ///
  /// In en, this message translates to:
  /// **'Fast and cheap'**
  String get sceneReasonCheapest;

  /// No description provided for @sceneReasonDefault.
  ///
  /// In en, this message translates to:
  /// **'Default model'**
  String get sceneReasonDefault;

  /// No description provided for @sceneSummary.
  ///
  /// In en, this message translates to:
  /// **'Scene pick'**
  String get sceneSummary;

  /// No description provided for @sceneSummaryNode.
  ///
  /// In en, this message translates to:
  /// **'Node'**
  String get sceneSummaryNode;

  /// No description provided for @sceneSummaryModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get sceneSummaryModel;

  /// No description provided for @sceneReapply.
  ///
  /// In en, this message translates to:
  /// **'Re-pick model'**
  String get sceneReapply;

  /// No description provided for @sceneManualOverride.
  ///
  /// In en, this message translates to:
  /// **'Model changed manually; re-picked on next scene change'**
  String get sceneManualOverride;

  /// No description provided for @sceneVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying node connectivity…'**
  String get sceneVerifying;

  /// No description provided for @sceneVerifiedAt.
  ///
  /// In en, this message translates to:
  /// **'Verified {time}'**
  String sceneVerifiedAt(String time);

  /// No description provided for @sceneVerifyAllFailed.
  ///
  /// In en, this message translates to:
  /// **'No usable node for {scenario}; kept current connection'**
  String sceneVerifyAllFailed(String scenario);

  /// No description provided for @aiAppSelection.
  ///
  /// In en, this message translates to:
  /// **'Choose AI app'**
  String get aiAppSelection;

  /// No description provided for @aiAppGeneral.
  ///
  /// In en, this message translates to:
  /// **'General AI'**
  String get aiAppGeneral;

  /// No description provided for @aiTaskSelection.
  ///
  /// In en, this message translates to:
  /// **'Task preference'**
  String get aiTaskSelection;

  /// No description provided for @aiTaskDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get aiTaskDefault;

  /// No description provided for @aiTaskChat.
  ///
  /// In en, this message translates to:
  /// **'Everyday Q&A'**
  String get aiTaskChat;

  /// No description provided for @aiTaskCoding.
  ///
  /// In en, this message translates to:
  /// **'Coding'**
  String get aiTaskCoding;

  /// No description provided for @aiTaskTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get aiTaskTranslate;

  /// No description provided for @aiTaskLongform.
  ///
  /// In en, this message translates to:
  /// **'Papers / long reads'**
  String get aiTaskLongform;

  /// No description provided for @aiTaskWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing'**
  String get aiTaskWriting;

  /// No description provided for @aiTaskReview.
  ///
  /// In en, this message translates to:
  /// **'Code review'**
  String get aiTaskReview;

  /// No description provided for @aiQuotaWarning80.
  ///
  /// In en, this message translates to:
  /// **'80% of quota used; check your balance'**
  String get aiQuotaWarning80;

  /// No description provided for @aiQuotaWarning95.
  ///
  /// In en, this message translates to:
  /// **'95% of quota used; about to stop'**
  String get aiQuotaWarning95;

  /// No description provided for @aiQuotaExhausted.
  ///
  /// In en, this message translates to:
  /// **'AI quota exhausted; buy an add-on pack to continue'**
  String get aiQuotaExhausted;

  /// No description provided for @aiBuyOverage.
  ///
  /// In en, this message translates to:
  /// **'Buy AI add-on pack'**
  String get aiBuyOverage;

  /// No description provided for @aiModelAliases.
  ///
  /// In en, this message translates to:
  /// **'Aliases: {aliases}'**
  String aiModelAliases(String aliases);

  /// No description provided for @aiKeyAllowedModels.
  ///
  /// In en, this message translates to:
  /// **'Allowed models (all when unset)'**
  String get aiKeyAllowedModels;

  /// No description provided for @aiKeyAllowedModelsShort.
  ///
  /// In en, this message translates to:
  /// **'Models: '**
  String get aiKeyAllowedModelsShort;

  /// No description provided for @aiKeyExpiresDays.
  ///
  /// In en, this message translates to:
  /// **'Valid for (days, blank for no expiry)'**
  String get aiKeyExpiresDays;

  /// No description provided for @aiKeyTest.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get aiKeyTest;

  /// No description provided for @aiKeyTestOk.
  ///
  /// In en, this message translates to:
  /// **'Connection OK'**
  String get aiKeyTestOk;

  /// No description provided for @aiKeyTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get aiKeyTestFailed;

  /// No description provided for @subscriptionBanned.
  ///
  /// In en, this message translates to:
  /// **'Account banned; subscription cannot sync'**
  String get subscriptionBanned;

  /// No description provided for @globalDirectSceneWarning.
  ///
  /// In en, this message translates to:
  /// **'Global mode is set to DIRECT; scene picks have no effect'**
  String get globalDirectSceneWarning;

  /// No description provided for @sceneVerifiedExpired.
  ///
  /// In en, this message translates to:
  /// **'Verification expired'**
  String get sceneVerifiedExpired;

  /// No description provided for @sceneManualNode.
  ///
  /// In en, this message translates to:
  /// **'Node changed manually'**
  String get sceneManualNode;

  /// No description provided for @sceneStartFailed.
  ///
  /// In en, this message translates to:
  /// **'VPN failed to start; kept the previous scene and node'**
  String get sceneStartFailed;

  /// No description provided for @coreNotStartedTip.
  ///
  /// In en, this message translates to:
  /// **'The connection core is not running yet; connect first, then try again'**
  String get coreNotStartedTip;

  /// No description provided for @aiKeySubquotaInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid sub-quota; enter an amount above 0 (blank = unlimited)'**
  String get aiKeySubquotaInvalid;

  /// No description provided for @aiKeyExpiryInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid validity; enter 1–3650 days (blank = no expiry)'**
  String get aiKeyExpiryInvalid;

  /// No description provided for @aiKeyDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this key? This cannot be undone.'**
  String get aiKeyDeleteConfirm;

  /// No description provided for @aiKeyShowSecret.
  ///
  /// In en, this message translates to:
  /// **'Show key'**
  String get aiKeyShowSecret;

  /// No description provided for @aiKeyHideSecret.
  ///
  /// In en, this message translates to:
  /// **'Hide key'**
  String get aiKeyHideSecret;

  /// No description provided for @aiOneClickNoKey.
  ///
  /// In en, this message translates to:
  /// **'No key yet; create one under Connect apps before copying a config'**
  String get aiOneClickNoKey;

  /// No description provided for @aiTabChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get aiTabChat;

  /// No description provided for @aiTabModelConfig.
  ///
  /// In en, this message translates to:
  /// **'Model setup'**
  String get aiTabModelConfig;

  /// No description provided for @aiTabAppRecommend.
  ///
  /// In en, this message translates to:
  /// **'App picks'**
  String get aiTabAppRecommend;

  /// No description provided for @aiTabChatDesc.
  ///
  /// In en, this message translates to:
  /// **'A model is auto-configured on open; tap the model name to switch.'**
  String get aiTabChatDesc;

  /// No description provided for @aiTabModelConfigDesc.
  ///
  /// In en, this message translates to:
  /// **'Featured models from seven providers, with setup methods, parameters, keys and one-click configs.'**
  String get aiTabModelConfigDesc;

  /// No description provided for @aiTabAppRecommendDesc.
  ///
  /// In en, this message translates to:
  /// **'Popular AI apps with official per-platform downloads; opening one switches to its scene.'**
  String get aiTabAppRecommendDesc;

  /// No description provided for @aiChatAutoConfigured.
  ///
  /// In en, this message translates to:
  /// **'Auto-configured: {model} · {scene}'**
  String aiChatAutoConfigured(String model, String scene);

  /// No description provided for @aiChatSelectedConfigured.
  ///
  /// In en, this message translates to:
  /// **'Selected and auto-configured: {model}'**
  String aiChatSelectedConfigured(String model);

  /// No description provided for @aiChatAutoOption.
  ///
  /// In en, this message translates to:
  /// **'Auto (pick by scene)'**
  String get aiChatAutoOption;

  /// No description provided for @aiChatPickModel.
  ///
  /// In en, this message translates to:
  /// **'Choose a model'**
  String get aiChatPickModel;

  /// No description provided for @aiChatSearchAll.
  ///
  /// In en, this message translates to:
  /// **'Search all models'**
  String get aiChatSearchAll;

  /// No description provided for @aiChatNew.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get aiChatNew;

  /// No description provided for @aiChatSessions.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get aiChatSessions;

  /// No description provided for @aiChatNoSessions.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get aiChatNoSessions;

  /// No description provided for @aiChatToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get aiChatToday;

  /// No description provided for @aiChatYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get aiChatYesterday;

  /// No description provided for @aiChatEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get aiChatEarlier;

  /// No description provided for @aiChatDeleteSession.
  ///
  /// In en, this message translates to:
  /// **'Delete chat'**
  String get aiChatDeleteSession;

  /// No description provided for @aiChatDeleteSessionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this chat? This cannot be undone.'**
  String get aiChatDeleteSessionConfirm;

  /// No description provided for @aiChatCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get aiChatCopy;

  /// No description provided for @aiChatRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get aiChatRegenerate;

  /// No description provided for @aiChatParams.
  ///
  /// In en, this message translates to:
  /// **'Parameters'**
  String get aiChatParams;

  /// No description provided for @aiChatPresetBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get aiChatPresetBalanced;

  /// No description provided for @aiChatPresetCreative.
  ///
  /// In en, this message translates to:
  /// **'Creative'**
  String get aiChatPresetCreative;

  /// No description provided for @aiChatPresetStrict.
  ///
  /// In en, this message translates to:
  /// **'Precise'**
  String get aiChatPresetStrict;

  /// No description provided for @aiChatAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get aiChatAdvanced;

  /// No description provided for @aiChatTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get aiChatTemperature;

  /// No description provided for @aiChatMaxOutput.
  ///
  /// In en, this message translates to:
  /// **'Max output'**
  String get aiChatMaxOutput;

  /// No description provided for @aiChatQuotaLeft.
  ///
  /// In en, this message translates to:
  /// **'Quota left {amount}'**
  String aiChatQuotaLeft(String amount);

  /// No description provided for @aiChatNoQuotaGuide.
  ///
  /// In en, this message translates to:
  /// **'Quota exhausted or no AI plan yet. Visit the shop to continue.'**
  String get aiChatNoQuotaGuide;

  /// No description provided for @aiChatGoShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get aiChatGoShop;

  /// No description provided for @aiChatImageAdd.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get aiChatImageAdd;

  /// No description provided for @aiChatImageUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This model cannot read images. Switch to a vision model.'**
  String get aiChatImageUnsupported;

  /// No description provided for @aiChatImageDisabled.
  ///
  /// In en, this message translates to:
  /// **'Image input is turned off in panel settings.'**
  String get aiChatImageDisabled;

  /// No description provided for @aiChatImageAttached.
  ///
  /// In en, this message translates to:
  /// **'Image attached'**
  String get aiChatImageAttached;

  /// No description provided for @aiChatImageRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get aiChatImageRemove;

  /// No description provided for @aiChatDowngraded.
  ///
  /// In en, this message translates to:
  /// **'{model} is unavailable; switched to {fallback} from the same provider'**
  String aiChatDowngraded(String model, String fallback);

  /// No description provided for @aiChatSceneChanged.
  ///
  /// In en, this message translates to:
  /// **'Scene changed; auto-configured {model}'**
  String aiChatSceneChanged(String model);

  /// No description provided for @aiChatPromptWrite.
  ///
  /// In en, this message translates to:
  /// **'Help me write: '**
  String get aiChatPromptWrite;

  /// No description provided for @aiChatPromptExplain.
  ///
  /// In en, this message translates to:
  /// **'Explain: '**
  String get aiChatPromptExplain;

  /// No description provided for @aiChatPromptTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate to English: '**
  String get aiChatPromptTranslate;

  /// No description provided for @aiChatPromptCode.
  ///
  /// In en, this message translates to:
  /// **'Help me code: '**
  String get aiChatPromptCode;

  /// No description provided for @aiChatThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get aiChatThinking;

  /// No description provided for @aiModelFeaturedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Models pending sync'**
  String get aiModelFeaturedEmpty;

  /// No description provided for @aiPriceTierFlagship.
  ///
  /// In en, this message translates to:
  /// **'Flagship'**
  String get aiPriceTierFlagship;

  /// No description provided for @aiPriceTierStandard.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get aiPriceTierStandard;

  /// No description provided for @aiPriceTierEconomy.
  ///
  /// In en, this message translates to:
  /// **'Economy'**
  String get aiPriceTierEconomy;

  /// No description provided for @aiPriceTierFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get aiPriceTierFree;

  /// No description provided for @aiModelMaxOutput.
  ///
  /// In en, this message translates to:
  /// **'Max output'**
  String get aiModelMaxOutput;

  /// No description provided for @aiModelPriceCny.
  ///
  /// In en, this message translates to:
  /// **'In ¥{input} / Out ¥{output} per 1M tokens'**
  String aiModelPriceCny(String input, String output);

  /// No description provided for @aiUseInChat.
  ///
  /// In en, this message translates to:
  /// **'Chat in this app'**
  String get aiUseInChat;

  /// No description provided for @aiUseInChatDesc.
  ///
  /// In en, this message translates to:
  /// **'Zero setup: tap Go to chat and it is configured for you.'**
  String get aiUseInChatDesc;

  /// No description provided for @aiGoChat.
  ///
  /// In en, this message translates to:
  /// **'Go to chat'**
  String get aiGoChat;

  /// No description provided for @aiUseThirdParty.
  ///
  /// In en, this message translates to:
  /// **'Use in third-party apps'**
  String get aiUseThirdParty;

  /// No description provided for @aiUseThirdPartyDesc.
  ///
  /// In en, this message translates to:
  /// **'Base URL, model ID and a virtual key; copy a ready-made config per app.'**
  String get aiUseThirdPartyDesc;

  /// No description provided for @aiUseApi.
  ///
  /// In en, this message translates to:
  /// **'Direct API'**
  String get aiUseApi;

  /// No description provided for @aiUseApiDesc.
  ///
  /// In en, this message translates to:
  /// **'Endpoints marked per model, with a curl example.'**
  String get aiUseApiDesc;

  /// No description provided for @aiEndpointSupported.
  ///
  /// In en, this message translates to:
  /// **'Supported'**
  String get aiEndpointSupported;

  /// No description provided for @aiEndpointUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Not supported'**
  String get aiEndpointUnsupported;

  /// No description provided for @aiCurlExample.
  ///
  /// In en, this message translates to:
  /// **'curl example'**
  String get aiCurlExample;

  /// No description provided for @aiCopyText.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get aiCopyText;

  /// No description provided for @aiSetDefaultModel.
  ///
  /// In en, this message translates to:
  /// **'Set as chat default'**
  String get aiSetDefaultModel;

  /// No description provided for @aiDefaultModelSet.
  ///
  /// In en, this message translates to:
  /// **'Chat default set to {model}'**
  String aiDefaultModelSet(String model);

  /// No description provided for @aiIsDefaultModel.
  ///
  /// In en, this message translates to:
  /// **'Current chat default'**
  String get aiIsDefaultModel;

  /// No description provided for @aiParamTable.
  ///
  /// In en, this message translates to:
  /// **'Parameters'**
  String get aiParamTable;

  /// No description provided for @aiParamRange.
  ///
  /// In en, this message translates to:
  /// **'Adjustable range'**
  String get aiParamRange;

  /// No description provided for @aiParamConcurrency.
  ///
  /// In en, this message translates to:
  /// **'Concurrency / RPM'**
  String get aiParamConcurrency;

  /// No description provided for @aiParamBilling.
  ///
  /// In en, this message translates to:
  /// **'Billing'**
  String get aiParamBilling;

  /// No description provided for @aiParamBillingDesc.
  ///
  /// In en, this message translates to:
  /// **'Reserved first, settled on actual usage'**
  String get aiParamBillingDesc;

  /// No description provided for @aiUserDefaultParams.
  ///
  /// In en, this message translates to:
  /// **'My default parameters'**
  String get aiUserDefaultParams;

  /// No description provided for @aiUserDefaultParamsDesc.
  ///
  /// In en, this message translates to:
  /// **'Applied automatically in chat; adjustable per chat.'**
  String get aiUserDefaultParamsDesc;

  /// No description provided for @aiSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get aiSave;

  /// No description provided for @aiResetDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to model defaults'**
  String get aiResetDefaults;

  /// No description provided for @aiParamsSaved.
  ///
  /// In en, this message translates to:
  /// **'Parameters saved'**
  String get aiParamsSaved;

  /// No description provided for @aiKeyEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Create a virtual key below; configs use a placeholder until then.'**
  String get aiKeyEntryHint;

  /// No description provided for @aiAllModels.
  ///
  /// In en, this message translates to:
  /// **'Full catalog'**
  String get aiAllModels;

  /// No description provided for @aiFeaturedModels.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get aiFeaturedModels;

  /// No description provided for @aiCapVision.
  ///
  /// In en, this message translates to:
  /// **'Vision'**
  String get aiCapVision;

  /// No description provided for @aiCapTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get aiCapTools;

  /// No description provided for @aiCapReasoning.
  ///
  /// In en, this message translates to:
  /// **'Reasoning'**
  String get aiCapReasoning;

  /// No description provided for @aiCapStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get aiCapStreaming;

  /// No description provided for @aiAppCurrentPlatform.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get aiAppCurrentPlatform;

  /// No description provided for @aiAppOtherPlatforms.
  ///
  /// In en, this message translates to:
  /// **'Other platforms'**
  String get aiAppOtherPlatforms;

  /// No description provided for @aiAppDownload.
  ///
  /// In en, this message translates to:
  /// **'Download / Open'**
  String get aiAppDownload;

  /// No description provided for @aiAppPlatformWeb.
  ///
  /// In en, this message translates to:
  /// **'Web'**
  String get aiAppPlatformWeb;

  /// No description provided for @aiAppSceneLinked.
  ///
  /// In en, this message translates to:
  /// **'Switched to the {app} scene with a verified node'**
  String aiAppSceneLinked(String app);

  /// No description provided for @aiAppSceneFailed.
  ///
  /// In en, this message translates to:
  /// **'Scene pick failed; current connection kept. You can still open the download.'**
  String get aiAppSceneFailed;

  /// No description provided for @aiAppOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the link'**
  String get aiAppOpenFailed;

  /// No description provided for @aiAppFallbackNote.
  ///
  /// In en, this message translates to:
  /// **'Built-in list; refreshes when online.'**
  String get aiAppFallbackNote;

  /// No description provided for @aiAppRegion.
  ///
  /// In en, this message translates to:
  /// **'Region availability'**
  String get aiAppRegion;

  /// No description provided for @aiUsageRange7.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get aiUsageRange7;

  /// No description provided for @aiUsageRange30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get aiUsageRange30;

  /// No description provided for @aiUsageRangeMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get aiUsageRangeMonth;

  /// No description provided for @aiUsageQuotaOverview.
  ///
  /// In en, this message translates to:
  /// **'Quota'**
  String get aiUsageQuotaOverview;

  /// No description provided for @aiUsageRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get aiUsageRemaining;

  /// No description provided for @aiUsageUsedPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% used'**
  String aiUsageUsedPercent(String percent);

  /// No description provided for @aiUsageAddon.
  ///
  /// In en, this message translates to:
  /// **'Add-on pack'**
  String get aiUsageAddon;

  /// No description provided for @aiUsageAddonRemaining.
  ///
  /// In en, this message translates to:
  /// **'Add-on left {amount}'**
  String aiUsageAddonRemaining(String amount);

  /// No description provided for @aiUsageAddonExpires.
  ///
  /// In en, this message translates to:
  /// **'Add-on expires {date}'**
  String aiUsageAddonExpires(String date);

  /// No description provided for @aiUsageDailyTrend.
  ///
  /// In en, this message translates to:
  /// **'Daily spend'**
  String get aiUsageDailyTrend;

  /// No description provided for @aiUsageDayDetail.
  ///
  /// In en, this message translates to:
  /// **'{date}: {cost}, {requests} requests, {tokens} tokens'**
  String aiUsageDayDetail(
    String date,
    String cost,
    String requests,
    String tokens,
  );

  /// No description provided for @aiUsageByModelShare.
  ///
  /// In en, this message translates to:
  /// **'By model'**
  String get aiUsageByModelShare;

  /// No description provided for @aiUsageBySource.
  ///
  /// In en, this message translates to:
  /// **'By source'**
  String get aiUsageBySource;

  /// No description provided for @aiUsageSourceChat.
  ///
  /// In en, this message translates to:
  /// **'In-app chat'**
  String get aiUsageSourceChat;

  /// No description provided for @aiUsageSourceKey.
  ///
  /// In en, this message translates to:
  /// **'Virtual keys'**
  String get aiUsageSourceKey;

  /// No description provided for @aiUsageTokenTrend.
  ///
  /// In en, this message translates to:
  /// **'Token trend'**
  String get aiUsageTokenTrend;

  /// No description provided for @aiUsageInputTokens.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get aiUsageInputTokens;

  /// No description provided for @aiUsageOutputTokens.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get aiUsageOutputTokens;

  /// No description provided for @aiUsageForecast.
  ///
  /// In en, this message translates to:
  /// **'Runway forecast'**
  String get aiUsageForecast;

  /// No description provided for @aiUsageForecastDays.
  ///
  /// In en, this message translates to:
  /// **'At {avg}/day (last 7 days), about {days} days left (until {date})'**
  String aiUsageForecastDays(String avg, String days, String date);

  /// No description provided for @aiUsageForecastNone.
  ///
  /// In en, this message translates to:
  /// **'No spend in the last 7 days; no forecast yet.'**
  String get aiUsageForecastNone;

  /// No description provided for @aiUsageMonthCompare.
  ///
  /// In en, this message translates to:
  /// **'This month vs last'**
  String get aiUsageMonthCompare;

  /// No description provided for @aiUsageThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get aiUsageThisMonth;

  /// No description provided for @aiUsageLastMonthSame.
  ///
  /// In en, this message translates to:
  /// **'Last month, same period'**
  String get aiUsageLastMonthSame;

  /// No description provided for @aiUsageLastMonthTotal.
  ///
  /// In en, this message translates to:
  /// **'Last month total'**
  String get aiUsageLastMonthTotal;

  /// No description provided for @aiUsageMonthChange.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs last month same period'**
  String aiUsageMonthChange(String percent);

  /// No description provided for @aiUsageNoData.
  ///
  /// In en, this message translates to:
  /// **'No usage data yet'**
  String get aiUsageNoData;

  /// No description provided for @aiUsageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load usage. Tap to retry.'**
  String get aiUsageLoadFailed;

  /// No description provided for @aiUsagePeriodEnd.
  ///
  /// In en, this message translates to:
  /// **'Quota period ends {date}'**
  String aiUsagePeriodEnd(String date);

  /// No description provided for @aiUsageTotalCost.
  ///
  /// In en, this message translates to:
  /// **'Spend in range'**
  String get aiUsageTotalCost;

  /// No description provided for @aiUsageTotalTokens.
  ///
  /// In en, this message translates to:
  /// **'Tokens in range'**
  String get aiUsageTotalTokens;

  /// No description provided for @aiChatDefaultModelHint.
  ///
  /// In en, this message translates to:
  /// **'Chat default model'**
  String get aiChatDefaultModelHint;

  /// No description provided for @advancedSettings.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings'**
  String get advancedSettings;

  /// No description provided for @authEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get authEmailHint;

  /// No description provided for @authPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get authPasswordHint;

  /// No description provided for @authConfirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password again'**
  String get authConfirmPasswordHint;

  /// No description provided for @authCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the email code'**
  String get authCodeHint;

  /// No description provided for @authEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get authEmailInvalid;

  /// No description provided for @authToRegister.
  ///
  /// In en, this message translates to:
  /// **'No account yet? Register'**
  String get authToRegister;

  /// No description provided for @authToLogin.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get authToLogin;

  /// No description provided for @scenePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Scene quick pick'**
  String get scenePickTitle;

  /// No description provided for @scenePickAction.
  ///
  /// In en, this message translates to:
  /// **'Pick best node'**
  String get scenePickAction;

  /// No description provided for @sceneGeneral.
  ///
  /// In en, this message translates to:
  /// **'Cross-border'**
  String get sceneGeneral;

  /// No description provided for @sceneOfficeSocial.
  ///
  /// In en, this message translates to:
  /// **'Office & social'**
  String get sceneOfficeSocial;

  /// No description provided for @sceneSmart.
  ///
  /// In en, this message translates to:
  /// **'Smart routing'**
  String get sceneSmart;

  /// No description provided for @sceneGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global proxy'**
  String get sceneGlobal;

  /// No description provided for @sceneGlobalActive.
  ///
  /// In en, this message translates to:
  /// **'Global mode: all traffic uses the selected node, no splitting'**
  String get sceneGlobalActive;

  /// No description provided for @sceneStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get sceneStreaming;

  /// No description provided for @sceneSocial.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get sceneSocial;

  /// No description provided for @scenePickLoginHint.
  ///
  /// In en, this message translates to:
  /// **'Log in to use scene quick pick'**
  String get scenePickLoginHint;

  /// No description provided for @scenePickNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get scenePickNotVerified;

  /// No description provided for @scenePickNoNode.
  ///
  /// In en, this message translates to:
  /// **'No node available'**
  String get scenePickNoNode;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navConfig.
  ///
  /// In en, this message translates to:
  /// **'Config'**
  String get navConfig;

  /// No description provided for @navMine.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get navMine;

  /// No description provided for @navConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get navConnect;

  /// No description provided for @navApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get navApps;

  /// No description provided for @homeRouteScene.
  ///
  /// In en, this message translates to:
  /// **'Scene'**
  String get homeRouteScene;

  /// No description provided for @homeRouteConfig.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get homeRouteConfig;

  /// No description provided for @homeRouteProxy.
  ///
  /// In en, this message translates to:
  /// **'Proxy'**
  String get homeRouteProxy;

  /// No description provided for @homeConnectivityTest.
  ///
  /// In en, this message translates to:
  /// **'Connectivity test'**
  String get homeConnectivityTest;

  /// No description provided for @homeConnectivityTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing'**
  String get homeConnectivityTesting;

  /// No description provided for @homeConnectivityCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get homeConnectivityCancel;

  /// No description provided for @homeConnectivityStepNode.
  ///
  /// In en, this message translates to:
  /// **'Node connectivity and delay'**
  String get homeConnectivityStepNode;

  /// No description provided for @homeConnectivityStepOverseas.
  ///
  /// In en, this message translates to:
  /// **'Overseas domain reachability'**
  String get homeConnectivityStepOverseas;

  /// No description provided for @homeConnectivityNodeOk.
  ///
  /// In en, this message translates to:
  /// **'{name} reachable, {ms} ms'**
  String homeConnectivityNodeOk(String name, String ms);

  /// No description provided for @homeConnectivityNodeFail.
  ///
  /// In en, this message translates to:
  /// **'{name} unreachable: {reason}'**
  String homeConnectivityNodeFail(String name, String reason);

  /// No description provided for @homeConnectivityOverseasOk.
  ///
  /// In en, this message translates to:
  /// **'Overseas domain reachable, {ms} ms'**
  String homeConnectivityOverseasOk(String ms);

  /// No description provided for @homeConnectivityOverseasFail.
  ///
  /// In en, this message translates to:
  /// **'Overseas domain unreachable: {reason}'**
  String homeConnectivityOverseasFail(String reason);

  /// No description provided for @homeConnectivityNoNode.
  ///
  /// In en, this message translates to:
  /// **'No node selected; pick a node first'**
  String get homeConnectivityNoNode;

  /// No description provided for @homeConnectivityCancelled.
  ///
  /// In en, this message translates to:
  /// **'Test cancelled'**
  String get homeConnectivityCancelled;

  /// No description provided for @homeConnectivityReasonTimeout.
  ///
  /// In en, this message translates to:
  /// **'timed out, the node may be unavailable'**
  String get homeConnectivityReasonTimeout;

  /// No description provided for @homeConnectivityReasonNotConnected.
  ///
  /// In en, this message translates to:
  /// **'not connected; turn the connection on and retry'**
  String get homeConnectivityReasonNotConnected;

  /// No description provided for @homeNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get homeNotConnected;

  /// No description provided for @homeConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get homeConnected;

  /// No description provided for @homeNoNodes.
  ///
  /// In en, this message translates to:
  /// **'No nodes yet. Sync your subscription first.'**
  String get homeNoNodes;

  /// No description provided for @configSubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription & config'**
  String get configSubscription;

  /// No description provided for @configRulesRouting.
  ///
  /// In en, this message translates to:
  /// **'Rules & routing'**
  String get configRulesRouting;

  /// No description provided for @configVpnTraffic.
  ///
  /// In en, this message translates to:
  /// **'VPN traffic'**
  String get configVpnTraffic;

  /// No description provided for @configTokenTraffic.
  ///
  /// In en, this message translates to:
  /// **'Token usage'**
  String get configTokenTraffic;

  /// No description provided for @configAiModel.
  ///
  /// In en, this message translates to:
  /// **'AI model setup'**
  String get configAiModel;

  /// No description provided for @mineOverallUsage.
  ///
  /// In en, this message translates to:
  /// **'Overall usage'**
  String get mineOverallUsage;

  /// No description provided for @usageMoreQuery.
  ///
  /// In en, this message translates to:
  /// **'More queries'**
  String get usageMoreQuery;

  /// No description provided for @usageLast5Days.
  ///
  /// In en, this message translates to:
  /// **'Last 5 days'**
  String get usageLast5Days;

  /// No description provided for @usageRange30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get usageRange30;

  /// No description provided for @usageRangeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get usageRangeCustom;

  /// No description provided for @usageExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV (copy)'**
  String get usageExportCsv;

  /// No description provided for @subscriptionRenew.
  ///
  /// In en, this message translates to:
  /// **'Renew / buy'**
  String get subscriptionRenew;

  /// No description provided for @subscriptionExhausted.
  ///
  /// In en, this message translates to:
  /// **'VPN traffic exhausted'**
  String get subscriptionExhausted;

  /// No description provided for @tokenExhausted.
  ///
  /// In en, this message translates to:
  /// **'Token quota exhausted'**
  String get tokenExhausted;

  /// No description provided for @ruleTest.
  ///
  /// In en, this message translates to:
  /// **'Test a rule'**
  String get ruleTest;

  /// No description provided for @ruleTestHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a domain, e.g. example.com'**
  String get ruleTestHint;

  /// No description provided for @ruleTestNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No added rule matches; the profile rules decide.'**
  String get ruleTestNoMatch;

  /// No description provided for @startupNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No active plan yet. Pick a plan to continue.'**
  String get startupNoPlan;

  /// No description provided for @startupExpired.
  ///
  /// In en, this message translates to:
  /// **'Your plan has expired. Renew to continue.'**
  String get startupExpired;

  /// No description provided for @startupExhausted.
  ///
  /// In en, this message translates to:
  /// **'Your traffic is exhausted. Renew to continue.'**
  String get startupExhausted;

  /// No description provided for @overallUsageDesc.
  ///
  /// In en, this message translates to:
  /// **'VPN and AI usage together: trend and share.'**
  String get overallUsageDesc;

  /// No description provided for @configCurrentSubscription.
  ///
  /// In en, this message translates to:
  /// **'Current subscription'**
  String get configCurrentSubscription;

  /// No description provided for @configUpdateSubscription.
  ///
  /// In en, this message translates to:
  /// **'Update subscription'**
  String get configUpdateSubscription;

  /// No description provided for @aiModelSetupMethods.
  ///
  /// In en, this message translates to:
  /// **'Setup for other apps (tap to copy)'**
  String get aiModelSetupMethods;

  /// No description provided for @aiDrawerHistory.
  ///
  /// In en, this message translates to:
  /// **'Chat history'**
  String get aiDrawerHistory;

  /// No description provided for @aiChatSearchSessions.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get aiChatSearchSessions;

  /// No description provided for @aiChatStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get aiChatStop;

  /// No description provided for @aiChatEditResend.
  ///
  /// In en, this message translates to:
  /// **'Edit & resend'**
  String get aiChatEditResend;

  /// No description provided for @aiChatAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get aiChatAttach;

  /// No description provided for @aiChatFileAttached.
  ///
  /// In en, this message translates to:
  /// **'File attached'**
  String get aiChatFileAttached;

  /// No description provided for @aiChatVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice input'**
  String get aiChatVoice;

  /// No description provided for @aiChatVoiceUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Voice input is not available on this device; use keyboard dictation or type.'**
  String get aiChatVoiceUnsupported;

  /// No description provided for @aiChatReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get aiChatReadAloud;

  /// No description provided for @aiChatTemporary.
  ///
  /// In en, this message translates to:
  /// **'Temporary chat'**
  String get aiChatTemporary;

  /// No description provided for @aiChatTemporaryDesc.
  ///
  /// In en, this message translates to:
  /// **'This chat is not saved to history and does not use memory.'**
  String get aiChatTemporaryDesc;

  /// No description provided for @aiToolWebSearch.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get aiToolWebSearch;

  /// No description provided for @aiToolImageGen.
  ///
  /// In en, this message translates to:
  /// **'Image generation'**
  String get aiToolImageGen;

  /// No description provided for @aiToolProcess.
  ///
  /// In en, this message translates to:
  /// **'Tool activity'**
  String get aiToolProcess;

  /// No description provided for @aiSetModelTrial.
  ///
  /// In en, this message translates to:
  /// **'Model trial'**
  String get aiSetModelTrial;

  /// No description provided for @aiSetModelTrialDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap a model to auto-configure the chat with its parameters; context is kept.'**
  String get aiSetModelTrialDesc;

  /// No description provided for @aiSetAssistants.
  ///
  /// In en, this message translates to:
  /// **'Assistants'**
  String get aiSetAssistants;

  /// No description provided for @aiSetTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get aiSetTools;

  /// No description provided for @aiSetMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get aiSetMemory;

  /// No description provided for @aiSetData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get aiSetData;

  /// No description provided for @aiSetAccess.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get aiSetAccess;

  /// No description provided for @aiSetAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get aiSetAppearance;

  /// No description provided for @aiCustomInstruction.
  ///
  /// In en, this message translates to:
  /// **'Custom instructions'**
  String get aiCustomInstruction;

  /// No description provided for @aiCustomInstructionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Be concise, conclusion first'**
  String get aiCustomInstructionHint;

  /// No description provided for @aiAssistantNew.
  ///
  /// In en, this message translates to:
  /// **'New assistant'**
  String get aiAssistantNew;

  /// No description provided for @aiAssistantName.
  ///
  /// In en, this message translates to:
  /// **'Assistant name'**
  String get aiAssistantName;

  /// No description provided for @aiAssistantDesc.
  ///
  /// In en, this message translates to:
  /// **'One-line description'**
  String get aiAssistantDesc;

  /// No description provided for @aiAssistantPrompt.
  ///
  /// In en, this message translates to:
  /// **'System prompt'**
  String get aiAssistantPrompt;

  /// No description provided for @aiAssistantUse.
  ///
  /// In en, this message translates to:
  /// **'Use this assistant'**
  String get aiAssistantUse;

  /// No description provided for @aiAssistantCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current assistant'**
  String get aiAssistantCurrent;

  /// No description provided for @aiAssistantNone.
  ///
  /// In en, this message translates to:
  /// **'No assistant'**
  String get aiAssistantNone;

  /// No description provided for @aiAssistantDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this assistant?'**
  String get aiAssistantDeleteConfirm;

  /// No description provided for @aiToolWebSearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Searches the web before answering, billed per use from AI quota.'**
  String get aiToolWebSearchDesc;

  /// No description provided for @aiToolImageUnderstanding.
  ///
  /// In en, this message translates to:
  /// **'Image understanding'**
  String get aiToolImageUnderstanding;

  /// No description provided for @aiToolImageUnderstandingDesc.
  ///
  /// In en, this message translates to:
  /// **'Attach an image in the composer; vision models answer about it.'**
  String get aiToolImageUnderstandingDesc;

  /// No description provided for @aiToolFileParse.
  ///
  /// In en, this message translates to:
  /// **'File parsing'**
  String get aiToolFileParse;

  /// No description provided for @aiToolFileParseDesc.
  ///
  /// In en, this message translates to:
  /// **'Attach a text file in the composer; its content is sent with the message.'**
  String get aiToolFileParseDesc;

  /// No description provided for @aiToolImageGenDesc.
  ///
  /// In en, this message translates to:
  /// **'Describe an image to generate it, billed per image from AI quota.'**
  String get aiToolImageGenDesc;

  /// No description provided for @aiToolVoiceDesc.
  ///
  /// In en, this message translates to:
  /// **'Voice input and read-aloud via device speech services.'**
  String get aiToolVoiceDesc;

  /// No description provided for @aiToolPerUse.
  ///
  /// In en, this message translates to:
  /// **'About per use'**
  String get aiToolPerUse;

  /// No description provided for @aiToolPerImage.
  ///
  /// In en, this message translates to:
  /// **'About per image'**
  String get aiToolPerImage;

  /// No description provided for @aiMemoryEnabled.
  ///
  /// In en, this message translates to:
  /// **'Cross-chat memory'**
  String get aiMemoryEnabled;

  /// No description provided for @aiMemoryDesc.
  ///
  /// In en, this message translates to:
  /// **'When on, memory entries are provided to the model each chat; temporary chats skip them.'**
  String get aiMemoryDesc;

  /// No description provided for @aiMemoryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add memory'**
  String get aiMemoryAdd;

  /// No description provided for @aiMemoryHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. I live in Hong Kong and prefer concise answers'**
  String get aiMemoryHint;

  /// No description provided for @aiMemoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No memory entries yet'**
  String get aiMemoryEmpty;

  /// No description provided for @aiMemoryClear.
  ///
  /// In en, this message translates to:
  /// **'Clear all memory'**
  String get aiMemoryClear;

  /// No description provided for @aiMemoryClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear all memory entries?'**
  String get aiMemoryClearConfirm;

  /// No description provided for @aiDataExport.
  ///
  /// In en, this message translates to:
  /// **'Export history'**
  String get aiDataExport;

  /// No description provided for @aiDataExportDesc.
  ///
  /// In en, this message translates to:
  /// **'Copy all chats as JSON to the clipboard for backup.'**
  String get aiDataExportDesc;

  /// No description provided for @aiDataImport.
  ///
  /// In en, this message translates to:
  /// **'Import history'**
  String get aiDataImport;

  /// No description provided for @aiDataImportDesc.
  ///
  /// In en, this message translates to:
  /// **'Paste a previously exported JSON to merge into local history.'**
  String get aiDataImportDesc;

  /// No description provided for @aiDataImportHint.
  ///
  /// In en, this message translates to:
  /// **'Paste exported JSON'**
  String get aiDataImportHint;

  /// No description provided for @aiDataImported.
  ///
  /// In en, this message translates to:
  /// **'Chats imported'**
  String get aiDataImported;

  /// No description provided for @aiDataImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: not a valid history JSON.'**
  String get aiDataImportFailed;

  /// No description provided for @aiDataClear.
  ///
  /// In en, this message translates to:
  /// **'Clear all history'**
  String get aiDataClear;

  /// No description provided for @aiDataClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear all chat history? This cannot be undone.'**
  String get aiDataClearConfirm;

  /// No description provided for @aiDataTokenStats.
  ///
  /// In en, this message translates to:
  /// **'Token usage'**
  String get aiDataTokenStats;

  /// No description provided for @aiAppearanceTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get aiAppearanceTheme;

  /// No description provided for @aiAppearanceFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get aiAppearanceFontSize;

  /// No description provided for @aiAppearanceDensity.
  ///
  /// In en, this message translates to:
  /// **'Message density'**
  String get aiAppearanceDensity;

  /// No description provided for @aiAppearanceDensityCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get aiAppearanceDensityCompact;

  /// No description provided for @aiAppearanceDensityComfortable.
  ///
  /// In en, this message translates to:
  /// **'Comfortable'**
  String get aiAppearanceDensityComfortable;

  /// No description provided for @aiAppearanceCodeTheme.
  ///
  /// In en, this message translates to:
  /// **'Code theme'**
  String get aiAppearanceCodeTheme;

  /// No description provided for @aiAppearanceCodeAuto.
  ///
  /// In en, this message translates to:
  /// **'Follow theme'**
  String get aiAppearanceCodeAuto;

  /// No description provided for @aiAppearanceCodeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark code'**
  String get aiAppearanceCodeDark;

  /// No description provided for @aiAppearanceCodeLight.
  ///
  /// In en, this message translates to:
  /// **'Light code'**
  String get aiAppearanceCodeLight;

  /// No description provided for @aiAppearanceLanguageDesc.
  ///
  /// In en, this message translates to:
  /// **'Language is switched in system settings and applies app-wide.'**
  String get aiAppearanceLanguageDesc;

  /// No description provided for @aiChatImageGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating image…'**
  String get aiChatImageGenerating;

  /// No description provided for @aiChatImageConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the panel (connection timed out or failed). Check the current node and routing rules, then retry.'**
  String get aiChatImageConnectionFailed;

  /// No description provided for @aiChatImageReceiveTimeout.
  ///
  /// In en, this message translates to:
  /// **'Image generation timed out. It may already have finished and been charged; check Usage before retrying.'**
  String get aiChatImageReceiveTimeout;

  /// No description provided for @aiChatWebSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching the web…'**
  String get aiChatWebSearching;

  /// No description provided for @aiSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get aiSaved;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password'**
  String get authInvalidCredentials;

  /// No description provided for @authRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts, please try again later'**
  String get authRateLimited;

  /// No description provided for @authAccountBanned.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled'**
  String get authAccountBanned;

  /// No description provided for @authValidationFailed.
  ///
  /// In en, this message translates to:
  /// **'Please check the email and password format'**
  String get authValidationFailed;

  /// No description provided for @authEmailExists.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered, please sign in'**
  String get authEmailExists;

  /// No description provided for @authServerError.
  ///
  /// In en, this message translates to:
  /// **'Server error, please try again later'**
  String get authServerError;

  /// No description provided for @authInsufficientBalance.
  ///
  /// In en, this message translates to:
  /// **'Insufficient balance, please recharge (minimum ¥100)'**
  String get authInsufficientBalance;

  /// No description provided for @planDiscontinued.
  ///
  /// In en, this message translates to:
  /// **'Plans are discontinued; everything is pay-as-you-go by balance'**
  String get planDiscontinued;

  /// No description provided for @homeScenePick.
  ///
  /// In en, this message translates to:
  /// **'Scene pick'**
  String get homeScenePick;

  /// No description provided for @homeRoutingRule.
  ///
  /// In en, this message translates to:
  /// **'Routing rule'**
  String get homeRoutingRule;

  /// No description provided for @homeScenePickFailedKeepNode.
  ///
  /// In en, this message translates to:
  /// **'Pick failed, previous node kept'**
  String get homeScenePickFailedKeepNode;

  /// No description provided for @homeAllNodes.
  ///
  /// In en, this message translates to:
  /// **'All nodes'**
  String get homeAllNodes;

  /// No description provided for @accountStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Balance active, pay as you go'**
  String get accountStatusActive;

  /// No description provided for @accountStatusTrial.
  ///
  /// In en, this message translates to:
  /// **'Free trial; recharge for all nodes and AI'**
  String get accountStatusTrial;

  /// No description provided for @accountStatusInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Insufficient balance, please recharge (minimum ¥100)'**
  String get accountStatusInsufficient;

  /// No description provided for @accountStatusBanned.
  ///
  /// In en, this message translates to:
  /// **'Account disabled'**
  String get accountStatusBanned;

  /// No description provided for @mineAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get mineAccount;

  /// No description provided for @mineBalanceRecharge.
  ///
  /// In en, this message translates to:
  /// **'Balance & recharge'**
  String get mineBalanceRecharge;

  /// No description provided for @mineBilling.
  ///
  /// In en, this message translates to:
  /// **'Billing'**
  String get mineBilling;

  /// No description provided for @mineBillingDesc.
  ///
  /// In en, this message translates to:
  /// **'Recharges, usage charges and invite rewards'**
  String get mineBillingDesc;

  /// No description provided for @mineInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get mineInvite;

  /// No description provided for @mineHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get mineHelp;

  /// No description provided for @configVpnStats.
  ///
  /// In en, this message translates to:
  /// **'VPN usage'**
  String get configVpnStats;

  /// No description provided for @configTokenStats.
  ///
  /// In en, this message translates to:
  /// **'Token usage'**
  String get configTokenStats;

  /// No description provided for @configTestRule.
  ///
  /// In en, this message translates to:
  /// **'Test rule'**
  String get configTestRule;

  /// No description provided for @aiDrawerImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get aiDrawerImages;

  /// No description provided for @aiDrawerChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get aiDrawerChats;

  /// No description provided for @aiDrawerNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get aiDrawerNew;

  /// No description provided for @aiDrawerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get aiDrawerSearch;

  /// No description provided for @aiRenameSession.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get aiRenameSession;

  /// No description provided for @aiEmptyGreeting.
  ///
  /// In en, this message translates to:
  /// **'What would you like to explore today?'**
  String get aiEmptyGreeting;

  /// No description provided for @aiPlusMenu.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get aiPlusMenu;

  /// No description provided for @aiClosedFeatured.
  ///
  /// In en, this message translates to:
  /// **'Closed-source picks'**
  String get aiClosedFeatured;

  /// No description provided for @aiOpenFeatured.
  ///
  /// In en, this message translates to:
  /// **'Open-source picks'**
  String get aiOpenFeatured;

  /// No description provided for @aiKeyManagement.
  ///
  /// In en, this message translates to:
  /// **'Key management'**
  String get aiKeyManagement;

  /// No description provided for @aiNewAppKey.
  ///
  /// In en, this message translates to:
  /// **'New app key'**
  String get aiNewAppKey;

  /// No description provided for @aiKeyList.
  ///
  /// In en, this message translates to:
  /// **'Keys'**
  String get aiKeyList;

  /// No description provided for @aiAppKey.
  ///
  /// In en, this message translates to:
  /// **'App key'**
  String get aiAppKey;

  /// No description provided for @aiCopyRemark.
  ///
  /// In en, this message translates to:
  /// **'Copy notes'**
  String get aiCopyRemark;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get settingsVoice;

  /// No description provided for @settingsAccountSecurity.
  ///
  /// In en, this message translates to:
  /// **'Account security & sign-in'**
  String get settingsAccountSecurity;

  /// No description provided for @settingsStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorage;

  /// No description provided for @settingsDataManagement.
  ///
  /// In en, this message translates to:
  /// **'Data management'**
  String get settingsDataManagement;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About & privacy'**
  String get settingsAbout;

  /// No description provided for @nodeDetail.
  ///
  /// In en, this message translates to:
  /// **'Node details'**
  String get nodeDetail;

  /// No description provided for @aiDrawerHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get aiDrawerHome;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'en',
    'es',
    'fr',
    'ja',
    'ko',
    'ru',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'ru':
      return AppLocalizationsRu();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
