// SPDX-License-Identifier: GPL-3.0-or-later
//
// The analyser's hold time and fall rate as settings — `SpectrumBallistics`.
//
// The same arrangement as `spectrum_hold_test.dart`: one programme loud across
// every band and then, without any discontinuity in the clock, at the floor —
// so after the drop the curve is on the bottom of the plot and the only thing
// that can still be standing in the top is the hold. Whether it is, after a
// known stretch of engine time, is the whole assertion.

import 'dart:io';
import 'dart:typed_data';

import 'package:oaa/src/clock/meter_clock.dart';
import 'package:oaa/src/modules/spectrum_analyzer.dart';
import 'package:oaa_core/oaa_core.dart';
import 'package:oaa_ui/oaa_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _colors = OaaColors.precisionInstrument;
const Size _size = Size(420, 260);

class _Source implements MeterSource {
  _Source() {
    _loud.fillRange(0, _loud.length, -6);
    _quiet.fillRange(0, _quiet.length, -85);
  }

  final Float32List _loud = Float32List(MeterShape.spectrumBands);
  final Float32List _quiet = Float32List(MeterShape.spectrumBands);

  bool loud = true;
  int _generation = 1;
  double _elapsed = 0;

  /// One published frame per tick of the clock, 1/47 s of engine time apart
  /// — the rate the engine publishes at 48 kHz. Advanced in [refresh] rather
  /// than on a read, because the painter reads the spectrum more than once a
  /// frame and engine time must not run faster for it.
  @override
  Float32List spectrumOf(SpectrumSource source) => loud ? _loud : _quiet;

  @override
  bool get hasSpectrum => true;
  @override
  int get generation => _generation;
  @override
  double get elapsedSeconds => _elapsed;
  @override
  Transport transport = Transport.none;
  @override
  bool refresh() {
    _generation++;
    _elapsed += 1 / 47;
    return true;
  }

  @override
  bool get hasOverrun => false;
  @override
  bool get isRunning => true;
  @override
  int get sampleRate => 48000;
  @override
  int get channels => 2;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Harness extends StatefulWidget {
  const _Harness({
    required this.source,
    required this.boundary,
    required this.ballistics,
  });

  final _Source source;
  final GlobalKey boundary;
  final SpectrumBallistics ballistics;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness>
    with SingleTickerProviderStateMixin {
  late final MeterClock clock = MeterClock(engine: widget.source, vsync: this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: OaaTheme(
      colors: _colors,
      child: Material(
        color: _colors.background,
        child: Center(
          child: RepaintBoundary(
            key: widget.boundary,
            child: SizedBox(
              width: _size.width,
              height: _size.height,
              child: ModuleFrame(
                title: 'SPECTRUM',
                child: SpectrumAnalyzerModule(
                  engine: widget.source,
                  clock: clock,
                  response: SpectrumResponse.fast,
                  ballistics: widget.ballistics,
                  tilt: SpectrumTilt.db0,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Loud for a few frames, then quiet for [quietSeconds] of engine time, and
/// whether anything accent-coloured is left across the top of the plot.
Future<bool> _holdStillHigh(
  WidgetTester tester,
  SpectrumBallistics ballistics, {
  required double quietSeconds,
}) async {
  await _loadFonts();
  final source = _Source();
  final boundary = GlobalKey();
  await tester.pumpWidget(
    _Harness(source: source, boundary: boundary, ballistics: ballistics),
  );
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 17));
  }
  expect(
    await _accentInkAcrossTheTop(tester, boundary),
    isTrue,
    reason: 'the loud signal never drew a curve in the top of the plot',
  );

  source.loud = false;
  final frames = (quietSeconds * 47).ceil();
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 17));
  }
  return _accentInkAcrossTheTop(tester, boundary);
}

void main() {
  testWidgets('an infinite hold is still standing long after the drop', (
    tester,
  ) async {
    expect(
      await _holdStillHigh(
        tester,
        const SpectrumBallistics(holdSeconds: double.infinity),
        // Twice the longest finite hold plus a full fall at the slowest rate
        // would still have let a finite hold go; this is far past the default.
        quietSeconds: 4,
      ),
      isTrue,
      reason: 'the hold fell although it was set to hold forever',
    );
  });

  testWidgets('no hold time and the fastest fall clear the top quickly', (
    tester,
  ) async {
    // 79 dB to fall at 60 dB/s is 1.3 s; the default 1.5 s hold and 12 dB/s
    // would still be standing at the top after 2 s.
    expect(
      await _holdStillHigh(
        tester,
        const SpectrumBallistics(holdSeconds: 0, fallDbPerSecond: 60),
        quietSeconds: 2,
      ),
      isFalse,
      reason: 'the hold did not fall at the rate it was set to',
    );
  });

  testWidgets('the default hold is still up two seconds after the drop', (
    tester,
  ) async {
    // The control for the case above: the same two seconds, the defaults.
    expect(
      await _holdStillHigh(tester, const SpectrumBallistics(), quietSeconds: 2),
      isTrue,
    );
  });
}

/// Whether the curve or its hold is drawn across the top of the plot. See the
/// helper of the same name in `spectrum_hold_test.dart` for why by colour.
Future<bool> _accentInkAcrossTheTop(
  WidgetTester tester,
  GlobalKey boundary,
) async {
  final render =
      boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  var found = false;
  await tester.runAsync(() async {
    final image = await render.toImage();
    final data = (await image.toByteData())!;
    final width = render.size.width.round();
    final top = (ModuleFrame.titleBarHeight + Space.smd).round();
    final bottom = (_size.height * 0.33).round();
    for (var y = top; y < bottom && !found; y++) {
      for (var x = width ~/ 4; x < width ~/ 2; x++) {
        final offset = ((y * width) + x) * 4;
        final red = data.getUint8(offset);
        final green = data.getUint8(offset + 1);
        if (green > red + 8) {
          found = true;
          break;
        }
      }
    }
    image.dispose();
  });
  return found;
}

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(
        Future<ByteData>.value(
          ByteData.sublistView(File(path).readAsBytesSync()),
        ),
      );
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
  ]);
  await load('Google Sans Code', [
    'assets/fonts/GoogleSansCode-Regular.ttf',
    'assets/fonts/GoogleSansCode-Medium.ttf',
  ]);
}
