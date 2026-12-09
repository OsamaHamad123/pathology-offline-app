import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result.dart';
import '../../domain/entities/crop_region.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/prediction.dart';
import '../../domain/entities/tissue_map.dart';
import '../../domain/repositories/image_repository.dart';
import '../../domain/services/input_gate.dart';
import '../../domain/usecases/map_tissue.dart';

sealed class TissueMapState extends Equatable {
  const TissueMapState();
  @override
  List<Object?> get props => [];
}

/// Cells arrive one by one, so the map fills in while it runs.
final class TissueMapRunning extends TissueMapState {
  const TissueMapRunning(this.cells, this.total, [this.gates = const []]);
  final List<Prediction> cells;
  final int total;

  /// The input gate's verdict per finished cell (same length as [cells]).
  final List<GateDecision> gates;
  @override
  List<Object?> get props => [cells.length, total];
}

final class TissueMapDone extends TissueMapState {
  const TissueMapDone(this.map);
  final TissueMap map;
  @override
  List<Object?> get props => [map];
}

/// The region is not H&E tissue (or mostly not): no class is shown.
final class TissueMapRefused extends TissueMapState {
  const TissueMapRefused(this.decision);
  final GateDecision decision;
  @override
  List<Object?> get props => [decision];
}

final class TissueMapFailed extends TissueMapState {
  const TissueMapFailed(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure.kind];
}

class TissueMapCubit extends Cubit<TissueMapState> {
  TissueMapCubit(this._mapTissue) : super(const TissueMapRunning([], 0));

  final MapTissue _mapTissue;

  /// Leaving the page closes the cubit, which also stops the loop.
  Future<void> run({
    required SourceImage image,
    required CropRegion region,
    required int grid,
    required ModelInfo model,
    List<int>? groundTruth,
  }) async {
    final cells = <Prediction>[];
    final gates = <GateDecision>[];
    emit(TissueMapRunning(const [], grid * grid));
    final r = await _mapTissue(
      image: image,
      region: region,
      grid: grid,
      model: model,
      groundTruth: groundTruth,
      onGate: gates.add,
      onCell: (cell, _, total) {
        cells.add(cell);
        if (!isClosed) {
          emit(TissueMapRunning(List.of(cells), total, List.of(gates)));
        }
      },
      isCancelled: () => isClosed,
    );
    if (isClosed) return;
    switch (r) {
      case Ok(:final value):
        emit(TissueMapDone(value));
      case Err(:final failure) when failure.kind == FailureKind.notTissue:
        emit(
          TissueMapRefused(
            failure.detail is GateDecision
                ? failure.detail! as GateDecision
                : const GateDecision(GateLevel.reject, [
                    GateReason.notHeColours,
                  ]),
          ),
        );
      case Err(:final failure):
        emit(TissueMapFailed(failure));
    }
  }
}
