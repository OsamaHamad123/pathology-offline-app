import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../l10n/app_localizations.dart';
import '../layout.dart';
import '../motion.dart';
import '../tokens.dart';
import '../type.dart';

enum ReadoutSize { display, compact }

/// The confidence as a number ("99.8 %"), with the threshold under it next
/// to a small eosin tick. Always in the primary text colour: the status is
/// the pill's job. Replaces the old ring gauge.
class ConfidenceReadout extends StatelessWidget {
  const ConfidenceReadout({
    super.key,
    required this.value,
    required this.threshold,
    this.size = ReadoutSize.display,
    this.animate = true,
    this.showLabels = true,
  });

  final double value, threshold;
  final ReadoutSize size;

  /// Count up from 0 on first show (off in live mode; zero under reduced
  /// motion).
  final bool animate;

  /// The "confidence" and "threshold" captions under the number.
  final bool showLabels;

  static final _fmt = NumberFormat('0.0', 'en');

  /// "99.8%", Western digits in every locale.
  static String percent(double v) => '${_fmt.format(v * 100)}%';

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tt = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    final display = size == ReadoutSize.display;
    final big = (display ? AppType.monoDisplay : AppType.monoTitle).copyWith(
      color: t.textPrimary,
    );
    final unit = (display ? AppType.monoTitle : AppType.monoBody).copyWith(
      color: t.textSecondary,
    );
    final duration = animate
        ? AppMotion.d(context, AppMotion.deliberate)
        : Duration.zero;
    final caption = tt.bodySmall?.copyWith(color: t.textMuted);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final thr = rtl ? '\u2066${percent(threshold)}\u2069' : percent(threshold);
    return Semantics(
      label:
          '${l.gaugeLabel} ${percent(value)}, '
          '${l.thresholdMarker} ${percent(threshold)}',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(
              begin: duration == Duration.zero ? value : 0,
              end: value,
            ),
            duration: duration,
            curve: AppMotion.enter,
            builder: (context, v, _) => Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: _fmt.format(v * 100)),
                  TextSpan(text: '%', style: unit),
                ],
              ),
              textDirection: TextDirection.ltr,
              style: big,
            ),
          ),
          if (showLabels) ...[
            Text(l.gaugeLabel, style: caption),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 2,
                  height: 10,
                  decoration: BoxDecoration(
                    color: t.signal,
                    borderRadius: const BorderRadius.all(Radius.circular(1)),
                  ),
                ),
                const SizedBox(width: AppSpace.x1 + 2),
                Flexible(
                  child: Text('${l.thresholdMarker} $thr', style: caption),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
