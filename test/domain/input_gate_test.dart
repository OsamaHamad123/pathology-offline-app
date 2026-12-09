import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/data/image/tile_codec.dart';
import 'package:pathology_offline/features/classifier/domain/entities/crop_region.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate_params.g.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/map_tissue.dart';

import '../../integration_test/parity_fixtures.g.dart';
import '../helpers.dart';

/// A keyboard-like tile: dark grey keys with light glyph strokes.
RgbTile keyboardTile() {
  final rgb = Uint8List(64 * 64 * 3);
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 64; x++) {
      final gap = x % 16 < 2 || y % 16 < 2;
      final glyph = (x % 16 == 7 || y % 16 == 6) && !gap;
      final v = gap ? 15 : (glyph ? 210 : 52);
      rgb.setAll(3 * (y * 64 + x), [v + 4, v + 2, v]); // slightly warm light
    }
  }
  return RgbTile(size: 64, rgb: rgb);
}

/// Alternating pixels of two colours.
RgbTile checkerTile(List<int> a, List<int> b) {
  final rgb = Uint8List(64 * 64 * 3);
  for (var i = 0; i < 64 * 64; i++) {
    rgb.setAll(3 * i, (i ~/ 64 + i).isEven ? a : b);
  }
  return RgbTile(size: 64, rgb: rgb);
}

void main() {
  const gate = InputGate();

  test('the parameters belong to the shipped model', () {
    final meta = jsonDecode(
      File('assets/model/model_meta.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final variants = meta['variants'] as Map<String, dynamic>;
    expect(InputGateParams.modelVersion, meta['version']);
    expect(InputGateParams.modelSha256, [
      (variants['fp32'] as Map)['sha256'],
      (variants['int8'] as Map)['sha256'],
    ]);
  });

  test('a keyboard-like photo is rejected at stage 1 (colour)', () {
    final d = gate.check(keyboardTile());
    expect(d.level, GateLevel.reject);
    expect(d.stage, 1);
    expect(d.canOverride, isFalse);
  });

  test('grey, green and blue images are rejected for their colours', () {
    for (final t in [
      solidTile(128, 128, 128),
      solidTile(60, 160, 70),
      solidTile(40, 90, 200),
    ]) {
      final d = gate.check(t);
      expect(d.level, GateLevel.reject);
      expect(d.reasons, contains(GateReason.notHeColours));
    }
  });

  test('a nearly black image is rejected', () {
    final d = gate.colour(solidTile(8, 4, 8).rgb);
    expect(d.isRejected, isTrue);
  });

  // Dense, darkly stained H&E is still refused (the model is unreliable on
  // it, see results/external_pack_eval.md); only its message is different.
  test('dark H&E colours: rejected by the dark rule alone, no override', () {
    final tile = checkerTile([60, 10, 60], [220, 150, 200]);
    for (final logits in [null, InputGateParams.logitMeans[8]]) {
      final d = gate.check(tile, logits: logits);
      expect(d, const GateDecision(GateLevel.reject, [GateReason.mostlyDark]));
      expect(d.stage, 1);
      expect(d.canOverride, isFalse);
      expect(d.isOnlyDark, isTrue);
    }
    expect(gate.region([tile, tile]).isOnlyDark, isTrue);
    expect(InputGateParams.maxDarkFraction, 0.1);
  });

  test('dark in other colours: rejected for both reasons, not only dark', () {
    final d = gate.check(checkerTile([10, 30, 10], [60, 160, 70]));
    expect(
      d,
      const GateDecision(GateLevel.reject, [
        GateReason.notHeColours,
        GateReason.mostlyDark,
      ]),
    );
    expect(d.isOnlyDark, isFalse);
    expect(GateDecision.accepted.isOnlyDark, isFalse);
  });

  test('an H&E-coloured tile with no texture is held back as blurred', () {
    // Passes the colour stage; typical logits of tumour epithelium.
    final d = gate.check(
      solidTile(200, 120, 180),
      logits: InputGateParams.logitMeans[8],
    );
    expect(d.level, GateLevel.warn);
    expect(d.reasons, [GateReason.blurred]);
    expect(d.canOverride, isTrue);
  });

  test('logits unlike any training tile raise the OOD score', () {
    final typical = InputGate.oodScore(InputGateParams.logitMeans[3]);
    final odd = InputGate.oodScore(List.filled(9, -25.0));
    expect(typical, lessThan(InputGateParams.oodWarn));
    expect(odd, greaterThan(InputGateParams.oodReject));
    final d = gate.check(
      TileCodec.decodeTile(
        File('assets/samples/stroma_5581.png').readAsBytesSync(),
        64,
      ),
      logits: List.filled(9, -25.0),
    );
    expect(d.level, GateLevel.reject);
    expect(d.reasons.first, GateReason.unfamiliar);
  });

  test('none of the 12 bundled sample tiles is refused', () {
    expect(parityCases, hasLength(12));
    for (final c in parityCases) {
      final tile = TileCodec.decodeTile(File(c.asset).readAsBytesSync(), 64);
      final d = gate.check(tile, logits: c.logits);
      expect(d, GateDecision.accepted, reason: c.asset);
    }
  });

  test('no demo mosaic tile is refused, nor the mosaic as a region', () {
    final bytes = File('assets/demo/mosaic_6x6.png').readAsBytesSync();
    final tiles = TileCodec.extractGrid(
      bytes,
      const CropRegion(left: 0, top: 0, width: 1, height: 1),
      6,
      64,
    );
    expect(gate.region(tiles).isAccepted, isTrue);
    for (var i = 0; i < tiles.length; i++) {
      // Colour and exposure (the logits are checked by the calibration
      // script, results/ood_gate_eval.json "app_demo_mosaic").
      expect(gate.check(tiles[i]).isAccepted, isTrue, reason: 'tile $i');
    }
  });

  test('a region is judged on all its pixels together', () {
    final pink = solidTile(200, 120, 180);
    final grey = solidTile(128, 128, 128);
    expect(gate.region([pink, pink, pink, grey]).isAccepted, isTrue);
    expect(gate.region([grey, grey, grey, grey]).isRejected, isTrue);
  });

  test('the disabled gate accepts everything', () {
    const off = InputGate.disabled();
    expect(off.check(keyboardTile()), GateDecision.accepted);
    expect(off.region([keyboardTile()]), GateDecision.accepted);
  });

  test('a mostly-not-tissue map lists the commonest reason first', () {
    final d = MapTissue.mostlyNotTissue(const [
      GateDecision(GateLevel.reject, [GateReason.notHeColours]),
      GateDecision(GateLevel.warn, [GateReason.blurred]),
      GateDecision(GateLevel.warn, [GateReason.blurred]),
      GateDecision.accepted,
    ]);
    expect(d.level, GateLevel.reject);
    expect(d.reasons, [GateReason.blurred, GateReason.notHeColours]);
  });
}
