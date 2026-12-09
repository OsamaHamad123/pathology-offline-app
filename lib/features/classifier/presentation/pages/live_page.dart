import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../app/di.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/services/frame_tile_extractor.dart';
import '../../domain/services/tile_quality.dart';
import '../cubit/classify_cubit.dart';
import '../cubit/live_cubit.dart';
import '../widgets/class_colors.dart';
import '../widgets/confidence_gauge.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/formatters.dart';
import '../widgets/live_camera.dart';

/// Classifies the centre of the camera image continuously. A capture
/// freezes the frame and hands its tile to the normal single-tile flow
/// (ClassifyCubit), which opens the usual result page.
class LivePage extends StatefulWidget {
  const LivePage({super.key, required this.model, this.camera});

  final ModelInfo model;

  /// Defaults to the camera registered in di.dart.
  final LiveCamera? camera;

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> with WidgetsBindingObserver {
  late final LiveCamera _camera = widget.camera ?? sl<LiveCamera>();
  late final LiveCubit _cubit = LiveCubit(
    source: _camera.source,
    extract: sl(),
    classifyTile: sl(),
    model: widget.model,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cubit.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    switch (s) {
      case AppLifecycleState.resumed:
        _cubit.wake();
      case AppLifecycleState.inactive ||
          AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        _cubit.suspend();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cubit.close(); // releases the camera
    super.dispose();
  }

  Future<void> _capture() async {
    final tile = await _cubit.freeze();
    if (tile == null || !mounted) return;
    // The home page listens to ClassifyCubit and opens the result page on
    // top of this one; back from there returns to the frozen frame.
    await context.read<ClassifyCubit>().classifyReadyTile(
      tile,
      'live',
      widget.model,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocListener<LiveCubit, LiveState>(
        listenWhen: (a, b) => a.torchAvailable && !b.torchAvailable,
        listener: (context, _) => ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.liveNoTorch))),
        child: Scaffold(
          backgroundColor: Colors.black,
          body: BlocBuilder<LiveCubit, LiveState>(
            builder: (context, state) => Stack(
              fit: StackFit.expand,
              children: [
                if (state.status == LiveStatus.running ||
                    state.status == LiveStatus.frozen)
                  _PreviewWithReticle(camera: _camera),
                SafeArea(
                  child: Column(
                    children: [
                      _TopBar(state: state),
                      Expanded(child: _Middle(state: state)),
                      if (state.status == LiveStatus.running ||
                          state.status == LiveStatus.frozen)
                        _BottomPanel(
                          state: state,
                          classes: widget.model.classes,
                          onCapture: _capture,
                          onResume: _cubit.unfreeze,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewWithReticle extends StatelessWidget {
  const _PreviewWithReticle({required this.camera});
  final LiveCamera camera;

  @override
  Widget build(BuildContext context) {
    // Until the camera reports its size, assume the common 3:4.
    final ps = camera.previewSize() ?? const Size(3, 4);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final rect = reticleRect(size, ps, liveSquareFraction);
        return Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: ps.width,
                  height: ps.height,
                  child: camera.preview(context),
                ),
              ),
            ),
            Semantics(
              label: context.l10n.liveReticle,
              child: CustomPaint(
                key: const Key('live-reticle'),
                painter: _ReticlePainter(rect),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Dims everything outside the square and draws its corners.
class _ReticlePainter extends CustomPainter {
  _ReticlePainter(this.rect);
  final Rect rect;

  @override
  void paint(Canvas canvas, Size size) {
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)));
    canvas.drawPath(outside, Paint()..color = const Color(0x8C000000));
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final l = rect.shortestSide * 0.16;
    for (final (c, dx, dy) in [
      (rect.topLeft, 1.0, 1.0),
      (rect.topRight, -1.0, 1.0),
      (rect.bottomLeft, 1.0, -1.0),
      (rect.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawLine(c, c + Offset(dx * l, 0), p);
      canvas.drawLine(c, c + Offset(0, dy * l), p);
    }
  }

  @override
  bool shouldRepaint(_ReticlePainter o) => o.rect != rect;
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.state});
  final LiveState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final live =
        state.status == LiveStatus.running || state.status == LiveStatus.frozen;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 0),
      child: Material(
        color: cs.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            children: [
              const BackButton(),
              const SizedBox(width: 4),
              const Expanded(child: DisclaimerBanner()),
              const SizedBox(width: 4),
              IconButton(
                key: const Key('live-torch'),
                tooltip: state.torchOn ? l.liveTorchOff : l.liveTorchOn,
                isSelected: state.torchOn,
                icon: const Icon(Icons.flashlight_off_outlined),
                selectedIcon: const Icon(Icons.flashlight_on),
                onPressed: live && state.torchAvailable
                    ? context.read<LiveCubit>().toggleTorch
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Status messages: starting, paused, and the friendly error states.
class _Middle extends StatelessWidget {
  const _Middle({required this.state});
  final LiveState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return switch (state.status) {
      LiveStatus.running || LiveStatus.frozen => const SizedBox.expand(),
      LiveStatus.starting => _Message(
        icon: null,
        title: l.liveStarting,
        body: l.liveHint,
      ),
      LiveStatus.suspended => _Message(
        icon: Icons.pause_circle_outline,
        title: l.livePaused,
      ),
      LiveStatus.permissionDenied => _Message(
        icon: Icons.no_photography_outlined,
        title: l.livePermissionTitle,
        body: l.livePermissionBody,
        retry: true,
      ),
      LiveStatus.noCamera => _Message(
        icon: Icons.videocam_off_outlined,
        title: l.liveNoCameraTitle,
        body: l.liveNoCameraBody,
      ),
      LiveStatus.failed => _Message(
        icon: Icons.error_outline,
        title: l.liveFailedTitle,
        body: l.liveFailedBody,
        retry: true,
      ),
    };
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.body,
    this.retry = false,
  });
  final IconData? icon;
  final String title;
  final String? body;
  final bool retry;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon == null)
                  const CircularProgressIndicator()
                else
                  Icon(icon, size: 40, color: cs.primary),
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (body != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    body!,
                    textAlign: TextAlign.center,
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
                if (retry) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('live-retry'),
                    onPressed: context.read<LiveCubit>().start,
                    icon: const Icon(Icons.refresh),
                    label: Text(context.l10n.retry),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.state,
    required this.classes,
    required this.onCapture,
    required this.onResume,
  });
  final LiveState state;
  final List<String> classes;
  final VoidCallback onCapture, onResume;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final has = state.hasPrediction;
    final name = has ? classes[state.topIndex] : null;
    final label = !has
        ? l.liveAim
        : state.uncertain
        ? l.verdictUncertain
        : className(context, name!);
    final ringColor = !has || state.uncertain ? cs.outline : classColor(name!);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final stats = state.fps != null && state.latency != null
        ? l.liveStats(
            NumberFormat('0.0', locale).format(state.fps),
            formatMs(context, state.latency!),
          )
        : null;
    final frozen = state.status == LiveStatus.frozen;
    return ConstrainedBox(
      // At large text sizes the panel scrolls instead of covering the view.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.5,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Material(
          color: cs.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(20),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ConfidenceGauge(
                      value: state.confidence,
                      threshold: state.threshold,
                      color: ringColor,
                      size: 84,
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 250),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: AnimatedSwitcher(
                              duration: reduced
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                              child: Text(
                                label,
                                key: ValueKey(label),
                                style: tt.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: has && state.uncertain
                                      ? cs.error
                                      : cs.onSurface,
                                ),
                              ),
                            ),
                          ),
                          if (state.issues.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            _IssueChips(issues: state.issues),
                          ],
                          if (stats != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              stats,
                              key: const Key('live-stats'),
                              style: tt.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l.liveSmoothingNote,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                BlocBuilder<ClassifyCubit, ClassifyState>(
                  builder: (context, classify) {
                    final busy = classify is ClassifyBusy;
                    if (frozen) {
                      return OutlinedButton.icon(
                        key: const Key('live-resume'),
                        onPressed: busy ? null : onResume,
                        icon: busy
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.play_arrow_rounded),
                        label: Text(l.liveResume),
                      );
                    }
                    return Tooltip(
                      message: l.liveCapture,
                      child: FilledButton.icon(
                        key: const Key('live-capture'),
                        onPressed: has && !busy ? onCapture : null,
                        icon: const Icon(Icons.camera_rounded),
                        label: Text(l.liveCaptureShort),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IssueChips extends StatelessWidget {
  const _IssueChips({required this.issues});
  final List<QualityIssue> issues;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Wrap(
      key: const Key('live-issues'),
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final i in issues)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: i == QualityIssue.notHe || i == QualityIssue.grayscale
                  ? cs.errorContainer
                  : cs.secondaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              switch (i) {
                QualityIssue.notHe => l.liveIssueNotHe,
                QualityIssue.grayscale => l.liveIssueGrayscale,
                QualityIssue.blurry => l.liveIssueBlurry,
                QualityIssue.tooDark => l.liveIssueDark,
                QualityIssue.washedOut => l.liveIssueWashedOut,
              },
              style: tt.labelSmall?.copyWith(
                color: i == QualityIssue.notHe || i == QualityIssue.grayscale
                    ? cs.onErrorContainer
                    : cs.onSecondaryContainer,
              ),
            ),
          ),
      ],
    );
  }
}
