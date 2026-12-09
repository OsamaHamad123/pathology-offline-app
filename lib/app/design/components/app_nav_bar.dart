import 'package:flutter/material.dart';

import '../layout.dart';
import '../motion.dart';
import '../tokens.dart';

class AppNavItem {
  const AppNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
  final IconData icon, selectedIcon;
  final String label;
}

/// Bottom navigation of the D screens: surface with a top hairline, labels
/// always visible, the selected tab marked by a filled ink icon on a soft
/// neutral pill (no accent tint).
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
  });

  final List<AppNavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final ml = MaterialLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.hairline)),
      ),
      padding: EdgeInsets.only(bottom: bottom),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.navBar),
        // Only as tall as the tallest item (the Scaffold allows the whole
        // screen), so every item fills the same height.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    label: items[i].label,
                    hint: ml.tabLabel(tabIndex: i + 1, tabCount: items.length),
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      overlayColor: WidgetStatePropertyAll(
                        t.textPrimary.withValues(alpha: 0.06),
                      ),
                      child: _Item(
                        item: items[i],
                        selected: i == index,
                        tokens: t,
                        style: tt.labelMedium!,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.item,
    required this.selected,
    required this.tokens,
    required this.style,
  });
  final AppNavItem item;
  final bool selected;
  final AppTokens tokens;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final d = AppMotion.d(context, AppMotion.base);
    // Fills its cell so the icon and label sit in the cell's centre.
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.x1,
          AppSpace.x2,
          AppSpace.x1,
          AppSpace.x2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // The selected tab: a soft pill behind a filled icon.
            AnimatedContainer(
              duration: d,
              curve: AppMotion.emphasized,
              width: 56,
              height: 30,
              decoration: BoxDecoration(
                color: selected
                    ? t.ink.withValues(alpha: 0.10)
                    : t.ink.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              alignment: Alignment.center,
              child: Icon(
                selected ? item.selectedIcon : item.icon,
                size: 22,
                color: selected ? t.ink : t.textMuted,
              ),
            ),
            const SizedBox(height: AppSpace.x1),
            Text(
              item.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(
                color: selected ? t.textPrimary : t.textMuted,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
