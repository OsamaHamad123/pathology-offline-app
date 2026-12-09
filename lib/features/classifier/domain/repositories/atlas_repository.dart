import '../../../../core/result.dart';
import '../entities/atlas_entry.dart';

/// The bundled class atlas (read-only, offline).
abstract interface class AtlasRepository {
  Future<Result<List<AtlasEntry>>> load();
}

class LoadAtlas {
  const LoadAtlas(this._repo);
  final AtlasRepository _repo;
  Future<Result<List<AtlasEntry>>> call() => _repo.load();
}
