import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/domain/services/prediction_smoother.dart';

void main() {
  test('window 5 gives alpha 1/3; the first value passes through', () {
    final s = PredictionSmoother(window: 5);
    expect(s.alpha, closeTo(1 / 3, 1e-12));
    expect(s.value, isNull);
    expect(s.add([0.2, 0.8]), [0.2, 0.8]);
  });

  test('each update moves alpha of the way and keeps a distribution', () {
    final s = PredictionSmoother(window: 5)..add([1, 0]);
    final v = s.add([0, 1]);
    expect(v[0], closeTo(2 / 3, 1e-12));
    expect(v[1], closeTo(1 / 3, 1e-12));
    expect(v[0] + v[1], closeTo(1, 1e-12));
  });

  test('one odd frame does not flip the top class', () {
    final s = PredictionSmoother(window: 5);
    for (var i = 0; i < 5; i++) {
      s.add([0.9, 0.1]);
    }
    final v = s.add([0.1, 0.9]);
    expect(v[0] > v[1], isTrue);
  });

  test('window 1 follows the latest frame; reset forgets', () {
    final s = PredictionSmoother(window: 1)..add([1, 0]);
    expect(s.add([0, 1]), [0, 1]);
    s.reset();
    expect(s.value, isNull);
  });

  test('a change in class count restarts the average', () {
    final s = PredictionSmoother()..add([0.5, 0.5]);
    expect(s.add([0.1, 0.2, 0.7]), [0.1, 0.2, 0.7]);
  });
}
