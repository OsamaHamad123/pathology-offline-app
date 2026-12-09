import 'package:flutter/material.dart';

import '../layout.dart';
import '../tokens.dart';

enum SectionVariant { plain, list, inset }

/// The one card of the D screens: surface, 1 px hairline, radius lg. Cards
/// are never tappable themselves; put [ListRow]s inside a [SectionVariant.list]
/// card instead.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.trailing,
    this.footer,
    this.variant = SectionVariant.plain,
    required this.child,
  });

  /// List variant: [children] separated by inset hairlines, no padding.
  SectionCard.list({
    super.key,
    this.title,
    this.trailing,
    this.footer,
    required List<Widget> children,
  }) : variant = SectionVariant.list,
       child = _Separated(children: children);

  final String? title;
  final Widget? trailing;

  /// Caption under a divider at the bottom of the card.
  final String? footer;
  final SectionVariant variant;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final list = variant == SectionVariant.list;
    final inset = variant == SectionVariant.inset;
    final header = title == null
        ? null
        : Padding(
            padding: list
                ? const EdgeInsets.fromLTRB(
                    AppSpace.cardPad,
                    AppSpace.cardPad,
                    AppSpace.cardPad,
                    AppSpace.x1,
                  )
                : EdgeInsets.zero,
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title!, style: tt.titleMedium),
                  ),
                ),
                ?trailing,
              ],
            ),
          );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (header != null) ...[
          header,
          if (!list) const SizedBox(height: AppSpace.x3),
        ],
        child,
        if (footer != null) ...[
          if (list)
            Divider(color: t.hairline)
          else ...[
            const SizedBox(height: AppSpace.x3),
            Divider(color: t.hairline),
          ],
          Padding(
            padding: list
                ? const EdgeInsets.all(AppSpace.cardPad)
                : const EdgeInsets.only(top: AppSpace.x3),
            child: Text(
              footer!,
              style: tt.bodySmall?.copyWith(color: t.textMuted),
            ),
          ),
        ],
      ],
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: list ? EdgeInsets.zero : const EdgeInsets.all(AppSpace.cardPad),
      decoration: BoxDecoration(
        color: inset ? t.surfaceSunken : t.surface,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
        border: inset ? null : Border.all(color: t.hairline),
      ),
      child: Material(type: MaterialType.transparency, child: body),
    );
  }
}

class _Separated extends StatelessWidget {
  const _Separated({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            Divider(
              color: t.hairline,
              indent: AppSpace.x4,
              endIndent: AppSpace.x4,
            ),
          children[i],
        ],
      ],
    );
  }
}

/// A section heading on a D page (outside cards), with an optional
/// trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.x6, bottom: AppSpace.x3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: tt.titleLarge),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: tt.bodyMedium?.copyWith(color: t.textMuted),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
