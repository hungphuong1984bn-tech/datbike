/// Điểm tích hợp với MÀN HÌNH ĐỒNG HỒ NGUYÊN BẢN của xe.
/// Chưa có giao thức hiển thị được xác minh nên bản hiện tại KHÔNG gửi gì lên xe.
/// Khi có tài liệu chính thức, viết một lớp cài đặt interface này.
class ClusterFrame {
  final double? speedKmh;
  final int? batteryPercent;
  final String? turnText;
  const ClusterFrame({this.speedKmh, this.batteryPercent, this.turnText});
}

abstract interface class ClusterDisplayLink {
  bool get isSupported;

  /// Trả về false nếu không gửi được.
  Future<bool> send(ClusterFrame frame);
}

class UnsupportedClusterDisplayLink implements ClusterDisplayLink {
  const UnsupportedClusterDisplayLink();

  @override
  bool get isSupported => false;

  @override
  Future<bool> send(ClusterFrame frame) async => false;
}
