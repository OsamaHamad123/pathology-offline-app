import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/model_cubit.dart';
import 'formatters.dart';

/// The header of the home screen: app identity plus the state of the model
/// (loading, failed, or ready with its version, runtime and offline status).
class ModelStatusCard extends StatelessWidget {
  const ModelStatusCard({super.key});

  static const brandMark = 'assets/brand/mark.png';

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    const onHero = Colors.white;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFF4A2F7A), Color(0xFF7B3B8C), Color(0xFFB0487F)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A2F7A).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Image.asset(brandMark),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.appTitle,
                      style: tt.titleLarge?.copyWith(
                        color: onHero,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l.homeTagline,
                      style: tt.bodyMedium?.copyWith(
                        color: onHero.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          BlocBuilder<ModelCubit, ModelState>(
            builder: (context, state) => switch (state) {
              ModelLoading() => Row(
                children: [
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: onHero,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    l.modelLoading,
                    style: tt.bodyMedium?.copyWith(color: onHero),
                  ),
                ],
              ),
              ModelFailed() => Row(
                children: [
                  const Icon(Icons.error_outline, color: onHero),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.modelError,
                      style: tt.bodyMedium?.copyWith(color: onHero),
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () => context.read<ModelCubit>().load(),
                    child: Text(l.retry),
                  ),
                ],
              ),
              ModelReady(:final info) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _Pill(icon: Icons.wifi_off_rounded, text: l.offline),
                      _Pill(icon: Icons.memory_rounded, text: info.name),
                      _Pill(
                        icon: Icons.speed_rounded,
                        text: ltr('${info.variant.name} · v${info.version}'),
                      ),
                    ],
                  ),
                  if (!info.trained) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: Color(0xFFFFD08A),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l.untrainedWarning,
                              key: const Key('untrained-warning'),
                              style: tt.bodySmall?.copyWith(
                                color: const Color(0xFFFFE2B8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
