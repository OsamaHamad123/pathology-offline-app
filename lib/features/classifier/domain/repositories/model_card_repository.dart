import '../../../../core/result.dart';
import '../entities/model_card.dart';

/// The measured numbers behind the model card and the threshold explorer.
/// Read-only, bundled with the app.
abstract interface class ModelCardRepository {
  Future<Result<ModelCardData>> load();
}

class LoadModelCard {
  const LoadModelCard(this._repo);
  final ModelCardRepository _repo;
  Future<Result<ModelCardData>> call() => _repo.load();
}
