# Kết nối DatBike và màn đồng hồ

- **Trong app THBIKE:** bật Bluetooth và Vị trí, kết nối xe ở màn quét, mở Dashboard rồi bấm biểu tượng đồng hồ (`/cluster`). Đặt cảnh báo tốc độ trong phần cài đặt đồng hồ.
- **Trên màn đồng hồ zin:** CHƯA hỗ trợ. THBIKE không gửi dữ liệu hiển thị lên xe. `lib/core/cockpit/cluster_display_link.dart` là điểm chờ tích hợp khi có giao thức chính thức.
- **Cảnh báo tốc độ:** dùng giới hạn bạn tự đặt, không phải biển báo. Cảnh báo chỉ chạy khi đang mở màn đồng hồ.
