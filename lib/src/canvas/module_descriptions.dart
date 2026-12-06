// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:oaa_core/oaa_core.dart';

/// What each module measures, in one line of Traditional Chinese —
/// 「這在量什麼」 — for the description strip under a module's title.
///
/// **Words about the meter, never a reading.** Every line describes the
/// quantity and how to read the picture; none of them states a value, a
/// verdict or a target, because a sentence that said "you are within target"
/// would be a measurement nobody made. Where a module's verdict depends on the
/// delivery target, the line says that it does, not what it is.
///
/// One line each, kept short enough to fit a module at its default width;
/// [ModuleFrame] ellipsises anything longer rather than wrapping into the plot.
///
/// The Number Box describes the measurement it is set to show rather than
/// itself — see [metricDescription].
///
/// Exhaustive on purpose, like `ModuleHost._meter`: no default arm, so the
/// fifteenth module kind is named by the compiler here too rather than showing
/// up with no description.
String moduleDescription(ModuleKind kind, {Metric? metric}) => switch (kind) {
  // The Number Box describes the measurement it is set to, because "a
  // number" tells a newcomer nothing about whether it is loudness or a peak.
  // The Alert Meter prints its metric's name in the body already.
  ModuleKind.numberBox => metricDescription(metric ?? kind.defaultMetric),
  ModuleKind.alertMeter => '盯住一個量測值，顯示到目前為止最差的一次',
  ModuleKind.lufsMeter => '瞬時、短期、整體三種響度（LUFS）並排在同一刻度上',
  ModuleKind.digitalMeter => '每個聲道的取樣峰值與平均（RMS）電平',
  ModuleKind.superMeter => '響度和動態畫在同一個半圓錶上，在真實峰值處交會',
  ModuleKind.vuMeter => '模擬指針式 VU 表，反應較慢，看的是平均音量感',
  ModuleKind.validator => '逐項對照交付目標，列出每一項是否符合',
  ModuleKind.histogram => '響度隨時間的變化，以及哪些時段超過目標',
  ModuleKind.loudnessDistribution => '整段節目在各個響度上停留了多久',
  ModuleKind.spectrumAnalyzer => '各頻率的音量高低，上方較淡的細線是峰值保持',
  ModuleKind.spectrogram => '頻率隨時間的變化，越亮代表該頻率越大聲',
  ModuleKind.oscilloscope => '音訊波形本身，可依頻率上色（低紅、中綠、高藍）或用單色',
  ModuleKind.phaseScope => '左右聲道的關係，越接近直立線越接近單聲道',
  ModuleKind.stereoCloud => '每個頻率落在左右哪裡，看最近兩秒的立體聲分布',
};

/// What one [Metric] is, in a short phrase — the definitions of
/// `docs/METRICS.md`, said in words. Exhaustive for the same reason as above.
String metricDescription(Metric metric) => switch (metric) {
  Metric.lufsMomentary => '瞬時響度：最近 0.4 秒的平均響度',
  Metric.lufsShort => '短期響度：最近 3 秒的平均響度',
  Metric.lufsIntegrated => '整體響度：從重設起整段的平均響度，平台看的就是這個',
  Metric.loudnessRange => '響度範圍：大聲段落和小聲段落差多少',
  Metric.truePeak => '真實峰值：最近 3 秒取樣點之間的最高峰',
  Metric.truePeakMax => '真實峰值最大值：從重設起最高的一次',
  Metric.samplePeakMax => '取樣峰值最大值：從重設起最大的取樣值',
  Metric.peak => '取樣峰值：目前最大的取樣值（含保持與回落）',
  Metric.rms => '平均電平（RMS）：約 300 ms 平滑後的平均能量',
  Metric.crestFactor => '峰均比：峰值比平均高多少，越小越扁',
  Metric.odrShort => '短期動態：真實峰值減短期響度，越小壓得越扁',
  Metric.odrIntegrated => '整體動態：最高真實峰值減整體響度',
  Metric.correlation => '相位相關：+1 是單聲道，0 不相關，−1 相位相反',
  Metric.balance => '左右平衡：−1 全左，0 置中，+1 全右',
};
