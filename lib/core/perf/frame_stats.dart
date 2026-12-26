import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Geliştirme derlemelerinde kare sürelerini toplar ve 120 karede bir
/// p50/p95 özetini günlüğe yazar. Cihazda 60 fps hedefini ölçmek içindir.
class FrameStatsCollector {
  final List<int> _buildUs = <int>[];
  final List<int> _rasterUs = <int>[];
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void stop() {
    if (!_started) return;
    _started = false;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final FrameTiming timing in timings) {
      _buildUs.add(timing.buildDuration.inMicroseconds);
      _rasterUs.add(timing.rasterDuration.inMicroseconds);
    }
    if (_buildUs.length >= 120) {
      final int buildP50 = _percentile(_buildUs, 0.50);
      final int buildP95 = _percentile(_buildUs, 0.95);
      final int rasterP50 = _percentile(_rasterUs, 0.50);
      final int rasterP95 = _percentile(_rasterUs, 0.95);
      debugPrint(
        'X frame stats (n=${_buildUs.length}): '
        'build p50=${buildP50 ~/ 1000}ms p95=${buildP95 ~/ 1000}ms, '
        'raster p50=${rasterP50 ~/ 1000}ms p95=${rasterP95 ~/ 1000}ms',
      );
      _buildUs.clear();
      _rasterUs.clear();
    }
  }

  static int _percentile(List<int> values, double p) {
    if (values.isEmpty) return 0;
    final List<int> sorted = List<int>.of(values)..sort();
    final int index = ((sorted.length - 1) * p).round().clamp(
      0,
      sorted.length - 1,
    );
    return sorted[index];
  }

  static double fpsFromP95Ms(double p95Ms) =>
      p95Ms <= 0 ? 0 : math.min(60, 1000 / p95Ms);
}
