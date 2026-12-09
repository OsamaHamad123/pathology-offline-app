import 'package:flutter/material.dart';

import '../layout.dart';
import '../tokens.dart';
import '../type.dart';

enum MetricSize { regular, compact }

/// A measured value above its label, on a sunken box. The value is in
/// tabular figures and kept left-to-right, so "9.4 ms" never reorders in
/// Arabic. Read by screen readers as one sentence: "label: value".
class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.size = MetricSize.regular,
    this.loading = false,
    this.valueKey,
  });

  /// A tile with no value yet (before a run): shows a dash.
  const MetricTile.placeholder({
    super.key,
    required this.label,
    this.icon,
    this.size = MetricSize.regular,
  }) : value = '—',
       unit = null,
       loading = false,
       valueKey = null;

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final MetricSize size;

  /// Shows a still bar instead of the value (no shimmer, no animation).
  final bool loading;

  /// Key for the value text (tests read the value through it).
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final compact = size == MetricSize.compact;
    final valueStyle = (compact ? AppType.monoBody : AppType.monoTitle)
        .copyWith(color: t.textPrimary);
    return Semantics(
      container: true,
      label: '$label: $value${unit == null ? '' : ' $unit'}',
      excludeSemantics: true,
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 56 : 72),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.x4,
          vertical: AppSpace.x3,
        ),
        decoration: BoxDecoration(
          color: t.surfaceSunken,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              Container(
                width: 56,
                height: 20,
                margin: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppRadius.xs),
                  ),
                ),
              )
            else if (unit == null)
              Text(
                value,
                key: valueKey,
                textDirection: TextDirection.ltr,
                style: valueStyle,
              )
            else
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: value),
                    if (unit != null)
                      TextSpan(
                        text: ' $unit',
                        style: AppType.monoCaption.copyWith(
                          color: t.textSecondary,
                        ),
                      ),
                  ],
                ),
                key: valueKey,
                // Isolated left to right: digits, units and % stay in order.
                textDirection: TextDirection.ltr,
                style: valueStyle,
              ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: t.textMuted),
                  const SizedBox(width: AppSpace.x1),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: tt.bodySmall?.copyWith(color: t.textMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Lays [MetricTile]s out in rows of equal width, [columns] per row; one
/// per row when the text is very large, so values never clip.
class MetricGrid extends StatelessWidget {
  const MetricGrid({super.key, required this.children, this.columns = 3});

  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final big = MediaQuery.textScalerOf(context).scale(10) > 15;
    // Fewer tiles than columns: the tiles share the whole width.
    final per = big ? 1 : columns.clamp(1, children.length);
    return LayoutBuilder(
      builder: (context, c) {
        // Narrow parents get fewer columns (at least ~96 px per tile).
        final fit = (c.maxWidth / 96).floor().clamp(1, per);
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += fit) {
          final row = children.sublist(i, (i + fit).clamp(0, children.length));
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var k = 0; k < fit; k++) ...[
                    if (k > 0) const SizedBox(width: AppSpace.x2),
                    Expanded(child: k < row.length ? row[k] : const SizedBox()),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpace.x2),
              rows[i],
            ],
          ],
        );
      },
    );
  }
}
