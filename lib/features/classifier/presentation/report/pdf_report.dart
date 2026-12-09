import 'dart:typed_data';

import 'package:flutter/services.dart' show AssetBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/history_entry.dart';
import '../../domain/entities/saved_map.dart';
import '../../domain/services/tile_quality.dart';
import '../widgets/class_colors.dart';
import '../widgets/formatters.dart';
import '../widgets/quality_banner.dart';
import 'report_images.dart';

/// The fonts embedded in the PDF: the app's own IBM Plex Sans Arabic, which
/// covers Arabic and Latin, so both languages print with one look.
class ReportFonts {
  const ReportFonts({required this.regular, required this.bold});
  final ByteData regular;
  final ByteData bold;

  static const regularAsset = 'assets/fonts/IBMPlexSansArabic-Regular.ttf';
  static const boldAsset = 'assets/fonts/IBMPlexSansArabic-Bold.ttf';

  static Future<ReportFonts> load(AssetBundle bundle) async => ReportFonts(
    regular: await bundle.load(regularAsset),
    bold: await bundle.load(boldAsset),
  );
}

/// A finished PDF and how many pages it has.
class PdfReport {
  const PdfReport(this.bytes, this.pages);
  final Uint8List bytes;
  final int pages;
}

/// Builds the shareable PDF reports, fully on the device: no network, no
/// platform plugin. Text follows the app language (right to left for
/// Arabic); numbers and dates use the same formats as the screen.
class PdfReportBuilder {
  PdfReportBuilder({
    required this.l,
    required this.localeTag,
    required this.fonts,
  });

  final AppLocalizations l;
  final String localeTag;
  final ReportFonts fonts;

  bool get _rtl => localeTag.startsWith('ar');
  pw.TextDirection get _dir =>
      _rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;

  // The light design tokens (AppTokens.light): ink, textMuted, hairline,
  // hematoxylin, uncertain, surfaceSunken. Prints in greyscale; no red.
  static const _ink = PdfColor.fromInt(0xFF1A1622);
  static const _muted = PdfColor.fromInt(0xFF686272);
  static const _line = PdfColor.fromInt(0xFFE3E0E6);
  static const _primary = PdfColor.fromInt(0xFF4B3A8C);
  static const _tertiary = PdfColor.fromInt(0xFF8A5300);
  static const _danger = _ink;
  static const _dangerBg = PdfColor.fromInt(0xFFF0EEEB);

  // Invisible direction marks (ltr() isolates, the marks intl puts around
  // Arabic percentages) are for Flutter's text engine; the PDF font has no
  // glyph for them, and the PDF bidi pass orders Latin runs by itself.
  String _t(String s) =>
      s.replaceAll(RegExp('[\u061c\u200e\u200f\u2066-\u2069]'), '');

  String _pct(double v) => NumberFormat.decimalPercentPattern(
    locale: localeTag,
    decimalDigits: 1,
  ).format(v);

  String _ms(Duration d) =>
      l.ms(NumberFormat('0.0', localeTag).format(d.inMicroseconds / 1000));

  String _date(DateTime t) => DateFormat.yMMMd(localeTag).add_Hm().format(t);

  pw.Document _doc(String title) {
    final regular = pw.Font.ttf(fonts.regular);
    final bold = pw.Font.ttf(fonts.bold);
    return pw.Document(
      title: title,
      creator: l.appTitle,
      theme: pw.ThemeData.withFont(base: regular, bold: bold).copyWith(
        defaultTextStyle: pw.TextStyle(
          font: regular,
          fontNormal: regular,
          fontBold: bold,
          fontSize: 10.5,
          color: _ink,
          lineSpacing: 2,
          // The PDF engine has no OpenType positioning, so the tails of
          // final Arabic letters (ر، ز، و) eat into a normal space.
          wordSpacing: _rtl ? 1.8 : 1,
        ),
      ),
    );
  }

  /// [ltr] keeps a technical value (version, percentage, time) in one
  /// left-to-right run: the PDF bidi pass does not reorder runs that mix
  /// Latin, digits and punctuation inside Arabic text reliably.
  pw.Text _text(
    String s, {
    double size = 10.5,
    bool bold = false,
    PdfColor? color,
    bool ltr = false,
  }) => pw.Text(
    _t(s),
    textDirection: ltr ? pw.TextDirection.ltr : _dir,
    textAlign: ltr && _rtl ? pw.TextAlign.right : pw.TextAlign.start,
    style: pw.TextStyle(
      fontSize: size,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color,
      wordSpacing: ltr ? 1 : null,
    ),
  );

