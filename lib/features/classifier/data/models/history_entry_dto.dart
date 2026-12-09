import 'dart:convert';

import '../../domain/entities/class_activation_map.dart';
import '../../domain/entities/history_entry.dart';
import '../../domain/entities/model_variant.dart';
import '../../domain/entities/prediction.dart';
import '../image/tile_codec.dart';

/// JSON mapping for [HistoryEntry]. The tile is stored as a small PNG
/// (a 64x64 tile is a few kB), base64-encoded.
abstract final class HistoryEntryDto {
  static Map<String, dynamic> toJson(HistoryEntry e) => {
    'id': e.id,
    'created_at': e.createdAt.toUtc().toIso8601String(),
    'source': e.sourceLabel,
    'tile_png': base64Encode(TileCodec.encodePng(e.tile)),
    'probabilities': e.prediction.probabilities,
    'threshold': e.prediction.threshold,
    'inference_us': e.prediction.inferenceTime.inMicroseconds,
    'total_us': e.prediction.totalTime.inMicroseconds,
    'variant': e.prediction.variant.name,
    'model_version': e.prediction.modelVersion,
    if (e.prediction.cam case final c?)
      'cam': {
        'classes': c.classes,
        'size': c.size,
        // 4 significant decimals are plenty for a picture.
        'values': [for (final v in c.values) (v * 1e4).round() / 1e4],
      },
  };

  static HistoryEntry fromJson(Map<String, dynamic> j) {
    final png = base64Decode(j['tile_png'] as String);
    final tile = TileCodec.decodeTile(png, _pngSide(png));
    return HistoryEntry(
      id: j['id'] as String,
      createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
      sourceLabel: j['source'] as String,
      tile: tile,
      prediction: Prediction(
        probabilities: [
          for (final p in j['probabilities'] as List) (p as num).toDouble(),
        ],
        threshold: (j['threshold'] as num).toDouble(),
        inferenceTime: Duration(microseconds: j['inference_us'] as int),
        totalTime: Duration(microseconds: j['total_us'] as int),
        variant: ModelVariant.parse(j['variant'] as String),
        modelVersion: j['model_version'] as String,
        cam: _cam(j['cam']),
      ),
    );
  }

  static ClassActivationMap? _cam(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    try {
      return ClassActivationMap(
        classes: j['classes'] as int,
        size: j['size'] as int,
        values: [for (final v in j['values'] as List) (v as num).toDouble()],
      );
    } on Object {
      return null; // an old or damaged entry still loads, without the map
    }
  }

  /// Width from the PNG IHDR chunk (bytes 16..19), so tiles of any size load.
  static int _pngSide(List<int> png) =>
      (png[16] << 24) | (png[17] << 16) | (png[18] << 8) | png[19];
}
