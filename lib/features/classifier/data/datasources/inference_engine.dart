import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:path_provider/path_provider.dart';

/// The smallest surface the app needs from a runtime. Hiding ONNX Runtime
/// behind it keeps the plugin out of the domain and lets tests fake it.
abstract interface class InferenceEngine {
  /// Opens the model bundled at [assetKey]. [sha256] is the file's hash from
  /// `model_meta.json`; engines that copy the model to disk use it to tell a
  /// new model from an old copy with the same file name.
  Future<void> open(String assetKey, {required String sha256});

  /// Runs the model and returns the requested outputs, flattened.
  Future<Map<String, List<double>>> run(
    Float32List input,
    List<int> shape, {
    required String inputName,
    required List<String> outputNames,
  });
  Future<void> close();
}

/// File name of the on-disk copy of a bundled model: the content hash comes
/// first, so a changed model never reuses a stale copy.
String cachedModelName(String assetKey, String sha256) {
  if (!RegExp(r'^[0-9a-f]{16,}$').hasMatch(sha256)) {
    throw ArgumentError.value(sha256, 'sha256', 'expected a hex digest');
  }
  return '${sha256.substring(0, 16)}_${assetKey.split('/').last}';
}

/// ONNX Runtime (CPU, on device) through `flutter_onnxruntime`.
class OrtInferenceEngine implements InferenceEngine {
  OrtInferenceEngine({OnnxRuntime? runtime}) : _ort = runtime ?? OnnxRuntime();

  final OnnxRuntime _ort;
  OrtSession? _session;

  @override
  Future<void> open(String assetKey, {required String sha256}) async {
    await close();
    // Not createSessionFromAsset: it reuses any cached file with the same
    // name, so after an app update the old model would keep running.
    final dir = Directory('${(await getTemporaryDirectory()).path}/models');
    final file = File('${dir.path}/${cachedModelName(assetKey, sha256)}');
    if (!await file.exists()) {
      await dir.create(recursive: true);
      final data = await rootBundle.load(assetKey);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      await tmp.rename(file.path); // atomic: never a half-written model
    }
    _session = await _ort.createSession(
      file.path,
      // One thread: the model is tiny, and it leaves the UI thread's core free.
      options: OrtSessionOptions(
        intraOpNumThreads: 1,
        providers: [OrtProvider.CPU],
      ),
    );
  }

  @override
  Future<Map<String, List<double>>> run(
    Float32List input,
    List<int> shape, {
    required String inputName,
    required List<String> outputNames,
  }) async {
    final session = _session;
    if (session == null) throw StateError('model not loaded');
    final tensor = await OrtValue.fromList(input, shape);
    Map<String, OrtValue>? outputs;
    try {
      outputs = await session.run({inputName: tensor});
      final result = <String, List<double>>{};
      for (final name in outputNames) {
        final out = outputs[name];
        if (out == null) throw StateError('missing output "$name"');
        result[name] = [
          for (final v in await out.asFlattenedList()) (v as num).toDouble(),
        ];
      }
      return result;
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
