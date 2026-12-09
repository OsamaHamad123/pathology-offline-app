import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/model_variant.dart';
import '../../domain/usecases/load_model.dart';

sealed class ModelState extends Equatable {
  const ModelState();
  @override
  List<Object?> get props => [];
}

final class ModelLoading extends ModelState {
  const ModelLoading();
}

final class ModelReady extends ModelState {
  const ModelReady(this.info);
  final ModelInfo info;
  @override
  List<Object?> get props => [info];
}

final class ModelFailed extends ModelState {
  const ModelFailed(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure.kind];
}

/// Owns the model lifecycle: load at start-up, switch fp32 <-> int8.
class ModelCubit extends Cubit<ModelState> {
  ModelCubit(this._loadModel) : super(const ModelLoading());

  final LoadModel _loadModel;

  Future<void> load({ModelVariant? variant}) async {
    emit(const ModelLoading());
    final r = await _loadModel(variant: variant);
    emit(r.fold(ModelReady.new, ModelFailed.new));
  }
}
