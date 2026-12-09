import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/model_cubit.dart';
import 'formatters.dart';

class ModelStatusCard extends StatelessWidget {
  const ModelStatusCard({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return BlocBuilder<ModelCubit, ModelState>(
      builder: (context, state) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: switch (state) {
              ModelLoading() => Row(
                children: [
                  const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Text(l.modelLoading),
                ],
              ),
              ModelFailed() => Row(
                children: [
                  Icon(Icons.error_outline, color: cs.error),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l.modelError)),
                  TextButton(
                    onPressed: () => context.read<ModelCubit>().load(),
                    child: Text(l.retry),
                  ),
                ],
              ),
              ModelReady(:final info) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.memory_rounded, color: cs.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(info.name, style: tt.titleMedium),
                            Text(
                              '${l.modelVersion(ltr(info.version))} · ${ltr(info.variant.name)}',
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Chip(
                        avatar: Icon(
                          Icons.wifi_off_rounded,
                          size: 16,
                          color: cs.primary,
                        ),
                        label: Text(l.offline),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  if (!info.trained) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: cs.tertiary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l.untrainedWarning,
                            key: const Key('untrained-warning'),
                            style: tt.bodySmall?.copyWith(color: cs.tertiary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            },
          ),
        );
      },
    );
  }
}
