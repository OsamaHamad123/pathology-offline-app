import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/load_model.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/model_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/model_status_card.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/result_page.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/probability_bars.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/result_sheet.dart';
import 'package:pathology_offline/app/design/design.dart';
import 'package:pathology_offline/l10n/app_localizations.dart';

import '../helpers.dart';

Widget wrap(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

class _LoadModel extends Mock implements LoadModel {}

void main() {
  for (final trained in [false, true]) {
    testWidgets('random-weights warning shown only when untrained '
        '(trained: $trained)', (t) async {
      final load = _LoadModel();
      when(() => load(variant: any(named: 'variant')))
          .thenAnswer((_) async => Ok(modelInfo(trained: trained)));
      final cubit = ModelCubit(load);
      await cubit.load();
      await t.pumpWidget(
        BlocProvider.value(value: cubit, child: wrap(const ModelStatusCard())),
      );
      expect(
        find.byKey(const Key('untrained-warning')),
        trained ? findsNothing : findsOneWidget,
      );
      await cubit.close();
    });
  }

  testWidgets('confident verdict names the class and confidence', (t) async {
    await t.pumpWidget(
      wrap(
        ResultSheetHeader(
          prediction: prediction(peaked(8, 0.92)),
          classes: classes,
        ),
      ),
    );
    await t.pumpAndSettle(); // the number counts up
    expect(find.byKey(const Key('verdict-confident')), findsOneWidget);
    expect(find.text('Tumour epithelium'), findsOneWidget);
    expect(find.textContaining('92.0%'), findsOneWidget);
  });

  testWidgets('below threshold the app abstains and refers to a pathologist', (
    t,
  ) async {
    await t.pumpWidget(
      wrap(
        ResultSheetHeader(
          prediction: prediction(peaked(3, 0.41), threshold: 0.7),
          classes: classes,
        ),
      ),
    );
    expect(find.byKey(const Key('verdict-uncertain')), findsOneWidget);
    expect(find.text('Uncertain — refer to a pathologist'), findsOneWidget);
    expect(
      find.textContaining('Lymphocytes'),
      findsOneWidget,
      reason: 'best guess shown',
    );
    expect(find.byKey(const Key('verdict-confident')), findsNothing);
  });

  testWidgets('Arabic locale is right-to-left and translated', (t) async {
    await t.pumpWidget(
      wrap(
        ResultSheetHeader(
          prediction: prediction(peaked(3, 0.41)),
          classes: classes,
        ),
        locale: const Locale('ar'),
      ),
    );
    final ctx = t.element(find.byType(ResultSheetHeader));
    expect(Directionality.of(ctx), TextDirection.rtl);
    expect(
      find.text('غير متأكد — يُحال إلى أخصائي علم الأمراض'),
      findsOneWidget,
    );
  });

  testWidgets('probability bars list every class, highest first', (t) async {
    await t.pumpWidget(
      wrap(
        ProbabilityBars(
          prediction: prediction([
            0.02,
            0.6,
            0.05,
            0.1,
            0.03,
            0.05,
            0.05,
            0.05,
            0.05,
          ]),
          classes: classes,
        ),
      ),
    );
    await t.pumpAndSettle();
    for (final name in ['Background', 'Lymphocytes', 'Adipose']) {
      expect(find.text(name), findsOneWidget);
    }
    double y(String s) => t.getTopLeft(find.text(s)).dy;
    expect(y('Background'), lessThan(y('Lymphocytes')));
    expect(y('Lymphocytes'), lessThan(y('Adipose')));
  });

  testWidgets('result page shows latency, model variant and the disclaimer', (
    t,
  ) async {
    await t.pumpWidget(
      wrap(
        SizedBox(
          height: 1600,
          child: ResultPage(entry: entry('r1'), classes: classes),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('4.2 ms'), findsOneWidget);
    expect(find.textContaining('fp32'), findsOneWidget);
    expect(find.textContaining('not a medical device'), findsOneWidget);
  });

  testWidgets('result page shows the top 3 classes and expands to all 9', (
    t,
  ) async {
    await t.pumpWidget(
      wrap(
        SizedBox(
          height: 2400,
          child: ResultPage(
            entry: entry('r2', probs: peaked(8, 0.9)),
            classes: classes,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    // The top class appears in the header and in the first row; the top
    // three rows come first, the other six below them in the full sheet.
    expect(find.text('Tumour epithelium'), findsNWidgets(2));
    final bars = t.widgetList<ProbabilityBars>(find.byType(ProbabilityBars));
    expect(bars.map((b) => (b.skip, b.limit)), [(0, 3), (3, null)]);
    expect(find.byType(ProbabilityRow), findsNWidgets(9));
    // The sheet handle expands the sheet for people who cannot drag.
    await t.ensureVisible(find.byKey(const Key('toggle-all-classes')));
    await t.pumpAndSettle();
    final before = t.getTopLeft(find.byKey(const Key('toggle-all-classes')));
    await t.tap(find.byKey(const Key('toggle-all-classes')));
    await t.pumpAndSettle();
    final after = t.getTopLeft(find.byKey(const Key('toggle-all-classes')));
    expect(after.dy, lessThan(before.dy));
  });

  testWidgets('verdict gauge reports confidence against the threshold', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      wrap(
        ResultSheetHeader(
          prediction: prediction(peaked(2, 0.5)),
          classes: classes,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp(r'confidence 50\.0%, threshold 70\.0%')),
      findsOneWidget,
    );
    handle.dispose();
  });
}
