import 'package:flutter/material.dart';

import '../layout.dart';
import '../tokens.dart';

/// The one tappable row of the D screens: leading 40 px slot, title,
/// optional subtitle, trailing slot (pill, value or chevron). Read by
/// screen readers as one merged node.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.chevron = false,
    this.titleStyle,
    this.disabled = false,
  });

  /// Greyed out and not tappable (e.g. while the model loads).
  final bool disabled;

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Adds a reading-direction-aware chevron after [trailing].
  final bool chevron;
  final TextStyle? titleStyle;

  /// A 40 px icon in a sunken circle, for the [leading] slot.
  static Widget icon(BuildContext context, IconData icon) {
    final t = AppTokens.of(context);
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: t.surfaceSunken, shape: BoxShape.circle),
      child: Icon(icon, size: 20, color: t.textPrimary),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final enabled = onTap != null && !disabled;
    final row = Container(
      constraints: BoxConstraints(minHeight: subtitle == null ? 56 : 64),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.x4,
        vertical: AppSpace.x3,
      ),
      child: Row(
        children: [
          if (leading != null) ...[
            SizedBox(width: 40, child: Center(child: leading)),
            const SizedBox(width: AppSpace.x3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: titleStyle ?? tt.titleMedium),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: tt.bodyMedium?.copyWith(color: t.textSecondary),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpace.x3),
            trailing!,
          ],
          if (chevron) ...[
            const SizedBox(width: AppSpace.x2),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              color: t.textMuted,
            ),
          ],
        ],
      ),
    );
    return MergeSemantics(
      child: Semantics(
        button: enabled,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: enabled ? onTap : null,
            overlayColor: WidgetStatePropertyAll(
              t.textPrimary.withValues(alpha: 0.06),
            ),
            child: Opacity(opacity: disabled ? 0.5 : 1, child: row),
          ),
        ),
      ),
    );
  }
}
