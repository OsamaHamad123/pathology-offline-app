import 'package:flutter/material.dart';

import '../layout.dart';
import '../tokens.dart';
import 'buttons.dart';

enum EmptyVariant { empty, noMatch, error, permission, loading }

/// A centred explanation with one action: empty lists, no search match,
/// errors, missing permissions and loading. Replaces bare spinners and
/// lone grey icons.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.body,
    this.icon,
    this.variant = EmptyVariant.empty,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
    this.actionKey,
    this.secondaryAction = false,
    this.tertiaryLabel,
    this.onTertiary,
    this.tertiaryKey,
  });

  final String title;
  final String? body;
  final IconData? icon;
  final EmptyVariant variant;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? actionIcon;
  final Key? actionKey;

  /// Use an outlined button (the screen already has its primary).
  final bool secondaryAction;
  final String? tertiaryLabel;
  final VoidCallback? onTertiary;
  final Key? tertiaryKey;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final loading = variant == EmptyVariant.loading;
    final glyph =
        icon ??
        switch (variant) {
          EmptyVariant.empty => Icons.inbox_outlined,
          EmptyVariant.noMatch => Icons.search_off_rounded,
          EmptyVariant.error => Icons.error_outline_rounded,
          EmptyVariant.permission => Icons.lock_outline_rounded,
          EmptyVariant.loading => Icons.hourglass_empty_rounded,
        };
    final circle = Theme.of(context).scaffoldBackgroundColor == t.canvas
        ? t.surfaceSunken
        : t.surfaceRaised;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox(
                width: 96,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  borderRadius: BorderRadius.all(Radius.circular(1)),
                ),
              )
            else
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: circle,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  glyph,
                  size: 44,
                  color: variant == EmptyVariant.error
                      ? t.warning
                      : t.textSecondary,
                ),
              ),
            const SizedBox(height: AppSpace.x5),
            Semantics(
              header: true,
              liveRegion: variant == EmptyVariant.error,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: tt.titleLarge,
              ),
            ),
            if (body != null) ...[
              const SizedBox(height: AppSpace.x2),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: tt.bodyMedium?.copyWith(color: t.textSecondary),
              ),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpace.x6),
              if (secondaryAction)
                SecondaryButton(
                  label: actionLabel!,
                  icon: actionIcon,
                  onPressed: onAction,
                  buttonKey: actionKey,
                )
              else
                PrimaryButton(
                  label: actionLabel!,
                  icon: actionIcon,
                  onPressed: onAction,
                  buttonKey: actionKey,
                ),
            ],
            if (tertiaryLabel != null) ...[
              const SizedBox(height: AppSpace.x2),
              TertiaryButton(
                label: tertiaryLabel!,
                onPressed: onTertiary,
                buttonKey: tertiaryKey,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
