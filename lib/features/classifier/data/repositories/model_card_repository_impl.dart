import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../../core/result.dart';
import '../../domain/entities/model_card.dart';
import '../../domain/repositories/model_card_repository.dart';

/// Reads the model card numbers from the files the measuring scripts wrote.
/// Nothing here is typed in by hand: each value comes from one of these
/// bundled files.
class ModelCardRepositoryImpl implements ModelCardRepository {
  ModelCardRepositoryImpl(this._bundle);

  final AssetBundle _bundle;
  ModelCardData? _cache;

  /// Written by tools/export_risk_coverage.py (int8 model, test split).
  static const riskCoverageKey = 'assets/model_card/risk_coverage.json';

  /// Written by tools/export_model.py.
  static const exportReportKey = 'results/export_report.json';

  /// Written by tools/measure_tta.py.
  static const ttaReportKey = 'results/tta_report.json';

  /// Written by tools/export_model.py.
  static const modelMetaKey = 'assets/model/model_meta.json';

  @override
  Future<Result<ModelCardData>> load() async {
    if (_cache case final c?) return Ok(c);
    try {
      Future<Map<String, dynamic>> read(String key) async =>
          jsonDecode(await _bundle.loadString(key)) as Map<String, dynamic>;
      final data = parseModelCard(
        riskCoverage: await read(riskCoverageKey),
        exportReport: await read(exportReportKey),
        ttaReport: await read(ttaReportKey),
        modelMeta: await read(modelMetaKey),
      );
      return Ok(_cache = data);
    } catch (e) {
      return Err(Failure(FailureKind.storage, e));
    }
  }
}

double _d(Object? v) => (v as num).toDouble();
double? _dn(Object? v) => (v as num?)?.toDouble();

/// assets/model_card/risk_coverage.json -> curve.
RiskCoverageCurve parseRiskCoverage(Map<String, dynamic> j) =>
    RiskCoverageCurve(
      points: [
        for (final p in (j['points'] as List).cast<Map<String, dynamic>>())
          RiskCoveragePoint(
            threshold: _d(p['threshold']),
            coverage: _d(p['coverage']),
            selectiveAccuracy: _dn(p['selective_accuracy']),
            answered: p['answered'] as int,
          ),
      ],
      shippedThreshold: _d((j['shipped'] as Map)['threshold']),
      temperature: _d(j['temperature']),
      testTiles: j['test_tiles'] as int,
      variant: (j['model'] as Map)['variant'] as String,
    );

/// Combines the four measured files into what the model card shows.
ModelCardData parseModelCard({
  required Map<String, dynamic> riskCoverage,
  required Map<String, dynamic> exportReport,
  required Map<String, dynamic> ttaReport,
  required Map<String, dynamic> modelMeta,
}) {
  final curve = parseRiskCoverage(riskCoverage);
  final acc = exportReport['accuracy_vs_labels'] as Map<String, dynamic>;
  final sel = exportReport['selective_on_test'] as Map<String, dynamic>;
  final shipped = sel[curve.variant] as Map<String, dynamic>;
  final ece = riskCoverage['ece_15_bins'] as Map<String, dynamic>?;
  final test = ttaReport['test'] as Map<String, dynamic>;
  final training = modelMeta['training_data'] as Map<String, dynamic>;
  return ModelCardData(
    curve: curve,
    accuracyFp32: _d(acc['fp32']),
    accuracyInt8: _d(acc['int8']),
    testTiles: exportReport['test_tiles'] as int,
    int8Agreement: _d(exportReport['top1_agreement_int8_vs_fp32']),
    selectiveCoverage: _d(shipped['coverage']),
    selectiveRisk: _d(shipped['risk']),
    eceT1: _dn(ece?['t1']),
    eceShipped: _dn(ece?['shipped_t']),
    splits: {
      for (final e in (riskCoverage['splits'] as Map<String, dynamic>).entries)
        e.key: e.value as int,
    },
    shifts: [
      for (final e in test.entries)
        if ((e.value as Map<String, dynamic>)['no_tta'] case final Map m)
          ShiftMetric(
            condition: e.key,
            accuracy: _d(m['acc']),
            coverage: _d(m['coverage']),
            risk: _dn(m['risk']),
          ),
    ],
    dataset: training['dataset'] as String,
    datasetSource: training['source'] as String,
    licence: training['licence'] as String,
  );
}
