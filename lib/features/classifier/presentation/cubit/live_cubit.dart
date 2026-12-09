import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result.dart';
import '../../domain/entities/camera_frame.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/rgb_tile.dart';
import '../../domain/repositories/live_frame_source.dart';
import '../../domain/services/frame_tile_extractor.dart';
import '../../domain/services/input_gate.dart';
import '../../domain/services/prediction_smoother.dart';
import '../../domain/services/tile_quality.dart';
import '../../domain/usecases/classify_tile.dart';

enum LiveStatus {
  starting,
  running,

  /// Preview held on one frame (capture).
  frozen,

  /// The app went to the background; the camera is released.
  suspended,
  permissionDenied,
  noCamera,
  failed,
}

class LiveState extends Equatable {
  const LiveState({
    this.status = LiveStatus.starting,
    this.probabilities,
    this.threshold = 1,
    this.issues = const [],
    this.latency,
    this.fps,
    this.torchOn = false,
    this.torchAvailable = true,
    this.frames = 0,
    this.frozenTile,
    this.gate = GateDecision.accepted,
  });

  final LiveStatus status;

  /// Smoothed class probabilities (null until the first frame is done).
  final List<double>? probabilities;
  final double threshold;

  /// Quality warnings for the latest frame's tile.
  final List<QualityIssue> issues;

  /// Measured time for the latest frame: conversion, resize and inference.
  final Duration? latency;

  /// Measured frames classified per second (smoothed).
  final double? fps;
  final bool torchOn, torchAvailable;

  /// Frames classified since the camera started.
  final int frames;

  /// The tile shown while frozen; it is what a capture classifies.
  final RgbTile? frozenTile;

  /// The input gate's verdict over the last few frames (the strictest one),
  /// so a single good frame of a keyboard never shows a class.
  final GateDecision gate;

  /// A class may be shown: something was seen and the gate accepted it.
  bool get showsClass => hasPrediction && gate.isAccepted;

  bool get hasPrediction => probabilities != null;

  int get topIndex {
    final p = probabilities!;
    var best = 0;
    for (var i = 1; i < p.length; i++) {
      if (p[i] > p[best]) best = i;
    }
    return best;
  }

  double get confidence => hasPrediction ? probabilities![topIndex] : 0;

  /// Below the model's abstain threshold (or nothing seen yet).
  bool get uncertain => !hasPrediction || confidence < threshold;

  LiveState copyWith({
    LiveStatus? status,
    List<double>? probabilities,
    double? threshold,
    List<QualityIssue>? issues,
    Duration? latency,
    double? fps,
    bool? torchOn,
    bool? torchAvailable,
    int? frames,
    RgbTile? frozenTile,
    bool clearFrozen = false,
    GateDecision? gate,
  }) => LiveState(
    status: status ?? this.status,
    probabilities: probabilities ?? this.probabilities,
    threshold: threshold ?? this.threshold,
    issues: issues ?? this.issues,
    latency: latency ?? this.latency,
    fps: fps ?? this.fps,
    torchOn: torchOn ?? this.torchOn,
    torchAvailable: torchAvailable ?? this.torchAvailable,
    frames: frames ?? this.frames,
    frozenTile: clearFrozen ? null : (frozenTile ?? this.frozenTile),
    gate: gate ?? this.gate,
  );

  @override
  List<Object?> get props => [
    status,
    probabilities,
    threshold,
    issues,
    latency,
    fps,
    torchOn,
    torchAvailable,
    frames,
    frozenTile,
    gate,
  ];
}

/// Camera frames -> tile -> model, one frame at a time.
///
/// Frames that arrive while one is being classified are dropped, so the
/// work never queues up and the label always describes a recent frame.
class LiveCubit extends Cubit<LiveState> {
  LiveCubit({
    required this._source,
    required this._extract,
    required ClassifyTile classifyTile,
    required ModelInfo model,
    this._gate = const InputGate(),
    int smoothingWindow = 5,
    int Function()? clockMicros,
  }) : _classify = classifyTile,
       _model = model,
       _gateWindow = smoothingWindow,
       _smoother = PredictionSmoother(window: smoothingWindow),
       _fpsAlpha = 2 / (smoothingWindow + 1),
       _now = clockMicros ?? _stopwatchClock(),
       super(LiveState(threshold: model.abstainThreshold));

  final LiveFrameSource _source;
  final FrameTileExtractor _extract;
  final ClassifyTile _classify;
  final ModelInfo _model;
  final InputGate _gate;
  final int _gateWindow;
  final List<GateDecision> _recent = [];
  final PredictionSmoother _smoother;
  final double _fpsAlpha;
  final int Function() _now;

  /// After this many failed frames in a row the camera is reported broken.
  static const maxConsecutiveFailures = 5;

  /// Bumped whenever in-flight work must be ignored (freeze, stop, close).
  int _generation = 0;
  bool _busy = false;
  Future<void>? _inflight;
  RgbTile? _lastTile;
  int? _lastDoneMicros;
  int _failures = 0;
  int _dropped = 0;

  /// Frames dropped because the previous one was still running.
  int get droppedFrames => _dropped;

