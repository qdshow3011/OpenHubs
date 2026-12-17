import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/feature_hub.dart';
import 'package:shtong/features/xboard/devices_view.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/l10n/l10n.dart';
import 'package:shtong/models/models.dart';
import 'package:shtong/providers/providers.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/views/about.dart';
import 'package:shtong/views/access.dart';
import 'package:shtong/views/backup_and_restore.dart';
import 'package:shtong/views/config/general.dart';
import 'package:shtong/views/hotkey.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/advanced.dart';
import 'developer.dart';
import 'logs.dart';
import 'resources.dart';
import 'disclaimer.dart';
import 'theme.dart';

class ToolsView extends ConsumerStatefulWidget {
  const ToolsView({super.key});

  @override
  ConsumerState<ToolsView> createState() => _ToolViewState();
}

class _ToolViewState extends ConsumerState<ToolsView> {
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    unawaited(_refreshAi());
  }

  Future<void> _refreshAi() async {
    await ref.read(xboardProvider.notifier).init();
    if (mounted && ref.read(xboardProvider).authed) {
      await ref
          .read(xboardProvider.notifier)
          .refreshAiOverview()
          .catchError((Object _) {});
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildNavigationMenuItem(NavigationItem navigationItem) {
    return ListItem.open(
      leading: GlyphIcon(navigationItem.glyph),
      title: Text(navigationItem.label.label),
      widget: navigationItem.builder(context),
      forceFull: navigationItem.modes.contains(NavigationItemMode.moreFull),
    );
  }

  Widget _groupPage(String title, List<Widget> items) {
    return BaseScaffold(
      title: title,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [generateSection(items: items)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final developerMode = ref.watch(
      appSettingProvider.select((state) => state.developerMode),
    );
    final authed = ref.watch(xboardProvider.select((state) => state.authed));
    final items = [
      Consumer(
        builder: (_, ref, _) {
          final state = ref.watch(moreToolsSelectorStateProvider);
          if (state.navigationItems.isEmpty) {
            return Container();
          }
          return generateSection(
            items: state.navigationItems.map(_buildNavigationMenuItem),
          );
        },
      ),
      generateSection(
        items: [
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.settings),
            title: Text(l10n.general),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            widget: _groupPage(l10n.general, [
              const _GeneralItem(),
              const _LocaleItem(),
              const _FeatureHubItem(),
              const _AdvancedConfigItem(),
              if (system.isDesktop) const _HotkeyItem(),
              if (system.isAndroid) const _AccessItem(),
              if (developerMode) const _DeveloperItem(),
            ]),
          ),
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.palette),
            title: Text(l10n.settingsAppearance),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            widget: const ThemeView(),
          ),
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.info),
            title: Text(l10n.settingsNotifications),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            widget: const _NotificationsPage(),
          ),
          if (!isPureVpnFlavor)
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.keyboard),
              title: Text(l10n.settingsVoice),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              widget: const _VoicePage(),
            ),
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.lock),
            title: Text(l10n.settingsAccountSecurity),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            widget: _groupPage(l10n.settingsAccountSecurity, [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.devices),
                title: Text(l10n.devices),
                widget: const XboardDevicesView(),
              ),
            ]),
          ),
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.resources),
            title: Text(l10n.settingsStorage),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            widget: _groupPage(l10n.settingsStorage, [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.resources),
                title: Text(l10n.resources),
                widget: const ResourcesView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.logs),
                title: Text(l10n.logs),
                widget: const LogsView(),
              ),
            ]),
          ),
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.dataUsage),
            title: Text(l10n.settingsDataManagement),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            widget: _groupPage(l10n.settingsDataManagement, [
              const _BackupItem(),
            ]),
          ),
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.info),
            title: Text(l10n.settingsAbout),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            widget: _groupPage(l10n.settingsAbout, [
              const _InfoItem(),
              const _DisclaimerItem(),
            ]),
          ),
        ],
      ),
      if (authed)
        generateSection(
          items: [
            DecorationListItem(
              leading: const GlyphIcon(AppGlyphs.close),
              title: Text(
                l10n.xboardLogout,
                style: TextStyle(color: context.colorScheme.error),
              ),
              onPressed: () =>
                  unawaited(ref.read(xboardProvider.notifier).logout()),
            ),
          ],
        ),
    ];
    return Scaffold(
      title: l10n.settings,
      body: Builder(
        builder: (context) => PrismListView(
          key: toolsStoreKey,
          controller: _controller,
          itemCount: items.length,
          itemBuilder: (_, index) => items[index],
          padding: context.listInsets.page(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
        ),
      ),
    );
  }
}

