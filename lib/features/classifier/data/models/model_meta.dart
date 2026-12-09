import '../../domain/entities/model_info.dart';
import '../../domain/entities/model_variant.dart';

/// Parsed `assets/model/model_meta.json` (written by tools/export_model.py).
class ModelMeta {
  ModelMeta._(this._json);

  factory ModelMeta.fromJson(Map<String, dynamic> json) {
    final schema = json['schema'];
    if (schema != 1) {
      throw FormatException('unsupported model_meta schema: $schema');
    }
    final meta = ModelMeta._(json);
    // Fail early, at load time, on anything the app relies on.
    final shape = meta.inputShape;
    if (shape.length != 4 || shape[1] != 3 || shape[2] != shape[3]) {
      throw FormatException('expected input [1, 3, S, S], got $shape');
    }
    if (meta.classes.isEmpty) throw const FormatException('no classes');
    if (meta.variantFiles.isEmpty) {
      throw const FormatException('no model variants');
    }
    return meta;
  }

  final Map<String, dynamic> _json;

  Map<String, dynamic> get _input => _json['input'] as Map<String, dynamic>;
  Map<String, dynamic> get _output => _json['output'] as Map<String, dynamic>;
  Map<String, dynamic> get _pre =>
      _json['preprocessing'] as Map<String, dynamic>;
  Map<String, dynamic> get _abstain => _json['abstain'] as Map<String, dynamic>;

  String get inputName => _input['name'] as String;
  String get outputName => _output['name'] as String;

  Map<String, dynamic>? get _cam =>
      _json['cam_output'] as Map<String, dynamic>?;

  /// Name of the class-activation-map output, if the model has one.
  String? get camName => _cam?['name'] as String?;

  /// Side of each class activation map (shape [1, classes, S, S]).
  int? get camSize => (_cam?['shape'] as List?)?.cast<int>().last;
  List<int> get inputShape => (_input['shape'] as List).cast<int>();
  List<String> get classes => (_json['classes'] as List).cast<String>();

  ModelVariant get defaultVariant =>
      ModelVariant.parse(_json['default_variant'] as String);

  Map<ModelVariant, String> get variantFiles => {
    for (final e in (_json['variants'] as Map<String, dynamic>).entries)
      ModelVariant.parse(e.key):
          (e.value as Map<String, dynamic>)['file'] as String,
  };

  Map<ModelVariant, String> get variantSha256 => {
    for (final e in (_json['variants'] as Map<String, dynamic>).entries)
      ModelVariant.parse(e.key):
          (e.value as Map<String, dynamic>)['sha256'] as String,
  };

  Map<ModelVariant, int> get variantBytes => {
    for (final e in (_json['variants'] as Map<String, dynamic>).entries)
      ModelVariant.parse(e.key):
          (e.value as Map<String, dynamic>)['bytes'] as int,
  };

  ModelInfo toInfo(ModelVariant variant) => ModelInfo(
    name: _json['name'] as String,
    version: _json['version'] as String,
    sourceCheckpoint: _json['source_checkpoint'] as String,
    trained: _json['trained'] as bool,
    parameters: _json['parameters'] as int,
    classes: classes,
    inputSize: inputShape[2],
    scale: (_pre['scale'] as num).toDouble(),
    offset: (_pre['offset'] as num).toDouble(),
    abstainThreshold: (_abstain['threshold'] as num).toDouble(),
    thresholdCalibrated: _abstain['calibrated'] as bool,
    temperature: (_abstain['temperature'] as num?)?.toDouble() ?? 1,
    testCoverage: (_abstain['test_coverage'] as num?)?.toDouble(),
    testRisk: (_abstain['test_risk'] as num?)?.toDouble(),
    variant: variant,
    variantBytes: variantBytes,
    trainingData:
        (_json['training_data'] as Map<String, dynamic>)['dataset'] as String,
  );
}
