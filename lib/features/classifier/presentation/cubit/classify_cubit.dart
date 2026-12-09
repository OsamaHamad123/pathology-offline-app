import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result.dart';
import '../../domain/entities/crop_region.dart';
import '../../domain/entities/history_entry.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/rgb_tile.dart';
import '../../domain/repositories/image_repository.dart';
import '../../domain/services/input_gate.dart';
import '../../domain/usecases/classify_tile.dart';
import '../../domain/usecases/history_usecases.dart';
import '../../domain/usecases/image_usecases.dart';

sealed class ClassifyState extends Equatable {
  const ClassifyState();
  @override
  List<Object?> get props => [];
}

final class ClassifyIdle extends ClassifyState {
  const ClassifyIdle();
}

final class ClassifyBusy extends ClassifyState {
  const ClassifyBusy();
}

/// A photo was picked; the UI should let the user frame a region.
final class ClassifyAwaitingCrop extends ClassifyState {
  const ClassifyAwaitingCrop(this.image, this.origin);
  final SourceImage image;
  final ImageOrigin origin;
  @override
  List<Object?> get props => [image, origin];
}

final class ClassifyDone extends ClassifyState {
  const ClassifyDone(this.entry);
  final HistoryEntry entry;
  @override
  List<Object?> get props => [entry];
}

/// The input gate did not accept the image, so no class is shown.
/// For a warning, [pending] holds the result the user may still ask for
/// ("Classify anyway"); it is saved to the history only then. A reject has
/// no [pending] result and is never saved.
final class ClassifyRefused extends ClassifyState {
  const ClassifyRefused(this.tile, this.decision, {this.pending});
  final RgbTile tile;
  final GateDecision decision;
  final HistoryEntry? pending;
  @override
  List<Object?> get props => [tile, decision, pending];
}

final class ClassifyFailed extends ClassifyState {
  const ClassifyFailed(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure.kind, failure.detail];
}

/// Pick -> (crop) -> classify -> save to history.
class ClassifyCubit extends Cubit<ClassifyState> {
  ClassifyCubit({
    required this._pickImage,
    required this._extractTile,
    required this._loadSample,
    required this._classifyTile,
    required SaveToHistory saveToHistory,
    this._gate = const InputGate(),
    DateTime Function()? clock,
    Random? random,
  }) : _save = saveToHistory,
       _clock = clock ?? DateTime.now,
       _random = random ?? Random(),
       super(const ClassifyIdle());

  final PickImage _pickImage;
  final ExtractTile _extractTile;
  final LoadSampleTile _loadSample;
  final ClassifyTile _classifyTile;
  final SaveToHistory _save;
  final InputGate _gate;
  final DateTime Function() _clock;
  final Random _random;

  Future<void> pick(ImageOrigin origin) async {
    emit(const ClassifyBusy());
    final r = await _pickImage(origin);
    switch (r) {
      case Ok(value: final image?):
        emit(ClassifyAwaitingCrop(image, origin));
      case Ok():
        emit(const ClassifyIdle()); // user cancelled
      case Err(:final failure):
        emit(
          failure.kind == FailureKind.cancelled
              ? const ClassifyIdle()
              : ClassifyFailed(failure),
        );
    }
  }

  Future<void> classifyRegion(
    SourceImage image,
    CropRegion region,
    ImageOrigin origin,
    ModelInfo model,
  ) async {
    emit(const ClassifyBusy());
    final tile = await _extractTile(image, region, model.inputSize);
    await _classify(tile, origin.name, model);
  }

  Future<void> classifySample(String assetKey, ModelInfo model) async {
    emit(const ClassifyBusy());
    final tile = await _loadSample(assetKey, model.inputSize);
    await _classify(tile, 'sample:${assetKey.split('/').last}', model);
  }

  /// A tile that is already model-sized, e.g. a frame captured in live mode.
  Future<void> classifyReadyTile(
    RgbTile tile,
    String source,
    ModelInfo model,
  ) async {
    emit(const ClassifyBusy());
    await _classify(Ok(tile), source, model);
  }

  /// The user saw the warning and still wants the class (research use).
  /// Only a warning can be overridden; a reject cannot.
  Future<void> classifyAnyway() async {
    final s = state;
    if (s is! ClassifyRefused || !s.decision.canOverride) return;
    final entry = s.pending;
    if (entry == null) return;
    await _save(entry);
    if (!isClosed) emit(ClassifyDone(entry));
  }

  void reset() {
    if (!isClosed) emit(const ClassifyIdle());
  }

  Future<void> _classify(
    Result<RgbTile> tile,
    String source,
    ModelInfo model,
  ) async {
    if (tile case Err(:final failure)) return emit(ClassifyFailed(failure));
    final t = (tile as Ok<RgbTile>).value;
    // Cheapest first: the colour check needs no model run.
    final before = _gate.check(t);
    if (before.isRejected) return emit(ClassifyRefused(t, before));
    final p = await _classifyTile(t, model);
    switch (p) {
      case Err(:final failure):
        emit(ClassifyFailed(failure));
      case Ok(value: final prediction):
        final now = _clock();
        final entry = HistoryEntry(
          id: '${now.microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}',
          createdAt: now,
          tile: t,
          prediction: prediction,
          sourceLabel: source,
        );
        final gate = _gate.check(t, logits: prediction.logits);
        if (!gate.isAccepted) {
          return emit(
            ClassifyRefused(t, gate, pending: gate.canOverride ? entry : null),
          );
        }
        // Saving is best effort: a full disk must not hide the result.
        await _save(entry);
        emit(ClassifyDone(entry));
    }
  }
}
