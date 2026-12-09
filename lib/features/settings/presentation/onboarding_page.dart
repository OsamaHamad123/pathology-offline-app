import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
    final cs = Theme.of(context).colorScheme;
    final last = _index == _count - 1;
    final slides = [
      _Slide(
        visual: Image.asset(ModelStatusCard.brandMark, width: 120),
        title: l.onboarding1Title,
        body: l.onboarding1Body,
      ),
      _Slide(
        visual: _IconBadge(Icons.help_outline_rounded, cs.tertiary),
        title: l.onboarding2Title,
        body: l.onboarding2Body,
      ),
      _Slide(
        visual: _IconBadge(Icons.science_outlined, cs.error),
        title: l.onboarding3Title,
        body: l.disclaimerLong,
        footer: CheckboxListTile(
          key: const Key('onboarding-accept'),
          value: _accepted,
          onChanged: (v) => setState(() => _accepted = v ?? false),
          title: Text(l.onboardingAccept),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _index = i),
                children: slides,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Row(
                children: [
                  for (var i = 0; i < _count; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsetsDirectional.only(end: 6),
                      width: i == _index ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? cs.primary : cs.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  const Spacer(),
                  FilledButton(
                    key: const Key('onboarding-next'),
                    onPressed: last && !_accepted
                        ? null
                        : () => last
                              ? context
                                    .read<SettingsCubit>()
                                    .completeOnboarding()
                              : _pages.nextPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOutCubic,
                                ),
                    child: Text(last ? l.onboardingStart : l.onboardingNext),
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
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: visual),
              const SizedBox(height: 36),
              Text(
                title,
                style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(body, style: tt.bodyLarge),
              if (footer != null) ...[const SizedBox(height: 16), footer!],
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
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 56, color: color),
    );
  }
}
