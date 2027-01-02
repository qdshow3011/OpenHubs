import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/xboard/models.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/state.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Announcement list (plan3 item 13): title and publish time only,
/// unread red dot; tapping opens the full text and clears the dot.
class AnnouncementsView extends ConsumerStatefulWidget {
  const AnnouncementsView({super.key});

  @override
  ConsumerState<AnnouncementsView> createState() => _AnnouncementsViewState();
}

class _AnnouncementsViewState extends ConsumerState<AnnouncementsView> {
  static const _readKey = 'besthubs.announcements.readIds';
  var _readIds = <String>{};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() => _readIds = {...?prefs.getStringList(_readKey)});
      }
    } catch (_) {}
    final notifier = ref.read(xboardProvider.notifier);
    await notifier.init().catchError((Object _) {});
    if (ref.read(xboardProvider).authed) {
      await notifier.refreshAnnouncements().catchError((Object _) {});
    }
  }

  String _idOf(XboardAnnouncement item) =>
      item.id != 0 ? '${item.id}' : '${item.title}@${item.createdAt}';

  Future<void> _open(XboardAnnouncement item) async {
    final id = _idOf(item);
    if (!_readIds.contains(id)) {
      setState(() => _readIds = {..._readIds, id});
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(_readKey, _readIds.toList());
      } catch (_) {}
    }
    if (!mounted) return;
    await BaseNavigator.push(context, AnnouncementDetailView(item: item));
  }

  @override
  Widget build(BuildContext context) {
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
              ? () => unawaited(
                  globalState.safeRun(
                    () => ref
                        .read(xboardProvider.notifier)
                        .refreshAnnouncements(),
                    silence: false,
                    title: l10n.announcements,
                  ),
                )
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
                  leading: _readIds.contains(_idOf(item))
                      ? const GlyphIcon(AppGlyphs.info)
                      : Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const GlyphIcon(AppGlyphs.info),
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: ShapeDecoration(
                                  color: context.colorScheme.error,
                                  shape: AppShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ),
                  title: Text(item.title),
                  subtitle: item.createdAt > 0
                      ? Text(
                          DateTime.fromMillisecondsSinceEpoch(
                            item.createdAt * 1000,
                          ).show,
                        )
                      : null,
                  onPressed: () => unawaited(_open(item)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class AnnouncementDetailView extends StatelessWidget {
  const AnnouncementDetailView({super.key, required this.item});

  final XboardAnnouncement item;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      title: context.appLocalizations.announcements,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            items: [
              DecorationListItem(
                title: Text(
                  item.title,
                  style: AppTextStyle.body.of(context, emphasized: true),
                ),
                subtitle: item.createdAt > 0
                    ? Text(
                        DateTime.fromMillisecondsSinceEpoch(
                          item.createdAt * 1000,
                        ).show,
                      )
                    : null,
              ),
              DecorationListItem(
                title: Text(
                  item.content,
                  style: AppTextStyle.subheadline
                      .of(context)
                      .copyWith(color: context.colorScheme.onSurface),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
