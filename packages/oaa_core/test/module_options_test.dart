// SPDX-License-Identifier: GPL-3.0-or-later
//
// The two module settings that are numbers rather than named choices: the
// spectrum analyser's ballistics and the oscilloscope's rolling span. Both are
// read out of a layout's free-form options map, which a person can edit by
// hand, so what matters is what an absent, malformed or out-of-range value
// reads as.

import 'package:oaa_core/oaa_core.dart';
import 'package:test/test.dart';

ModuleSpec _spec(ModuleKind kind, Map<String, Object?> options) => ModuleSpec(
  id: 'm',
  kind: kind,
  rect: const GridRect(column: 0, row: 0, columns: 8, rows: 8),
  options: options,
);

void main() {
  group('SpectrumBallistics', () {
    ModuleSpec spec(Map<String, Object?> options) =>
        _spec(ModuleKind.spectrumAnalyzer, options);

    test('absent options keep the behaviour from before the setting', () {
      final b = spec(const {}).spectrumBallistics;
      expect(b.responseSeconds, isNull);
      expect(b.timeConstantFor(SpectrumResponse.normal), 0.12);
      expect(b.timeConstantFor(SpectrumResponse.fast), 0);
      expect(b.holdSeconds, SpectrumBallistics.defaultHoldSeconds);
      expect(b.fallDbPerSecond, SpectrumBallistics.defaultFallDbPerSecond);
      expect(b.holdsForever, isFalse);
    });

    test('a response time in milliseconds replaces the preset', () {
      final b = spec(const {
        'response': 'slow',
        'response_ms': 250,
      }).spectrumBallistics;
      expect(b.timeConstantFor(SpectrumResponse.slow), closeTo(0.25, 1e-9));
    });

    test('out-of-range numbers are clamped to what the controls offer', () {
      final low = spec(const {
        'response_ms': 0,
        'hold_s': -3,
        'fall_db_s': 0.1,
      }).spectrumBallistics;
      expect(low.responseSeconds, SpectrumBallistics.minResponseSeconds);
      expect(low.holdSeconds, 0);
      expect(low.fallDbPerSecond, SpectrumBallistics.minFallDbPerSecond);

      final high = spec(const {
        'response_ms': 99999,
        'hold_s': 600,
        'fall_db_s': 10000,
      }).spectrumBallistics;
      expect(high.responseSeconds, SpectrumBallistics.maxResponseSeconds);
      expect(high.holdSeconds, SpectrumBallistics.maxFiniteHoldSeconds);
      expect(high.fallDbPerSecond, SpectrumBallistics.maxFallDbPerSecond);
    });

    test('"infinite" holds forever, and survives a JSON round trip', () {
      final original = spec(const {'hold_s': SpectrumBallistics.infiniteHold});
      expect(original.spectrumBallistics.holdsForever, isTrue);
      final again = ModuleSpec.fromJson(original.toJson())!;
      expect(again.spectrumBallistics.holdsForever, isTrue);
    });

    test('values of the wrong type read as absent', () {
      final b = spec(const {
        'response_ms': 'fast',
        'hold_s': true,
        'fall_db_s': null,
      }).spectrumBallistics;
      expect(b, const SpectrumBallistics());
    });
  });

  group('ScopeSpan', () {
    ModuleSpec spec(Map<String, Object?> options) =>
        _spec(ModuleKind.oscilloscope, options);

    test('without roll_s it is the time base preset, triggered or not', () {
      expect(spec(const {'timeBase': '20ms'}).scopeSpan.isTriggered, isTrue);
      final rolling = spec(const {'timeBase': '2s'}).scopeSpan;
      expect(rolling.isTriggered, isFalse);
      expect(rolling.seconds, 2.0);
      expect(rolling.label, '2 s');
    });

    test('roll_s replaces the preset, always rolls, and is clamped', () {
      final span = spec(const {'timeBase': '20ms', 'roll_s': 3.5}).scopeSpan;
      expect(span.isTriggered, isFalse);
      expect(span.seconds, 3.5);
      expect(span.label, '3.5 s');
      expect(
        spec(const {'roll_s': 0.01}).scopeSpan.seconds,
        ScopeSpan.minRollSeconds,
      );
      expect(
        spec(const {'roll_s': 60}).scopeSpan.seconds,
        ScopeSpan.maxRollSeconds,
      );
      expect(spec(const {'roll_s': 0.75}).scopeSpan.label, '750 ms');
    });
  });
}
