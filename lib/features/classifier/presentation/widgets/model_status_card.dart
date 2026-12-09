import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/design/design.dart';
import '../cubit/model_cubit.dart';
import 'formatters.dart';

/// The header of the home screen: the app's large title, then the state of
/// the model as pills (offline, model, runtime, ready). Flat, on the canvas.
class ModelStatusCard extends StatelessWidget {
  const ModelStatusCard({super.key});

  static const brandMark = 'assets/brand/mark.png';

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Image.asset(brandMark, width: 36, height: 36),
              ),
            ),
            const SizedBox(width: AppSpace.x3),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(l.appTitle, style: tt.headlineMedium),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.x1),
        Text(
          l.homeTagline,
          style: tt.bodyMedium?.copyWith(color: t.textSecondary),
        ),
        const SizedBox(height: AppSpace.x3),
        BlocBuilder<ModelCubit, ModelState>(
          builder: (context, state) => switch (state) {
            ModelLoading() => StatusPill(
              label: l.modelLoading,
              tone: PillTone.uncertain,
              icon: Icons.hourglass_top_rounded,
            ),
            ModelFailed() => Row(
              children: [
                Expanded(
                  child: StatusNote(
                    title: l.modelError,
                    verdict: Verdict.warning,
                  ),
                ),
                const SizedBox(width: AppSpace.x2),
                TertiaryButton(
                  label: l.retry,
                  onPressed: () => context.read<ModelCubit>().load(),
                ),
              ],
            ),
            ModelReady(:final info) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpace.x2,
                  runSpacing: AppSpace.x2,
                  children: [
                    StatusPill(
                      label: l.offline,
                      tone: PillTone.neutral,
                      icon: Icons.wifi_off_rounded,
                    ),
                    StatusPill(label: info.name, tone: PillTone.neutral),
                    StatusPill(
                      label: ltr('${info.variant.name} · v${info.version}'),
                      tone: PillTone.neutral,
                    ),
                    if (info.trained)
                      StatusPill(label: l.modelReady, tone: PillTone.confident),
                  ],
                ),
                if (!info.trained) ...[
                  const SizedBox(height: AppSpace.x3),
                  KeyedSubtree(
                    key: const Key('untrained-warning'),
                    child: StatusNote(
                      title: l.untrainedWarning,
                      verdict: Verdict.warning,
                    ),
                  ),
                ],
              ],
            ),
          },
        ),
      ],
    );
  }
}
