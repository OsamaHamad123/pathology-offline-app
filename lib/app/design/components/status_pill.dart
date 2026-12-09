import 'package:flutter/material.dart';

import '../layout.dart';
import '../tokens.dart';

/// What a [StatusPill] reports. The four verdicts have their own colour;
/// [neutral] is for metadata such as "Offline" or "int8 · v1.1.0".
enum PillTone { confident, uncertain, rejected, warning, neutral }

/// A small status label: icon + word on the status container colour.
/// Never a button, never the only carrier of meaning (it always has a word).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.tone = PillTone.neutral,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final PillTone tone;

  /// Defaults to the tone's icon; neutral pills have none unless given.
  final IconData? icon;
  final String? semanticLabel;

  static IconData? defaultIcon(PillTone tone) => switch (tone) {
    PillTone.confident => Icons.check_circle_rounded,
    PillTone.uncertain => Icons.help_rounded,
    PillTone.rejected => Icons.block_rounded,
    PillTone.warning => Icons.warning_amber_rounded,
    PillTone.neutral => null,
  };

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final (fg, bg) = switch (tone) {
      PillTone.confident => t.verdict(Verdict.confident),
      PillTone.uncertain => t.verdict(Verdict.uncertain),
      PillTone.rejected => t.verdict(Verdict.rejected),
      PillTone.warning => t.verdict(Verdict.warning),
      PillTone.neutral => (t.textSecondary, t.surfaceSunken),
    };
    final glyph = icon ?? defaultIcon(tone);
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: fg, height: 1.25);
    return Semantics(
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSize.pillHeight),
        padding: EdgeInsetsDirectional.fromSTEB(
          glyph == null ? 10 : 8,
          3,
          10,
          3,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (glyph != null) ...[
              Icon(glyph, size: 14, color: fg),
              const SizedBox(width: 5),
            ],
            Flexible(child: Text(label, style: style)),
          ],
        ),
      ),
    );
  }
}
