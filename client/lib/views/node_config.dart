import 'dart:async';

import 'package:shtong/common/common.dart';
import 'package:shtong/features/xboard/state.dart';
import 'package:shtong/views/connection/requests.dart';
import 'package:shtong/views/profiles/profiles.dart';
import 'package:shtong/views/proxies/proxies.dart';
import 'package:shtong/views/resources.dart';
import 'package:shtong/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NodeConfigView extends ConsumerStatefulWidget {
  const NodeConfigView({super.key});

  @override
  ConsumerState<NodeConfigView> createState() => _NodeConfigViewState();
}

class _NodeConfigViewState extends ConsumerState<NodeConfigView> {
  var _index = 0;
  final _visited = <int>{0};

  @override
  void initState() {
    super.initState();
    if (ref.read(xboardProvider).authed) {
      unawaited(
        ref
            .read(xboardProvider.notifier)
            .syncAccountIfStale()
            .catchError((Object _) => false),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final pages = <Widget>[
      const ProxiesView(),
      const RequestsView(),
      const ProfilesView(),
      const ResourcesView(),
    ];
    return Scaffold(
      title: l10n.navNodeConfig,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.listInsets.margin,
              context.sectionsTopPadding,
              context.listInsets.margin,
              8,
            ),
            child: SegmentedControl<int>(
              size: TonalButtonSize.section,
              stretches: true,
              segments: [
                (0, l10n.xboardNodes),
                (1, l10n.requests),
                (2, l10n.profiles),
                (3, l10n.resources),
              ],
              value: _index,
              onChanged: (index) => setState(() {
                _index = index;
                _visited.add(index);
              }),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                for (final (index, page) in pages.indexed)
                  if (_visited.contains(index))
                    page
                  else
                    const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
