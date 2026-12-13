import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/features/xboard/tickets_view.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/ui/ui.dart';
import 'package:shtong/views/about.dart';
import 'package:shtong/views/logs.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'diagnostics.dart';

/// Announcements, support tickets, diagnostics and logs in one place, so a
/// user who is stuck does not have to know which advanced page owns what.
class HelpView extends ConsumerWidget {
  const HelpView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    return Scaffold(
      title: l10n.mineHelp,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l10n.xboardRefresh,
          isLoading: state.busy,
          onPressed: state.authed
              ? () {
                  unawaited(
                    globalState.safeRun(
                      () => ref
                          .read(xboardProvider.notifier)
                          .refreshAnnouncements(),
                      silence: false,
                      title: l10n.announcements,
                    ),
                  );
                }
              : null,
        ),
      ],
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            title: l10n.announcements,
            items: [
              if (state.announcements.isEmpty)
                DecorationListItem(title: Text(l10n.announcementsEmpty)),
              for (final item in state.announcements)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.info),
                  title: Text(item.title),
                  subtitle: item.content.isEmpty ? null : Text(item.content),
                ),
            ],
          ),
          generateSection(
            title: l10n.xboardAdmin,
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.send),
                title: Text(l10n.xboardTickets),
                widget: const XboardTicketsView(),
              ),
              DecorationListItem(
                leading: const GlyphIcon(AppGlyphs.radar),
                title: Text(l10n.diagnostics),
                subtitle: Text(l10n.diagnosticsDesc),
                onPressed: () => showDiagnosticsSheet(context),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.logs),
                title: Text(l10n.logs),
                widget: const LogsView(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(l10n.about),
                widget: const AboutView(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Announcements alone (Me tab entry); Help keeps its own page.
class AnnouncementsView extends ConsumerWidget {
  const AnnouncementsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final state = ref.watch(xboardProvider);
    return Scaffold(
      title: l10n.announcements,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l10n.xboardRefresh,
          isLoading: state.busy,
          onPressed: state.authed
              ? () {
                  unawaited(
                    globalState.safeRun(
                      () => ref
                          .read(xboardProvider.notifier)
                          .refreshAnnouncements(),
                      silence: false,
                      title: l10n.announcements,
                    ),
                  );
                }
              : null,
        ),
      ],
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              if (state.announcements.isEmpty)
                DecorationListItem(title: Text(l10n.announcementsEmpty)),
              for (final item in state.announcements)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.info),
                  title: Text(item.title),
                  subtitle: item.content.isEmpty ? null : Text(item.content),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
