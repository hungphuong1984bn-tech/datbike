import 'dart:math';

typedef Geo = ({double lat, double lng});

/// Tính chỉ dẫn từ vị trí GPS và tuyến đã lập. Dart thuần.
class TurnGuide {
  final List<Geo> line;
  final List<double> _cum = [0];
  final List<double> _stepAt = [];

  TurnGuide(this.line, List<Geo> stepPoints) {
    for (var i = 1; i < line.length; i++) {
      _cum.add(_cum.last + _project(line[i], line[i - 1], line[i - 1]).off);
    }
    // Mỗi điểm rẽ khớp với đỉnh gần nhất, chỉ tìm về phía trước.
    var from = 0;
    for (final s in stepPoints) {
      var best = from;
      var bestD = double.infinity;
      for (var i = from; i < line.length; i++) {
        final d = _project(s, line[i], line[i]).off;
        if (d < bestD) {
          best = i;
          bestD = d;
        }
        if (bestD < 5 && d > 30) break;
      }
      _stepAt.add(_cum[best]);
      from = best;
    }
  }

  /// Khoảng cách từ p tới đoạn a-b (mét) và tỉ lệ vị trí hình chiếu.
  static ({double off, double t}) _project(Geo p, Geo a, Geo b) {
    const m = 111320.0;
    final k = m * cos(p.lat * pi / 180);
    final ax = (a.lng - p.lng) * k, ay = (a.lat - p.lat) * m;
    final dx = (b.lng - a.lng) * k, dy = (b.lat - a.lat) * m;
    final len = dx * dx + dy * dy;
    final t = len == 0 ? 0.0 : (-(ax * dx + ay * dy) / len).clamp(0.0, 1.0);
    final x = ax + t * dx, y = ay + t * dy;
    return (off: sqrt(x * x + y * y), t: t);
  }

  /// `step` = null khi không còn điểm rẽ phía trước.
  ({double offRouteM, double remainingM, int? step, double toStepM}) locate(Geo p) {
    var off = double.infinity;
    var along = 0.0;
    for (var i = 0; i + 1 < line.length; i++) {
      final r = _project(p, line[i], line[i + 1]);
      if (r.off < off) {
        off = r.off;
        along = _cum[i] + r.t * (_cum[i + 1] - _cum[i]);
      }
    }
    final next = _stepAt.indexWhere((s) => s > along + 5);
    return (
      offRouteM: off,
      remainingM: _cum.last - along,
      step: next < 0 ? null : next,
      toStepM: next < 0 ? _cum.last - along : _stepAt[next] - along,
    );
  }
}

/// Lập lại tuyến sau 3 lần liên tiếp lệch > 50 m, cách lần trước ít nhất 20 giây.
class RerouteGate {
  int _count = 0;
  DateTime? _last;

  bool update(double offRouteM, double accuracyM, DateTime now) {
    if (accuracyM > 35) return false;
    _count = offRouteM > 50 ? _count + 1 : 0;
    if (_count < 3) return false;
    if (_last != null && now.difference(_last!) < const Duration(seconds: 20)) return false;
    _last = now;
    _count = 0;
    return true;
  }
}
