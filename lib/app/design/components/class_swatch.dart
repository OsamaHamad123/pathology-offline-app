import 'package:flutter/material.dart';

import '../layout.dart';
import '../tokens.dart';

/// A class colour chip. On light surfaces it gets a thin [AppTokens.classSwatchRing]
/// so pale classes (adipose, mucus) keep a visible edge. Never the only
/// carrier of meaning: the class name always sits next to it.
class ClassSwatch extends StatelessWidget {
  const ClassSwatch({
    super.key,
    required this.color,
    this.size = 10,
    this.square = false,
  });

  final Color color;
  final double size;

  /// Square with [AppRadius.xs] corners (legends) instead of a dot.
  final bool square;

  @override
  Widget build(BuildContext context) {
    final ring = AppTokens.of(context).classSwatchRing;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square
            ? const BorderRadius.all(Radius.circular(AppRadius.xs / 2))
            : null,
        border: ring.a == 0 ? null : Border.all(color: ring),
      ),
    );
  }
}
