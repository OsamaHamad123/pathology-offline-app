import 'package:flutter/material.dart';

import '../../domain/services/input_gate.dart';
import 'formatters.dart';

/// The text of one gate reason.
String gateReasonText(BuildContext context, GateReason r) {
  final l = context.l10n;
  return switch (r) {
    GateReason.notHeColours => l.gateReasonColours,
    GateReason.mostlyDark => l.gateReasonMostlyDark,
    GateReason.tooDark => l.gateReasonTooDark,
    GateReason.tooBright => l.gateReasonTooBright,
    GateReason.blurred => l.gateReasonBlurred,
    GateReason.unfamiliar => l.gateReasonUnfamiliar,
  };
}

/// Shown instead of a result when the input gate does not accept the image:
/// what is wrong, how to take a usable picture, and never a class.
///
/// [onClassifyAnyway] is offered only for a warning; a reject has no
/// override.
class NotTissueCard extends StatelessWidget {
  const NotTissueCard({
    super.key,
    required this.decision,
    this.lead,
    this.onClassifyAnyway,
    this.onChooseAnother,
  });

  final GateDecision decision;

  /// An extra first line (e.g. "most of the area is not tissue").
  final String? lead;
  final VoidCallback? onClassifyAnyway;
  final VoidCallback? onChooseAnother;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final reject = decision.isRejected;
    final title = reject ? l.gateRejectTitle : l.gateWarnTitle;
    final bg = reject ? cs.errorContainer : cs.secondaryContainer;
    final fg = reject ? cs.onErrorContainer : cs.onSecondaryContainer;
    final reasons = [
      ?lead,
      for (final r in decision.reasons) gateReasonText(context, r),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: Key(reject ? 'gate-reject' : 'gate-warn'),
          color: bg,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          reject
                              ? Icons.block_rounded
                              : Icons.help_outline_rounded,
                          color: fg,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: tt.titleMedium?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                for (final r in reasons)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• $r',
                      style: tt.bodyMedium?.copyWith(color: fg),
                    ),
                  ),
                const SizedBox(height: 6),
                Text(l.gateNoResult, style: tt.bodySmall?.copyWith(color: fg)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.gateTipsTitle,
                  style: tt.titleSmall,
                  semanticsLabel: l.gateTipsTitle,
                ),
                const SizedBox(height: 8),
                for (final (icon, tip) in [
                  (Icons.colorize_rounded, l.gateTipStain),
                  (Icons.crop_free_rounded, l.gateTipFill),
                  (Icons.center_focus_strong_rounded, l.gateTipFocus),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(
                          child: Icon(icon, size: 20, color: cs.primary),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(tip, style: tt.bodyMedium)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (onChooseAnother != null) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('gate-choose-another'),
            onPressed: onChooseAnother,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l.gateChooseAnother),
          ),
        ],
        if (decision.canOverride && onClassifyAnyway != null) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('gate-classify-anyway'),
            onPressed: onClassifyAnyway,
            child: Text(l.gateClassifyAnyway, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 4),
          Text(
            l.gateClassifyAnywayNote,
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}