  static int Function() _stopwatchClock() {
    final sw = Stopwatch()..start();
    return () => sw.elapsedMicroseconds;
  }

  Future<void> start() async {
    _generation++;
    _smoother.reset();
    _recent.clear();
    _lastTile = null;
    _lastDoneMicros = null;
    _failures = 0;
    _emit(
      LiveState(
        threshold: _model.abstainThreshold,
        torchAvailable: state.torchAvailable,
      ),
    );
    final error = await _source.start(_onFrame);
    if (isClosed) {
      await _source.stop();
      return;
    }
    _emit(
      state.copyWith(
        status: switch (error) {
          null => LiveStatus.running,
          LiveCameraError.permissionDenied => LiveStatus.permissionDenied,
          LiveCameraError.noCamera => LiveStatus.noCamera,
          LiveCameraError.unavailable => LiveStatus.failed,
        },
      ),
    );
  }

  void _onFrame(CameraFrame frame) {
    if (_busy || isClosed || state.status != LiveStatus.running) {
      _dropped++;
      return;
    }
    _busy = true;
    final gen = _generation;
    _inflight = _process(frame, gen).whenComplete(() => _busy = false);
  }

  Future<void> _process(CameraFrame frame, int gen) async {
    final t0 = _now();
    try {
      final tile = await _extract(frame, _model.inputSize);
      if (gen != _generation || isClosed) return;
      final RgbTile t;
      switch (tile) {
        case Err():
          return _failed();
        case Ok(:final value):
          t = value;
      }
      final p = await _classify(t, _model);
      if (gen != _generation || isClosed) return;
      switch (p) {
        case Err():
          return _failed();
        case Ok(:final value):
          _failures = 0;
          final probs = _smoother.add(value.probabilities);
          final t1 = _now();
          final last = _lastDoneMicros;
          _lastDoneMicros = t1;
          double? fps = state.fps;
          if (last != null && t1 > last) {
            final now = 1e6 / (t1 - last);
            fps = fps == null ? now : fps + _fpsAlpha * (now - fps);
          }
          _lastTile = t;
          final next = state.copyWith(
            probabilities: probs,
            latency: Duration(microseconds: t1 - t0),
            fps: fps,
            frames: state.frames + 1,
          );
          _recent.add(_gate.check(t, logits: value.logits));
          if (_recent.length > _gateWindow) _recent.removeAt(0);
          final top = next.topIndex;
          final background =
              top < _model.classes.length &&
              _model.classes[top] == 'background';
          _emit(
            next.copyWith(
              issues: TileQuality.check(t, background: background),
              gate: _strictest(_recent),
            ),
          );
      }
    } catch (_) {
      if (gen == _generation && !isClosed) _failed();
    }
  }

  /// Reject beats warn beats accept; among equals the latest frame wins.
  static GateDecision _strictest(List<GateDecision> ds) {
    var worst = GateDecision.accepted;
    for (final d in ds) {
      if (d.level.index >= worst.level.index) worst = d;
    }
    return worst;
  }

  void _failed() {
    _failures++;
    if (_failures >= maxConsecutiveFailures) {
      _generation++;
      _emit(state.copyWith(status: LiveStatus.failed));
      unawaited(_source.stop());
    }
  }

  /// Holds the current frame and returns its tile (null before the first
  /// classified frame). The caller classifies it like any other tile.
  Future<RgbTile?> freeze() async {
    final tile = _lastTile;
    if (state.status != LiveStatus.running || tile == null) return null;
    _generation++;
    await _inflight;
    await _source.freeze();
    if (isClosed) return null;
    _emit(state.copyWith(status: LiveStatus.frozen, frozenTile: tile));
    return tile;
  }

  /// Back to live after [freeze].
  Future<void> unfreeze() async {
    if (state.status != LiveStatus.frozen) return;
    _generation++;
    _lastDoneMicros = null;
    _recent.clear();
    await _source.unfreeze();
    _emit(state.copyWith(status: LiveStatus.running, clearFrozen: true));
  }

  /// The app left the foreground: release the camera. Ignored while the
  /// camera is still opening, because the permission dialog itself sends
  /// the app to the background on Android.
  Future<void> suspend() async {
    if (state.status != LiveStatus.running &&
        state.status != LiveStatus.frozen) {
      return;
    }
    _generation++;
    _emit(
      state.copyWith(
        status: LiveStatus.suspended,
        torchOn: false,
        clearFrozen: true,
      ),
    );
    await _inflight;
    await _source.stop();
  }

  /// The app is back: reopen the camera if [suspend] released it.
  Future<void> wake() async {
    if (state.status == LiveStatus.suspended) await start();
  }

  Future<void> toggleTorch() async {
    if (state.status != LiveStatus.running &&
        state.status != LiveStatus.frozen) {
      return;
    }
    final want = !state.torchOn;
    final ok = await _source.setTorch(want);
    _emit(state.copyWith(torchOn: ok && want, torchAvailable: ok));
  }

  void _emit(LiveState s) {
    if (!isClosed) emit(s);
  }

  @override
  Future<void> close() async {
    _generation++;
    await super.close();
    await _source.stop();
  }
}
