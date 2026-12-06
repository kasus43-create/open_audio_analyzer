// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:oaa_core/oaa_core.dart';
import 'package:oaa_ui/oaa_ui.dart';

/// Opens the spectrum analyser's ballistics: response time, hold time and fall
/// rate, each a slider.
///
/// [onOption] writes one of the module's options back into the layout, the
/// same callback the menu's rows use. It is called once per committed change —
/// at the end of a drag or on a key press — never per pointer event, for the
/// reason on [OaaSlider]: the canvas's undo history and autosave watch the
/// layout, and a tablet on the other end of a socket would receive one layout
/// per pixel dragged.
Future<void> showSpectrumBallisticsPanel(
  BuildContext context, {
  required SpectrumBallistics initial,
  required SpectrumResponse response,
  required void Function(String key, Object? value) onOption,
}) => showOaaPanel<void>(
  context: context,
  builder: (context) => SpectrumBallisticsPanel(
    initial: initial,
    response: response,
    onOption: onOption,
  ),
);

/// The panel itself. See [showSpectrumBallisticsPanel].
///
/// **Sliders in a panel rather than on the module**, unlike the oscilloscope's
/// height and trigger level. Those two are chosen by watching the picture move
/// under the thumb; these three are chosen once per kind of material and left,
/// and three more strips along the bottom of a spectrum would take the room
/// its lowest octaves are drawn in. The panel has no scrim over the canvas —
/// see `showOaaPanel` — so the analyser is still visible beside it while a
/// value is dragged, and the live value is what it draws once committed.
class SpectrumBallisticsPanel extends StatefulWidget {
  const SpectrumBallisticsPanel({
    required this.initial,
    required this.response,
    required this.onOption,
    super.key,
  });

  final SpectrumBallistics initial;

  /// The Response menu's preset, which the time constant replaces while it is
  /// set. Shown so the slider opens where the curve already is.
  final SpectrumResponse response;

  final void Function(String key, Object? value) onOption;

  @override
  State<SpectrumBallisticsPanel> createState() =>
      _SpectrumBallisticsPanelState();
}

