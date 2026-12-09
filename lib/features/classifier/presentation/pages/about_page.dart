import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../settings/domain/app_settings.dart';
import '../../../settings/presentation/settings_cubit.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/model_variant.dart';
import '../cubit/model_cubit.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/formatters.dart';
import 'benchmark_page.dart';
import 'how_it_works_page.dart';
import 'model_card_page.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.aboutTitle)),
      body: BlocBuilder<ModelCubit, ModelState>(
        builder: (context, state) {
          final info = state is ModelReady ? state.info : null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              const DisclaimerBanner(expanded: true),
              _Section(title: l.aboutWhatTitle, child: Text(l.aboutWhatBody)),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      key: const Key('open-how-it-works'),
                      leading: const Icon(Icons.route_outlined),
                      title: Text(l.howTitle),
                      subtitle: Text(l.howSubtitle),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => HowItWorksPage.open(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      key: const Key('open-model-card'),
                      leading: const Icon(Icons.fact_check_outlined),
                      title: Text(l.cardTitle),
                      subtitle: Text(l.cardSubtitle),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => ModelCardPage.open(context),
                    ),
                  ],
                ),
              ),
              if (info != null) _ModelSection(info: info),
              if (info != null) _VariantSection(info: info),
              if (info != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ListTile(
                    key: const Key('about-benchmark'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.speed_rounded),
                    title: Text(l.aboutBenchmark),
                    subtitle: Text(l.aboutBenchmarkSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => BenchmarkPage.open(context, info),
                  ),
                ),
              _Section(title: l.aboutDataTitle, child: Text(l.aboutDataBody)),
              _Section(
                title: l.aboutLimitsTitle,
                child: Column(
                  children: [
                    for (final t in [
                      l.aboutLimit1,
                      l.aboutLimit2,
                      l.aboutLimit3,
                      l.aboutLimit4,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 7),
                              child: Icon(Icons.circle, size: 6),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(t)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const _LanguageSection(),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(l.aboutLicences),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: l.appTitle,
                ),
              ),
              Center(
                child: Text(
                  l.aboutAuthor,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _ModelSection extends StatelessWidget {
  const _ModelSection({required this.info});
  final ModelInfo info;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final threshold = formatPercent(context, info.abstainThreshold);
    final rows = <(String, String)>[
      (l.aboutArchitecture, l.aboutArchitectureValue),
      (
        l.aboutParameters,
        NumberFormat.decimalPattern(locale).format(info.parameters),
      ),
      (l.aboutInput, l.aboutInputValue(info.inputSize)),
      (l.aboutPreprocessing, ltr('x = rgb / 255 − 0.5')),
      (
        l.aboutThreshold,
        info.thresholdCalibrated
            ? threshold
            : l.aboutThresholdPlaceholder(threshold),
      ),
      if (info.temperature != 1)
        (
          l.aboutTemperature,
          ltr(
            'T = ${NumberFormat.decimalPattern(locale).format(info.temperature)}',
          ),
        ),
      if (info.trained && info.testCoverage != null && info.testRisk != null)
        (
          l.aboutTestSelective,
          l.aboutTestSelectiveValue(
            formatPercent(context, info.testCoverage!),
            formatPercent(context, info.testRisk!),
          ),
        ),
      (l.aboutSource, ltr('${info.sourceCheckpoint} · v${info.version}')),
    ];
    return _Section(
      title: l.aboutModelTitle,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              for (final (k, v) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 120,
                        child: Text(
                          k,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                      Expanded(child: Text(v)),
                    ],
                  ),
                ),
              if (info.thresholdCalibrated)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 6),
                  child: Text(
                    l.aboutThresholdNote,
                    key: const Key('threshold-note'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VariantSection extends StatelessWidget {
  const _VariantSection({required this.info});
  final ModelInfo info;

  String _size(int? bytes) =>
      bytes == null ? '' : ' · ${(bytes / 1024).toStringAsFixed(0)} KB';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _Section(
      title: l.aboutVariantTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.aboutVariantBody),
          const SizedBox(height: 12),
          SegmentedButton<ModelVariant>(
            direction: segmentAxis(context),
            style: segmentStyle(context),
            segments: [
              for (final v in ModelVariant.values)
                if (info.variantBytes.containsKey(v))
                  ButtonSegment(
                    value: v,
                    label: Text(ltr('${v.name}${_size(info.variantBytes[v])}')),
                  ),
            ],
            selected: {info.variant},
            onSelectionChanged: (s) =>
                context.read<ModelCubit>().load(variant: s.first),
          ),
        ],
      ),
    );
  }
}

class _LanguageSection extends StatelessWidget {
  const _LanguageSection();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final settings = context.watch<SettingsCubit>().state;
    return _Section(
      title: l.aboutAppearance,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.aboutLanguage, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            direction: segmentAxis(context),
            style: segmentStyle(context),
            segments: [
              ButtonSegment(value: 'system', label: Text(l.languageSystem)),
              const ButtonSegment(value: 'en', label: Text('English')),
              const ButtonSegment(value: 'ar', label: Text('العربية')),
            ],
            selected: {settings.languageCode ?? 'system'},
            onSelectionChanged: (s) => context
                .read<SettingsCubit>()
                .setLanguage(s.first == 'system' ? null : s.first),
          ),
          const SizedBox(height: 16),
          Text(l.aboutTheme, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<AppThemeMode>(
            direction: segmentAxis(context),
            style: segmentStyle(context),
            key: const Key('theme-toggle'),
            segments: [
              ButtonSegment(
                value: AppThemeMode.system,
                label: Text(l.themeSystem),
                icon: const Icon(Icons.brightness_auto_outlined),
              ),
              ButtonSegment(
                value: AppThemeMode.light,
                label: Text(l.themeLight),
                icon: const Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: AppThemeMode.dark,
                label: Text(l.themeDark),
                icon: const Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (s) =>
                context.read<SettingsCubit>().setTheme(s.first),
          ),
        ],
      ),
    );
  }
}
