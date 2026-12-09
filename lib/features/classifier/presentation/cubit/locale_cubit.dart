import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';

/// null = follow the system language.
class LocaleCubit extends Cubit<Locale?> {
  LocaleCubit() : super(null);
  void set(Locale? locale) => emit(locale);
}
