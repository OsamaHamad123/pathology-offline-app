/// Spacing, radii and sizes (DESIGN_SYSTEM.md §2.5). No shadows anywhere:
/// depth comes from surface steps and hairlines.
abstract final class AppSpace {
  static const x1 = 4.0, x2 = 8.0, x3 = 12.0, x4 = 16.0, x5 = 20.0;
  static const x6 = 24.0, x8 = 32.0, x10 = 40.0, x12 = 48.0;

  /// D page side padding.
  static const gutter = x5;

  /// Viewer chip bar and sheet padding.
  static const viewerGutter = x4;

  /// Between sections on D screens.
  static const sectionGap = x8;

  /// Inside a SectionCard.
  static const cardPad = x4;

  /// Between sibling cards.
  static const stack = x3;
}

abstract final class AppRadius {
  /// Bars, swatches.
  static const xs = 4.0;

  /// Thumbnails, tiles in grids, inputs.
  static const sm = 8.0;

  /// Buttons, MetricTile, StatusNote.
  static const md = 12.0;

  /// SectionCard, dialogs, report preview.
  static const lg = 16.0;

  /// Top corners of every bottom sheet.
  static const sheet = 24.0;

  /// Chips, pills.
  static const pill = 999.0;
}

abstract final class AppSize {
  static const minTouch = 48.0;
  static const buttonHeight = 52.0;

  /// ViewerChip visual height; the hit area is [minTouch].
  static const chipHeight = 36.0;

  /// StatusPill height.
  static const pillHeight = 26.0;
  static const appBar = 56.0;
  static const navBar = 64.0;
  static const hairline = 1.0;
  static const focusRing = 2.0;
}
