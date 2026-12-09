import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:path_provider/path_provider.dart';

import '../features/classifier/data/datasources/camera_frame_source.dart';
import '../features/classifier/data/datasources/history_local_source.dart';
import '../features/classifier/data/datasources/inference_engine.dart';
import '../features/classifier/data/datasources/model_meta_source.dart';
import '../features/classifier/data/image/isolate_frame_tile_extractor.dart';
import '../features/classifier/data/preprocessing/scale_shift_preprocessor.dart';
import '../features/classifier/data/repositories/atlas_repository_impl.dart';
import '../features/classifier/data/repositories/classifier_repository_impl.dart';
import '../features/classifier/data/repositories/history_repository_impl.dart';
import '../features/classifier/data/repositories/image_repository_impl.dart';
import '../features/classifier/data/repositories/model_card_repository_impl.dart';
import '../features/classifier/data/repositories/saved_map_repository_impl.dart';
import '../features/classifier/domain/repositories/atlas_repository.dart';
import '../features/classifier/domain/repositories/classifier_repository.dart';
import '../features/classifier/domain/repositories/history_repository.dart';
import '../features/classifier/domain/repositories/image_repository.dart';
import '../features/classifier/domain/repositories/model_card_repository.dart';
import '../features/classifier/domain/repositories/saved_map_repository.dart';
import '../features/classifier/domain/services/frame_tile_extractor.dart';
import '../features/classifier/domain/services/input_gate.dart';
import '../features/classifier/domain/usecases/classify_tile.dart';
import '../features/classifier/domain/usecases/history_usecases.dart';
import '../features/classifier/domain/usecases/image_usecases.dart';
import '../features/classifier/domain/usecases/load_model.dart';
import '../features/classifier/domain/usecases/map_tissue.dart';
import '../features/classifier/presentation/widgets/live_camera.dart';
import '../features/classifier/domain/usecases/trace_pipeline.dart';
import '../features/settings/data/settings_repository_impl.dart';
import '../features/settings/domain/settings_repository.dart';

final sl = GetIt.instance;

/// The composition root: the only place that knows concrete classes.
/// Tests call this with fakes for the platform-facing pieces.
void configureDependencies({
  AssetBundle? bundle,
  InferenceEngine? engine,
  PhotoPicker? picker,
  HistoryRepository? history,
  SettingsRepository? settings,
  SavedMapRepository? savedMaps,
  LiveCamera Function()? liveCamera,
  FrameTileExtractor? frameTileExtractor,
  InputGate? gate,
}) {
  final assets = bundle ?? rootBundle;

  // Data
  sl.registerLazySingleton<ClassifierRepository>(
    () => ClassifierRepositoryImpl(
      ModelMetaSource(assets),
      engine ?? OrtInferenceEngine(),
    ),
  );
  sl.registerLazySingleton<ImageRepository>(
    () => ImageRepositoryImpl(picker ?? ImagePickerPhotoPicker(), assets),
  );
  sl.registerLazySingleton<HistoryRepository>(
    () =>
        history ??
        HistoryRepositoryImpl(
          HistoryLocalSource(getApplicationSupportDirectory),
        ),
  );

  sl.registerLazySingleton<SavedMapRepository>(
    () =>
        savedMaps ??
        SavedMapRepositoryImpl(
          HistoryLocalSource(
            getApplicationSupportDirectory,
            fileName: 'maps.json',
          ),
        ),
  );
  // Live mode: a new camera per visit, released when the page closes.
  sl.registerFactory<LiveCamera>(
    liveCamera ??
        () {
          final camera = CameraFrameSource();
          return LiveCamera(
            source: camera,
            preview: camera.buildPreview,
            previewSize: () => camera.previewSize,
          );
        },
  );
  sl.registerLazySingleton<FrameTileExtractor>(
    () => frameTileExtractor ?? const IsolateFrameTileExtractor(),
  );
  sl.registerLazySingleton<AtlasRepository>(() => AtlasRepositoryImpl(assets));
  sl.registerLazySingleton<ModelCardRepository>(
    () => ModelCardRepositoryImpl(assets),
  );
  sl.registerLazySingleton<SettingsRepository>(
    () => settings ?? SettingsRepositoryImpl(getApplicationSupportDirectory),
  );

  // Domain
  // Refuses non-H&E images before any class is shown (thresholds from
  // tools/calibrate_ood_gate.py).
  sl.registerLazySingleton<InputGate>(() => gate ?? const InputGate());
  sl.registerFactory(() => LoadModel(sl()));
  // Preprocessing comes from the model's own metadata. A stain normaliser
  // would be added here as a TileTransform, without touching anything else.
  sl.registerFactory(
    () => ClassifyTile(
      sl(),
      (info) => ScaleShiftPreprocessor(scale: info.scale, offset: info.offset),
    ),
  );
  sl.registerFactory(() => PickImage(sl()));
  sl.registerFactory(() => ExtractTile(sl()));
  sl.registerFactory(() => LoadSampleTile(sl()));
  sl.registerFactory(() => LoadDemoMosaic(sl()));
  sl.registerFactory(() => MapTissue(sl(), sl(), gate: sl()));
  sl.registerFactory(() => LoadAtlas(sl()));
  sl.registerFactory(() => LoadModelCard(sl()));
  // Same preprocessing as ClassifyTile, for the "How it works" walkthrough.
  sl.registerFactory(
    () => TracePipeline(
      sl(),
      (info) => ScaleShiftPreprocessor(scale: info.scale, offset: info.offset),
    ),
  );
  sl.registerFactory(() => GetHistory(sl()));
  sl.registerFactory(() => SaveToHistory(sl()));
  sl.registerFactory(() => DeleteHistoryEntry(sl()));
  sl.registerFactory(() => ClearHistory(sl()));
}
