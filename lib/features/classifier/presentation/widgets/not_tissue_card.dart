import 'package:flutter/material.dart';

import '../../../../app/design/design.dart';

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

/// Headline for an image the gate did not accept.
String gateTitle(BuildContext context, GateDecision d) {
  final l = context.l10n;
  if (d.isOnlyDark) return l.gateTooDarkTitle;
  return d.isRejected ? l.gateRejectTitle : l.gateWarnTitle;
}

/// Status pill text for an image the gate did not accept.
String gatePill(BuildContext context, GateDecision d) {
  final l = context.l10n;
  if (d.isOnlyDark) return l.pillTooDark;
  return d.isRejected ? l.pillRejected : l.pillCheckPhoto;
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
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final reject = decision.isRejected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RejectionCard(
          cardKey: Key(reject ? 'gate-reject' : 'gate-warn'),
          title: gateTitle(context, decision),
          pillLabel: gatePill(context, decision),
          tone: reject ? PillTone.rejected : PillTone.warning,
          body: l.gateNoResult,
          reasons: [
            ?lead,
            for (final r in decision.reasons) gateReasonText(context, r),
          ],
          onTryAnother: onChooseAnother,
          tryAnotherLabel: l.gateChooseAnother,
          tryAnotherKey: const Key('gate-choose-another'),
        ),
        if (decision.canOverride && onClassifyAnyway != null) ...[
          const SizedBox(height: AppSpace.x2),
          SecondaryButton(
            label: l.gateClassifyAnyway,
            onPressed: onClassifyAnyway,
            buttonKey: const Key('gate-classify-anyway'),
          ),
          const SizedBox(height: AppSpace.x1),
          Text(
            l.gateClassifyAnywayNote,
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(color: t.textMuted),
          ),
        ],
        const SizedBox(height: AppSpace.x4),
        SectionCard(
          title: l.gateTipsTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (icon, tip) in [
                // Dark H&E has the right stain already.
                if (!decision.isOnlyDark)
                  (Icons.colorize_rounded, l.gateTipStain),
                (Icons.crop_free_rounded, l.gateTipFill),
                (Icons.center_focus_strong_rounded, l.gateTipFocus),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.x2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(icon, size: 20, color: t.hematoxylin),
                      ),
                      const SizedBox(width: AppSpace.x3),
                      Expanded(child: Text(tip, style: tt.bodyMedium)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
