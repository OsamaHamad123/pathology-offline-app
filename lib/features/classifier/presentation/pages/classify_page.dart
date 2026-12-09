import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result.dart';
import '../../domain/entities/crop_region.dart';
import '../../domain/repositories/image_repository.dart';
import '../../domain/usecases/image_usecases.dart';
import '../cubit/classify_cubit.dart';
import '../cubit/model_cubit.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/formatters.dart';
import '../widgets/model_status_card.dart';
import 'crop_page.dart';
import 'result_page.dart';

class ClassifyPage extends StatelessWidget {
  const ClassifyPage({super.key, required this.samples});

  final LoadSampleTile samples;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    return BlocListener<ClassifyCubit, ClassifyState>(
      listener: _onState,
      child: Scaffold(
        appBar: AppBar(title: Text(l.appTitle)),
        body: SafeArea(
          child: BlocBuilder<ModelCubit, ModelState>(
            builder: (context, modelState) {
              final ready = modelState is ModelReady;
              return BlocBuilder<ClassifyCubit, ClassifyState>(
                builder: (context, state) {
                  final busy = state is ClassifyBusy;
                  final enabled = ready && !busy;
                  return Stack(
                    children: [
                      ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: [
                          const ModelStatusCard(),
                          const SizedBox(height: 12),
                          const DisclaimerBanner(),
                          const SizedBox(height: 20),
                          Text(l.pickHint, style: tt.bodyMedium),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _SourceButton(
                                  key: const Key('pick-camera'),
                                  icon: Icons.photo_camera_outlined,
                                  label: l.fromCamera,
                                  onTap: enabled
                                      ? () => context
                                            .read<ClassifyCubit>()
                                            .pick(ImageOrigin.camera)
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _SourceButton(
                                  key: const Key('pick-gallery'),
                                  icon: Icons.photo_library_outlined,
                                  label: l.fromGallery,
                                  onTap: enabled
                                      ? () => context
                                            .read<ClassifyCubit>()
                                            .pick(ImageOrigin.gallery)
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Text(l.samplesTitle, style: tt.titleMedium),
                          Text(
                            l.samplesSubtitle,
                            style: tt.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _SampleGrid(samples: samples, enabled: enabled),
                        ],
                      ),
                      if (busy)
                        Positioned.fill(
                          child: ColoredBox(
                            color: Theme.of(context).colorScheme.surface
                                .withValues(alpha: 0.6),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CircularProgressIndicator(),
                                  const SizedBox(height: 12),
                                  Text(l.working),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _onState(BuildContext context, ClassifyState state) async {
    final cubit = context.read<ClassifyCubit>();
    final model = context.read<ModelCubit>().state;
    if (model is! ModelReady) return;
    switch (state) {
      case ClassifyAwaitingCrop(:final image, :final origin):
        final region = await Navigator.of(context).push<CropRegion>(
          MaterialPageRoute(
            builder: (_) =>
                CropPage(image: image, tileSize: model.info.inputSize),
          ),
        );
        if (region == null) return cubit.reset();
        await cubit.classifyRegion(image, region, origin, model.info);
      case ClassifyDone(:final entry):
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                ResultPage(entry: entry, classes: model.info.classes),
          ),
        );
        cubit.reset();
      case ClassifyFailed(:final failure):
        final l = context.l10n;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(switch (failure.kind) {
              FailureKind.imageDecode => l.errorImage,
              FailureKind.storage => l.errorStorage,
              _ => l.errorInference,
            }),
          ),
        );
        cubit.reset();
      case ClassifyIdle() || ClassifyBusy():
        break;
    }
  }
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30),
          const SizedBox(height: 6),
          Text(label),
        ],
      ),
    );
  }
}

class _SampleGrid extends StatefulWidget {
  const _SampleGrid({required this.samples, required this.enabled});
  final LoadSampleTile samples;
  final bool enabled;

  @override
  State<_SampleGrid> createState() => _SampleGridState();
}

class _SampleGridState extends State<_SampleGrid> {
  late final Future<List<String>> _keys = widget.samples.keys();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: _keys,
      builder: (context, snap) {
        final keys = snap.data ?? const [];
        return GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final k in keys)
              _SampleTile(
                assetKey: k,
                onTap: widget.enabled
                    ? () {
                        final m = context.read<ModelCubit>().state;
                        if (m is ModelReady) {
                          context.read<ClassifyCubit>().classifySample(
                            k,
                            m.info,
                          );
                        }
                      }
                    : null,
              ),
          ],
        );
      },
    );
  }
}

class _SampleTile extends StatelessWidget {
  const _SampleTile({required this.assetKey, this.onTap});
  final String assetKey;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // File names look like "smooth_muscle_1234.png": the true label.
    final label = assetKey
        .split('/')
        .last
        .replaceAll(RegExp(r'_\d+\.png$'), '')
        .replaceAll('_', ' ');
    return Semantics(
      button: true,
      label: className(context, label),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              assetKey,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(key: Key('sample-$assetKey'), onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}
