// Golden of the RejectionCard on its own: as a D card and inside the dark
// viewer sheet, in en + ar, light + dark and Arabic at 200% text.
//   flutter test --update-goldens --tags golden
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/app/design/design.dart';
import 'package:pathology_offline/app/theme.dart';
import 'package:pathology_offline/l10n/app_localizations.dart';

import 'golden_harness.dart';

void main() {
  for (final c in GoldenCase.matrix) {
    testWidgets('rejection card ${c.suffix}', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: c.dark ? AppTheme.dark() : AppTheme.light(),
          locale: Locale(c.locale),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(c.textScale)),
            child: child!,
          ),
          home: Builder(
            builder: (context) {
              final l = AppLocalizations.of(context);
              final gates = [
                GateCheck(label: l.gateColour, passed: false),
                GateCheck(label: l.gateExposure, passed: null),
                GateCheck(label: l.gateBlur, passed: null),
                GateCheck(label: l.gateOod, passed: null),
              ];
              return Scaffold(
                body: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpace.gutter),
                    children: [
                      RejectionCard(
                        gates: gates,
                        reasons: [l.gateReasonColours],
                        onTryAnother: () {},
                        onHowItWorks: () {},
                      ),
                      const SizedBox(height: AppSpace.x4),
                      Theme(
                        data: AppTheme.viewer(),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpace.viewerGutter),
                          decoration: BoxDecoration(
                            color: ViewerColors.sheet,
                            borderRadius: BorderRadius.circular(
                              AppRadius.sheet,
                            ),
                          ),
                          child: RejectionCard(
                            inSheet: true,
                            gates: gates,
                            onTryAnother: () {},
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('images/rejection_card_${c.suffix}.png'),
      );
    });
  }
}
