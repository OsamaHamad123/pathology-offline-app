import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../features/classifier/presentation/cubit/classify_cubit.dart';
import '../features/classifier/presentation/cubit/history_cubit.dart';
import '../features/classifier/presentation/cubit/locale_cubit.dart';
import '../features/classifier/presentation/cubit/model_cubit.dart';
import '../features/classifier/presentation/pages/home_shell.dart';
import '../l10n/app_localizations.dart';
import 'di.dart';
import 'theme.dart';

class PathologyApp extends StatelessWidget {
  const PathologyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ModelCubit(sl())..load()),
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
          ),
        ),
        BlocProvider(create: (_) => LocaleCubit()),
      ],
      child: BlocBuilder<LocaleCubit, Locale?>(
        builder: (context, locale) => MaterialApp(
          onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: HomeShell(samples: sl()),
        ),
      ),
    );
  }
}
