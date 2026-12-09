import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../../core/result.dart';
import '../../domain/entities/atlas_entry.dart';
import '../../domain/repositories/atlas_repository.dart';

class AtlasRepositoryImpl implements AtlasRepository {
  AtlasRepositoryImpl(this._bundle, {this.key = 'assets/atlas/atlas.json'});

  final AssetBundle _bundle;
  final String key;
  List<AtlasEntry>? _cache;

  @override
  Future<Result<List<AtlasEntry>>> load() async {
    if (_cache case final c?) return Ok(c);
    try {
      final text = await _bundle.loadString(key);
      final j = jsonDecode(text) as Map<String, dynamic>;
      final list = [
        for (final c in (j['classes'] as List).cast<Map<String, dynamic>>())
          AtlasEntry(
            name: c['name'] as String,
            examples: (c['examples'] as List).cast<String>(),
            testTiles: c['test_tiles'] as int,
            testRecall: (c['test_recall'] as num).toDouble(),
            confusedWith: c['most_confused_with'] as String,
            confusedRate: (c['most_confused_rate'] as num).toDouble(),
          ),
      ];
      return Ok(_cache = list);
    } catch (e) {
      return Err(Failure(FailureKind.storage, e));
    }
  }
}
