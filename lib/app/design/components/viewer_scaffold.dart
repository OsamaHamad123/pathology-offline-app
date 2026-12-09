import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme.dart';
import '../layout.dart';
import '../motion.dart';
import '../tokens.dart';
import 'viewer_chip.dart';

/// Viewer sheet sizes, as fractions of the screen height.
abstract final class SheetSizes {
  static const half = 0.55;
  static const full = 0.92;
}

/// The slide-viewer frame of every image screen (direction C): the image
/// on a near-black canvas, floating chips on top, the answer in a bottom
/// sheet. Dark in both app themes.
///
/// The image sits between the chip bar and the sheet's peek height and is
/// never mirrored. With [fixedSheet] the sheet is not draggable (region
/// picker, live camera).
class ViewerScaffold extends StatefulWidget {
  const ViewerScaffold({
    super.key,
    required this.image,
    required this.sheet,
    this.chips = const [],
    this.actions = const [],
    this.peekHeight = 168,
    this.startExpanded = false,
    this.controller,
    this.fixedSheet = false,
    this.fullBleed = false,
    this.loading = false,
    this.aboveSheet,
    this.onBack,
    this.sheetLabel,
    this.handleKey,
  });

  final Widget image;
  final Widget sheet;
  final List<Widget> chips;
  final List<Widget> actions;

  /// Height of the sheet content that must stay visible (logical px at
  /// 100% text); scaled with the text size, clamped to 22–50% of the screen.
  final double peekHeight;

  /// Open at [SheetSizes.half] instead of the peek.
  final bool startExpanded;
  final DraggableScrollableController? controller;
  final bool fixedSheet;

  /// The image fills the whole screen (live camera preview).
  final bool fullBleed;

  /// Dims the image and shows a thin progress line in the sheet.
  final bool loading;

  /// Floats just above the sheet's top edge (slider bars, freeze button).
  final Widget? aboveSheet;
  final VoidCallback? onBack;

  /// Screen-reader name of the sheet ("Result").
  final String? sheetLabel;

  /// Key of the grabber button (expand / collapse for non-drag users).
  final Key? handleKey;

  @override
  State<ViewerScaffold> createState() => ViewerScaffoldState();
}

class ViewerScaffoldState extends State<ViewerScaffold> {
  late final DraggableScrollableController _sheet =
      widget.controller ?? DraggableScrollableController();

  /// The sheet's size as it moves. A notifier, not state: rebuilding the
  /// sheet while it animates replaces its extent and cancels the animation,
  /// so only the parts that follow the sheet listen to it.
  final _extent = ValueNotifier<double?>(null);

  @override
  void dispose() {
    if (widget.controller == null) _sheet.dispose();
    _extent.dispose();
    super.dispose();
  }

  double _peek(BuildContext context, double height) {
    final px =
        MediaQuery.textScalerOf(context).scale(widget.peekHeight) +
        MediaQuery.paddingOf(context).bottom;
    return (px / height).clamp(0.22, 0.5);
  }

  /// Moves the sheet to [size] (a fraction of the screen height).
  void snapTo(double size) {
    if (!_sheet.isAttached) return;
    final d = AppMotion.d(context, AppMotion.slow);
    if (d == Duration.zero) {
      _sheet.jumpTo(size);
    } else {
      _sheet.animateTo(size, duration: d, curve: AppMotion.emphasized);
    }
  }

