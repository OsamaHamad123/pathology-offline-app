import 'package:flutter/material.dart';

/// One fixed colour per tissue class for the map and its legend. Based on the
/// Okabe–Ito palette (distinguishable with the common colour-vision
/// deficiencies) plus grey and brown. Unknown class names get a neutral grey.
Color classColor(String name) => switch (name) {
  'adipose' => const Color(0xFFF0E442),
  'background' => const Color(0xFFB0B0B0),
  'debris' => const Color(0xFF8D6E63),
  'lymphocytes' => const Color(0xFF0072B2),
  'mucus' => const Color(0xFF56B4E9),
  'smooth muscle' => const Color(0xFFCC79A7),
  'normal mucosa' => const Color(0xFF009E73),
  'stroma' => const Color(0xFFE69F00),
  'tumour epithelium' => const Color(0xFFD55E00),
  _ => const Color(0xFF757575),
};
