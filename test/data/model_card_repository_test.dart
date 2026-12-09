import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/repositories/model_card_repository_impl.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_card.dart';

class _DiskBundle extends CachingAssetBundle {
  _DiskBundle([this.overrides = const {}]);
  final Map<String, String> overrides;

  @override
  Future<ByteData> load(String key) async {
    if (overrides[key] case final s?) {
      return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
    }
    return ByteData.sublistView(await File(key).readAsBytes());
  }
}

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('loads the shipped files and keeps every number as measured', () async {
    final r = await ModelCardRepositoryImpl(_DiskBundle()).load();
    final d = (r as Ok<ModelCardData>).value;
    final export = _json('results/export_report.json');
    final rc = _json('assets/model_card/risk_coverage.json');

    expect(d.accuracyInt8, export['accuracy_vs_labels']['int8']);
    expect(d.accuracyFp32, export['accuracy_vs_labels']['fp32']);
    expect(d.testTiles, export['test_tiles']);
    expect(d.int8Agreement, export['top1_agreement_int8_vs_fp32']);
    expect(d.selectiveRisk, export['selective_on_test']['int8']['risk']);
    expect(d.eceT1, rc['ece_15_bins']['t1']);
    expect(d.splits.keys, containsAll(['train', 'val', 'test']));
    expect(d.splits['test'], d.testTiles);
    expect(d.licence, 'CC BY 4.0');

    // The curve's shipped point is the one the export script measured.
    final curve = d.curve;
    expect(curve.points.length, greaterThanOrEqualTo(100));
    expect(curve.shippedThreshold, rc['shipped']['threshold']);
    expect(curve.shipped.threshold, curve.shippedThreshold);
    expect(curve.shipped.coverage, closeTo(d.selectiveCoverage, 1e-6));
    expect(
      1 - curve.shipped.selectiveAccuracy!,
      closeTo(d.selectiveRisk, 1e-6),
    );
    expect(curve.testTiles, d.testTiles);

    // Sorted by threshold, and coverage never rises with the threshold.
    for (var i = 1; i < curve.points.length; i++) {
      expect(
        curve.points[i].threshold,
        greaterThan(curve.points[i - 1].threshold),
      );
      expect(
        curve.points[i].coverage,
        lessThanOrEqualTo(curve.points[i - 1].coverage),
      );
    }

    // The 13 conditions of results/tta_report.json, clean first.
    expect(d.shifts, hasLength(13));
    expect(d.shifts.first.condition, 'clean');
    expect(
      d.shifts.first.accuracy,
      _json('results/tta_report.json')['test']['clean']['no_tta']['acc'],
    );
  });

  test('a missing or broken file is an error value, not a crash', () async {
    final r = await ModelCardRepositoryImpl(
      _DiskBundle({ModelCardRepositoryImpl.riskCoverageKey: '{"points": 3}'}),
    ).load();
    expect(r, isA<Err<ModelCardData>>());
  });

  group('RiskCoverageCurve', () {
    RiskCoveragePoint p(double t, double c, double? a, int n) =>
        RiskCoveragePoint(
          threshold: t,
          coverage: c,
          selectiveAccuracy: a,
          answered: n,
        );

    test('sorts points and finds the nearest threshold', () {
      final c = RiskCoverageCurve(
        points: [
          p(0.9, 0.5, 0.99, 50),
          p(0.5, 1, 0.9, 100),
          p(0.7, 0.8, 0.95, 80),
        ],
        shippedThreshold: 0.71,
        temperature: 1,
        testTiles: 100,
        variant: 'int8',
      );
      expect(c.points.map((e) => e.threshold), [0.5, 0.7, 0.9]);
      expect(c.shippedIndex, 1);
      expect(c.indexOf(0.0), 0);
      expect(c.indexOf(2.0), 2);
    });

    test('rejects an empty curve', () {
      expect(
        () => RiskCoverageCurve(
          points: const [],
          shippedThreshold: 0.5,
          temperature: 1,
          testTiles: 0,
          variant: 'int8',
        ),
        throwsArgumentError,
      );
    });
  });

  test('shift condition names split into kind and level', () {
    ShiftMetric m(String c) =>
        ShiftMetric(condition: c, accuracy: 1, coverage: 1, risk: 0);
    expect(m('clean').kindAndLevel, ('clean', 0));
    expect(m('stain3').kindAndLevel, ('stain', 3));
    expect(m('jpeg1').kindAndLevel, ('jpeg', 1));
  });
}
