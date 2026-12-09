import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../app/design/design.dart';
import '../../../../app/di.dart';
import '../../../../app/theme.dart';
import '../../domain/entities/model_info.dart';
import '../../domain/services/frame_tile_extractor.dart';
import '../../domain/services/tile_quality.dart';
import '../cubit/classify_cubit.dart';
import '../cubit/live_cubit.dart';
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
    gate: sl(),
    clockMicros: _camera.clockMicros,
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
        // Always the dark viewer theme: a camera view on the dark canvas.
        child: Theme(
          data: AppTheme.viewer(),
          child: Scaffold(
            backgroundColor: ViewerColors.canvas,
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
      ..addRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(AppRadius.md)),
      );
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
    final live =
        state.status == LiveStatus.running || state.status == LiveStatus.frozen;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.viewerGutter,
        AppSpace.x2,
        AppSpace.viewerGutter,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ViewerChip.icon(
                icon: Icons.arrow_back_rounded,
                label: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: AppSpace.x2),
              Tooltip(
                message: l.liveNotVerified,
                child: StatusPill(
                  label: l.betaBadge,
                  semanticLabel: '${l.betaBadge}. ${l.liveNotVerified}',
                  tone: PillTone.neutral,
                  icon: Icons.science_outlined,
                ),
              ),
              const Spacer(),
              ViewerChip.icon(
                key: const Key('live-torch'),
                icon: state.torchOn
                    ? Icons.flashlight_on_rounded
                    : Icons.flashlight_off_outlined,
                label: state.torchOn ? l.liveTorchOff : l.liveTorchOn,
                selected: state.torchOn,
                onPressed: live && state.torchAvailable
                    ? context.read<LiveCubit>().toggleTorch
                    : null,
              ),
            ],
          ),
          // While the camera runs, the disclaimer sits in the bottom panel.
          if (!live) ...[
            const SizedBox(height: AppSpace.x2),
            const Center(child: Disclaimer()),
          ],
        ],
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
    final t = AppTokens.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.viewerGutter),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ViewerColors.sheet,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: ViewerColors.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.x5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon == null)
                  const CircularProgressIndicator()
                else
                  Icon(icon, size: 40, color: t.textSecondary),
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: tt.titleMedium,
                  ),
                ),
                if (body != null) ...[
                  const SizedBox(height: AppSpace.x2),
                  Text(
                    body!,
                    textAlign: TextAlign.center,
                    style: tt.bodyMedium?.copyWith(color: t.textSecondary),
                  ),
                ],
                if (retry) ...[
                  const SizedBox(height: AppSpace.x4),
                  PrimaryButton(
                    buttonKey: const Key('live-retry'),
                    onPressed: context.read<LiveCubit>().start,
                    icon: Icons.refresh_rounded,
                    label: context.l10n.retry,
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
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final has = state.hasPrediction;
    final name = has ? classes[state.topIndex] : null;
    final gate = state.gate;
    final label = !has
        ? l.liveAim
        : gate.isRejected
        ? l.gateRejectTitle
        : !gate.isAccepted
        ? l.gateWarnTitle
        : state.uncertain
        ? l.verdictUncertain
        : className(context, name!);
    final stats = state.fps != null && state.latency != null
        ? l.liveStats(
            NumberFormat('0.0', 'en').format(state.fps),
            formatMs(context, state.latency!),
          )
        : null;
    final frozen = state.status == LiveStatus.frozen;
    return ConstrainedBox(
      // At large text sizes the panel scrolls instead of covering the view.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.45,
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: ViewerColors.sheet,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          border: Border(top: BorderSide(color: ViewerColors.hairline)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.viewerGutter,
            AppSpace.x4,
            AppSpace.viewerGutter,
            AppSpace.x4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: has && !gate.isAccepted
                          ? StatusPill(
                              key: const Key('live-gate'),
                              label: gate.isRejected
                                  ? l.pillRejected
                                  : l.pillCheckPhoto,
                              tone: gate.isRejected
                                  ? PillTone.rejected
                                  : PillTone.warning,
                            )
                          : has
                          ? StatusPill(
                              label: state.uncertain
                                  ? l.uncertainShort
                                  : l.pillConfident,
                              tone: state.uncertain
                                  ? PillTone.uncertain
                                  : PillTone.confident,
                            )
                          : StatusPill(
                              label: l.liveAim,
                              tone: PillTone.neutral,
                              icon: Icons.center_focus_weak_rounded,
                            ),
                    ),
                  ),
                  if (state.showsClass) ...[
                    const SizedBox(width: AppSpace.x2),
                    ConfidenceReadout(
                      value: state.confidence,
                      threshold: state.threshold,
                      size: ReadoutSize.compact,
                      showLabels: false,
                      animate: !reduced,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpace.x2),
              Semantics(
                liveRegion: true,
                child: AnimatedSwitcher(
                  layoutBuilder: (current, previous) => Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [...previous, ?current],
                  ),
                  duration: AppMotion.d(context, AppMotion.base),
                  child: Text(
                    has ? label : l.liveHint,
                    key: ValueKey(has ? label : l.liveHint),
                    style: has ? tt.titleLarge : tt.bodyMedium,
                  ),
                ),
              ),
              if (state.issues.isNotEmpty) ...[
                const SizedBox(height: AppSpace.x2),
                _IssueChips(issues: state.issues),
              ],
              const SizedBox(height: AppSpace.x2),
              Text(
                [?stats, l.liveSmoothingNote].join(' · '),
                key: stats == null ? null : const Key('live-stats'),
                style: AppType.monoCaption.copyWith(color: t.textMuted),
              ),
              const SizedBox(height: AppSpace.x1),
              const Disclaimer(),
              const SizedBox(height: AppSpace.x3),
              BlocBuilder<ClassifyCubit, ClassifyState>(
                builder: (context, classify) {
                  final busy = classify is ClassifyBusy;
                  if (frozen) {
                    return SecondaryButton(
                      buttonKey: const Key('live-resume'),
                      onPressed: busy ? null : onResume,
                      loading: busy,
                      icon: Icons.play_arrow_rounded,
                      label: l.liveResume,
                    );
                  }
                  return Tooltip(
                    message: l.liveCapture,
                    child: PrimaryButton(
                      buttonKey: const Key('live-capture'),
                      onPressed: has && !busy ? onCapture : null,
                      icon: Icons.camera_rounded,
                      label: l.liveCaptureShort,
                    ),
                  );
                },
              ),
            ],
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
    return Wrap(
      key: const Key('live-issues'),
      spacing: AppSpace.x2,
      runSpacing: AppSpace.x1,
      children: [
        for (final i in issues)
          StatusPill(
            label: switch (i) {
              QualityIssue.notHe => l.liveIssueNotHe,
              QualityIssue.grayscale => l.liveIssueGrayscale,
              QualityIssue.blurry => l.liveIssueBlurry,
              QualityIssue.tooDark => l.liveIssueDark,
              QualityIssue.washedOut => l.liveIssueWashedOut,
            },
            tone: i == QualityIssue.notHe || i == QualityIssue.grayscale
                ? PillTone.rejected
                : PillTone.warning,
          ),
      ],
    );
  }
}
