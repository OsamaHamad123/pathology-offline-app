import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../app/di.dart';
import '../../domain/entities/atlas_entry.dart';
import '../../domain/entities/model_card.dart';
import '../../domain/entities/model_info.dart';
import '../cubit/atlas_cubit.dart';
import '../cubit/how_it_works_cubit.dart';
import '../cubit/model_cubit.dart';
import '../widgets/class_colors.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/formatters.dart';

/// A model card (Mitchell et al., 2019) for the shipped model. Every number
/// is loaded at runtime from the files the measuring scripts wrote; the
/// file each one comes from is named where it is read.
class ModelCardPage extends StatelessWidget {
  const ModelCardPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const ModelCardPage()));

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ModelCardCubit(sl())..load(),
    child: const ModelCardView(),
  );
}

/// The card itself; expects [ModelCardCubit], [AtlasCubit] and
/// [ModelCubit] above it.
class ModelCardView extends StatelessWidget {
  const ModelCardView({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final info = switch (context.watch<ModelCubit>().state) {
      ModelReady(:final info) => info,
      _ => null,
    };
    // assets/atlas/atlas.json (tools/make_atlas.py): recall and confusions.
    final atlas = context.watch<AtlasCubit>().state ?? const <AtlasEntry>[];
    return Scaffold(
      appBar: AppBar(title: Text(l.cardTitle)),
      body: SafeArea(
        child: BlocBuilder<ModelCardCubit, ModelCardState>(
          builder: (context, s) => ListView(
            key: const Key('model-card-list'),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              const DisclaimerBanner(expanded: true),
              _Section(
                title: l.cardIntendedTitle,
                children: [Text(l.cardIntendedBody)],
              ),
              _Section(
                title: l.cardNotIntendedTitle,
                children: [
                  _Bullet(l.cardNotIntended1),
                  _Bullet(l.cardNotIntended2),
                  _Bullet(l.cardNotIntended3),
                ],
              ),
              ...switch (s) {
                ModelCardLoading() => [
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                ModelCardFailed() => [
                  _Section(
                    title: l.cardMetricsTitle,
                    children: [Text(l.cardFailed)],
                  ),
                ],
                ModelCardReady(:final data) => _measured(context, data, atlas),
              },
              _Section(
                title: l.cardLimitsTitle,
                children: [
                  _Bullet(l.cardLimit1),
                  _Bullet(l.cardLimit2),
                  _Bullet(l.cardLimit3),
                  _Bullet(l.cardLimit4),
                ],
              ),
              _Section(
                title: l.cardEthicsTitle,
                children: [
                  _Bullet(l.cardEthics1),
                  _Bullet(l.cardEthics2),
                  _Bullet(l.cardEthics3),
                ],
              ),
              if (info != null) _VersionSection(info: info),
              const SizedBox(height: 16),
              Text(
                l.cardSourcesNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _measured(
    BuildContext context,
    ModelCardData d,
    List<AtlasEntry> atlas,
  ) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final count = NumberFormat.decimalPattern(locale);
    String pct(double v) => formatPercent(context, v);
    final ece = NumberFormat('0.0000', locale);
    final t = count.format(d.curve.temperature);
    // The largest mix-ups, from assets/atlas/atlas.json.
    final confusions = [...atlas.where((e) => e.confusedRate > 0)]
      ..sort((a, b) => b.confusedRate.compareTo(a.confusedRate));
    return [
      _Section(
        title: l.cardDataTitle,
        children: [
          // assets/model/model_meta.json: training_data.
          Text(l.cardDataBody(d.dataset, d.datasetSource, d.licence)),
          const SizedBox(height: 6),
          // assets/model_card/risk_coverage.json: splits (counted from the
          // dataset file by tools/export_risk_coverage.py).
          if (d.splits case {
            'train': final tr,
            'val': final va,
            'test': final te,
          })
            Text(
              l.cardSplits(
                count.format(tr),
                count.format(va),
                count.format(te),
              ),
              key: const Key('card-splits'),
            ),
        ],
      ),
      _Section(
        title: l.cardMetricsTitle,
        children: [
          _KeyValue(
            l.cardAccuracy,
            // results/export_report.json: accuracy_vs_labels, test_tiles.
            l.cardAccuracyValue(
              pct(d.accuracyFp32),
              pct(d.accuracyInt8),
              count.format(d.testTiles),
            ),
            valueKey: const Key('card-accuracy'),
          ),
          _KeyValue(
            l.cardAgreement,
            // results/export_report.json: top1_agreement_int8_vs_fp32.
            pct(d.int8Agreement),
          ),
          _KeyValue(
            l.cardSelective,
            // results/export_report.json: selective_on_test.<variant>.
            l.aboutTestSelectiveValue(
              pct(d.selectiveCoverage),
              pct(d.selectiveRisk),
            ),
            valueKey: const Key('card-selective'),
          ),
          if (d.eceT1 != null && d.eceShipped != null) ...[
            _KeyValue(
              l.cardEce,
              // assets/model_card/risk_coverage.json: ece_15_bins.
              l.cardEceValue(
                ltr(ece.format(d.eceT1)),
                ltr(ece.format(d.eceShipped)),
                ltr(t),
              ),
              valueKey: const Key('card-ece'),
            ),
            Text(l.cardEceNote, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
      if (atlas.isNotEmpty)
        _Section(
          title: l.cardRecallTitle,
          children: [
            Text(
              l.cardRecallNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            RecallChart(entries: atlas),
          ],
        ),
      if (confusions.isNotEmpty)
        _Section(
          title: l.cardConfusionsTitle,
          children: [
            Text(l.cardConfusionsBody),
            const SizedBox(height: 6),
            for (final e in confusions.take(3))
              _Bullet(
                l.cardConfusionRow(
                  className(context, e.name),
                  className(context, e.confusedWith),
                  pct(e.confusedRate),
                ),
              ),
          ],
        ),
      if (d.shifts.isNotEmpty)
        _Section(
          title: l.cardShiftTitle,
          children: [
            // results/tta_report.json: test.<condition>.no_tta.
            Text(l.cardShiftBody),
            const SizedBox(height: 8),
            _ShiftTable(shifts: d.shifts),
          ],
        ),
    ];
  }
}

/// Per-class test recall as horizontal bars (CustomPainter), worst first.
class RecallChart extends StatelessWidget {
  const RecallChart({super.key, required this.entries});
  final List<AtlasEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tk = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final sorted = [...entries]
      ..sort((a, b) => a.testRecall.compareTo(b.testRecall));
    return Column(
      key: const Key('recall-chart'),
      children: [
        for (final e in sorted)
          Semantics(
            label: l.cardRecallSemantics(
              className(context, e.name),
              formatPercent(context, e.testRecall),
            ),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      className(context, e.name),
                      style: tt.bodySmall,
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: SizedBox(
                      height: 12,
                      child: CustomPaint(
                        painter: BarPainter(
                          value: e.testRecall,
                          color: classColor(e.name),
                          track: tk.surfaceSunken,
                          rtl: Directionality.of(context) == TextDirection.rtl,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 56,
                    child: Text(
                      formatPercent(context, e.testRecall),
                      textAlign: TextAlign.end,
                      style: tt.labelMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A 0..1 bar that grows from the start edge (right in RTL).
class BarPainter extends CustomPainter {
  BarPainter({
    required this.value,
    required this.color,
    required this.track,
    required this.rtl,
  });
  final double value;
  final Color color, track;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      Paint()..color = track,
    );
    final w = size.width * value.clamp(0.0, 1.0);
    final rect = rtl
        ? Rect.fromLTRB(size.width - w, 0, size.width, size.height)
        : Rect.fromLTRB(0, 0, w, size.height);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, r), Paint()..color = color);
  }

  @override
  bool shouldRepaint(BarPainter old) =>
      old.value != value || old.color != color || old.rtl != rtl;
}

class _ShiftTable extends StatelessWidget {
  const _ShiftTable({required this.shifts});
  final List<ShiftMetric> shifts;

  String _name(BuildContext context, ShiftMetric m) {
    final l = context.l10n;
    final (kind, level) = m.kindAndLevel;
    return switch (kind) {
      'clean' => l.shiftClean,
      'stain' => l.shiftStain(level),
      'blur' => l.shiftBlur(level),
      'jpeg' => l.shiftJpeg(level),
      'noise' => l.shiftNoise(level),
      _ => m.condition,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final tk = AppTokens.of(context);
    String pct(double? v) => v == null ? '–' : formatPercent(context, v);
    TableRow row(List<String> cells, {bool header = false}) => TableRow(
      decoration: header
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: tk.hairline)),
            )
          : null,
      children: [
        for (final (i, c) in cells.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
            child: Text(
              c,
              textAlign: i == 0 ? TextAlign.start : TextAlign.end,
              style: (header ? tt.labelMedium : tt.bodySmall)?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    );
    return Table(
      key: const Key('shift-table'),
      columnWidths: const {0: FlexColumnWidth(1.3)},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        row([
          l.cardShiftCondition,
          l.cardShiftAccuracy,
          l.cardShiftAnswered,
          l.cardShiftWrong,
        ], header: true),
        for (final m in shifts)
          row([
            _name(context, m),
            pct(m.accuracy),
            pct(m.coverage),
            pct(m.risk),
          ]),
      ],
    );
  }
}

class _VersionSection extends StatelessWidget {
  const _VersionSection({required this.info});
  final ModelInfo info;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    // assets/model/model_meta.json: name, version, source checkpoint,
    // parameters; the variant is the one running now.
    return _Section(
      title: l.cardVersionTitle,
      children: [
        _KeyValue(
          l.aboutSource,
          ltr(
            '${info.name} v${info.version} · ${info.sourceCheckpoint} · '
            '${info.variant.name}',
          ),
          valueKey: const Key('card-version'),
        ),
        _KeyValue(
          l.aboutParameters,
          NumberFormat.decimalPattern(locale).format(info.parameters),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 7),
          child: Icon(Icons.circle, size: 6),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _KeyValue extends StatelessWidget {
  const _KeyValue(this.label, this.value, {this.valueKey});
  final String label, value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        Text(value, key: valueKey),
      ],
    ),
  );
}
