import 'dart:typed_data';

import 'package:pathology_offline/features/classifier/domain/entities/history_entry.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_info.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';

const classes = [
  'adipose',
  'background',
  'debris',
  'lymphocytes',
  'mucus',
  'smooth muscle',
  'normal mucosa',
  'stroma',
  'tumour epithelium',
];

ModelInfo modelInfo({
  double threshold = 0.7,
  bool trained = true,
  double temperature = 1,
}) => ModelInfo(
  name: 'PathMNIST SmallCNN',
  version: '0.1.0-test',
  sourceCheckpoint: 'test',
  trained: trained,
  parameters: 288617,
  classes: classes,
  inputSize: 64,
  scale: 1 / 255,
  offset: -0.5,
  abstainThreshold: threshold,
  thresholdCalibrated: false,
  temperature: temperature,
  variant: ModelVariant.fp32,
  variantBytes: const {ModelVariant.fp32: 1156005, ModelVariant.int8: 313498},
  trainingData: 'PathMNIST',
);

RgbTile solidTile(int r, int g, int b, {int size = 64}) {
  final rgb = Uint8List(size * size * 3);
  for (var i = 0; i < size * size; i++) {
    rgb[3 * i] = r;
    rgb[3 * i + 1] = g;
    rgb[3 * i + 2] = b;
  }
  return RgbTile(size: size, rgb: rgb);
}

Prediction prediction(List<double> probs, {double threshold = 0.7}) =>
    Prediction(
      probabilities: probs,
      threshold: threshold,
      inferenceTime: const Duration(microseconds: 4200),
      totalTime: const Duration(microseconds: 6100),
      variant: ModelVariant.fp32,
      modelVersion: '0.1.0-test',
    );

List<double> peaked(int index, double p) => [
  for (var i = 0; i < 9; i++) i == index ? p : (1 - p) / 8,
];

HistoryEntry entry(
  String id, {
  List<double>? probs,
  DateTime? at,
  String source = 'gallery',
}) => HistoryEntry(
  id: id,
  createdAt: at ?? DateTime(2026, 12, 9, 10),
  tile: solidTile(200, 120, 180),
  prediction: prediction(probs ?? peaked(8, 0.9)),
  sourceLabel: source,
);
