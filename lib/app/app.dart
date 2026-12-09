import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';

import '../features/classifier/presentation/cubit/atlas_cubit.dart';
import '../features/classifier/presentation/cubit/saved_maps_cubit.dart';
import '../features/classifier/presentation/cubit/classify_cubit.dart';
import '../features/classifier/presentation/cubit/history_cubit.dart';
import '../features/classifier/presentation/cubit/model_cubit.dart';
import '../features/classifier/presentation/pages/home_shell.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/presentation/onboarding_page.dart';
import '../features/settings/presentation/settings_cubit.dart';
import '../l10n/app_localizations.dart';
import 'di.dart';
import 'theme.dart';

/// Percentages and timings are shown with Western digits in both languages;
/// without this, Arabic dates switch to Arabic-Indic digits, so one line
/// (e.g. "51.3% · Sample · 9 Dec 10:42") mixed two digit systems.
void configureFormatting() =>
    DateFormat.useNativeDigitsByDefaultFor('ar', false);

class PathologyApp extends StatelessWidget {
  const PathologyApp({super.key, this.initialSettings = const AppSettings()});

  final AppSettings initialSettings;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Not lazy: the model loads while the introduction is on screen.
        BlocProvider(lazy: false, create: (_) => ModelCubit(sl())..load()),
        BlocProvider(
          create: (_) => HistoryCubit(
            getHistory: sl(),
            saveToHistory: sl(),
            deleteEntry: sl(),
            clearHistory: sl(),
          )..load(),
        ),
        BlocProvider(
          create: (_) => ClassifyCubit(
            pickImage: sl(),
            extractTile: sl(),
            loadSample: sl(),
            classifyTile: sl(),
            saveToHistory: sl(),
            gate: sl(),
          ),
        ),
        BlocProvider(create: (_) => SettingsCubit(sl(), initialSettings)),
        BlocProvider(create: (_) => AtlasCubit(sl())..load()),
        BlocProvider(create: (_) => SavedMapsCubit(sl())..load()),
      ],
      child: BlocBuilder<SettingsCubit, AppSettings>(
        builder: (context, settings) => MaterialApp(
          onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: context.read<SettingsCubit>().themeMode,
          locale: context.read<SettingsCubit>().locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: settings.onboardingDone
                ? HomeShell(samples: sl(), demo: sl())
                : const OnboardingPage(),
          ),
        ),
      ),
    );
  }
}
