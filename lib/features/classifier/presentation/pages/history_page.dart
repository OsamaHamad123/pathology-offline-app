import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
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
            return const Center(child: CircularProgressIndicator());
          }
          if (s.entries.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.history_rounded, size: 56, color: cs.outline),
                    const SizedBox(height: 12),
                    Text(l.historyEmpty, textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }
          final model = context.watch<ModelCubit>().state;
          final classes = model is ModelReady
              ? model.info.classes
              : const <String>[];
          final locale = Localizations.localeOf(context).toLanguageTag();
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('history-search'),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: l.historySearch,
                    isDense: true,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(28)),
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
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
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: shown.length + 1,
            separatorBuilder: (_, i) => i == 0
                ? const SizedBox.shrink()
                : const Divider(height: 1, indent: 88),
            itemBuilder: (context, i) {
              if (i == 0) {
                return shown.isEmpty
                    ? Column(
                        children: [
                          header,
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(l.historyNoMatch),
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
                  color: cs.errorContainer,
                  alignment: AlignmentDirectional.centerEnd,
                  padding: const EdgeInsetsDirectional.only(end: 24),
                  child: Icon(Icons.delete_outline, color: cs.onErrorContainer),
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
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  leading: Hero(
                    tag: 'tile-${e.id}',
                    child: TileImage(tile: e.tile, size: 56),
                  ),
                  title: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: p.abstained ? cs.tertiary : null,
                    ),
                  ),
                  subtitle: Text(
                    '${formatPercent(context, p.confidence)} · '
                    '${sourceName(context, e.sourceLabel)} · '
                    '${DateFormat.MMMd(locale).add_Hm().format(e.createdAt)}',
                  ),
                  trailing: p.abstained
                      ? Icon(Icons.help_outline_rounded, color: cs.tertiary)
                      : const Icon(Icons.chevron_right_rounded),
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
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok == true) await cubit.clear();
  }
}
