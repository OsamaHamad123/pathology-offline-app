import 'dart:ui';

import 'package:flutter/material.dart';

import '../layout.dart';
import '../motion.dart';
import '../tokens.dart';
import '../type.dart';

enum ViewerChipVariant { toggle, action, readout, icon }

/// A translucent pill floating over the image in the viewer. Toggles turn
/// eosin when selected; readouts show live numbers; icon chips are 44 px
/// circles (back, share, torch). Visual height 36, touch target 48.
class ViewerChip extends StatelessWidget {
  const ViewerChip({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.selected = false,
    this.variant = ViewerChipVariant.action,
    this.tooltip,
    this.liveRegion = false,
  });

  /// A 44 px round chip with only an icon; [label] is its tooltip and
  /// screen-reader label.
  const ViewerChip.icon({
    super.key,
    required IconData this.icon,
    required this.label,
    this.onPressed,
    this.selected = false,
  }) : variant = ViewerChipVariant.icon,
       tooltip = label,
       liveRegion = false;

  /// Non-interactive numbers ("12 fps · 38 ms").
  const ViewerChip.readout({
    super.key,
    required this.label,
    this.icon,
    this.liveRegion = false,
  }) : variant = ViewerChipVariant.readout,
       onPressed = null,
       selected = false,
       tooltip = null;

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool selected;
  final ViewerChipVariant variant;
  final String? tooltip;
  final bool liveRegion;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final round = variant == ViewerChipVariant.icon;
    final readout = variant == ViewerChipVariant.readout;
    final interactive = !readout;
    final disabled = interactive && onPressed == null;
    final fg = selected ? ViewerColors.chipSelectedText : ViewerColors.chipText;
    final fgShown = disabled ? fg.withValues(alpha: 0.38) : fg;
    final style = readout
        ? AppType.monoCaption.copyWith(color: fgShown)
        : tt.labelLarge?.copyWith(color: fgShown, height: 1.2);
    final shape = round
        ? const CircleBorder()
        : const StadiumBorder() as ShapeBorder;
    final body = round
        ? SizedBox.square(
            dimension: 44,
            child: Icon(icon, size: 22, color: fgShown),
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.chipHeight),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                icon == null ? 14 : 12,
                6,
                14,
                6,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: fgShown),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: style,
                    textDirection: readout ? TextDirection.ltr : null,
                  ),
                ],
              ),
            ),
          );
    Widget chip = AnimatedContainer(
      duration: AppMotion.d(context, AppMotion.fast),
      decoration: ShapeDecoration(
        shape: shape,
        color: selected ? ViewerColors.chipSelected : ViewerColors.chip,
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          customBorder: shape,
          overlayColor: WidgetStatePropertyAll(
            Colors.white.withValues(alpha: 0.08),
          ),
          child: body,
        ),
      ),
    );
    if (!selected) {
      chip = ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: ViewerColors.chipBlurSigma,
            sigmaY: ViewerColors.chipBlurSigma,
          ),
          child: chip,
        ),
      );
    }
    // 48 px touch target around the 36/44 px visual.
    chip = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.minTouch),
        child: Center(widthFactor: 1, child: chip),
      ),
    );
    if (round && tooltip != null) chip = Tooltip(message: tooltip, child: chip);
    return Semantics(
      button: interactive,
      enabled: interactive ? !disabled : null,
      selected: variant == ViewerChipVariant.toggle ? selected : null,
      inMutuallyExclusiveGroup: variant == ViewerChipVariant.toggle
          ? true
          : null,
      liveRegion: liveRegion,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: chip,
    );
  }
}
