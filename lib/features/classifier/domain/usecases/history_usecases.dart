import '../../../../core/result.dart';
import '../entities/history_entry.dart';
import '../repositories/history_repository.dart';

class GetHistory {
  const GetHistory(this._repo);
  final HistoryRepository _repo;
  Future<Result<List<HistoryEntry>>> call() => _repo.getAll();
}

class SaveToHistory {
  const SaveToHistory(this._repo);
  final HistoryRepository _repo;
  Future<Result<void>> call(HistoryEntry entry) => _repo.add(entry);
}

class DeleteHistoryEntry {
  const DeleteHistoryEntry(this._repo);
  final HistoryRepository _repo;
  Future<Result<void>> call(String id) => _repo.delete(id);
}

class ClearHistory {
  const ClearHistory(this._repo);
  final HistoryRepository _repo;
  Future<Result<void>> call() => _repo.clear();
}
