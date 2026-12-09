// On-device parity and latency: runs the real ONNX Runtime plugin on the
// phone/emulator and compares with PyTorch logits computed on the desktop.
//
//   flutter test integration_test/parity_test.dart -d <device>
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/datasources/inference_engine.dart';
import 'package:pathology_offline/features/classifier/data/datasources/model_meta_source.dart';
import 'package:pathology_offline/features/classifier/data/image/tile_codec.dart';
import 'package:pathology_offline/features/classifier/data/preprocessing/scale_shift_preprocessor.dart';
import 'package:pathology_offline/features/classifier/data/repositories/classifier_repository_impl.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_info.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/classifier_repository.dart';
import 'package:pathology_offline/features/classifier/domain/services/selective_classifier.dart';

import 'parity_fixtures.g.dart';

const _latencyRuns = 100;

int _argmax(List<double> v) {
  var b = 0;
  for (var i = 1; i < v.length; i++) {
    if (v[i] > v[b]) b = i;
  }
  return b;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final report = <String, Object>{
    'platform': Platform.operatingSystem,
    'os_version': Platform.operatingSystemVersion,
    'cases': parityCases.length,
  };

  for (final variant in ModelVariant.values) {
    testWidgets('parity + latency: ${variant.name}', (tester) async {
      final repo = ClassifierRepositoryImpl(
        ModelMetaSource(rootBundle),
        OrtInferenceEngine(),
      );
      final info = ((await repo.load(variant: variant)) as Ok<ModelInfo>).value;
      final pre = ScaleShiftPreprocessor(
        scale: info.scale,
        offset: info.offset,
      );

      var maxDiff = 0.0;
      var agree = 0;
      var sameDecision = 0;
      final inputs = [];
      for (final c in parityCases) {
        final bytes = (await rootBundle.load(c.asset)).buffer.asUint8List();
        final x = pre(TileCodec.decodeTile(bytes, info.inputSize));
        inputs.add(x);
        final out = ((await repo.infer(x)) as Ok<InferenceOutput>).value.logits;
        for (var i = 0; i < out.length; i++) {
          final d = (out[i] - c.logits[i]).abs();
          if (d > maxDiff) maxDiff = d;
        }
        if (_argmax(out) == _argmax(c.logits)) agree++;
        // Same answer-or-abstain decision as PyTorch, with the model's
        // temperature and threshold.
        bool answers(List<double> z) =>
            SelectiveClassifier.softmax(
              z,
              temperature: info.temperature,
            ).reduce((a, b) => a > b ? a : b) >=
            info.abstainThreshold;
        if (answers(out) == answers(c.logits)) sameDecision++;
      }

      // Latency of the full native call, after the warm-up done by load().
      final times = <int>[];
      for (var r = 0; r < _latencyRuns; r++) {
        final out = await repo.infer(inputs[r % inputs.length]);
        times.add((out as Ok<InferenceOutput>).value.elapsed.inMicroseconds);
      }
      times.sort();
      report[variant.name] = {
        'max_abs_logit_diff_vs_pytorch': maxDiff,
        'top1_agreement_vs_pytorch': agree / parityCases.length,
        'abstain_decision_agreement_vs_pytorch':
            sameDecision / parityCases.length,
        'latency_ms_median': times[times.length ~/ 2] / 1000,
        'latency_ms_p90': times[(times.length * 9) ~/ 10] / 1000,
        'runs': _latencyRuns,
      };
      await repo.dispose();

      if (variant == ModelVariant.fp32) {
        expect(
          maxDiff,
          lessThanOrEqualTo(parityTolerance),
          reason: 'fp32 on device must equal PyTorch',
        );
        expect(agree, parityCases.length);
        expect(sameDecision, parityCases.length);
      } else {
        // int8 is an approximation; require identical top-1 on the fixtures.
        expect(agree, parityCases.length);
      }
    });
  }

  tearDownAll(() {
    // ignore: avoid_print
    print('PARITY_REPORT ${jsonEncode(report)}');
  });
}