  void _cycle(double peek) {
    final e = _extent.value ?? peek;
    snapTo(
      e < SheetSizes.half - 0.02
          ? SheetSizes.half
          : e < SheetSizes.full - 0.02
          ? SheetSizes.full
          : peek,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.viewer(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: ViewerColors.canvas,
          body: LayoutBuilder(builder: _layout),
        ),
      ),
    );
  }

  Widget _layout(BuildContext context, BoxConstraints box) {
    final pad = MediaQuery.paddingOf(context);
    final h = box.maxHeight;
    final peek = _peek(context, h);
    double extentOf(double? e) =>
        e ?? (widget.startExpanded ? SheetSizes.half : peek);
    double fadeOf(double? e) => ((0.75 - extentOf(e)) / 0.15).clamp(0.0, 1.0);
    final chipTop = pad.top + AppSize.appBar;
    final imageTop =
        chipTop + (widget.chips.isEmpty ? 0 : AppSize.minTouch + AppSpace.x2);
    final sheetTop = h * peek;
    final l = MaterialLocalizations.of(context);

    final image = Opacity(
      opacity: widget.loading ? 0.6 : 1,
      child: widget.image,
    );
    return Stack(
      children: [
        if (widget.fullBleed)
          Positioned.fill(child: image)
        else
          Positioned(
            top: imageTop,
            bottom: sheetTop + AppSpace.x3,
            left: AppSpace.viewerGutter,
            right: AppSpace.viewerGutter,
            child: Center(child: image),
          ),
        // Top bar: back at the start, actions at the end. No background.
        Positioned(
          top: pad.top + AppSpace.x1,
          left: AppSpace.x2 + pad.left,
          right: AppSpace.x2 + pad.right,
          child: Row(
            children: [
              ViewerChip.icon(
                icon: Icons.arrow_back_rounded,
                label: l.backButtonTooltip,
                onPressed: widget.onBack ?? () => Navigator.maybePop(context),
              ),
              const Spacer(),
              for (final a in widget.actions) ...[
                const SizedBox(width: AppSpace.x2),
                a,
              ],
            ],
          ),
        ),
        if (widget.chips.isNotEmpty)
          Positioned(
            top: chipTop,
            left: 0,
            right: 0,
            height: AppSize.minTouch,
            child: ValueListenableBuilder(
              valueListenable: _extent,
              builder: (context, e, bar) => IgnorePointer(
                ignoring: fadeOf(e) < 0.5,
                child: Opacity(opacity: fadeOf(e), child: bar),
              ),
              child: Builder(
                // Not lazy: every chip is built (and reachable by tests and
                // screen readers) even when the bar scrolls.
                // Soft edges: a chip cut by the screen edge reads as "more
                // this way", not as a broken layout.
                builder: (context) => ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    colors: [
                      Color(0x00000000),
                      Color(0xFF000000),
                      Color(0xFF000000),
                      Color(0x00000000),
                    ],
                    stops: [0, 0.04, 0.88, 1],
                  ).createShader(r),
                  child: SingleChildScrollView(
                    key: const Key('viewer-chip-bar'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.viewerGutter,
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < widget.chips.length; i++) ...[
                          if (i > 0) const SizedBox(width: AppSpace.x2),
                          widget.chips[i],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (widget.aboveSheet != null)
          ValueListenableBuilder(
            valueListenable: _extent,
            builder: (context, e, above) => Positioned(
              left: AppSpace.viewerGutter,
              right: AppSpace.viewerGutter,
              bottom: h * extentOf(e) + AppSpace.x3,
              // Fades with the chips as the sheet rises over the image.
              child: IgnorePointer(
                ignoring: fadeOf(e) < 0.5,
                child: Opacity(opacity: fadeOf(e), child: above),
              ),
            ),
            child: widget.aboveSheet,
          ),
        if (widget.fixedSheet)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: h * 0.5),
              child: _SheetFrame(
                loading: widget.loading,
                label: widget.sheetLabel,
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(bottom: pad.bottom),
                  child: widget.sheet,
                ),
              ),
            ),
          )
        else
          NotificationListener<DraggableScrollableNotification>(
            onNotification: (n) {
              _extent.value = n.extent;
              return false;
            },
            child: DraggableScrollableSheet(
              controller: _sheet,
              initialChildSize: widget.startExpanded ? SheetSizes.half : peek,
              minChildSize: peek,
              maxChildSize: SheetSizes.full,
              snap: true,
              // Constant lists: a new list each build counts as a changed
              // setting, which resets the sheet and cuts a running snap.
              snapSizes: peek < SheetSizes.half - 0.01
                  ? const [SheetSizes.half]
                  : const <double>[],
              snapAnimationDuration: AppMotion.d(context, AppMotion.slow),
              builder: (context, scroll) => _SheetFrame(
                loading: widget.loading,
                label: widget.sheetLabel,
                child: CustomScrollView(
                  controller: scroll,
                  slivers: [
                    SliverToBoxAdapter(
                      child: ValueListenableBuilder(
                        valueListenable: _extent,
                        builder: (context, e, _) => _Grabber(
                          key: widget.handleKey,
                          expanded: extentOf(e) >= SheetSizes.full - 0.02,
                          onTap: () => _cycle(peek),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.only(
                        bottom: pad.bottom + AppSpace.x6,
                      ),
                      sliver: SliverToBoxAdapter(child: widget.sheet),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.child, this.loading = false, this.label});
  final Widget child;
  final bool loading;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: ViewerColors.sheet,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          border: Border(top: BorderSide(color: ViewerColors.hairline)),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              child,
              if (loading)
                const Positioned(
                  top: 18,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(minHeight: 2),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The drag handle, also a button for people who cannot drag.
class _Grabber extends StatelessWidget {
  const _Grabber({super.key, required this.expanded, required this.onTap});
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: expanded ? l.sheetCollapse : l.sheetExpand,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 28,
          child: Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: const BoxDecoration(
                color: ViewerColors.grabber,
                borderRadius: BorderRadius.all(Radius.circular(2)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sizes its child as the largest square that fits (images in the viewer).
class ViewerSquare extends StatelessWidget {
  const ViewerSquare({super.key, required this.child, this.maxSide});
  final Widget child;
  final double? maxSide;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      var side = c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight;
      if (maxSide != null && side > maxSide!) side = maxSide!;
      return SizedBox.square(dimension: side, child: child);
    },
  );
}
