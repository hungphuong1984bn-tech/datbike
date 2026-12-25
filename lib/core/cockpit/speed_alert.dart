/// Cảnh báo vượt giới hạn do NGƯỜI DÙNG đặt (không phải giới hạn theo biển báo).
class SpeedAlertEngine {
  static const double hysteresisKmh = 3;
  static const Duration repeat = Duration(seconds: 5);

  bool _over = false;
  DateTime? _lastPulse;

  /// [kmh] null = mất dữ liệu; [limitKmh] <= 0 = tắt.
  /// `pulse` = true khi cần phát rung/âm thanh ở lần gọi này.
  ({bool over, bool pulse}) update(double? kmh, int limitKmh, DateTime now) {
    if (kmh == null || limitKmh <= 0) {
      _over = false;
    } else if (kmh > limitKmh) {
      _over = true;
    } else if (kmh <= limitKmh - hysteresisKmh) {
      _over = false;
    }
    if (!_over) {
      _lastPulse = null;
      return (over: false, pulse: false);
    }
    final pulse = _lastPulse == null || now.difference(_lastPulse!) >= repeat;
    if (pulse) _lastPulse = now;
    return (over: true, pulse: pulse);
  }
}
