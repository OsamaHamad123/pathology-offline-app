import '../../../../core/result.dart';
import '../../domain/entities/history_entry.dart';
import '../../domain/repositories/history_repository.dart';
import '../datasources/history_local_source.dart';
import '../models/history_entry_dto.dart';

class HistoryRepositoryImpl implements HistoryRepository {
  HistoryRepositoryImpl(this._source, {this.maxEntries = 200});

  final HistoryLocalSource _source;

  /// Oldest entries are dropped beyond this, so the file stays small.
  final int maxEntries;

  @override
  Future<Result<List<HistoryEntry>>> getAll() => _guard(() async {
    final items = await _source.readAll();
    final out = <HistoryEntry>[];
    for (final j in items) {
      try {
        out.add(HistoryEntryDto.fromJson(j));
      } catch (_) {
        // Skip a corrupt entry rather than losing the whole history.
      }
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  });

  @override
  Future<Result<void>> add(HistoryEntry entry) => _guard(() async {
    final items = await _source.readAll();
    items.insert(0, HistoryEntryDto.toJson(entry));
    await _source.writeAll(items.take(maxEntries).toList());
  });

  @override
  Future<Result<void>> delete(String id) => _guard(() async {
    final items = await _source.readAll();
    await _source.writeAll(items.where((j) => j['id'] != id).toList());
  });

  @override
  Future<Result<void>> clear() => _guard(() => _source.writeAll(const []));

  Future<Result<T>> _guard<T>(Future<T> Function() body) async {
    try {
      return Ok(await body());
    } catch (e) {
      return Err(Failure(FailureKind.storage, e));
    }
  }
}
