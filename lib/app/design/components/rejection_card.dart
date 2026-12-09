import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../layout.dart';
import '../tokens.dart';
import '../type.dart';
import 'buttons.dart';
import 'status_pill.dart';

/// One gate of the input-validation chain, already measured.
class GateCheck {
  const GateCheck({
    required this.label,
    required this.passed,
    this.value,
    this.limit,
  });

  /// Localised gate name ("Colour check", "Blur").
  final String label;

  /// Null when the check did not run (an earlier one already failed).
  final bool? passed;

  /// Measured value and its limit, formatted ("0.12", "0.30").
  final String? value, limit;
}

/// The validation chain as rows: a muted check for passed gates, a
/// "rejected" cross for failed ones, and the measured value against its
/// limit. Shared by [RejectionCard] and the How-it-works walkthrough.
class CheckList extends StatelessWidget {
  const CheckList({super.key, required this.gates});
  final List<GateCheck> gates;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final g in gates)
          Semantics(
            label:
                '${g.label}: ${switch (g.passed) {
                  true => l.gatePassed,
                  false => l.gateFailed,
                  null => l.gateSkipped,
                }}'
                '${g.value == null ? '' : ', ${g.value}'}',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.x1 + 2),
              child: Row(
                children: [
                  Icon(
                    switch (g.passed) {
                      true => Icons.check_rounded,
                      false => Icons.close_rounded,
                      null => Icons.remove_rounded,
                    },
                    size: 16,
                    color: g.passed != false ? t.textMuted : t.rejected,
                  ),
                  const SizedBox(width: AppSpace.x2),
                  Expanded(
                    child: Text(
                      g.label,
                      style: tt.bodyMedium?.copyWith(
                        color: g.passed != false
                            ? t.textSecondary
                            : t.textPrimary,
                        fontWeight: g.passed != false
                            ? FontWeight.w400
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (g.value != null)
                    Text(
                      g.limit == null
                          ? g.value!
                          : '${g.value} / ${l.gateLimit(g.limit!)}',
                      textDirection: TextDirection.ltr,
                      style: AppType.monoCaption.copyWith(
                        color: g.passed != false ? t.textMuted : t.rejected,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// "This doesn't look like an H&E tissue tile": shown instead of a class
/// when the input fails validation. No class name, no probabilities.
///
/// In the viewer sheet ([inSheet]) it has no container (the pill carries
/// the colour); on D screens it is a card with a 3 px start border in the
/// status colour. Title, pill and body default to the rejection wording;
/// a warning (held back, may be overridden) passes its own.
class RejectionCard extends StatelessWidget {
  const RejectionCard({
    super.key,
    this.gates = const [],
    this.reasons = const [],
    this.title,
    this.pillLabel,
    this.tone = PillTone.rejected,
    this.body,
    this.footnote,
    this.onTryAnother,
    this.tryAnotherLabel,
    this.tryAnotherKey = const Key('reject-try-another'),
    this.onHowItWorks,
    this.inSheet = false,
    this.cardKey = const Key('verdict-rejected'),
  });

  final List<GateCheck> gates;

  /// One sentence per failed check, shown as bullets.
  final List<String> reasons;
  final String? title, pillLabel, body, footnote;
  final PillTone tone;
  final VoidCallback? onTryAnother;
  final String? tryAnotherLabel;
  final Key tryAnotherKey;
  final VoidCallback? onHowItWorks;
  final bool inSheet;
  final Key cardKey;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    final edge = tone == PillTone.warning
        ? t.warning
        : tone == PillTone.uncertain
        ? t.uncertain
        : t.rejected;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: StatusPill(label: pillLabel ?? l.pillRejected, tone: tone),
        ),
        const SizedBox(height: AppSpace.x3),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            title ?? l.qualitySevereTitle,
            style: inSheet ? tt.headlineSmall : tt.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpace.x2),
        Text(
          body ?? l.rejectWhy,
          style: tt.bodyMedium?.copyWith(color: t.textSecondary),
        ),
        for (final r in reasons)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.x2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Icon(Icons.close_rounded, size: 16, color: edge),
                ),
                const SizedBox(width: AppSpace.x2),
                Expanded(
                  child: Text(
                    r,
                    style: tt.bodyMedium?.copyWith(color: t.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        if (gates.isNotEmpty) ...[
          const SizedBox(height: AppSpace.x4),
          CheckList(gates: gates),
        ],
        if (footnote != null) ...[
          const SizedBox(height: AppSpace.x3),
          Text(footnote!, style: tt.bodySmall?.copyWith(color: t.textMuted)),
        ],
        if (onTryAnother != null) ...[
          const SizedBox(height: AppSpace.x5),
          PrimaryButton(
            label: tryAnotherLabel ?? l.rejectTryAnother,
            icon: Icons.add_a_photo_outlined,
            onPressed: onTryAnother,
            buttonKey: tryAnotherKey,
          ),
        ],
        if (onHowItWorks != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TertiaryButton(
              label: l.rejectHowCheck,
              onPressed: onHowItWorks,
              buttonKey: const Key('reject-how'),
            ),
          ),
      ],
    );
    if (inSheet) return KeyedSubtree(key: cardKey, child: content);
    return Container(
      key: cardKey,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
        border: Border.all(color: t.hairline),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.cardPad),
        decoration: BoxDecoration(
          border: BorderDirectional(start: BorderSide(color: edge, width: 3)),
        ),
        child: content,
      ),
    );
  }
}
