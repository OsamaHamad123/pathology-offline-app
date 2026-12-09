import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/result.dart';
import '../../domain/entities/crop_region.dart';
import '../../domain/entities/rgb_tile.dart';
import '../../domain/repositories/image_repository.dart';
import '../image/tile_codec.dart';

/// Thin seam over the platform picker so the repository is testable.
abstract interface class PhotoPicker {
  Future<Uint8List?> pick(ImageOrigin origin);
}

class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(ImageOrigin origin) async {
    final file = await _picker.pickImage(
      source: origin == ImageOrigin.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      // Plenty for choosing a region, and keeps decoding fast on the phone.
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 95,
    );
    return file?.readAsBytes();
  }
}

class ImageRepositoryImpl implements ImageRepository {
  ImageRepositoryImpl(
    this._picker,
    this._bundle, {
    this.samplePrefix = 'assets/samples/',
  });

  final PhotoPicker _picker;
  final AssetBundle _bundle;
  final String samplePrefix;

  @override
  Future<Result<SourceImage?>> pick(ImageOrigin origin) async {
    try {
      final bytes = await _picker.pick(origin);
      if (bytes == null) return const Ok(null);
      final n = await Isolate.run(() => TileCodec.normalise(bytes));
      return Ok(SourceImage(bytes: n.bytes, width: n.width, height: n.height));
    } on PlatformException catch (e) {
      return Err(Failure(FailureKind.cancelled, e));
    } catch (e) {
      return Err(Failure(FailureKind.imageDecode, e));
    }
  }

  @override
  Future<Result<RgbTile>> extractTile(
    SourceImage image,
    CropRegion region,
    int size,
  ) async {
    try {
      final bytes = image.bytes;
      return Ok(
        await Isolate.run(() => TileCodec.extract(bytes, region, size)),
      );
    } catch (e) {
      return Err(Failure(FailureKind.imageDecode, e));
    }
  }

  @override
  Future<Result<RgbTile>> loadSample(String assetKey, int size) async {
    try {
      final data = await _bundle.load(assetKey);
      return Ok(TileCodec.decodeTile(data.buffer.asUint8List(), size));
    } catch (e) {
      return Err(Failure(FailureKind.imageDecode, e));
    }
  }

  @override
  Future<List<String>> sampleKeys() async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    return manifest
        .listAssets()
        .where((k) => k.startsWith(samplePrefix))
        .toList()
      ..sort();
  }
}
