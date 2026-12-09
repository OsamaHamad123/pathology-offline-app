import 'dart:convert';

import '../../../../core/result.dart';
import '../../domain/entities/saved_map.dart';
import '../../domain/repositories/saved_map_repository.dart';
import '../datasources/history_local_source.dart';
import '../image/tile_codec.dart';

class SavedMapRepositoryImpl implements SavedMapRepository {
  SavedMapRepositoryImpl(this._source, {this.maxEntries = 20});

  final HistoryLocalSource _source;
  final int maxEntries;

  static Map<String, dynamic> toJson(SavedMap m) => {
    'id': m.id,
    'created_at': m.createdAt.toUtc().toIso8601String(),
    'grid': m.grid,
    'mosaic_png': base64Encode(TileCodec.encodePng(m.mosaic)),
    'probabilities': [
      for (final p in m.probabilities)
        [for (final v in p) (v * 1e5).round() / 1e5],
    ],
    'threshold': m.threshold,
    'elapsed_us': m.elapsed.inMicroseconds,
    'model_version': m.modelVersion,
    'ground_truth': ?m.groundTruth,
    if (m.notTissue case final nt?)
      'not_tissue': [
        for (var i = 0; i < nt.length; i++)
          if (nt[i]) i,
      ],
  };

  static SavedMap fromJson(Map<String, dynamic> j) {
    final grid = j['grid'] as int;
    final png = base64Decode(j['mosaic_png'] as String);
    final side = (png[16] << 24) | (png[17] << 16) | (png[18] << 8) | png[19];
    final probs = [
      for (final p in j['probabilities'] as List)
        [for (final v in p as List) (v as num).toDouble()],
    ];
    if (probs.length != grid * grid) throw const FormatException('cells');
    final nt = (j['not_tissue'] as List?)?.cast<int>().toSet();
    return SavedMap(
      id: j['id'] as String,
      createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
      grid: grid,
      mosaic: TileCodec.decodeTile(png, side),
      probabilities: probs,
      threshold: (j['threshold'] as num).toDouble(),
      elapsed: Duration(microseconds: j['elapsed_us'] as int),
      modelVersion: j['model_version'] as String,
      groundTruth: (j['ground_truth'] as List?)?.cast<int>(),
      notTissue: nt == null
          ? null
          : [for (var i = 0; i < grid * grid; i++) nt.contains(i)],
    );
  }

  @override
  Future<Result<List<SavedMap>>> getAll() => _guard(() async {
    final out = <SavedMap>[];
    for (final j in await _source.readAll()) {
      try {
        out.add(fromJson(j));
      } catch (_) {
        // A damaged entry is skipped; the rest survive.
      }
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  });

  @override
  Future<Result<void>> add(SavedMap map) => _guard(() async {
    final items = await _source.readAll();
    items.insert(0, toJson(map));
    await _source.writeAll(items.take(maxEntries).toList());
  });

  @override
  Future<Result<void>> delete(String id) => _guard(() async {
    final items = await _source.readAll();
    await _source.writeAll(items.where((j) => j['id'] != id).toList());
  });

  Future<Result<T>> _guard<T>(Future<T> Function() body) async {
    try {
      return Ok(await body());
    } catch (e) {
      return Err(Failure(FailureKind.storage, e));
    }
  }
}
