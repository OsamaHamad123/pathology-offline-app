import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/live_frame_source.dart';
import 'package:pathology_offline/features/classifier/domain/services/tile_quality.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/classify_tile.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/live_cubit.dart';

import '../helpers.dart';
import '../live_fakes.dart';

class _Classify extends Mock implements ClassifyTile {}

/// Lets queued microtasks (fake async work) finish.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  setUpAll(() {
    registerFallbackValue(solidTile(0, 0, 0));
    registerFallbackValue(modelInfo());
  });

  late FakeSource source;
  late FakeClock clock;
  late FakeExtract extract;
  late _Classify classify;
  late List<Prediction> answers;

  LiveCubit build({double threshold = 0.7}) => LiveCubit(
    source: source,
    extract: extract,
    classifyTile: classify,
    model: modelInfo(threshold: threshold),
    clockMicros: () => clock.now,
  );

  setUp(() {
    source = FakeSource();
    clock = FakeClock();
    extract = FakeExtract(clock);
    classify = _Classify();
    answers = [prediction(peaked(6, 0.95))];
    var i = 0;
    when(() => classify(any(), any())).thenAnswer((_) async {
      final p = answers[i < answers.length ? i : answers.length - 1];
      i++;
      return Ok(p);
    });
  });

  group('start', () {
    test('opens the camera and runs', () async {
      final c = build();
      await c.start();
      expect(c.state.status, LiveStatus.running);
      expect(c.state.hasPrediction, isFalse);
      expect(c.state.uncertain, isTrue);
      expect(c.state.threshold, 0.7);
      await c.close();
    });

    for (final (error, status) in [
      (LiveCameraError.permissionDenied, LiveStatus.permissionDenied),
      (LiveCameraError.noCamera, LiveStatus.noCamera),
      (LiveCameraError.unavailable, LiveStatus.failed),
    ]) {
      test('$error becomes $status, and retry can recover', () async {
        source.error = error;
        final c = build();
        await c.start();
        expect(c.state.status, status);
        source.error = null;
        await c.start();
        expect(c.state.status, LiveStatus.running);
        await c.close();
      });
    }
  });

  test('a frame is classified, smoothed and checked for quality', () async {
    extract.tile = solidTile(128, 128, 128); // grey: no colour
    final c = build();
    await c.start();
    source.push();
    await settle();
    expect(c.state.frames, 1);
    expect(c.state.topIndex, 6);
    expect(c.state.confidence, closeTo(0.95, 1e-9));
    expect(c.state.uncertain, isFalse);
    expect(c.state.issues, contains(QualityIssue.grayscale));
    expect(c.state.latency, const Duration(milliseconds: 20));
    expect(c.state.fps, isNull); // needs two frames
    await c.close();
  });

  test(
    'only one frame at a time: frames arriving while busy are dropped',
    () async {
      extract.manual = true;
      final c = build();
      await c.start();
      source.push();
      source.push();
      source.push();
      await settle();
      expect(extract.calls, 1);
      expect(c.droppedFrames, 2);
      extract.pending.single.complete();
      await settle();
      expect(c.state.frames, 1);
      source.push(); // free again
      await settle();
      expect(extract.calls, 2);
      extract.pending.last.complete();
      await c.close();
    },
  );

  test('fps comes from the time between finished frames', () async {
    final c = build();
    await c.start();
    source.push();
    await settle();
    clock.now += 80000; // 20 ms work + 80 ms idle = one frame per 100 ms
    source.push();
    await settle();
    expect(c.state.fps, closeTo(10, 1e-9));
    expect(c.state.frames, 2);
    await c.close();
  });

  test('smoothing keeps the label through one odd frame', () async {
    answers = [
      for (var i = 0; i < 4; i++) prediction(peaked(6, 0.95)),
      prediction(peaked(7, 0.95)),
    ];
    final c = build();
    await c.start();
    for (var i = 0; i < 5; i++) {
      source.push();
      await settle();
    }
    expect(c.state.frames, 5);
    expect(c.state.topIndex, 6);
    await c.close();
  });

  test('below the threshold the live state is uncertain', () async {
    answers = [prediction(peaked(3, 0.5))];
    final c = build(threshold: 0.9);
    await c.start();
    source.push();
    await settle();
    expect(c.state.hasPrediction, isTrue);
    expect(c.state.uncertain, isTrue);
    await c.close();
  });

  test(
    'freeze holds the last tile, ignores frames, and unfreeze resumes',
    () async {
      final c = build();
      expect(await c.freeze(), isNull); // nothing classified yet
      await c.start();
      expect(await c.freeze(), isNull);
      source.push();
      await settle();
      final tile = await c.freeze();
      expect(tile, extract.tile);
      expect(c.state.status, LiveStatus.frozen);
      expect(c.state.frozenTile, extract.tile);
      expect(source.freezes, 1);
      source.push();
      await settle();
      expect(extract.calls, 1);
      await c.unfreeze();
      expect(c.state.status, LiveStatus.running);
      expect(c.state.frozenTile, isNull);
      expect(source.unfreezes, 1);
      source.push();
      await settle();
      expect(extract.calls, 2);
      await c.close();
    },
  );

  test('a frame still running when frozen does not change the label', () async {
    answers = [prediction(peaked(6, 0.95)), prediction(peaked(2, 0.95))];
    final c = build();
    await c.start();
    source.push();
    await settle();
    extract.manual = true;
    source.push();
    await settle();
    final freezing = c.freeze();
    extract.pending.single.complete();
    await freezing;
    expect(c.state.topIndex, 6);
    expect(c.state.frames, 1);
    await c.close();
  });

  group('background', () {
    test('suspend releases the camera and wake reopens it', () async {
      final c = build();
      await c.start();
      await c.suspend();
      expect(c.state.status, LiveStatus.suspended);
      expect(source.stops, 1);
      source.push(); // no listener any more
      await settle();
      expect(extract.calls, 0);
      await c.wake();
      expect(c.state.status, LiveStatus.running);
      expect(source.starts, 2);
      await c.close();
    });

    test('ignored while the camera is opening (permission dialog)', () async {
      final c = build();
      final starting = c.start();
      await c.suspend();
      await starting;
      expect(c.state.status, LiveStatus.running);
      expect(source.stops, 0);
      await c.wake(); // not suspended: nothing to do
      expect(source.starts, 1);
      await c.close();
    });
  });

  test('repeated failures report the camera as stopped', () async {
    extract.fail = true;
    final c = build();
    await c.start();
    for (var i = 0; i < LiveCubit.maxConsecutiveFailures - 1; i++) {
      source.push();
      await settle();
    }
    expect(c.state.status, LiveStatus.running);
    source.push();
    await settle();
    expect(c.state.status, LiveStatus.failed);
    expect(source.stops, 1);
    await c.close();
  });

  test(
    'classifier errors count as failures but one success resets them',
    () async {
      var n = 0;
      when(() => classify(any(), any())).thenAnswer((_) async {
        n++;
        return n.isEven
            ? Ok(prediction(peaked(6, 0.95)))
            : const Err(Failure(FailureKind.inference));
      });
      final c = build();
      await c.start();
      for (var i = 0; i < 2 * LiveCubit.maxConsecutiveFailures; i++) {
        source.push();
        await settle();
      }
      expect(c.state.status, LiveStatus.running);
      expect(c.state.frames, LiveCubit.maxConsecutiveFailures);
      await c.close();
    },
  );

  test('torch toggles, and a camera without one says so', () async {
    final c = build();
    await c.toggleTorch(); // not running yet: ignored
    expect(source.torchCalls, isEmpty);
    await c.start();
    await c.toggleTorch();
    expect(c.state.torchOn, isTrue);
    await c.toggleTorch();
    expect(c.state.torchOn, isFalse);
    expect(source.torchCalls, [true, false]);
    source.torch = false;
    await c.toggleTorch();
    expect(c.state.torchOn, isFalse);
    expect(c.state.torchAvailable, isFalse);
    await c.close();
  });

  test('close releases the camera; late frames are ignored', () async {
    final c = build();
    await c.start();
    final cb = source.onFrame!;
    await c.close();
    expect(source.stops, 1);
    cb(frame);
    await settle();
    expect(extract.calls, 0);
  });
}
