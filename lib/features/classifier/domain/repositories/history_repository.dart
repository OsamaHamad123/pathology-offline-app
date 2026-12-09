import '../../../../core/result.dart';
import '../entities/history_entry.dart';

/// Past results, kept on the device only (nothing is uploaded).
abstract interface class HistoryRepository {
  /// Newest first.
  Future<Result<List<HistoryEntry>>> getAll();
  Future<Result<void>> add(HistoryEntry entry);
  Future<Result<void>> delete(String id);
  Future<Result<void>> clear();
}
