import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result.dart';
import '../../domain/entities/crop_region.dart';
import '../../domain/repositories/image_repository.dart';
import '../../domain/usecases/image_usecases.dart';
import '../cubit/classify_cubit.dart';
import '../cubit/model_cubit.dart';
import '../widgets/class_colors.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/formatters.dart';
import '../widgets/model_status_card.dart';
import 'crop_page.dart';
import 'live_page.dart';
import 'not_tissue_page.dart';
import 'result_page.dart';
import 'tissue_map_page.dart';

class ClassifyPage extends StatelessWidget {
  const ClassifyPage({super.key, required this.samples, required this.demo});

  final LoadSampleTile samples;
  final LoadDemoMosaic demo;

  static const demoThumbnail = 'assets/demo/mosaic_6x6.png';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocListener<ClassifyCubit, ClassifyState>(
      listener: _onState,
      child: Scaffold(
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
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        children: [
                          const ModelStatusCard(),
                          const SizedBox(height: 12),
                          const DisclaimerBanner(),
                          _SectionTitle(l.analyseTitle, subtitle: l.pickHint),
                          // Equal heights even when one caption wraps
                          // to more lines (large text, Arabic).
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _SourceButton(
                                    key: const Key('pick-camera'),
                                    icon: Icons.photo_camera_outlined,
                                    label: l.fromCamera,
                                    caption: l.cameraCaption,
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
                                    caption: l.galleryCaption,
                                    onTap: enabled
                                        ? () => context
                                              .read<ClassifyCubit>()
                                              .pick(ImageOrigin.gallery)
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _LiveCard(
                            onTap: enabled ? () => _openLive(context) : null,
                          ),
                          const SizedBox(height: 12),
                          _DemoMapCard(
                            onTap: enabled ? () => _openDemo(context) : null,
                          ),
                          _SectionTitle(
                            l.samplesTitle,
                            subtitle: l.samplesSubtitle,
                          ),
                          _SampleStrip(samples: samples, enabled: enabled),
                        ],
                      ),
                      if (busy) const _BusyOverlay(),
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

  Future<void> _openLive(BuildContext context) async {
    final model = context.read<ModelCubit>().state;
    if (model is! ModelReady) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LivePage(model: model.info)),
    );
  }

  Future<void> _openDemo(BuildContext context) async {
    final model = context.read<ModelCubit>().state;
    if (model is! ModelReady) return;
    final r = await demo();
    if (!context.mounted) return;
    switch (r) {
      case Ok(value: final m):
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TissueMapPage(
              image: m.image,
              region: const CropRegion(left: 0, top: 0, width: 1, height: 1),
              grid: m.grid,
              model: model.info,
              groundTruth: m.labels,
            ),
          ),
        );
      case Err():
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.errorImage)));
    }
  }

  Future<void> _onState(BuildContext context, ClassifyState state) async {
    final cubit = context.read<ClassifyCubit>();
    final model = context.read<ModelCubit>().state;
    if (model is! ModelReady) return;
    switch (state) {
      case ClassifyAwaitingCrop(:final image, :final origin):
        final choice = await Navigator.of(context).push<CropChoice>(
          MaterialPageRoute(
            builder: (_) =>
                CropPage(image: image, tileSize: model.info.inputSize),
          ),
        );
        if (choice == null) return cubit.reset();
        if (choice.isMap) {
          cubit.reset();
          if (!context.mounted) return;
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TissueMapPage(
                image: image,
                region: choice.region,
                grid: choice.grid,
                model: model.info,
              ),
            ),
          );
          return;
        }
        await cubit.classifyRegion(image, choice.region, origin, model.info);
      case ClassifyDone(:final entry):
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                ResultPage(entry: entry, classes: model.info.classes),
          ),
        );
        cubit.reset();
      case ClassifyRefused(:final tile, :final decision):
        // Not an H&E tissue image: no class, nothing saved. A warning can
        // still be overridden for research.
        final anyway = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => NotTissuePage(tile: tile, decision: decision),
          ),
        );
        if (anyway ?? false) {
          await cubit.classifyAnyway();
        } else {
          cubit.reset();
        }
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: tt.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({
    super.key,
    required this.icon,
    required this.label,
    required this.caption,
    this.onTap,
  });
  final IconData icon;
  final String label, caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.5 : 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: cs.onPrimaryContainer),
                ),
                const SizedBox(height: 14),
                Text(
                  label,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Entry to live mode, next to the camera and gallery buttons.
class _LiveCard extends StatelessWidget {
  const _LiveCard({this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('open-live'),
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.5 : 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.center_focus_strong_outlined,
                    color: cs.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.liveTitle,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l.liveCaption,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoMapCard extends StatelessWidget {
  const _DemoMapCard({this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('open-demo-map'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox.square(
                  dimension: 72,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        ClassifyPage.demoThumbnail,
                        fit: BoxFit.cover,
                      ),
                      CustomPaint(painter: _MiniMapPainter()),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            l.demoMapTitle,
                            style: tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cs.tertiaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            l.newBadge,
                            style: tt.labelSmall?.copyWith(
                              color: cs.onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.demoMapBody,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// A hint of the map overlay on the demo thumbnail.
class _MiniMapPainter extends CustomPainter {
  static const _pattern = [
    'adipose', 'smooth muscle', 'normal mucosa', //
    'stroma', 'tumour epithelium', 'lymphocytes',
    'mucus', 'debris', 'background',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / 3;
    for (var i = 0; i < 9; i++) {
      canvas.drawRect(
        Rect.fromLTWH((i % 3) * c, (i ~/ 3) * c, c, c),
        Paint()..color = classColor(_pattern[i]).withValues(alpha: 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(_MiniMapPainter old) => false;
}

class _SampleStrip extends StatefulWidget {
  const _SampleStrip({required this.samples, required this.enabled});
  final LoadSampleTile samples;
  final bool enabled;

  @override
  State<_SampleStrip> createState() => _SampleStripState();
}

class _SampleStripState extends State<_SampleStrip> {
  late final Future<List<String>> _keys = widget.samples.keys();

  @override
  Widget build(BuildContext context) {
    // Tile, gap, and one label line that grows with the text size (a fixed
    // height overflowed at 200% text).
    final label = MediaQuery.textScalerOf(context)
        .scale(Theme.of(context).textTheme.labelSmall?.fontSize ?? 11);
    return SizedBox(
      height: 92 + 6 + label * 1.6 + 4,
      child: FutureBuilder<List<String>>(
        future: _keys,
        builder: (context, snap) {
          final keys = snap.data ?? const [];
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: keys.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _SampleTile(
              assetKey: keys[i],
              onTap: widget.enabled
                  ? () {
                      final m = context.read<ModelCubit>().state;
                      if (m is ModelReady) {
                        context.read<ClassifyCubit>().classifySample(
                          keys[i],
                          m.info,
                        );
                      }
                    }
                  : null,
            ),
          );
        },
      ),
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
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: className(context, label),
      excludeSemantics: true,
      child: SizedBox(
        width: 92,
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox.square(
                dimension: 92,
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
                      child: InkWell(
                        key: Key('sample-$assetKey'),
                        onTap: onTap,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: classColor(label),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    className(context, label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelSmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BusyOverlay extends StatelessWidget {
  const _BusyOverlay();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: ColoredBox(
          color: cs.surface.withValues(alpha: 0.5),
          child: Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 22,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 14),
                    Text(context.l10n.working),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
