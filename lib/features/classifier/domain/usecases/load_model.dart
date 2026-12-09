import '../../../../core/result.dart';
import '../entities/model_info.dart';
import '../entities/model_variant.dart';
import '../repositories/classifier_repository.dart';

class LoadModel {
  const LoadModel(this._repo);
  final ClassifierRepository _repo;

  Future<Result<ModelInfo>> call({ModelVariant? variant}) =>
      _repo.load(variant: variant);
}
