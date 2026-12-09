import 'dart:typed_data';

import '../../../../core/result.dart';
import '../entities/class_activation_map.dart';
import '../entities/model_info.dart';
import '../entities/model_variant.dart';

/// Raw network output for one tile.
class InferenceOutput {
  const InferenceOutput(this.logits, this.elapsed, {this.cam});
  final List<double> logits;
  final Duration elapsed;

  /// Class activation maps, when the model exports them.
  final ClassActivationMap? cam;
}

/// The on-device model. Implementations must work fully offline.
abstract interface class ClassifierRepository {
  /// Loads (or switches to) a model variant; [variant] null = the default
  /// variant named in the metadata.
  Future<Result<ModelInfo>> load({ModelVariant? variant});

  /// Runs the network on a preprocessed NCHW tensor. Requires [load].
  Future<Result<InferenceOutput>> infer(Float32List input);

  Future<void> dispose();
}
