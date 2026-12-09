import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/saved_map.dart';
import '../widgets/formatters.dart';
import 'pdf_report.dart';
import 'report_images.dart';

/// Writes [bytes] to the app's temporary folder and opens the system share
/// sheet. Nothing is uploaded by the app itself.
Future<void> shareReportFile(
  Uint8List bytes, {
  required String fileName,
  required String mimeType,
  required String text,
}) async {
  final dir = Directory('${(await getTemporaryDirectory()).path}/reports');
  await dir.create(recursive: true);
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: mimeType)],
      text: text,
    ),
  );
}

/// A PDF builder in the app's current language, with the bundled fonts.
Future<PdfReportBuilder> pdfReportBuilder(BuildContext context) async {
  final l = context.l10n;
  final tag = Localizations.localeOf(context).toLanguageTag();
  final fonts = await ReportFonts.load(DefaultAssetBundle.of(context));
  return PdfReportBuilder(l: l, localeTag: tag, fonts: fonts);
}

/// Bottom sheet with the two ways to share a tissue map: a PDF report or the
/// map picture alone.
Future<void> showMapShareSheet(
  BuildContext context,
  SavedMap map,
  List<String> classes,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => _MapShareSheet(map: map, classes: classes),
  );
}

class _MapShareSheet extends StatefulWidget {
  const _MapShareSheet({required this.map, required this.classes});
  final SavedMap map;
  final List<String> classes;

  @override
  State<_MapShareSheet> createState() => _MapShareSheetState();
}

class _MapShareSheetState extends State<_MapShareSheet> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pdf() async {
    final text = context.l10n.reportShareText;
    final builder = await pdfReportBuilder(context);
    final report = await builder.map(widget.map, widget.classes);
    await shareReportFile(
      report.bytes,
      fileName: 'tissue-map-${widget.map.id}.pdf',
      mimeType: 'application/pdf',
      text: text,
    );
  }

  Future<void> _png() => shareReportFile(
    ReportImages.mapPng(widget.map, widget.classes),
    fileName: 'tissue-map-${widget.map.id}.png',
    mimeType: 'image/png',
    text: context.l10n.reportShareText,
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              key: const Key('map-share-pdf'),
              enabled: !_busy,
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: Text(l.reportSharePdf),
              onTap: () => _run(_pdf),
            ),
            ListTile(
              key: const Key('map-share-png'),
              enabled: !_busy,
              leading: const Icon(Icons.image_outlined),
              title: Text(l.reportMapImage),
              onTap: () => _run(_png),
            ),
            if (_busy) const LinearProgressIndicator(),
            const SizedBox(height: 8),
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
