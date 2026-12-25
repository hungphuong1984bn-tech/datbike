/// Định dạng log khảo sát BLE. Dart thuần.
/// Che chuỗi giống số khung (17 ký tự chữ-số) trước khi chia sẻ.
String redact(String s) => s.replaceAll(RegExp(r'\b[A-HJ-NPR-Z0-9]{17}\b'), '<SO-KHUNG>');

String describeValue(List<int> v) {
  final head = v.take(64).toList();
  final hex = head.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
  final text = String.fromCharCodes(head.map((b) => b >= 32 && b < 127 ? b : 46));
  // Có số khung dạng chữ thì bỏ luôn hex, vì hex cũng chứa số khung.
  if (redact(text) != text) return '${v.length} byte | ${redact(text)}';
  return '${v.length} byte | $hex | $text';
}
