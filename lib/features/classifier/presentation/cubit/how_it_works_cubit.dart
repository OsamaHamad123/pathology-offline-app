import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result.dart';
import '../../domain/entities/crop_region.dart';
import '../../domain/entities/model_card.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/pipeline_trace.dart';
import '../../domain/entities/rgb_tile.dart';
import '../../domain/repositories/image_repository.dart';
import '../../domain/repositories/model_card_repository.dart';
import '../../domain/usecases/image_usecases.dart';
import '../../domain/usecases/trace_pipeline.dart';

sealed class HowState extends Equatable {
  const HowState();
  @override
  List<Object?> get props => [];
}

final class HowLoading extends HowState {
  const HowLoading();
}

final class HowReady extends HowState {
  const HowReady({
    required this.mosaic,
    required this.cell,
    required this.tile,
    required this.trace,
  });

  /// The "photo": the bundled demo mosaic of real test tiles.
  final DemoMosaic mosaic;

  /// The mosaic cell followed through the pipeline (row by row).
  final int cell;
  final RgbTile tile;
  final PipelineTrace trace;

  int get trueLabel => mosaic.labels[cell];

  /// Side of one mosaic cell in source pixels (what the crop cuts out).
  int get cropPixels => mosaic.image.width ~/ mosaic.grid;

  @override
  List<Object?> get props => [cell, tile];
}

final class HowFailed extends HowState {
  const HowFailed(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure.kind];
}

/// Follows one real tile through the app's pipeline for the "How it works"
/// page: crop from the demo mosaic, resize, preprocess, run the model.
class HowItWorksCubit extends Cubit<HowState> {
  HowItWorksCubit({
    required this._loadMosaic,
    required this._extractTile,
    required this._trace,
  }) : super(const HowLoading());

  final LoadDemoMosaic _loadMosaic;
  final ExtractTile _extractTile;
  final TracePipeline _trace;
  DemoMosaic? _mosaic;
  ModelInfo? _model;

  /// A tumour-epithelium cell the model answers on, a clear first example.
  /// Any other cell can be chosen on the page.
  static const defaultCell = 14;

  Future<void> start(ModelInfo model, {int cell = defaultCell}) async {
    _model = model;
    if (_mosaic == null) {
      final r = await _loadMosaic();
      if (isClosed) return;
      switch (r) {
        case Err(:final failure):
          emit(HowFailed(failure));
          return;
        case Ok(:final value):
          _mosaic = value;
      }
    }
    await select(cell);
  }

  Future<void> select(int cell) async {
    final mosaic = _mosaic, model = _model;
    if (mosaic == null || model == null) return;
    final g = mosaic.grid;
    final c = cell.clamp(0, g * g - 1);
    final region = CropRegion(
      left: (c % g) / g,
      top: (c ~/ g) / g,
      width: 1 / g,
      height: 1 / g,
    );
    final tile = await _extractTile(mosaic.image, region, model.inputSize);
    if (isClosed) return;
    if (tile case Err(:final failure)) return emit(HowFailed(failure));
    final t = (tile as Ok<RgbTile>).value;
    final trace = await _trace(t, model);
    if (isClosed) return;
    emit(
      trace.fold(
        (v) => HowReady(mosaic: mosaic, cell: c, tile: t, trace: v),
        HowFailed.new,
      ),
    );
  }
}

sealed class ModelCardState extends Equatable {
  const ModelCardState();
  @override
  List<Object?> get props => [];
}

final class ModelCardLoading extends ModelCardState {
  const ModelCardLoading();
}

final class ModelCardReady extends ModelCardState {
  const ModelCardReady(this.data);
  final ModelCardData data;
  @override
  List<Object?> get props => [data];
}

final class ModelCardFailed extends ModelCardState {
  const ModelCardFailed();
}

/// The measured numbers for the model card and the threshold explorer.
class ModelCardCubit extends Cubit<ModelCardState> {
  ModelCardCubit(this._load) : super(const ModelCardLoading());

  final LoadModelCard _load;

  Future<void> load() async {
    final r = await _load();
    if (isClosed) return;
    emit(r.fold(ModelCardReady.new, (_) => const ModelCardFailed()));
  }
}
