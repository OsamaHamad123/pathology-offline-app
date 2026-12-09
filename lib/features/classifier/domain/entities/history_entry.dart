import 'package:equatable/equatable.dart';

import 'prediction.dart';
import 'rgb_tile.dart';

/// One past classification, stored on the device only.
class HistoryEntry extends Equatable {
  const HistoryEntry({
    required this.id,
    required this.createdAt,
    required this.tile,
    required this.prediction,
    required this.sourceLabel,
  });

  final String id;
  final DateTime createdAt;
  final RgbTile tile;
  final Prediction prediction;

  /// Where the tile came from: 'camera', 'gallery', 'live' or a sample asset
  /// name.
  final String sourceLabel;

  @override
  List<Object?> get props => [id, createdAt, tile, prediction, sourceLabel];
}
