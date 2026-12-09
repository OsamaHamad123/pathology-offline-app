import 'package:equatable/equatable.dart';

/// One tissue class in the in-app atlas: example tiles and how the shipped
/// model does on that class (measured on the test split by
/// tools/make_atlas.py).
class AtlasEntry extends Equatable {
  const AtlasEntry({
    required this.name,
    required this.examples,
    required this.testTiles,
    required this.testRecall,
    required this.confusedWith,
    required this.confusedRate,
  });

  /// Model class name, as in model_meta.json.
  final String name;

  /// Asset keys of example tiles (validation split, never test tiles).
  final List<String> examples;
  final int testTiles;

  /// Share of this class's test tiles the model labels correctly (argmax).
  final double testRecall;

  /// The class it is most often mistaken for, and how often.
  final String confusedWith;
  final double confusedRate;

  @override
  List<Object?> get props => [name, examples, testTiles, testRecall];
}
