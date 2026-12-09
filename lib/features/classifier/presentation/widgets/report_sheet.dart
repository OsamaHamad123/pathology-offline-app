import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/history_entry.dart';
import 'cam_overlay.dart';
import 'class_colors.dart';
import 'formatters.dart';

/// Opens a preview of the one-page report and shares it as a PNG through the
/// system share sheet. Nothing is uploaded by the app itself.
Future<void> showReportSheet(
  BuildContext context,
  HistoryEntry entry,
  List<String> classes,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReportSheet(entry: entry, classes: classes),
  );
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.entry, required this.classes});
  final HistoryEntry entry;
  final List<String> classes;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    final l = context.l10n;
    setState(() => _busy = true);
    try {
      final boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final dir = Directory('${(await getTemporaryDirectory()).path}/reports');
      await dir.create(recursive: true);
      final file = File('${dir.path}/tile-report-${widget.entry.id}.png');
      await file.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: l.reportShareText,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RepaintBoundary(
              key: _key,
              child: ReportCard(entry: widget.entry, classes: widget.classes),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('report-share'),
              onPressed: _busy ? null : _share,
              icon: const Icon(Icons.ios_share_rounded),
              label: Text(l.reportShare),
            ),
            const SizedBox(height: 4),
            Text(
              l.reportPrivacy,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// The report itself: always light, so it reads the same wherever it is sent.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.entry, required this.classes});
  final HistoryEntry entry;
  final List<String> classes;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7B3F8C)),
      textTheme: base.textTheme.apply(
        bodyColor: Colors.black87,
        displayColor: Colors.black87,
      ),
    );
    final l = context.l10n;
    final p = entry.prediction;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final top = className(context, classes[p.topIndex]);
    return Theme(
      data: theme,
      child: Builder(
        builder: (context) {
          final tt = Theme.of(context).textTheme;
          final cs = Theme.of(context).colorScheme;
          return Container(
            key: const Key('report-card'),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.biotech_rounded, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.appTitle,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      DateFormat.yMMMd(locale).add_Hm().format(entry.createdAt),
                      style: tt.labelSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CamTile(
                      tile: entry.tile,
                      cam: p.cam,
                      classIndex: p.topIndex,
                      showMap: false,
                      size: 112,
                      radius: 10,
                    ),
                    if (p.cam != null) ...[
                      const SizedBox(width: 8),
                      CamTile(
                        tile: entry.tile,
                        cam: p.cam,
                        classIndex: p.topIndex,
                        showMap: true,
                        size: 112,
                        radius: 10,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  p.abstained ? l.verdictAbstains : l.verdictConfident,
                  style: tt.labelLarge,
                ),
                Text(
                  p.abstained ? l.verdictUncertain : top,
                  style: tt.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: p.abstained ? cs.tertiary : cs.primary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final i in p.ranking.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 5,
                          backgroundColor: classColor(classes[i]),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(className(context, classes[i]))),
                        Text(
                          formatPercent(context, p.probabilities[i]),
                          style: tt.bodyMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  l.reportRule(
                    formatPercent(context, p.threshold),
                    ltr('${p.modelVersion} · ${p.variant.name}'),
                  ),
                  style: tt.bodySmall,
                ),
                const Divider(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: cs.error,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l.disclaimerLong,
                        style: tt.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
