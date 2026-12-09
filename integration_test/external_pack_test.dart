// External test pack, on the device: every image goes through the app's own
// ClassifyCubit (pick -> region -> input gate -> model -> gate), exactly as a
// gallery import does, with the default region (largest centred square) and,
// for 3x3 mosaics, also the centre cell. Nothing is tuned on these images.
//
//   adb push <pack> /data/local/tmp/pack; start the test; when it prints
//   EXTPACK_WAITING: adb shell run-as dev.osamahamad.pathology_offline
//   sh -c 'cp -r /data/local/tmp/pack files/ && touch files/pack/.ready'
//   flutter test integration_test/external_pack_test.dart -d <device>
//
// Prints one "EXTPACK {json}" line per run; the desktop collects them.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/datasources/inference_engine.dart';
import 'package:pathology_offline/features/classifier/data/datasources/model_meta_source.dart';
import 'package:pathology_offline/features/classifier/data/repositories/classifier_repository_impl.dart';
import 'package:pathology_offline/features/classifier/data/repositories/image_repository_impl.dart';
import 'package:pathology_offline/features/classifier/domain/entities/crop_region.dart';
import 'package:pathology_offline/features/classifier/domain/entities/history_entry.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_info.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/image_repository.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/classify_tile.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/history_usecases.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/image_usecases.dart';
import 'package:pathology_offline/features/classifier/data/preprocessing/scale_shift_preprocessor.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/classify_cubit.dart';

const _dir = '/data/user/0/dev.osamahamad.pathology_offline/files/pack';

/// Hands the cubit one file, as the gallery would.
class _FilePicker implements PhotoPicker {
  Uint8List? next;
  @override
  Future<Uint8List?> pick(ImageOrigin origin) async => next;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('external pack through the app pipeline', (tester) async {
    final classifier = ClassifierRepositoryImpl(
      ModelMetaSource(rootBundle),
      OrtInferenceEngine(),
    );
    final info = ((await classifier.load(
      variant: ModelVariant.int8,
    )) as Ok<ModelInfo>).value;
    final picker = _FilePicker();
    final images = ImageRepositoryImpl(picker, rootBundle);
    final cubit = ClassifyCubit(
      pickImage: PickImage(images),
      extractTile: ExtractTile(images),
      loadSample: LoadSampleTile(images),
      classifyTile: ClassifyTile(
        classifier,
        (i) => ScaleShiftPreprocessor(scale: i.scale, offset: i.offset),
      ),
      saveToHistory: _SaveNothing(),
      gate: const InputGate(),
    );

    // The desktop copies the pack in (run-as) while the test waits, since
    // `flutter test` installs a fresh app and removes it afterwards.
    // ignore: avoid_print
    print('EXTPACK_WAITING');
    for (var i = 0; i < 180 && !File('$_dir/.ready').existsSync(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
    }
    final files =
        Directory(_dir)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.png'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    expect(files, isNotEmpty, reason: 'push the pack to $_dir first');

    Future<Map<String, Object?>> run(
      File f,
      String regionName,
      CropRegion Function(int w, int h) region,
    ) async {
      picker.next = await f.readAsBytes();
      await cubit.pick(ImageOrigin.gallery);
      final s = cubit.state as ClassifyAwaitingCrop;
      await cubit.classifyRegion(
        s.image,
        region(s.image.width, s.image.height),
        ImageOrigin.gallery,
        info,
      );
      final out = <String, Object?>{
        'file': f.path.substring(_dir.length + 1),
        'region': regionName,
        'size': '${s.image.width}x${s.image.height}',
      };
      switch (cubit.state) {
        case ClassifyRefused(:final decision, :final pending):
          out['outcome'] = decision.isRejected ? 'rejected' : 'warned';
          out['reasons'] = [for (final r in decision.reasons) r.name];
          final p = pending?.prediction;
          if (p != null) {
            out['class'] = info.classes[p.topIndex];
            out['confidence'] = p.probabilities[p.topIndex];
          }
        case ClassifyDone(:final entry):
          final p = entry.prediction;
          out['outcome'] = p.abstained ? 'not_sure' : 'answered';
          out['class'] = info.classes[p.topIndex];
          out['confidence'] = p.probabilities[p.topIndex];
          if (p.abstained) {
            final r = p.ranking;
            out['second'] = info.classes[r[1]];
            out['second_confidence'] = p.probabilities[r[1]];
          }
        case final other:
          out['outcome'] = 'error: ${other.runtimeType}';
      }
      return out;
    }

    final rows = <Map<String, Object?>>[];
    for (final f in files) {
      rows.add(await run(f, 'centre square', CropRegion.centreSquare));
      if (f.path.contains('3x3')) {
        rows.add(
          await run(
            f,
            'centre cell',
            (_, _) => const CropRegion(
              left: 1 / 3,
              top: 1 / 3,
              width: 1 / 3,
              height: 1 / 3,
            ),
          ),
        );
      }
    }
    for (final r in rows) {
      // ignore: avoid_print
      print('EXTPACK ${jsonEncode(r)}');
    }
    // ignore: avoid_print
    print(
      'EXTPACK_META ${jsonEncode({'model': info.version, 'variant': info.variant.name, 'threshold': info.abstainThreshold, 'temperature': info.temperature, 'os': Platform.operatingSystemVersion})}',
    );
    await cubit.close();
  });
}

class _SaveNothing implements SaveToHistory {
  @override
  Future<Result<void>> call(HistoryEntry entry) async => const Ok(null);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
