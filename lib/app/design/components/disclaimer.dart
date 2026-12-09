import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../layout.dart';
import '../tokens.dart';

enum DisclaimerVariant { compact, long, inline }

/// "Research demo, not a diagnosis." A calm reminder, never an alarm: no
/// red, a hematoxylin flask, secondary text. Shown once per screen.
class Disclaimer extends StatelessWidget {
  const Disclaimer({super.key, this.variant = DisclaimerVariant.compact});

  final DisclaimerVariant variant;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    final long = variant == DisclaimerVariant.long;
    final inline = variant == DisclaimerVariant.inline;
    // The viewer sheet ends with the full text, as a quiet caption.
    final text = long || inline ? l.disclaimerLong : l.disclaimerShort;
    final content = Row(
      crossAxisAlignment: long || inline
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Icon(
          Icons.science_outlined,
          size: inline ? 16 : 20,
          color: inline ? t.textMuted : t.hematoxylin,
        ),
        SizedBox(width: inline ? AppSpace.x2 : AppSpace.x3),
        Expanded(
          child: Text(
            text,
            style: (inline ? tt.bodySmall : tt.bodyMedium)?.copyWith(
              color: inline ? t.textMuted : t.textSecondary,
            ),
          ),
        ),
      ],
    );
    return Semantics(
      container: true,
      label: l.disclaimerLong,
      excludeSemantics: true,
      child: inline
          ? content
          : Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.x4,
                vertical: AppSpace.x3,
              ),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.md),
                ),
                border: Border.all(color: t.hairline),
              ),
              child: content,
            ),
    );
  }
}
