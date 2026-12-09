import 'package:flutter/material.dart';

import '../layout.dart';
import '../tokens.dart';

/// A boxed note in a status colour with a 3 px start border: a title and
/// optional bullet lines. Used for image-quality problems ([Verdict.warning]).
class StatusNote extends StatelessWidget {
  const StatusNote({
    super.key,
    required this.title,
    this.lines = const [],
    this.verdict = Verdict.warning,
    this.icon,
  });

  final String title;
  final List<String> lines;
  final Verdict verdict;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final (fg, bg) = t.verdict(verdict);
    final glyph =
        icon ??
        switch (verdict) {
          Verdict.confident => Icons.check_circle_rounded,
          Verdict.uncertain => Icons.help_rounded,
          Verdict.rejected => Icons.block_rounded,
          Verdict.warning => Icons.warning_amber_rounded,
        };
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.md)),
      ),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.x3,
          AppSpace.x3,
          AppSpace.x4,
          AppSpace.x3,
        ),
        decoration: BoxDecoration(
          border: BorderDirectional(start: BorderSide(color: fg, width: 3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(glyph, size: 20, color: fg),
            const SizedBox(width: AppSpace.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: tt.labelLarge?.copyWith(color: fg)),
                  for (final line in lines)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.x1),
                      child: Text(
                        '•  $line',
                        style: tt.bodyMedium?.copyWith(color: t.textPrimary),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
