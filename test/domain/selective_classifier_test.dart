import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/domain/services/selective_classifier.dart';

import '../helpers.dart';

void main() {
  group('softmax', () {
    test('sums to one and keeps the order of logits', () {
      final p = SelectiveClassifier.softmax([1, 2, 3]);
      expect(p.reduce((a, b) => a + b), closeTo(1, 1e-12));
      expect(p[2] > p[1] && p[1] > p[0], isTrue);
      // Reference: e^3 / (e^1 + e^2 + e^3)
      expect(
        p[2],
        closeTo(math.exp(3) / (math.exp(1) + math.exp(2) + math.exp(3)), 1e-12),
      );
    });

    test('is stable for huge logits (no overflow)', () {
      final p = SelectiveClassifier.softmax([1000, 1001, 999]);
      expect(p.every((v) => v.isFinite), isTrue);
      expect(p[1], greaterThan(p[0]));
    });

    test('equal logits give a uniform distribution', () {
      final p = SelectiveClassifier.softmax(List.filled(9, 0.3));
      for (final v in p) {
        expect(v, closeTo(1 / 9, 1e-12));
      }
    });

    test('temperature divides the logits before the softmax', () {
      const t = 0.85;
      final p = SelectiveClassifier.softmax([1, 2, 3], temperature: t);
      final ref = SelectiveClassifier.softmax([1 / t, 2 / t, 3 / t]);
      for (var i = 0; i < 3; i++) {
        expect(p[i], closeTo(ref[i], 1e-12));
      }
      // T < 1 sharpens: the top class gets more mass than at T = 1.
      expect(p[2], greaterThan(SelectiveClassifier.softmax([1, 2, 3])[2]));
    });

    test('rejects a non-positive temperature', () {
      expect(
        () => SelectiveClassifier.softmax([1, 2], temperature: 0),
        throwsArgumentError,
      );
    });

    test('rejects empty input', () {
      expect(() => SelectiveClassifier.softmax(const []), throwsArgumentError);
    });
  });

  group('Prediction (selective prediction rule)', () {
    test('confident when max probability >= threshold', () {
      final p = prediction(peaked(3, 0.8), threshold: 0.7);
      expect(p.topIndex, 3);
      expect(p.confidence, closeTo(0.8, 1e-12));
      expect(p.abstained, isFalse);
    });

    test('abstains when max probability < threshold', () {
      final p = prediction(peaked(3, 0.6), threshold: 0.7);
      expect(p.abstained, isTrue);
      expect(p.topIndex, 3, reason: 'the best guess is still known');
    });

    test('exactly at the threshold counts as confident', () {
      expect(prediction(peaked(0, 0.7), threshold: 0.7).abstained, isFalse);
    });

    test('ranking is sorted high to low', () {
      final p = prediction([0.1, 0.5, 0.05, 0.2, 0.05, 0.02, 0.03, 0.03, 0.02]);
      final r = p.ranking;
      expect(r.first, 1);
      for (var i = 1; i < r.length; i++) {
        expect(
          p.probabilities[r[i - 1]],
          greaterThanOrEqualTo(p.probabilities[r[i]]),
        );
      }
    });
  });
}
