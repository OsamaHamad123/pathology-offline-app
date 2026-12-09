import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

/// The smallest surface the app needs from a runtime. Hiding ONNX Runtime
/// behind it keeps the plugin out of the domain and lets tests fake it.
abstract interface class InferenceEngine {
  Future<void> open(String assetKey);
  Future<List<double>> run(
    Float32List input,
    List<int> shape, {
    required String inputName,
    required String outputName,
  });
  Future<void> close();
}

/// ONNX Runtime (CPU, on device) through `flutter_onnxruntime`.
class OrtInferenceEngine implements InferenceEngine {
  OrtInferenceEngine({OnnxRuntime? runtime}) : _ort = runtime ?? OnnxRuntime();

  final OnnxRuntime _ort;
  OrtSession? _session;

  @override
  Future<void> open(String assetKey) async {
    await close();
    _session = await _ort.createSessionFromAsset(
      assetKey,
      // One thread: the model is tiny, and it leaves the UI thread's core free.
      options: OrtSessionOptions(
        intraOpNumThreads: 1,
        providers: [OrtProvider.CPU],
      ),
    );
  }

  @override
  Future<List<double>> run(
    Float32List input,
    List<int> shape, {
    required String inputName,
    required String outputName,
  }) async {
    final session = _session;
    if (session == null) throw StateError('model not loaded');
    final tensor = await OrtValue.fromList(input, shape);
    Map<String, OrtValue>? outputs;
    try {
      outputs = await session.run({inputName: tensor});
      final out = outputs[outputName];
      if (out == null) throw StateError('missing output "$outputName"');
      return [
        for (final v in await out.asFlattenedList()) (v as num).toDouble(),
      ];
    } finally {
      await tensor.dispose();
      for (final v in outputs?.values ?? const <OrtValue>[]) {
        await v.dispose();
      }
    }
  }

  @override
  Future<void> close() async {
    await _session?.close();
    _session = null;
  }
}
