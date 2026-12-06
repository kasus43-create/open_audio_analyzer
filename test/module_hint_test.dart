// SPDX-License-Identifier: GPL-3.0-or-later
//
// The one-line description under a module's title — 「這在量什麼」.
//
// Two promises, both about what the line must not cost: it is drawn only when
// asked for, so a caller that knows nothing about it draws the module as it
// always has; and it gives way on a module too short to keep both it and a
// readable body, rather than pushing a legal module into `TOO SMALL`.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oaa/src/canvas/module_descriptions.dart';
import 'package:oaa/src/canvas/module_host.dart';
import 'package:oaa/src/clock/meter_clock.dart';
import 'package:oaa_core/oaa_core.dart';
import 'package:oaa_ui/oaa_ui.dart';

import 'support/fake_source.dart';

const _spec = ModuleSpec(
  id: 'box',
  kind: ModuleKind.numberBox,
  rect: GridRect(column: 0, row: 0, columns: 4, rows: 2),
  options: {'metric': 'lufs_s'},
);

class _Harness extends StatefulWidget {
  const _Harness({required this.height, required this.showHint});

  final double height;
  final bool showHint;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness>
    with SingleTickerProviderStateMixin {
  final FakeSource source = FakeSource();
  late final MeterClock clock = MeterClock(engine: source, vsync: this);

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: OaaTheme(
      colors: OaaColors.precisionInstrument,
      child: Center(
        child: SizedBox(
          width: 320,
          height: widget.height,
          child: ModuleHost(
            spec: _spec,
            engine: source,
            clock: clock,
            calibration: BuiltInCalibrations.fallback,
            naming: DynamicsNaming.defaultNaming,
            selected: false,
            onMenu: null,
            showHint: widget.showHint,
          ),
        ),
      ),
    ),
  );
}

void main() {
  final hint = moduleDescription(
    ModuleKind.numberBox,
    metric: Metric.lufsShort,
  );

  testWidgets('a Number Box describes the metric it shows', (tester) async {
    expect(hint, metricDescription(Metric.lufsShort));
    await tester.pumpWidget(const _Harness(height: 160, showHint: true));
    expect(find.text(hint), findsOneWidget);
  });

  testWidgets('no description unless asked for', (tester) async {
    await tester.pumpWidget(const _Harness(height: 160, showHint: false));
    expect(find.text(hint), findsNothing);
  });

  testWidgets('the description gives way on a module too short for both', (
    tester,
  ) async {
    // Tall enough for the title bar, the inset and a Number Box's minimum
    // body, and not for the description strip as well.
    final short =
        ModuleFrame.titleBarHeight +
        2 * Space.smd +
        ModuleKind.numberBox.minBodyHeight +
        ModuleFrame.hintHeight / 2;
    await tester.pumpWidget(_Harness(height: short, showHint: true));
    expect(find.text(hint), findsNothing);
    expect(find.text('TOO SMALL'), findsNothing);
  });
}
