import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/design/design.dart';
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
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.gutter,
                          AppSpace.x4,
                          AppSpace.gutter,
                          AppSpace.x8,
                        ),
                        children: [
                          const ModelStatusCard(),
                          const SizedBox(height: AppSpace.x4),
                          const DisclaimerBanner(),
                          SectionHeader(l.analyseTitle, subtitle: l.pickHint),
                          PrimaryButton(
                            buttonKey: const Key('pick-camera'),
                            icon: Icons.photo_camera_outlined,
                            label: l.takePhoto,
                            onPressed: enabled
                                ? () => context.read<ClassifyCubit>().pick(
                                    ImageOrigin.camera,
                                  )
                                : null,
                          ),
                          const SizedBox(height: AppSpace.x2),
                          SecondaryButton(
                            buttonKey: const Key('pick-gallery'),
                            icon: Icons.photo_library_outlined,
                            label: l.chooseFromGallery,
                            onPressed: enabled
                                ? () => context.read<ClassifyCubit>().pick(
                                    ImageOrigin.gallery,
                                  )
                                : null,
                          ),
                          const SizedBox(height: AppSpace.x6),
                          SectionCard.list(
                            children: [
                              ListRow(
                                key: const Key('open-live'),
                                leading: ListRow.icon(
                                  context,
                                  Icons.center_focus_strong_outlined,
                                ),
                                title: l.liveTitle,
                                subtitle: l.liveCaption,
                                trailing: StatusPill(
                                  label: l.betaBadge,
                                  tone: PillTone.neutral,
                                ),
                                chevron: true,
                                disabled: !enabled,
                                onTap: () => _openLive(context),
                              ),
                              ListRow(
                                key: const Key('open-demo-map'),
                                leading: const _DemoThumb(),
                                title: l.demoMapTitle,
                                subtitle: l.demoMapBody,
                                chevron: true,
                                disabled: !enabled,
                                onTap: () => _openDemo(context),
                              ),
                            ],
                          ),
                          SectionHeader(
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

/// The demo mosaic with a hint of the map overlay, in a ListRow's slot.
class _DemoThumb extends StatelessWidget {
  const _DemoThumb();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.sm),
    child: SizedBox.square(
      dimension: 40,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(ClassifyPage.demoThumbnail, fit: BoxFit.cover),
          CustomPaint(painter: _MiniMapPainter()),
        ],
      ),
    ),
  );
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
      height: 96 + AppSpace.x2 + label * 1.6 + 4,
      child: FutureBuilder<List<String>>(
        future: _keys,
        builder: (context, snap) {
          final keys = snap.data ?? const [];
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: keys.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpace.x3),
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
        width: 96,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: SizedBox.square(
                dimension: 96,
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
            const SizedBox(height: AppSpace.x2),
            Row(
              children: [
                ClassSwatch(color: classColor(label), size: 8),
                const SizedBox(width: AppSpace.x1 + 2),
                Flexible(
                  child: Text(
                    className(context, label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelSmall?.copyWith(
                      color: AppTokens.of(context).textSecondary,
                    ),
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

/// While a tile is classified: the page dims and a thin progress line runs
/// along the top; the status is announced.
class _BusyOverlay extends StatelessWidget {
  const _BusyOverlay();

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Positioned.fill(
      child: ColoredBox(
        color: t.canvas.withValues(alpha: 0.6),
        child: Column(
          children: [
            const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: Center(
                child: Semantics(
                  liveRegion: true,
                  child: StatusPill(
                    label: context.l10n.working,
                    tone: PillTone.neutral,
                    icon: Icons.memory_rounded,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