class _NotificationsPage extends ConsumerWidget {
  const _NotificationsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final setting = ref.watch(appSettingProvider);
    return BaseScaffold(
      title: l10n.settingsNotifications,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              ListItem.toggle(
                title: Text(l10n.announcements),
                value: setting.autoCheckUpdate,
                onChanged: (value) => ref
                    .read(appSettingProvider.notifier)
                    .update((state) => state.copyWith(autoCheckUpdate: value)),
              ),
              ListItem.toggle(
                title: Text(l10n.settingsNotifications),
                value: setting.showNotificationStopAction,
                onChanged: (value) => ref
                    .read(appSettingProvider.notifier)
                    .update(
                      (state) =>
                          state.copyWith(showNotificationStopAction: value),
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VoicePage extends StatelessWidget {
  const _VoicePage();

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    return BaseScaffold(
      title: l10n.settingsVoice,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.keyboard),
                title: Text(l10n.aiChatVoice),
                subtitle: Text(l10n.aiToolVoiceDesc),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LocaleItem extends ConsumerWidget {
  const _LocaleItem();

  String _getLocaleString(BuildContext context, Locale? locale) {
    if (locale == null) return context.appLocalizations.defaultText;
    return locale.label;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(
      appSettingProvider.select((state) => state.locale),
    );
    final currentLocale = getLocaleForString(locale);
    return ListItem<Locale?>.options(
      leading: const GlyphIcon(AppGlyphs.language),
      title: Text(context.appLocalizations.language),
      options: [null, ...AppLocalizations.supportedLocales],
      onChanged: (Locale? locale) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(locale: locale?.toString()));
      },
      textBuilder: (locale) => _getLocaleString(context, locale),
      value: currentLocale == null
          ? null
          : basicLocaleListResolution([
              currentLocale,
            ], AppLocalizations.supportedLocales),
    );
  }
}

class _BackupItem extends StatelessWidget {
  const _BackupItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.cloudSync),
      title: Text(context.appLocalizations.backupAndRestore),
      widget: const BackupAndRestore(),
    );
  }
}

class _HotkeyItem extends StatelessWidget {
  const _HotkeyItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.keyboard),
      title: Text(context.appLocalizations.hotkeyManagement),
      widget: const HotKeyView(),
    );
  }
}

class _AccessItem extends StatelessWidget {
  const _AccessItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.appsList),
      title: Text(context.appLocalizations.accessControl),
      widget: const AccessView(),
    );
  }
}

class _GeneralItem extends StatelessWidget {
  const _GeneralItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.settings),
      title: Text(context.appLocalizations.general),
      widget: const GeneralView(),
    );
  }
}

class _FeatureHubItem extends StatelessWidget {
  const _FeatureHubItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.bolt),
      title: Text(context.appLocalizations.featureHub),
      widget: const FeatureHubView(),
    );
  }
}

class _AdvancedConfigItem extends StatelessWidget {
  const _AdvancedConfigItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.wrench),
      title: Text(context.appLocalizations.advancedConfig),
      widget: const AdvancedConfigView(),
    );
  }
}

class _DisclaimerItem extends StatelessWidget {
  const _DisclaimerItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.gavel),
      title: Text(context.appLocalizations.disclaimer),
      widget: const DisclaimerView(),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.info),
      title: Text(context.appLocalizations.about),
      widget: const AboutView(),
    );
  }
}

class _DeveloperItem extends StatelessWidget {
  const _DeveloperItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.cpu),
      title: Text(context.appLocalizations.developerMode),
      widget: const DeveloperView(),
    );
  }
}
