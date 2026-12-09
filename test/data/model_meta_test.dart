import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/data/models/model_meta.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';

void main() {
  Map<String, dynamic> real() =>
      jsonDecode(File('assets/model/model_meta.json').readAsStringSync())
          as Map<String, dynamic>;

  test('the bundled model_meta.json parses and matches the model contract', () {
    final m = ModelMeta.fromJson(real());
    expect(m.inputShape, [1, 3, 64, 64]);
    expect(m.classes, hasLength(9));
    expect(m.classes.first, 'adipose');
    expect(m.classes.last, 'tumour epithelium');
    final info = m.toInfo(ModelVariant.int8);
    expect(info.scale, closeTo(1 / 255, 1e-12));
    expect(info.offset, -0.5);
    expect(info.abstainThreshold, inInclusiveRange(0, 1));
    expect(info.temperature, greaterThan(0));
    expect(info.variant, ModelVariant.int8);
  });

  test('every variant file named in the metadata is in assets', () {
    final m = ModelMeta.fromJson(real());
    for (final f in m.variantFiles.values) {
      expect(File(f).existsSync(), isTrue, reason: f);
    }
  });

  test('temperature defaults to 1 when the metadata has none', () {
    final j = real();
    final abstain = Map<String, dynamic>.of(
      j['abstain'] as Map<String, dynamic>,
    )..remove('temperature');
    final info = ModelMeta.fromJson({...j, 'abstain': abstain})
        .toInfo(ModelVariant.fp32);
    expect(info.temperature, 1);
  });

  test('rejects an unknown schema', () {
    expect(
      () => ModelMeta.fromJson({...real(), 'schema': 2}),
      throwsFormatException,
    );
  });

  test('rejects a non-square or non-RGB input', () {
    final j = real();
    (j['input'] as Map)['shape'] = [1, 1, 64, 64];
    expect(() => ModelMeta.fromJson(j), throwsFormatException);
  });
}
