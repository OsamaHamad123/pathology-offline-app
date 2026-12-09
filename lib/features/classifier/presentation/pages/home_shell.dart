import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/image_usecases.dart';
import '../cubit/classify_cubit.dart';
import '../cubit/history_cubit.dart';
import '../widgets/formatters.dart';
import 'about_page.dart';
import 'atlas_page.dart';
import 'classify_page.dart';
import 'history_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.samples, required this.demo});
  final LoadSampleTile samples;
  final LoadDemoMosaic demo;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocListener<ClassifyCubit, ClassifyState>(
      // Every finished classification was saved: refresh the history tab.
      listenWhen: (_, s) => s is ClassifyDone,
      listener: (context, _) => context.read<HistoryCubit>().load(),
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            ClassifyPage(samples: widget.samples, demo: widget.demo),
            const HistoryPage(),
            const AtlasPage(),
            const AboutPage(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.biotech_outlined),
              selectedIcon: const Icon(Icons.biotech),
              label: l.navClassify,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_outlined),
              selectedIcon: const Icon(Icons.history),
              label: l.navHistory,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book),
              label: l.navAtlas,
            ),
            NavigationDestination(
              icon: const Icon(Icons.info_outline),
              selectedIcon: const Icon(Icons.info),
              label: l.navAbout,
            ),
          ],
        ),
      ),
    );
  }
}
