import 'package:equatable/equatable.dart';

/// A square region of an image in normalised coordinates (0..1 of width and
/// height). Kept resolution-independent so the UI can work on a preview.
class CropRegion extends Equatable {
  const CropRegion({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  /// The largest centred square: the default region.
  factory CropRegion.centreSquare(int imageWidth, int imageHeight) {
    final side = imageWidth < imageHeight ? imageWidth : imageHeight;
    final w = side / imageWidth, h = side / imageHeight;
    return CropRegion(left: (1 - w) / 2, top: (1 - h) / 2, width: w, height: h);
  }

  final double left;
  final double top;
  final double width;
  final double height;

  @override
  List<Object?> get props => [left, top, width, height];
}
