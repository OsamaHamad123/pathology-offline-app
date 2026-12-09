import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/design/design.dart';
import '../../classifier/presentation/widgets/formatters.dart';
import '../../classifier/presentation/widgets/model_status_card.dart';
import 'settings_cubit.dart';

/// Shown once: what the app does, that it abstains, and that it is not a
/// diagnostic tool. The user must acknowledge the last point to continue.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pages = PageController();
  int _index = 0;
  bool _accepted = false;

  static const _count = 3;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final last = _index == _count - 1;
    final slides = [
      _Slide(
        visual: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Image.asset(ModelStatusCard.brandMark, width: 96),
        ),
        title: l.onboarding1Title,
        body: l.onboarding1Body,
      ),
      _Slide(
        visual: _IconBadge(Icons.help_outline_rounded, t.uncertain),
        title: l.onboarding2Title,
        body: l.onboarding2Body,
      ),
      _Slide(
        visual: _IconBadge(Icons.science_outlined, t.hematoxylin),
        title: l.onboarding3Title,
        body: l.disclaimerLong,
        footer: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: t.hairlineStrong),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: CheckboxListTile(
            key: const Key('onboarding-accept'),
            value: _accepted,
            onChanged: (v) => setState(() => _accepted = v ?? false),
            title: Text(l.onboardingAccept, style: tt.bodyMedium),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: const EdgeInsetsDirectional.only(
              start: AppSpace.x1,
              end: AppSpace.x3,
            ),
          ),
        ),
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.x6,
                AppSpace.x3,
                AppSpace.x6,
                0,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  ltr('${_index + 1} / $_count'),
                  semanticsLabel: l.onboardingStepOf(_index + 1, _count),
                  style: AppType.monoCaption.copyWith(color: t.textMuted),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _index = i),
                children: slides,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.x6,
                AppSpace.x2,
                AppSpace.x6,
                AppSpace.x5,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExcludeSemantics(
                    child: Row(
                      children: [
                        for (var i = 0; i < _count; i++) ...[
                          if (i > 0) const SizedBox(width: AppSpace.x2),
                          Expanded(
                            child: AnimatedContainer(
                              duration: AppMotion.d(context, AppMotion.base),
                              height: 3,
                              decoration: BoxDecoration(
                                color: i <= _index ? t.ink : t.hairline,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.x4),
                  PrimaryButton(
                    buttonKey: const Key('onboarding-next'),
                    label: last ? l.onboardingStart : l.onboardingNext,
                    onPressed: last && !_accepted
                        ? null
                        : () => last
                              ? context
                                    .read<SettingsCubit>()
                                    .completeOnboarding()
                              : _pages.nextPage(
                                  duration: AppMotion.d(
                                    context,
                                    AppMotion.slow,
                                  ),
                                  curve: AppMotion.emphasized,
                                ),
                  ),
                  const SizedBox(height: AppSpace.x2),
                  // Always takes its space, so the button never moves
                  // between slides or when the box is ticked.
                  Visibility(
                    visible: last && !_accepted,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: Text(
                      l.onboardingTick,
                      textAlign: TextAlign.center,
                      style: tt.bodySmall?.copyWith(color: t.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({
    required this.visual,
    required this.title,
    required this.body,
    this.footer,
  });
  final Widget visual;
  final String title, body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = AppTokens.of(context);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.x6),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          // Top-aligned at the same height on every slide, so the visual
          // and title do not jump as the user swipes.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: c.maxHeight * 0.14),
              ExcludeSemantics(child: visual),
              const SizedBox(height: AppSpace.x8),
              Semantics(
                header: true,
                child: Text(title, style: tt.headlineMedium),
              ),
              const SizedBox(height: AppSpace.x3),
              Text(body, style: tt.bodyLarge?.copyWith(color: t.textSecondary)),
              if (footer != null) ...[
                const SizedBox(height: AppSpace.x5),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge(this.icon, this.color);
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        border: Border.all(color: AppTokens.of(context).hairlineStrong),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 44, color: color),
    );
  }
}
