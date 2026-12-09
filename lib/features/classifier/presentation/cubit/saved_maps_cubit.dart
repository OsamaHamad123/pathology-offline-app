import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/saved_map.dart';
import '../../domain/repositories/saved_map_repository.dart';

/// Saved tissue maps, newest first.
class SavedMapsCubit extends Cubit<List<SavedMap>> {
  SavedMapsCubit(this._repo) : super(const []);

  final SavedMapRepository _repo;

  Future<void> load() async {
    final r = await _repo.getAll();
    if (!isClosed) emit(r.fold((v) => v, (_) => state));
  }

  Future<bool> add(SavedMap m) async {
    final r = await _repo.add(m);
    await load();
    return r.fold((_) => true, (_) => false);
  }

  Future<void> delete(String id) async {
    emit([
      for (final m in state)
        if (m.id != id) m,
    ]);
    await _repo.delete(id);
  }
}
