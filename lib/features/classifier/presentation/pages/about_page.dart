import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../settings/domain/app_settings.dart';
import '../../../settings/presentation/settings_cubit.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/entities/model_variant.dart';
import '../cubit/model_cubit.dart';
import '../../../../app/design/design.dart';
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
          final t = AppTokens.of(context);
          final tt = Theme.of(context).textTheme;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.x2,
              AppSpace.gutter,
              AppSpace.x8,
            ),
            children: [
              SectionCard(
                title: l.aboutWhatTitle,
                child: Text(
                  l.aboutWhatBody,
                  style: tt.bodyMedium?.copyWith(color: t.textSecondary),
                ),
              ),
              const SizedBox(height: AppSpace.stack),
              SectionCard.list(
                children: [
                  ListRow(
                    key: const Key('open-how-it-works'),
                    leading: ListRow.icon(context, Icons.route_outlined),
                    title: l.howTitle,
                    subtitle: l.howSubtitle,
                    chevron: true,
                    onTap: () => HowItWorksPage.open(context),
                  ),
                  ListRow(
                    key: const Key('open-model-card'),
                    leading: ListRow.icon(context, Icons.fact_check_outlined),
                    title: l.cardTitle,
                    subtitle: l.cardSubtitle,
                    chevron: true,
                    onTap: () => ModelCardPage.open(context),
                  ),
                  if (info != null)
                    ListRow(
                      key: const Key('about-benchmark'),
                      leading: ListRow.icon(context, Icons.speed_rounded),
                      title: l.aboutBenchmark,
                      subtitle: l.aboutBenchmarkSubtitle,
                      chevron: true,
                      onTap: () => BenchmarkPage.open(context, info),
                    ),
                ],
              ),
              _Section(
                title: l.aboutSettings,
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (info != null) ...[
                        _VariantSection(info: info),
                        const SizedBox(height: AppSpace.x5),
                      ],
                      const _LanguageSection(),
                    ],
                  ),
                ),
              ),
              if (info != null) _ModelSection(info: info),
              _Section(
                title: l.aboutDataTitle,
                child: SectionCard(
                  child: Text(
                    l.aboutDataBody,
                    style: tt.bodyMedium?.copyWith(color: t.textSecondary),
                  ),
                ),
              ),
              _Section(
                title: l.aboutLimitsTitle,
                child: SectionCard(
                  child: Column(
                    children: [
                      for (final item in [
                        l.aboutLimit1,
                        l.aboutLimit2,
                        l.aboutLimit3,
                        l.aboutLimit4,
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpace.x1,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Icon(
                                  Icons.circle,
                                  size: 5,
                                  color: t.textMuted,
                                ),
                              ),
                              const SizedBox(width: AppSpace.x3),
                              Expanded(child: Text(item, style: tt.bodyMedium)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.sectionGap),
              const DisclaimerBanner(expanded: true),
              const SizedBox(height: AppSpace.stack),
              SectionCard.list(
                children: [
                  ListRow(
                    leading: ListRow.icon(context, Icons.description_outlined),
                    title: l.aboutLicences,
                    chevron: true,
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: l.appTitle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.x4),
              Center(
                child: Text(
                  l.aboutAuthor,
                  textAlign: TextAlign.center,
                  style: tt.bodySmall?.copyWith(color: t.textMuted),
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [SectionHeader(title), child],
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
      child: SectionCard(
        child: Padding(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (k, v) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 128,
                        child: Text(
                          k,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: AppTokens.of(context).textSecondary,
                              ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.x3),
                      Expanded(
                        child: Text(
                          v,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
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
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.aboutVariantTitle, style: tt.labelLarge),
        const SizedBox(height: AppSpace.x1),
        Text(
          l.aboutVariantBody,
          style: tt.bodySmall?.copyWith(color: AppTokens.of(context).textMuted),
        ),
        const SizedBox(height: AppSpace.x2),
        SegmentedButton<ModelVariant>(
          direction: segmentAxis(context),
          style: segmentStyle(context),
          // Fills the card: equal segments edge to edge (side by side only;
          // stacked segments cannot be stretched).
          expandedInsets: segmentAxis(context) == Axis.horizontal
              ? EdgeInsets.zero
              : null,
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
    );
  }
}

class _LanguageSection extends StatelessWidget {
  const _LanguageSection();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final settings = context.watch<SettingsCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.aboutLanguage, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          direction: segmentAxis(context),
          style: segmentStyle(context),
          // Fills the card: equal segments edge to edge (side by side only;
          // stacked segments cannot be stretched).
          expandedInsets: segmentAxis(context) == Axis.horizontal
              ? EdgeInsets.zero
              : null,
          segments: [
            ButtonSegment(value: 'system', label: Text(l.languageSystem)),
            const ButtonSegment(value: 'en', label: Text('English')),
            const ButtonSegment(value: 'ar', label: Text('العربية')),
          ],
          selected: {settings.languageCode ?? 'system'},
          onSelectionChanged: (s) => context.read<SettingsCubit>().setLanguage(
            s.first == 'system' ? null : s.first,
          ),
        ),
        const SizedBox(height: 16),
        Text(l.aboutTheme, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<AppThemeMode>(
          direction: segmentAxis(context),
          style: segmentStyle(context),
          // Fills the card: equal segments edge to edge (side by side only;
          // stacked segments cannot be stretched).
          expandedInsets: segmentAxis(context) == Axis.horizontal
              ? EdgeInsets.zero
              : null,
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
    );
  }
}
