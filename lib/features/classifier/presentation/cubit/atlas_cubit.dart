import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/atlas_entry.dart';
import '../../domain/repositories/atlas_repository.dart';

/// The class atlas, loaded once. `null` while loading; empty if it failed
/// (the atlas is a nice-to-have, never a blocker).
class AtlasCubit extends Cubit<List<AtlasEntry>?> {
  AtlasCubit(this._load) : super(null);

  final LoadAtlas _load;

  Future<void> load() async {
    final r = await _load();
    if (isClosed) return;
    emit(r.fold((v) => v, (_) => const []));
  }

  AtlasEntry? entry(String name) {
    for (final e in state ?? const <AtlasEntry>[]) {
      if (e.name == name) return e;
    }
    return null;
  }
}
