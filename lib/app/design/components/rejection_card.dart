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
  final bool passed;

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
                '${g.label}: ${g.passed ? l.gatePassed : l.gateFailed}'
                '${g.value == null ? '' : ', ${g.value}'}',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.x1 + 2),
              child: Row(
                children: [
                  Icon(
                    g.passed ? Icons.check_rounded : Icons.close_rounded,
                    size: 16,
                    color: g.passed ? t.textMuted : t.rejected,
                  ),
                  const SizedBox(width: AppSpace.x2),
                  Expanded(
                    child: Text(
                      g.label,
                      style: tt.bodyMedium?.copyWith(
                        color: g.passed ? t.textSecondary : t.textPrimary,
                        fontWeight: g.passed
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
                        color: g.passed ? t.textMuted : t.rejected,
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
/// the colour); on D screens it is a card with a 3 px start border.
class RejectionCard extends StatelessWidget {
  const RejectionCard({
    super.key,
    required this.gates,
    this.onTryAnother,
    this.onHowItWorks,
    this.inSheet = false,
  });

  final List<GateCheck> gates;
  final VoidCallback? onTryAnother;
  final VoidCallback? onHowItWorks;
  final bool inSheet;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    final failed = [
      for (final g in gates)
        if (!g.passed) g.label,
    ];
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          label:
              '${l.rejectAnnounce}'
              '${failed.isEmpty ? '' : ' ${l.rejectFailed(failed.join(', '))}'}',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusPill(label: l.pillRejected, tone: PillTone.rejected),
              const SizedBox(height: AppSpace.x3),
              Text(
                l.qualitySevereTitle,
                style: inSheet ? tt.headlineSmall : tt.titleLarge,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.x2),
        Text(
          l.rejectWhy,
          style: tt.bodyMedium?.copyWith(color: t.textSecondary),
        ),
        if (gates.isNotEmpty) ...[
          const SizedBox(height: AppSpace.x4),
          CheckList(gates: gates),
        ],
        if (onTryAnother != null) ...[
          const SizedBox(height: AppSpace.x5),
          PrimaryButton(
            label: l.rejectTryAnother,
            icon: Icons.add_a_photo_outlined,
            onPressed: onTryAnother,
            buttonKey: const Key('reject-try-another'),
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
    if (inSheet) {
      return KeyedSubtree(key: const Key('verdict-rejected'), child: content);
    }
    return Container(
      key: const Key('verdict-rejected'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
        border: Border.all(color: t.hairline),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.cardPad),
        decoration: BoxDecoration(
          border: BorderDirectional(
            start: BorderSide(color: t.rejected, width: 3),
          ),
        ),
        child: content,
      ),
    );
  }
}
