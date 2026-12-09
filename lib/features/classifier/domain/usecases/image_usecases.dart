import '../../../../core/result.dart';
import '../entities/crop_region.dart';
import '../entities/rgb_tile.dart';
import '../repositories/image_repository.dart';

class PickImage {
  const PickImage(this._repo);
  final ImageRepository _repo;
  Future<Result<SourceImage?>> call(ImageOrigin origin) => _repo.pick(origin);
}

class ExtractTile {
  const ExtractTile(this._repo);
  final ImageRepository _repo;
  Future<Result<RgbTile>> call(
    SourceImage image,
    CropRegion region,
    int size,
  ) => _repo.extractTile(image, region, size);
}

class LoadSampleTile {
  const LoadSampleTile(this._repo);
  final ImageRepository _repo;
  Future<Result<RgbTile>> call(String assetKey, int size) =>
      _repo.loadSample(assetKey, size);
  Future<List<String>> keys() => _repo.sampleKeys();
}

class LoadDemoMosaic {
  const LoadDemoMosaic(this._repo);
  final ImageRepository _repo;
  Future<Result<DemoMosaic>> call() => _repo.loadDemoMosaic();
}
