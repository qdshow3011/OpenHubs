import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/ui/icons/icons.dart';
import 'package:shtong/ui/ui.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'state.dart';

/// Picks the permission groups and nodes the subscription uses.
class XboardServerGroupsView extends ConsumerStatefulWidget {
  const XboardServerGroupsView({super.key});

  @override
  ConsumerState<XboardServerGroupsView> createState() =>
      _XboardServerGroupsViewState();
}

class _XboardServerGroupsViewState
    extends ConsumerState<XboardServerGroupsView> {
  List<XboardServerGroup>? _groups;
  var _selectedGroups = <int>{};
  var _savedGroups = <int>{};
  var _selectedNodes = <int>{};
  var _savedNodes = <int>{};
  var _expanded = <int>{};
  var _loading = true;
  var _saving = false;
  var _loadFailed = false;

  @override
  void initState() {
    super.initState();
    final cached = ref.read(xboardProvider).serverGroups;
    if (cached != null) {
      _apply(cached);
    }
    unawaited(_load());
  }

  void _apply(XboardServerGroups result) {
    _groups = result.groups;
    _selectedGroups = result.selected.toSet();
    _savedGroups = result.selected.toSet();
    _selectedNodes = result.selectedNodeIds.toSet();
    _savedNodes = result.selectedNodeIds.toSet();
    _expanded = _selectedGroups.isEmpty
        ? {for (final group in result.groups) group.id}
        : {..._selectedGroups};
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
        _apply(result);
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
      _selectedGroups.length != _savedGroups.length ||
      !_selectedGroups.containsAll(_savedGroups) ||
      _selectedNodes.length != _savedNodes.length ||
      !_selectedNodes.containsAll(_savedNodes);

  bool get _allSelected {
    final groups = _groups ?? const <XboardServerGroup>[];
    if (groups.isEmpty) return false;
    return groups.every(
      (group) =>
          _selectedGroups.contains(group.id) &&
          group.nodes.every((node) => _selectedNodes.contains(node.id)),
    );
  }

  void _toggleAll() {
    final groups = _groups ?? const <XboardServerGroup>[];
    setState(() {
      if (_allSelected) {
        _selectedGroups = {};
        _selectedNodes = {};
      } else {
        _selectedGroups = {for (final group in groups) group.id};
        _selectedNodes = {
          for (final group in groups)
            for (final node in group.nodes) node.id,
        };
      }
    });
  }

  bool? _groupValue(XboardServerGroup group) {
    if (!_selectedGroups.contains(group.id)) return false;
    if (group.nodes.isEmpty) return true;
    final picked = group.nodes
        .where((node) => _selectedNodes.contains(node.id))
        .length;
    if (picked == 0) return false;
    return picked == group.nodes.length ? true : null;
  }

  void _toggleGroup(XboardServerGroup group) {
    setState(() {
      if (_groupValue(group) == true) {
        _selectedGroups.remove(group.id);
        _selectedNodes.removeAll(group.nodes.map((node) => node.id));
      } else {
        _selectedGroups.add(group.id);
        _selectedNodes.addAll(group.nodes.map((node) => node.id));
      }
    });
  }

  void _toggleNode(XboardServerGroup group, XboardServerGroupNode node) {
    setState(() {
      if (_selectedNodes.contains(node.id)) {
        _selectedNodes.remove(node.id);
        if (!group.nodes.any((item) => _selectedNodes.contains(item.id))) {
          _selectedGroups.remove(group.id);
        }
      } else {
        _selectedNodes.add(node.id);
        _selectedGroups.add(group.id);
      }
    });
  }

  Future<void> _save() async {
    final l10n = context.appLocalizations;
    setState(() => _saving = true);
    try {
      final groups = _groups ?? const <XboardServerGroup>[];
      final groupIds = [
        for (final group in groups)
          if (_selectedGroups.contains(group.id)) group.id,
      ];
      final nodeIds = XboardServerGroups.nodeIdsForSave(
        groups: groups,
        selectedGroupIds: _selectedGroups,
        selectedNodeIds: _selectedNodes,
      );
      final result = await ref
          .read(xboardProvider.notifier)
          .saveServerGroups(groupIds, nodeIds: nodeIds);
      if (!mounted) return;
      setState(() {
        _selectedGroups = result.selected.toSet();
        _savedGroups = result.selected.toSet();
        // An echo without node lists cannot narrow the pick.
        final echoHasNodes = groups.any((group) => group.nodes.isNotEmpty);
        if (echoHasNodes) {
          _selectedNodes = result.selectedNodeIds.toSet();
        }
        _savedNodes = {..._selectedNodes};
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

  Widget _groupRow(XboardServerGroup group) {
    final expanded = _expanded.contains(group.id);
    final picked = group.nodes
        .where((node) => _selectedNodes.contains(node.id))
        .length;
    final total = group.nodes.isNotEmpty ? group.nodes.length : group.nodeCount;
    return ListItem(
      leading: Checkbox(
        value: _groupValue(group),
        onChanged: _saving ? null : (_) => _toggleGroup(group),
      ),
      title: Text(group.name.isEmpty ? '${group.id}' : group.name),
      subtitle: total > 0 ? Text('$picked/$total') : null,
      trailing: GlyphIcon(
        expanded ? AppGlyphs.chevronUp : AppGlyphs.chevronDown,
      ),
      onTap: () => setState(() {
        if (expanded) {
          _expanded.remove(group.id);
        } else {
          _expanded.add(group.id);
        }
      }),
    );
  }

  Widget _nodeRow(XboardServerGroup group, XboardServerGroupNode node) {
    return ListItem(
      padding: EdgeInsetsDirectional.only(
        start: context.listInsets.leading + 28,
        end: context.listInsets.trailing,
      ),
      leading: Checkbox(
        value: _selectedNodes.contains(node.id),
        onChanged: _saving ? null : (_) => _toggleNode(group, node),
      ),
      title: Text(node.name.isEmpty ? '${node.id}' : node.name),
      onTap: _saving ? null : () => _toggleNode(group, node),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final authed = ref.watch(xboardProvider.select((state) => state.authed));
    final groups = _groups;
    final canSave = !_loading && !_saving && !_loadFailed && _dirty;
    final canPick =
        !_loading &&
        !_saving &&
        !_loadFailed &&
        authed &&
        (groups?.isNotEmpty ?? false);
    return Scaffold(
      title: l10n.xboardServerGroups,
      isLoading: _loading || _saving,
      actions: [
        TextButton(
          onPressed: canPick ? _toggleAll : null,
          child: Text(_allSelected ? l10n.cancelSelectAll : l10n.selectAll),
        ),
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
                for (final group in groups ?? const <XboardServerGroup>[]) ...[
                  _groupRow(group),
                  if (_expanded.contains(group.id))
                    if (group.nodes.isEmpty)
                      DecorationListItem(
                        title: Text(l10n.xboardServerGroupsNoNodes),
                      )
                    else
                      for (final node in group.nodes) _nodeRow(group, node),
                ],
            ],
          ),
        ],
      ),
    );
  }
}
