import 'package:flutter/material.dart';

import '../layout.dart';
import '../tokens.dart';

/// The one ink button of a screen (or sheet state). Built on the themed
/// [FilledButton]; [buttonKey] goes on that button so tests can read its
/// state. When disabled with a [disabledReason], the reason is shown under
/// it and read as the button's hint.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.disabledReason,
    this.expand = true,
    this.buttonKey,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Replaces the label by a progress ring; the width is kept.
  final bool loading;
  final String? disabledReason;

  /// Full width (D screens); false sizes to the label (sheets).
  final bool expand;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final disabled = onPressed == null || loading;
    final content = _ButtonContent(
      label: label,
      icon: icon,
      loading: loading,
      ringColor: t.onInk,
    );
    Widget button = FilledButton(
      key: buttonKey,
      onPressed: loading ? null : onPressed,
      child: content,
    );
    if (expand) button = SizedBox(width: double.infinity, child: button);
    final reason = disabledReason;
    if (!disabled || reason == null) return button;
    return Semantics(
      hint: reason,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          button,
          const SizedBox(height: AppSpace.x2),
          ExcludeSemantics(
            child: Text(
              reason,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: t.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Outlined companion of [PrimaryButton]. With [destructive], text and
/// border use the warning colour (dialogs only).
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.destructive = false,
    this.buttonKey,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final bool destructive;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    Widget button = OutlinedButton(
      key: buttonKey,
      style: destructive
          ? OutlinedButton.styleFrom(
              foregroundColor: t.warning,
              side: BorderSide(color: t.warning),
            )
          : null,
      onPressed: loading ? null : onPressed,
      child: _ButtonContent(
        label: label,
        icon: icon,
        loading: loading,
        ringColor: t.textPrimary,
      ),
    );
    if (expand) button = SizedBox(width: double.infinity, child: button);
    return button;
  }
}

/// Text-only action in the signal colour ("Show all", "Learn more").
class TertiaryButton extends StatelessWidget {
  const TertiaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.buttonKey,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final i = icon;
    if (i == null) {
      return TextButton(
        key: buttonKey,
        onPressed: onPressed,
        child: Text(label),
      );
    }
    return TextButton.icon(
      key: buttonKey,
      onPressed: onPressed,
      icon: Icon(i, size: 18),
      label: Text(label),
    );
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.loading,
    required this.ringColor,
  });
  final String label;
  final IconData? icon;
  final bool loading;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon), const SizedBox(width: AppSpace.x2)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    if (!loading) return row;
    // Keep the label's width so the button does not jump.
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: 0, child: row),
        SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: ringColor),
        ),
      ],
    );
  }
}
