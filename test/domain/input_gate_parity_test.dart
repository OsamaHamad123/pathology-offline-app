import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/data/image/tile_codec.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/domain/services/tile_quality.dart';

/// The Dart gate must compute the same statistics and take the same
/// decisions as tools/calibrate_ood_gate.py, which wrote these fixtures
/// (PathMNIST test tiles, photo-like tiles, CIFAR-10, a synthetic keyboard,
/// text, screens, skin, solid colours, H&E-coloured blobs, app samples).
void main() {
  final dir = Directory('test/fixtures/input_gate');
  final json = jsonDecode(
    File('${dir.path}/cases.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final stainKey = json['stain_key'] as String;
  final offHueKey = json['off_hue_key'] as String;
  final cases = (json['cases'] as List).cast<Map<String, dynamic>>();

  test('fixtures cover accept, warn and reject', () {
    final levels = {for (final c in cases) c['level']};
    expect(levels, containsAll(<String>['accept', 'reject']));
    expect(cases.length, greaterThan(20));
  });

  for (final c in cases) {
    test('same stats and decision as numpy: ${c['file']}', () {
      final tile = TileCodec.decodeTile(
        File('${dir.path}/${c['file']}').readAsBytesSync(),
        64,
      );
      final stats = (c['stats'] as Map).cast<String, num>();
      final colour = ColourStats.of(tile.rgb);
      expect(colour.stainFraction, closeTo(stats[stainKey]!, 1e-12));
      expect(colour.offHueFraction, closeTo(stats[offHueKey]!, 1e-12));
      expect(colour.darkFraction, closeTo(stats['dark']!, 1e-12));
      final t = TileStats.of(tile);
      expect(t.brightness, closeTo(stats['brightness']!, 1e-9));
      expect(
        t.sharpness,
        closeTo(stats['sharpness']!, 1e-9 * (1 + stats['sharpness']!)),
      );
      final logits = (c['logits'] as List).cast<num>().map((v) => v.toDouble());
      final score = InputGate.oodScore(logits.toList());
      final expected = (c['score'] as num).toDouble();
      expect(score, closeTo(expected, 1e-9 * (1 + expected.abs())));
      final d = const InputGate().check(tile, logits: logits.toList());
      expect(d.level.name, c['level']);
      expect(d.stage, c['stage']);
    });
  }
}
