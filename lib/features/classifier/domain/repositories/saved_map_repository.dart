import '../../../../core/result.dart';
import '../entities/saved_map.dart';

/// Tissue maps kept on the device (nothing is uploaded).
abstract interface class SavedMapRepository {
  /// Newest first.
  Future<Result<List<SavedMap>>> getAll();
  Future<Result<void>> add(SavedMap map);
  Future<Result<void>> delete(String id);
}
