/// The two exported graphs of the same network.
enum ModelVariant {
  /// Float32 weights and activations: the reference.
  fp32,

  /// Static int8 quantisation (QDQ): smaller and faster, tiny numeric drift.
  int8;

  static ModelVariant parse(String s) =>
      values.firstWhere((v) => v.name == s, orElse: () => fp32);
}