class _SpectrumBallisticsPanelState extends State<SpectrumBallisticsPanel> {
  late double _responseMs;
  late double _holdSeconds;
  late bool _holdForever;
  late double _fall;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _responseMs = (initial.timeConstantFor(widget.response) * 1000)
        .clamp(
          SpectrumBallistics.minResponseSeconds * 1000,
          SpectrumBallistics.maxResponseSeconds * 1000,
        )
        .toDouble();
    _holdForever = initial.holdsForever;
    _holdSeconds = initial.holdsForever
        ? SpectrumBallistics.defaultHoldSeconds
        : initial.holdSeconds;
    _fall = initial.fallDbPerSecond;
  }

  static String _ms(double ms) => '${ms.round()} ms';
  static String _seconds(double s) => '${s.toStringAsFixed(1)} s';
  static String _dbPerSecond(double v) => '${v.round()} dB/s';

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Spectrum ballistics',
      width: 460,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelSection(
            title: 'Curve',
            // The first section sits under the panel's own title rule.
            ruled: false,
            children: [
              _SliderRow(
                label: 'Response time · 反應時間',
                note:
                    'How long the drawn curve takes to follow a change — the '
                    'time to cover 63% of a step. Every frame the engine '
                    'publishes is still drawn; this averages them, it does not '
                    'skip any. Choosing a row in the Response menu goes back '
                    'to that preset.',
                value: _responseMs,
                min: SpectrumBallistics.minResponseSeconds * 1000,
                max: SpectrumBallistics.maxResponseSeconds * 1000,
                step: 10,
                format: _ms,
                onChanged: (v) => setState(() => _responseMs = v),
                onChangeEnd: (v) {
                  setState(() => _responseMs = v);
                  widget.onOption('response_ms', v.roundToDouble());
                },
              ),
            ],
          ),
          PanelSection(
            title: 'Peak hold',
            children: [
              PanelRow(
                label: 'Hold forever · 永久保持',
                note:
                    'The line keeps the highest level each band has reached '
                    'until the measurement is reset.',
                child: OaaToggle(
                  semanticLabel: 'Hold forever',
                  value: _holdForever,
                  onChanged: (on) {
                    setState(() => _holdForever = on);
                    widget.onOption(
                      'hold_s',
                      on ? SpectrumBallistics.infiniteHold : _holdSeconds,
                    );
                  },
                ),
              ),
              _SliderRow(
                label: 'Hold time · 保持時間',
                note: 'How long the line stays at a maximum before it falls.',
                value: _holdSeconds,
                min: 0,
                max: SpectrumBallistics.maxFiniteHoldSeconds,
                step: 0.5,
                format: _seconds,
                enabled: !_holdForever,
                onChanged: (v) => setState(() => _holdSeconds = v),
                onChangeEnd: (v) {
                  // Half-second steps, so a preset reads 2.5 and not
                  // 2.4871093.
                  final snapped = (v * 2).round() / 2;
                  setState(() => _holdSeconds = snapped);
                  widget.onOption('hold_s', snapped);
                },
              ),
              _SliderRow(
                label: 'Fall rate · 落下速度',
                note: 'How fast the line comes down once the hold time is up.',
                value: _fall,
                min: SpectrumBallistics.minFallDbPerSecond,
                max: SpectrumBallistics.maxFallDbPerSecond,
                step: 1,
                format: _dbPerSecond,
                enabled: !_holdForever,
                onChanged: (v) => setState(() => _fall = v),
                onChangeEnd: (v) {
                  setState(() => _fall = v.roundToDouble());
                  widget.onOption('fall_db_s', v.roundToDouble());
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Opens the oscilloscope's scroll speed: how many seconds the width holds while
/// the display rolls, on a slider from [ScopeSpan.minRollSeconds] to
/// [ScopeSpan.maxRollSeconds].
///
/// [onOption] writes `roll_s`, once per committed change, for the reason on
/// [showSpectrumBallisticsPanel].
Future<void> showScopeScrollPanel(
  BuildContext context, {
  required ScopeSpan initial,
  required void Function(String key, Object? value) onOption,
}) => showOaaPanel<void>(
  context: context,
  builder: (context) => ScopeScrollPanel(initial: initial, onOption: onOption),
);

/// The panel itself. See [showScopeScrollPanel].
class ScopeScrollPanel extends StatefulWidget {
  const ScopeScrollPanel({
    required this.initial,
    required this.onOption,
    super.key,
  });

  final ScopeSpan initial;
  final void Function(String key, Object? value) onOption;

  @override
  State<ScopeScrollPanel> createState() => _ScopeScrollPanelState();
}

class _ScopeScrollPanelState extends State<ScopeScrollPanel> {
  late double _seconds = widget.initial.seconds
      .clamp(ScopeSpan.minRollSeconds, ScopeSpan.maxRollSeconds)
      .toDouble();

  /// Tenths of a second, so a preset reads 2.5 and not 2.4871093.
  static double _snap(double s) => (s * 10).round() / 10;

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Waveform scroll speed',
      width: 460,
      onClose: () => Navigator.of(context).pop(),
      child: PanelSection(
        title: 'Scroll',
        ruled: false,
        children: [
          _SliderRow(
            label: 'Width holds · 畫面寬度',
            note:
                'How many seconds of audio fit across the width while the '
                'waveform scrolls. More seconds scroll slower; fewer scroll '
                'faster. Every measurement is drawn either way. Choosing a '
                'Time base preset goes back to it.',
            value: _seconds,
            min: ScopeSpan.minRollSeconds,
            max: ScopeSpan.maxRollSeconds,
            step: 0.1,
            format: (s) => ScopeSpan.formatSeconds(_snap(s)),
            onChanged: (v) => setState(() => _seconds = v),
            onChangeEnd: (v) {
              final snapped = _snap(v);
              setState(() => _seconds = snapped);
              widget.onOption('roll_s', snapped);
            },
          ),
        ],
      ),
    );
  }
}

/// A label, its value, a note and a slider under them.
class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.note,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.format,
    required this.onChanged,
    required this.onChangeEnd,
    this.enabled = true,
  });

  final String label;
  final String note;
  final double value;
  final double min;
  final double max;
  final double step;
  final String Function(double) format;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = OaaTheme.of(context);
    return PanelRow(
      label: label,
      note: note,
      child: SizedBox(
        width: Space.xxxl * 3,
        child: Row(
          children: [
            Expanded(
              child: OaaSlider(
                value: math.min(max, math.max(min, value)),
                min: min,
                max: max,
                step: step,
                enabled: enabled,
                semanticLabel: label,
                format: format,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
              ),
            ),
            const SizedBox(width: Space.sm),
            SizedBox(
              width: Space.xxxl,
              child: Text(
                format(value),
                textAlign: TextAlign.right,
                style: OaaType.readingSmall.copyWith(
                  color: enabled ? colors.textPrimary : colors.textFaint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
