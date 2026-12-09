import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/model_meta.dart';

/// Reads the model metadata bundled with the app.
class ModelMetaSource {
  ModelMetaSource(
    this._bundle, {
    this.assetKey = 'assets/model/model_meta.json',
  });

  final AssetBundle _bundle;
  final String assetKey;

  Future<ModelMeta> load() async {
    final text = await _bundle.loadString(assetKey, cache: false);
    return ModelMeta.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}
