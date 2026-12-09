import 'package:flutter/material.dart';

import '../../domain/entities/rgb_tile.dart';
import '../../domain/services/input_gate.dart';
import '../../../../app/design/design.dart';
import '../widgets/formatters.dart';
import '../widgets/not_tissue_card.dart';
import '../widgets/tile_image.dart';

/// Shown instead of a result when the input gate refuses the image. Pops
/// with true when the user asks to classify a warned image anyway.
class NotTissuePage extends StatelessWidget {
  const NotTissuePage({super.key, required this.tile, required this.decision});

  final RgbTile tile;
  final GateDecision decision;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.resultTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.x2,
            AppSpace.gutter,
            AppSpace.x6,
          ),
          children: [
            Center(
              child: ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: TileImage(tile: tile, size: 120),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.x4),
            NotTissueCard(
              decision: decision,
              onChooseAnother: () => Navigator.of(context).pop(false),
              onClassifyAnyway: decision.canOverride
                  ? () => Navigator.of(context).pop(true)
                  : null,
            ),
            const SizedBox(height: AppSpace.x4),
            const Disclaimer(variant: DisclaimerVariant.inline),
          ],
        ),
      ),
    );
  }
}
