import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/domain/entities/crop_region.dart';

void main() {
  test('centre square of a landscape image', () {
    final r = CropRegion.centreSquare(400, 200);
    expect(r, const CropRegion(left: 0.25, top: 0, width: 0.5, height: 1));
  });

  test('centre square of a portrait image', () {
    final r = CropRegion.centreSquare(300, 600);
    expect(r, const CropRegion(left: 0, top: 0.25, width: 1, height: 0.5));
  });
}
