import 'package:flutter/material.dart';

import 'formatters.dart';

/// Always-visible reminder that this is a research demo.
class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key, this.expanded = false});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Semantics(
      container: true,
      label: l.disclaimerLong,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: cs.errorContainer.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.error.withValues(alpha: 0.45)),
        ),
        child: Row(
          crossAxisAlignment: expanded
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Icon(Icons.science_outlined, size: 20, color: cs.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                expanded ? l.disclaimerLong : l.disclaimerShort,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
