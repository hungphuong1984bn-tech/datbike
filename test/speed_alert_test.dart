import 'package:flutter_test/flutter_test.dart';
import 'package:mybike_app/core/cockpit/cluster_display_link.dart';
import 'package:mybike_app/core/cockpit/speed_alert.dart';

void main() {
  final t = DateTime(2026);
  DateTime at(int s) => t.add(Duration(seconds: s));

  test('vượt giới hạn, trễ 3 km/h, lặp mỗi 5 giây', () {
    final e = SpeedAlertEngine();
    expect(e.update(50, 50, at(0)).over, false);
    expect(e.update(51, 50, at(1)), (over: true, pulse: true));
    expect(e.update(49, 50, at(2)), (over: true, pulse: false));
    expect(e.update(55, 50, at(6)), (over: true, pulse: true));
    expect(e.update(47, 50, at(7)).over, false);
  });

  test('mất dữ liệu hoặc tắt thì không cảnh báo', () {
    final e = SpeedAlertEngine();
    e.update(60, 50, at(0));
    expect(e.update(null, 50, at(1)).over, false);
    expect(e.update(60, 0, at(2)).over, false);
  });

  test('chưa hỗ trợ màn zin thì không báo gửi thành công', () async {
    const link = UnsupportedClusterDisplayLink();
    expect(link.isSupported, false);
    expect(await link.send(const ClusterFrame(speedKmh: 30)), false);
  });
}
