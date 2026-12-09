import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/design/design.dart';
import '../cubit/history_cubit.dart';
import '../cubit/model_cubit.dart';
import '../widgets/formatters.dart';
import '../widgets/tile_image.dart';
import 'history_stats_page.dart';
import 'saved_map_page.dart';
import 'result_page.dart';

enum _Filter { all, confident, uncertain }

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  _Filter _filter = _Filter.all;
  String _query = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = AppTokens.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.historyTitle),
        actions: [
          BlocBuilder<HistoryCubit, HistoryState>(
            builder: (context, s) => IconButton(
              key: const Key('history-stats'),
              tooltip: l.statsTitle,
              icon: const Icon(Icons.insights_rounded),
              onPressed: s.entries.isEmpty
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HistoryStatsPage(),
                      ),
                    ),
            ),
          ),
          BlocBuilder<HistoryCubit, HistoryState>(
            builder: (context, s) => IconButton(
              tooltip: l.historyClear,
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: s.entries.isEmpty
                  ? null
                  : () => _confirmClear(context),
            ),
          ),
        ],
      ),
      body: BlocConsumer<HistoryCubit, HistoryState>(
        listenWhen: (a, b) => b.failure != null && a.failure != b.failure,
        listener: (context, s) =>
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(l.errorStorage))),
        builder: (context, s) {
          if (s.loading && s.entries.isEmpty) {
            return EmptyState(title: l.working, variant: EmptyVariant.loading);
          }
          if (s.entries.isEmpty) {
            return EmptyState(
              icon: Icons.history_rounded,
              title: l.historyEmptyTitle,
              body: l.historyEmptyBody,
            );
          }
          final model = context.watch<ModelCubit>().state;
          final classes = model is ModelReady
              ? model.info.classes
              : const <String>[];
          final q = _query.trim().toLowerCase();
          final shown = [
            for (final e in s.entries)
              if (_keep(
                context,
                e.prediction.abstained,
                e.prediction.topIndex,
                classes,
                q,
              ))
                e,
          ];
          final search = Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.x1,
              AppSpace.gutter,
              AppSpace.x2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('history-search'),
                  controller: _search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: l.historySearch,
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: AppSpace.x3),
                Wrap(
                  spacing: AppSpace.x2,
                  runSpacing: AppSpace.x2,
                  children: [
                    for (final f in _Filter.values)
                      ChoiceChip(
                        key: Key('history-filter-${f.name}'),
                        label: Text(switch (f) {
                          _Filter.all => l.filterAll,
                          _Filter.confident => l.filterConfident,
                          _Filter.uncertain => l.uncertainShort,
                        }),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                  ],
                ),
              ],
            ),
          );
          final header = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SavedMapsStrip(classes: classes),
              search,
            ],
          );
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: AppSpace.x8),
            itemCount: shown.length + 1,
            separatorBuilder: (_, i) => i == 0
                ? const SizedBox.shrink()
                : Divider(
                    height: 1,
                    indent: AppSpace.gutter + 48 + AppSpace.x3,
                    color: t.hairline,
                  ),
            itemBuilder: (context, i) {
              if (i == 0) {
                return shown.isEmpty
                    ? Column(
                        children: [
                          header,
                          EmptyState(
                            variant: EmptyVariant.noMatch,
                            icon: Icons.search_off_rounded,
                            title: l.historyNoMatch,
                            tertiaryLabel: l.historyClearFilters,
                            tertiaryKey: const Key('history-clear-filters'),
                            onTertiary: () => setState(() {
                              _filter = _Filter.all;
                              _query = '';
                              _search.clear();
                            }),
                          ),
                        ],
                      )
                    : header;
              }
              final e = shown[i - 1];
              final p = e.prediction;
              final known = p.topIndex < classes.length;
              final title = p.abstained
                  ? l.uncertainShort
                  : (known
                        ? className(context, classes[p.topIndex])
                        : '#${p.topIndex}');
              return Dismissible(
                key: ValueKey(e.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: t.warningContainer,
                  alignment: AlignmentDirectional.centerEnd,
                  padding: const EdgeInsetsDirectional.only(end: AppSpace.x6),
                  child: Icon(Icons.delete_outline, color: t.warning),
                ),
                onDismissed: (_) async {
                  final cubit = context.read<HistoryCubit>();
                  final messenger = ScaffoldMessenger.of(context);
                  final removed = await cubit.delete(e.id);
                  if (removed == null) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(l.deleted),
                      action: SnackBarAction(
                        label: l.undo,
                        onPressed: () => cubit.restore(removed),
                      ),
                    ),
                  );
                },
                child: _HistoryRow(
                  leading: Hero(
                    tag: 'tile-${e.id}',
                    child: TileImage(
                      tile: e.tile,
                      size: 48,
                      radius: AppRadius.sm,
                    ),
                  ),
                  title: title,
                  subtitle:
                      '${sourceName(context, e.sourceLabel)} · '
                      '${formatDateTime(context, e.createdAt, year: false)}',
                  pill: StatusPill(
                    label: p.abstained ? l.uncertainShort : l.pillConfident,
                    tone: p.abstained ? PillTone.uncertain : PillTone.confident,
                  ),
                  value: formatPercent(context, p.confidence),
                  onTap: classes.isEmpty
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ResultPage(entry: e, classes: classes),
                          ),
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  bool _keep(
    BuildContext context,
    bool abstained,
    int top,
    List<String> classes,
    String q,
  ) {
    if (_filter == _Filter.confident && abstained) return false;
    if (_filter == _Filter.uncertain && !abstained) return false;
    if (q.isEmpty) return true;
    if (top >= classes.length) return false;
    final name = classes[top];
    return className(context, name).toLowerCase().contains(q) ||
        name.contains(q) ||
        (abstained && context.l10n.uncertainShort.toLowerCase().contains(q));
  }

  Future<void> _confirmClear(BuildContext context) async {
    final l = context.l10n;
    final cubit = context.read<HistoryCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.historyClear),
        content: Text(l.historyClearConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: AppTokens.of(ctx).warning,
            ),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok == true) await cubit.clear();
  }
}

/// One saved result: tile, class (or "Uncertain"), source and date, then
/// the status pill and the confidence.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.pill,
    required this.value,
    this.onTap,
  });
  final Widget leading, pill;
  final String title, subtitle, value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.gutter,
            vertical: AppSpace.x3,
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: AppSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: tt.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: tt.bodySmall?.copyWith(color: t.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  pill,
                  const SizedBox(height: AppSpace.x1),
                  Text(
                    value,
                    style: AppType.monoBody.copyWith(color: t.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
