import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/app/design/design.dart';
import 'package:pathology_offline/app/theme.dart';
import 'package:pathology_offline/l10n/app_localizations.dart';

/// The shared components of lib/app/design, each on its own, in the real
/// theme: what they show, their keys and what screen readers hear.
Widget app(
  Widget child, {
  Locale locale = const Locale('en'),
  bool dark = false,
  double textScale = 1,
  bool reduceMotion = false,
}) => MaterialApp(
  theme: dark ? AppTheme.dark() : AppTheme.light(),
  locale: locale,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(textScale),
      disableAnimations: reduceMotion,
    ),
    child: c!,
  ),
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: child,
    ),
  ),
);

const _gates = [
  GateCheck(label: 'Colour check', passed: false),
  GateCheck(label: 'Exposure', passed: null),
  GateCheck(label: 'Sharpness', passed: true),
];

void main() {
  testWidgets('MetricTile shows value and label; placeholder shows a dash', (
    t,
  ) async {
    await t.pumpWidget(
      app(
        const MetricGrid(
          children: [
            MetricTile(
              label: 'Median',
              value: '12.5',
              unit: 'ms',
              valueKey: Key('median'),
            ),
            MetricTile.placeholder(label: 'p95'),
          ],
        ),
      ),
    );
    expect(find.text('Median'), findsOneWidget);
    expect(find.byKey(const Key('median')), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('MetricGrid stacks the tiles at 200% text', (t) async {
    await t.pumpWidget(
      app(
        const MetricGrid(
          children: [
            MetricTile(label: 'A', value: '1'),
            MetricTile(label: 'B', value: '2'),
          ],
        ),
        textScale: 2,
      ),
    );
    expect(t.takeException(), isNull);
    expect(
      t.getTopLeft(find.text('B')).dy,
      greaterThan(t.getTopLeft(find.text('A')).dy),
    );
  });

  testWidgets('StatusPill reads its label once', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      app(const StatusPill(label: 'Confident', tone: PillTone.confident)),
    );
    expect(find.bySemanticsLabel('Confident'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    handle.dispose();
  });

  testWidgets('StatusNote shows its title and lines', (t) async {
    await t.pumpWidget(
      app(const StatusNote(title: 'Blurry', lines: ['Hold the phone still.'])),
    );
    expect(find.text('Blurry'), findsOneWidget);
    expect(find.textContaining('Hold the phone'), findsOneWidget);
  });

  testWidgets('Disclaimer: compact is short, inline and long are long', (
    t,
  ) async {
    for (final (v, text) in [
      (DisclaimerVariant.compact, 'Research demo'),
      (DisclaimerVariant.inline, 'not a medical device'),
      (DisclaimerVariant.long, 'not a medical device'),
    ]) {
      await t.pumpWidget(app(Disclaimer(variant: v)));
      expect(find.textContaining(text), findsOneWidget, reason: '$v');
    }
  });

  testWidgets('buttons: keys on the Material button, loading, disabled '
      'reason', (t) async {
    var taps = 0;
    await t.pumpWidget(
      app(
        Column(
          children: [
            PrimaryButton(
              label: 'Go',
              buttonKey: const Key('p'),
              onPressed: () => taps++,
            ),
            const SecondaryButton(
              label: 'Wait',
              buttonKey: Key('s'),
              onPressed: null,
              loading: true,
            ),
            const PrimaryButton(
              label: 'Start',
              onPressed: null,
              disabledReason: 'Tick the box to continue',
            ),
            TertiaryButton(
              label: 'More',
              buttonKey: const Key('t'),
              onPressed: () => taps++,
            ),
          ],
        ),
      ),
    );
    await t.tap(find.byKey(const Key('p')));
    await t.tap(find.byKey(const Key('t')));
    expect(taps, 2);
    expect(t.widget(find.byKey(const Key('p'))), isA<FilledButton>());
    expect(t.widget(find.byKey(const Key('s'))), isA<OutlinedButton>());
    expect(t.widget(find.byKey(const Key('t'))), isA<TextButton>());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Tick the box to continue'), findsOneWidget);
  });

  testWidgets('SectionCard and ListRow: title, rows, chevron, tap', (t) async {
    var tapped = false;
    await t.pumpWidget(
      app(
        SectionCard.list(
          title: 'Explore',
          children: [
            ListRow(
              key: const Key('row'),
              title: 'How it works',
              subtitle: 'Step by step',
              chevron: true,
              onTap: () => tapped = true,
            ),
            const ListRow(title: 'Disabled', disabled: true, onTap: null),
          ],
        ),
      ),
    );
    expect(find.text('Explore'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    await t.tap(find.byKey(const Key('row')));
    expect(tapped, isTrue);
  });

  testWidgets('ListRow chevron points the reading direction in Arabic', (
    t,
  ) async {
    await t.pumpWidget(
      app(
        ListRow(title: 'x', chevron: true, onTap: () {}),
        locale: const Locale('ar'),
      ),
    );
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
  });

  testWidgets('EmptyState shows title, body and its action', (t) async {
    var cleared = false;
    await t.pumpWidget(
      app(
        EmptyState(
          variant: EmptyVariant.noMatch,
          title: 'No results match.',
          body: 'Try another search.',
          tertiaryLabel: 'Clear filters',
          tertiaryKey: const Key('clear'),
          onTertiary: () => cleared = true,
        ),
      ),
    );
    expect(find.text('No results match.'), findsOneWidget);
    await t.tap(find.byKey(const Key('clear')));
    expect(cleared, isTrue);
  });

  testWidgets('ProbabilityBar reads its segments and the threshold', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      app(
        const Column(
          children: [
            ProbabilityBar(
              animate: false,
              threshold: 0.9,
              thresholdLabel: 'threshold 90.0%',
              segments: [
                ProbabilitySegment(
                  value: 0.6,
                  color: Colors.pink,
                  label: 'Stroma',
                  valueText: '60.0%',
                ),
                ProbabilitySegment(
                  value: 0.395,
                  color: Colors.orange,
                  label: 'Debris',
                  valueText: '39.5%',
                ),
                ProbabilitySegment(
                  value: 0.005,
                  color: Colors.blue,
                  label: 'Mucus',
                  valueText: '0.5%',
                ),
              ],
            ),
            ProbabilityRow(
              color: Colors.pink,
              label: 'Stroma',
              valueText: '60.0%',
              top: true,
            ),
          ],
        ),
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp(r'Stroma 60\.0%.*threshold 90\.0%')),
      findsOneWidget,
    );
    expect(find.text('60.0%'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('ConfidenceReadout: value, threshold, no motion when asked', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      app(
        const ConfidenceReadout(value: 0.923, threshold: 0.898, animate: false),
      ),
    );
    await t.pump();
    expect(find.bySemanticsLabel(RegExp(r'92\.3%.*89\.8%')), findsOneWidget);
    expect(ConfidenceReadout.percent(0.923), '92.3%');
    handle.dispose();
  });

  testWidgets('RejectionCard: no class, failed gates, actions, heading', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    var tried = false;
    await t.pumpWidget(
      app(
        RejectionCard(
          gates: _gates,
          reasons: const ['Its colours are not those of an H&E stain.'],
          onTryAnother: () => tried = true,
          onHowItWorks: () {},
        ),
      ),
    );
    expect(find.byKey(const Key('verdict-rejected')), findsOneWidget);
    expect(find.text('Not tissue'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    expect(find.bySemanticsLabel('Colour check: failed'), findsOneWidget);
    expect(find.bySemanticsLabel('Exposure: not checked'), findsOneWidget);
    expect(find.bySemanticsLabel('Sharpness: passed'), findsOneWidget);
    expect(
      t.getSemantics(find.text('This does not look like an H&E tissue tile')),
      isSemantics(isHeader: true, isLiveRegion: true),
    );
    await t.tap(find.byKey(const Key('reject-try-another')));
    expect(tried, isTrue);
    expect(find.byKey(const Key('reject-how')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('ViewerChip: toggle state, tooltip on icon chips', (t) async {
    var on = false;
    await t.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, set) => Row(
            children: [
              ViewerChip(
                key: const Key('chip'),
                variant: ViewerChipVariant.toggle,
                label: 'Evidence',
                selected: on,
                onPressed: () => set(() => on = !on),
              ),
              ViewerChip.icon(
                icon: Icons.ios_share_rounded,
                label: 'Share',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('chip')));
    await t.pump();
    expect(on, isTrue);
    expect(find.byTooltip('Share'), findsOneWidget);
  });

  testWidgets('ViewerScaffold: image, chips, sheet; the handle expands it', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ViewerScaffold(
          handleKey: const Key('handle'),
          sheetLabel: 'Result',
          image: const ViewerSquare(child: ColoredBox(color: Colors.pink)),
          chips: [ViewerChip(label: 'Image', onPressed: () {})],
          sheet: const Text('Sheet body'),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Sheet body'), findsOneWidget);
    expect(find.byKey(const Key('viewer-chip-bar')), findsOneWidget);
    final h = t.view.physicalSize.height / t.view.devicePixelRatio;
    double top() => t.getTopLeft(find.byKey(const Key('handle'))).dy;
    // One tap goes all the way to half height, not one frame of the way.
    await t.tap(find.byKey(const Key('handle')));
    await t.pumpAndSettle();
    expect(top(), closeTo(h * (1 - SheetSizes.half), 2));
    await t.tap(find.byKey(const Key('handle')));
    await t.pumpAndSettle();
    expect(top(), closeTo(h * (1 - SheetSizes.full), 2));
  });

  testWidgets('AppNavBar: selected tab and tab semantics', (t) async {
    final handle = t.ensureSemantics();
    var index = 0;
    await t.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, set) => AppNavBar(
            index: index,
            onSelect: (i) => set(() => index = i),
            items: const [
              AppNavItem(
                icon: Icons.biotech_outlined,
                selectedIcon: Icons.biotech,
                label: 'Analyse',
              ),
              AppNavItem(
                icon: Icons.history_outlined,
                selectedIcon: Icons.history,
                label: 'History',
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.biotech), findsOneWidget);
    await t.tap(find.text('History'));
    await t.pump();
    expect(index, 1);
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(
      t.getSemantics(find.bySemanticsLabel('History')),
      isSemantics(isSelected: true, isButton: true),
    );
    handle.dispose();
  });
}
