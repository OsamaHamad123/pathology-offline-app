import 'package:equatable/equatable.dart';

/// One threshold on the top probability and what it does on the test set.
class RiskCoveragePoint extends Equatable {
  const RiskCoveragePoint({
    required this.threshold,
    required this.coverage,
    required this.selectiveAccuracy,
    required this.answered,
  });

  final double threshold;

  /// Share of test tiles answered (top probability >= [threshold]).
  final double coverage;

  /// Share of the answered tiles that are correct; null if none answered.
  final double? selectiveAccuracy;

  /// Number of test tiles answered.
  final int answered;

  @override
  List<Object?> get props => [threshold, coverage, selectiveAccuracy];
}

/// Coverage against selective accuracy for many thresholds, measured with
/// the shipped model by tools/export_risk_coverage.py.
class RiskCoverageCurve extends Equatable {
  RiskCoverageCurve({
    required List<RiskCoveragePoint> points,
    required this.shippedThreshold,
    required this.temperature,
    required this.testTiles,
    required this.variant,
  }) : points = List.unmodifiable(
         [...points]..sort((a, b) => a.threshold.compareTo(b.threshold)),
       ) {
    if (this.points.isEmpty) throw ArgumentError('no points');
  }

  /// Sorted by threshold, lowest first.
  final List<RiskCoveragePoint> points;
  final double shippedThreshold;
  final double temperature;
  final int testTiles;
  final String variant;

  /// Index of the measured point closest to [threshold].
  int indexOf(double threshold) {
    var best = 0;
    for (var i = 1; i < points.length; i++) {
      if ((points[i].threshold - threshold).abs() <
          (points[best].threshold - threshold).abs()) {
        best = i;
      }
    }
    return best;
  }

  int get shippedIndex => indexOf(shippedThreshold);
  RiskCoveragePoint get shipped => points[shippedIndex];

  @override
  List<Object?> get props => [points, shippedThreshold, temperature];
}

/// The model under one simulated shift of the test tiles.
class ShiftMetric extends Equatable {
  const ShiftMetric({
    required this.condition,
    required this.accuracy,
    required this.coverage,
    required this.risk,
  });

  /// As in results/tta_report.json: clean, stain1..3, blur1..3, jpeg1..3,
  /// noise1..3.
  final String condition;
  final double accuracy, coverage;
  final double? risk;

  /// 'stain2' -> ('stain', 2); 'clean' -> ('clean', 0).
  (String, int) get kindAndLevel {
    final m = RegExp(r'^([a-z]+)(\d*)$').firstMatch(condition);
    if (m == null) return (condition, 0);
    return (m.group(1)!, int.tryParse(m.group(2)!) ?? 0);
  }

  @override
  List<Object?> get props => [condition, accuracy, coverage, risk];
}

/// Every number the model card shows, each read from a shipped file.
class ModelCardData extends Equatable {
  const ModelCardData({
    required this.curve,
    required this.accuracyFp32,
    required this.accuracyInt8,
    required this.testTiles,
    required this.int8Agreement,
    required this.selectiveCoverage,
    required this.selectiveRisk,
    required this.eceT1,
    required this.eceShipped,
    required this.splits,
    required this.shifts,
    required this.dataset,
    required this.datasetSource,
    required this.licence,
  });

  final RiskCoverageCurve curve;

  // results/export_report.json
  final double accuracyFp32, accuracyInt8;
  final int testTiles;
  final double int8Agreement;
  final double selectiveCoverage, selectiveRisk;

  // assets/model_card/risk_coverage.json
  final double? eceT1, eceShipped;
  final Map<String, int> splits;

  // results/tta_report.json, no test-time augmentation
  final List<ShiftMetric> shifts;

  // assets/model/model_meta.json, training_data
  final String dataset, datasetSource, licence;

  @override
  List<Object?> get props => [curve, accuracyInt8, shifts, splits];
}
