import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/ui/ui.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'state.dart';

/// Picks which permission groups the subscription draws nodes from.
/// Saving posts the selection and refreshes the subscription, so the
/// node list follows without a manual sync.
class XboardServerGroupsView extends ConsumerStatefulWidget {
  const XboardServerGroupsView({super.key});

  @override
  ConsumerState<XboardServerGroupsView> createState() =>
      _XboardServerGroupsViewState();
}

class _XboardServerGroupsViewState
    extends ConsumerState<XboardServerGroupsView> {
  List<XboardServerGroup>? _groups;
  var _selected = <int>{};
  var _saved = <int>{};
  var _loading = true;
  var _saving = false;
  var _loadFailed = false;

  @override
  void initState() {
    super.initState();
    final cached = ref.read(xboardProvider).serverGroups;
    if (cached != null) {
      _groups = cached.groups;
      _selected = cached.selected.toSet();
      _saved = cached.selected.toSet();
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final notifier = ref.read(xboardProvider.notifier);
      await notifier.init().catchError((Object _) {});
      if (!ref.read(xboardProvider).authed) {
        if (mounted) {
          setState(() {
            _groups = const [];
            _loading = false;
          });
        }
        return;
      }
      final result = await notifier.fetchServerGroups();
      if (!mounted) return;
      setState(() {
        _groups = result.groups;
        _selected = result.selected.toSet();
        _saved = result.selected.toSet();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  bool get _dirty =>
      _selected.length != _saved.length || !_selected.containsAll(_saved);

  Future<void> _save() async {
    final l10n = context.appLocalizations;
    setState(() => _saving = true);
    try {
      final groups = _groups ?? const <XboardServerGroup>[];
      final ids = [
        for (final group in groups)
          if (_selected.contains(group.id)) group.id,
      ];
      final result = await ref
          .read(xboardProvider.notifier)
          .saveServerGroups(ids);
      if (!mounted) return;
      setState(() {
        _selected = result.selected.toSet();
        _saved = result.selected.toSet();
      });
      dialogs.showBanner(
        result.refreshed
            ? l10n.xboardServerGroupsSaved
            : l10n.xboardServerGroupsSavedRefreshFailed,
        level: result.refreshed ? BannerLevel.success : BannerLevel.warning,
      );
    } catch (_) {
      if (!mounted) return;
      dialogs.showBanner(
        l10n.xboardServerGroupsSaveFailed,
        level: BannerLevel.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final authed = ref.watch(xboardProvider.select((state) => state.authed));
    final groups = _groups;
    final canSave = !_loading && !_saving && !_loadFailed && _dirty;
    return Scaffold(
      title: l10n.xboardServerGroups,
      isLoading: _loading || _saving,
      actions: [
        FilledButton(
          onPressed: canSave ? () => unawaited(_save()) : null,
          child: Text(l10n.save),
        ),
      ],
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.sectionsTopPadding,
          bottom: 20 + context.bottomInset,
        ),
        children: [
          generateSection(
            footer: l10n.xboardServerGroupsHint,
            last: true,
            items: [
              if (_loadFailed)
                DecorationListItem(
                  leading: const GlyphIcon(AppGlyphs.warning),
                  title: Text(l10n.xboardServerGroupsLoadFailed),
                  trailing: Text(l10n.retry),
                  onPressed: () => unawaited(_load()),
                )
              else if (!_loading && !authed)
                DecorationListItem(title: Text(l10n.xboardLoginRequired))
              else if (!_loading && (groups == null || groups.isEmpty))
                DecorationListItem(title: Text(l10n.xboardServerGroupsEmpty))
              else
                for (final group in groups ?? const <XboardServerGroup>[])
                  ListItem.checkbox(
                    leading: const GlyphIcon(AppGlyphs.proxies),
                    title: Text(
                      group.name.isEmpty ? '${group.id}' : group.name,
                    ),
                    value: _selected.contains(group.id),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() {
                            if (value == true) {
                              _selected.add(group.id);
                            } else {
                              _selected.remove(group.id);
                            }
                          }),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