  /// One "label: value" line, the value kept in its own run.
  pw.Widget _fact(String label, String value, {bool ltr = true}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(width: 120, child: _text(label, size: 9.5, color: _muted)),
        pw.Expanded(child: _text(value, size: 9.5, ltr: ltr)),
      ],
    ),
  );

  pw.Widget _header(String subtitle, DateTime at) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      _text(l.appTitle, size: 20, bold: true, color: _primary),
      _text(subtitle, size: 13, bold: true),
      pw.SizedBox(height: 2),
      _text(l.reportPdfDate(_date(at)), size: 9.5, color: _muted),
      pw.SizedBox(height: 6),
      _text(l.disclaimerShort, size: 9.5, bold: true, color: _danger),
      pw.Divider(color: _line, height: 18),
    ],
  );

  pw.Widget _section(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
    child: _text(title, size: 12.5, bold: true),
  );

  pw.Widget _footer(pw.Context c) => pw.Container(
    padding: const pw.EdgeInsets.only(top: 8),
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: _line, width: 0.5)),
    ),
    child: pw.Row(
      children: [
        pw.Expanded(child: _text(l.disclaimerShort, size: 8.5, color: _muted)),
        _text(
          l.reportPdfPage(c.pageNumber, c.pagesCount),
          size: 8.5,
          color: _muted,
        ),
      ],
    ),
  );

  pw.Widget _swatch(PdfColor color) => pw.Container(
    width: 9,
    height: 9,
    decoration: pw.BoxDecoration(color: color, shape: pw.BoxShape.circle),
  );

  PdfColor _classColor(String name) =>
      PdfColor.fromInt(classColor(name).toARGB32());

  pw.Widget _probabilityRow(String name, double p) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
    child: pw.Row(
      children: [
        _swatch(_classColor(name)),
        pw.SizedBox(width: 6),
        pw.SizedBox(width: 130, child: _text(classNameOf(l, name))),
        pw.Container(
          width: 200,
          height: 7,
          alignment: _rtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
          decoration: pw.BoxDecoration(
            color: _dangerBg,
            borderRadius: pw.BorderRadius.circular(3),
          ),
          child: pw.Container(
            width: 200 * p.clamp(0.0, 1.0),
            decoration: pw.BoxDecoration(
              color: _classColor(name),
              borderRadius: pw.BorderRadius.circular(3),
            ),
          ),
        ),
        pw.SizedBox(width: 10),
        pw.SizedBox(width: 48, child: _text(_pct(p), ltr: true)),
      ],
    ),
  );

  pw.Widget _bullets(List<String> items) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      for (final s in items)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: _text('• $s'),
        ),
    ],
  );

  pw.Widget _disclaimerBox() => pw.Container(
    margin: const pw.EdgeInsets.only(top: 16),
    padding: const pw.EdgeInsets.all(12),
    decoration: pw.BoxDecoration(
      color: _dangerBg,
      border: pw.Border.all(color: _line, width: 0.5),
      borderRadius: pw.BorderRadius.circular(6),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _text(l.disclaimerShort, size: 12, bold: true, color: _danger),
        pw.SizedBox(height: 4),
        _text(l.disclaimerLong, bold: true),
      ],
    ),
  );

  List<pw.Widget> _limitsAndDisclaimer() => [
    _section(l.reportPdfLimitsTitle),
    _bullets([l.aboutLimit1, l.aboutLimit2, l.aboutLimit3, l.aboutLimit4]),
    _disclaimerBox(),
    pw.SizedBox(height: 8),
    _text(l.reportPrivacy, size: 9, color: _muted),
  ];

  pw.MultiPage _page(List<pw.Widget> Function(pw.Context) build) =>
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(42, 40, 42, 32),
        textDirection: _dir,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        footer: _footer,
        build: build,
      );

  Future<PdfReport> _save(pw.Document doc) async =>
      PdfReport(await doc.save(), doc.document.pdfPageList.pages.length);

  /// Report of one classified tile: page 1 is the result, page 2 explains
  /// how to read it, with every probability and the full disclaimer.
  Future<PdfReport> tile(HistoryEntry entry, List<String> classes) async {
    final p = entry.prediction;
    final top = classes[p.topIndex];
    final cam = p.cam;
    final issues = TileQuality.check(
      entry.tile,
      background: top == 'background',
    );
    final doc = _doc(l.reportPdfTileTitle);
    const imageSize = 170.0;

    pw.Widget picture(Uint8List png, String caption) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.ClipRRect(
          horizontalRadius: 8,
          verticalRadius: 8,
          child: pw.Image(
            pw.MemoryImage(png),
            width: imageSize,
            height: imageSize,
            dpi: 300,
          ),
        ),
        pw.SizedBox(height: 4),
        _text(caption, size: 9, color: _muted),
      ],
    );

    doc.addPage(
      _page(
        (_) => [
          _header(l.reportPdfTileTitle, entry.createdAt),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              picture(ReportImages.tilePng(entry.tile), l.reportPdfTile),
              if (cam != null) ...[
                pw.SizedBox(width: 14),
                picture(
                  ReportImages.camPng(entry.tile, cam, p.topIndex),
                  l.reportPdfEvidence,
                ),
              ],
            ],
          ),
          pw.SizedBox(height: 14),
          _text(
            p.abstained ? l.verdictAbstains : l.verdictConfident,
            color: _muted,
          ),
          _text(
            p.abstained ? l.verdictUncertain : classNameOf(l, top),
            size: 20,
            bold: true,
            color: p.abstained ? _tertiary : _primary,
          ),
          _section(l.reportPdfTopThree),
          for (final i in p.ranking.take(3))
            _probabilityRow(classes[i], p.probabilities[i]),
          pw.SizedBox(height: 8),
          _fact(l.aboutThreshold, '≥ ${_pct(p.threshold)}'),
          _fact(l.aboutModelTitle, p.modelVersion),
          _fact(l.aboutVariantTitle, p.variant.name),
          if (issues.isEmpty) ...[
            pw.SizedBox(height: 10),
            _text(l.reportPdfQualityNone, size: 9.5, color: _muted),
          ] else ...[
            _section(
              isSevereQuality(issues) ? l.qualitySevereTitle : l.qualityTitle,
            ),
            _bullets([for (final i in issues) qualityText(l, i)]),
          ],
          pw.NewPage(),
          _section(l.reportPdfAllClasses),
          for (final i in p.ranking)
            _probabilityRow(classes[i], p.probabilities[i]),
          _section(l.reportPdfDetailsTitle),
          if (p.abstained)
            _text(
              l.verdictUncertainBody(_pct(p.confidence), _pct(p.threshold)),
            ),
          if (cam != null) ...[
            pw.SizedBox(height: 6),
            _text(l.explainBody(classNameOf(l, top))),
          ],
          ..._limitsAndDisclaimer(),
        ],
      ),
    );
    return _save(doc);
  }

  /// Report of a tissue map: page 1 is the map with its legend and timing,
  /// page 2 the limits and the full disclaimer.
  Future<PdfReport> map(SavedMap m, List<String> classes) async {
    final doc = _doc(l.reportPdfMapTitle);
    final n = m.grid * m.grid;
    final counts = m.confidentCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final perTile = Duration(microseconds: m.elapsed.inMicroseconds ~/ n);

    pw.Widget cell(String s, {bool bold = false, bool ltr = false}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 4),
          child: _text(s, bold: bold, ltr: ltr),
        );

    // Column order follows the reading direction.
    List<pw.Widget> ordered(List<pw.Widget> cells) =>
        _rtl ? cells.reversed.toList() : cells;

    doc.addPage(
      _page(
        (_) => [
          _header(l.reportPdfMapTitle, m.createdAt),
          pw.Center(
            child: pw.Image(
              pw.MemoryImage(ReportImages.mapPng(m, classes)),
              width: 300,
              height: 300,
              dpi: 300,
            ),
          ),
          pw.SizedBox(height: 6),
          _text(l.reportPdfMapNote, size: 9, color: _muted),
          if (m.groundTruth != null)
            _text(l.mapMosaicNote, size: 9, color: _muted),
          _section(l.reportPdfLegend),
          pw.Table(
            border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(color: _line, width: 0.5),
            ),
            columnWidths: _rtl
                ? const {
                    0: pw.FixedColumnWidth(60),
                    1: pw.FixedColumnWidth(50),
                    2: pw.FlexColumnWidth(),
                  }
                : const {
                    0: pw.FlexColumnWidth(),
                    1: pw.FixedColumnWidth(50),
                    2: pw.FixedColumnWidth(60),
                  },
            children: [
              pw.TableRow(
                children: ordered([
                  cell(l.reportPdfClass, bold: true),
                  cell(l.reportPdfTiles, bold: true),
                  cell(l.reportPdfShare, bold: true),
                ]),
              ),
              for (final MapEntry(key: c, value: k) in counts)
                if (c < classes.length)
                  pw.TableRow(
                    verticalAlignment: pw.TableCellVerticalAlignment.middle,
                    children: ordered([
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          vertical: 3,
                          horizontal: 4,
                        ),
                        child: pw.Row(
                          children: [
                            _swatch(_classColor(classes[c])),
                            pw.SizedBox(width: 6),
                            _text(classNameOf(l, classes[c])),
                          ],
                        ),
                      ),
                      cell(NumberFormat.decimalPattern(localeTag).format(k)),
                      cell(_pct(k / n), ltr: true),
                    ]),
                  ),
              if (m.uncertainCount > 0)
                pw.TableRow(
                  children: ordered([
                    cell(l.uncertainShort),
                    cell(
                      NumberFormat.decimalPattern(localeTag)
                          .format(m.uncertainCount),
                    ),
                    cell(_pct(m.uncertainCount / n), ltr: true),
                  ]),
                ),
            ],
          ),
          pw.SizedBox(height: 10),
          _fact(l.uncertainShort, '${m.uncertainCount} / $n'),
          _fact(l.mapTiles, '${m.grid}×${m.grid}'),
          _fact(l.latencyTotal, _ms(m.elapsed), ltr: !_rtl),
          _fact(l.mapPerTile, _ms(perTile), ltr: !_rtl),
          _fact(l.aboutThreshold, '≥ ${_pct(m.threshold)}'),
          _fact(l.aboutModelTitle, m.modelVersion),
          pw.NewPage(),
          ..._limitsAndDisclaimer(),
        ],
      ),
    );
    return _save(doc);
  }
}
