import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/model_variant.dart';
import '../../domain/entities/rgb_tile.dart';
import '../../domain/services/latency_stats.dart';
import '../../domain/usecases/classify_tile.dart';
import '../../domain/usecases/image_usecases.dart';
import '../../domain/usecases/load_model.dart';

enum BenchmarkPhase { idle, warmup, running, done, cancelled, failed }

class BenchmarkState extends Equatable {
  const BenchmarkState({
    this.phase = BenchmarkPhase.idle,
    this.runs = 100,
    this.variant,
    this.done = 0,
    this.tiles = 0,
    this.samples = const {},
  });

  final BenchmarkPhase phase;

  /// Timed runs per variant.
  final int runs;

  /// The variant being measured now.
  final ModelVariant? variant;

  /// Timed runs finished for [variant].
  final int done;

  /// Number of sample tiles cycled through.
  final int tiles;

  /// Every timed run, per variant, in the order measured.
  final Map<ModelVariant, List<Duration>> samples;

  bool get busy =>
      phase == BenchmarkPhase.warmup || phase == BenchmarkPhase.running;

  /// Stats of the variants that finished all their runs.
  Map<ModelVariant, LatencyStats> get stats => {
    for (final MapEntry(key: v, value: s) in samples.entries)
      if (s.length == runs) v: LatencyStats.of(s),
  };

  /// How many times faster int8 is than fp32, by median; null until both
  /// are measured.
  double? get speedup {
    final st = stats;
    final f = st[ModelVariant.fp32], q = st[ModelVariant.int8];
    if (f == null || q == null || q.median.inMicroseconds == 0) return null;
    return f.median.inMicroseconds / q.median.inMicroseconds;
  }

  BenchmarkState copyWith({
    BenchmarkPhase? phase,
    int? runs,
    ModelVariant? variant,
    int? done,
    int? tiles,
    Map<ModelVariant, List<Duration>>? samples,
  }) => BenchmarkState(
    phase: phase ?? this.phase,
    runs: runs ?? this.runs,
    variant: variant ?? this.variant,
    done: done ?? this.done,
    tiles: tiles ?? this.tiles,
    samples: samples ?? this.samples,
  );

  @override
  List<Object?> get props => [phase, runs, variant, done, tiles, samples];
}

/// Times the real pipeline (preprocessing, ONNX Runtime, softmax) on the
/// bundled sample tiles, for each model variant in turn. Each variant is
/// loaded, warmed up with one untimed pass over the tiles, then run [runs]
/// times. The variant the app was using is loaded again at the end, also
/// after a cancel or a failure.
class BenchmarkCubit extends Cubit<BenchmarkState> {
  BenchmarkCubit(this._load, this._classify, this._samples)
    : super(const BenchmarkState());

  final LoadModel _load;
  final ClassifyTile _classify;
  final LoadSampleTile _samples;
  bool _cancel = false;

  void setRuns(int runs) {
    if (!state.busy) emit(state.copyWith(runs: runs));
  }

  /// How many bundled sample tiles the benchmark cycles through.
  Future<int> sampleCount() async => (await _samples.keys()).length;

  /// Stops after the run in progress.
  void cancel() => _cancel = true;

  void _emit(BenchmarkState s) {
    if (!isClosed) emit(s);
  }

  Future<void> run({
    required List<ModelVariant> variants,
    required ModelVariant restore,
  }) async {
    if (state.busy || variants.isEmpty) return;
    _cancel = false;
    final runs = state.runs;
    var s = BenchmarkState(
      phase: BenchmarkPhase.warmup,
      runs: runs,
      variant: variants.first,
    );
    _emit(s);
    try {
      List<RgbTile>? tiles;
      final samples = <ModelVariant, List<Duration>>{};
      for (final v in variants) {
        s = s.copyWith(phase: BenchmarkPhase.warmup, variant: v, done: 0);
        _emit(s);
        final ModelInfo info;
        switch (await _load(variant: v)) {
          case Ok(:final value):
            info = value;
          case Err():
            _emit(s.copyWith(phase: BenchmarkPhase.failed));
            return;
        }
        tiles ??= await _loadTiles(info.inputSize);
        if (tiles == null || tiles.isEmpty) {
          _emit(s.copyWith(phase: BenchmarkPhase.failed));
          return;
        }
        s = s.copyWith(tiles: tiles.length);
        // Warm-up: one untimed pass over every tile.
        for (final t in tiles) {
          if (_cancel) return _cancelled(s);
          if (await _classify(t, info) is Err) {
            _emit(s.copyWith(phase: BenchmarkPhase.failed));
            return;
          }
        }
        final times = <Duration>[];
        samples[v] = times;
        s = s.copyWith(phase: BenchmarkPhase.running, samples: {...samples});
        _emit(s);
        for (var i = 0; i < runs; i++) {
          if (_cancel) return _cancelled(s);
          switch (await _classify(tiles[i % tiles.length], info)) {
            case Ok(:final value):
              times.add(value.totalTime);
            case Err():
              _emit(s.copyWith(phase: BenchmarkPhase.failed));
              return;
          }
          s = s.copyWith(
            done: i + 1,
            samples: {...samples, v: List.unmodifiable(times)},
          );
          _emit(s);
        }
      }
      _emit(s.copyWith(phase: BenchmarkPhase.done));
    } finally {
      await _load(variant: restore);
    }
  }

  void _cancelled(BenchmarkState s) =>
      _emit(s.copyWith(phase: BenchmarkPhase.cancelled));

  Future<List<RgbTile>?> _loadTiles(int size) async {
    final tiles = <RgbTile>[];
    for (final k in await _samples.keys()) {
      switch (await _samples(k, size)) {
        case Ok(:final value):
          tiles.add(value);
        case Err():
          return null;
      }
    }
    return tiles;
  }
}
