import 'package:flutter_test/flutter_test.dart';
import 'package:mybike_app/core/cockpit/turn_guide.dart';

void main() {
  // Đi về phía bắc ~1,1 km rồi rẽ sang đông ~1,1 km (tại xích đạo).
  const a = (lat: 0.0, lng: 0.0), b = (lat: 0.01, lng: 0.0), c = (lat: 0.01, lng: 0.01);

  test('khoảng cách tới điểm rẽ, quãng còn lại, độ lệch', () {
    final g = TurnGuide([a, b, c], [a, b, c]);
    final s = g.locate((lat: 0.005, lng: 0.0));
    expect(s.step, 1);
    expect(s.toStepM, closeTo(557, 2));
    expect(s.remainingM, closeTo(1670, 3));
    expect(s.offRouteM, lessThan(1));
    expect(g.locate((lat: 0.005, lng: 0.001)).offRouteM, closeTo(111, 1));
  });

  test('chỉ lập lại tuyến sau 3 lần lệch, GPS kém thì bỏ qua', () {
    final gate = RerouteGate(), t = DateTime(2026);
    expect(gate.update(80, 100, t), false);
    expect(gate.update(80, 10, t), false);
    expect(gate.update(80, 10, t), false);
    expect(gate.update(80, 10, t), true);
    for (var i = 0; i < 3; i++) {
      expect(gate.update(80, 10, t.add(const Duration(seconds: 5))), false);
    }
    expect(gate.update(80, 10, t.add(const Duration(seconds: 21))), true);
  });
}
