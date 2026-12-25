// Khảo sát BLE CHỈ ĐỌC: không ghi, không đăng ký notify.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/ble/ble_permissions.dart';
import '../../core/ble/gatt.dart';
import '../../core/ble/survey_report.dart';

class BleSurveyScreen extends StatefulWidget {
  const BleSurveyScreen({super.key});

  @override
  State<BleSurveyScreen> createState() => _BleSurveyScreenState();
}

class _BleSurveyScreenState extends State<BleSurveyScreen> {
  static const _known = [
    Gatt.dashboardService,
    Gatt.authService,
    Gatt.infoService,
    Gatt.otaService,
    Gatt.programmingService,
    Gatt.chargingService,
  ];

  final _log = StringBuffer();
  List<ScanResult> _found = [];
  StreamSubscription<List<ScanResult>>? _sub;
  bool _busy = false;
  String _status = 'Bấm Quét. Để xe đứng yên khi khảo sát.';

  @override
  void dispose() {
    _sub?.cancel();
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  Future<void> _scan() async {
    if (!await BlePermissions.ensure()) {
      if (mounted) setState(() => _status = 'Chưa được cấp quyền Bluetooth');
      return;
    }
    try {
      await _sub?.cancel();
      _sub = FlutterBluePlus.scanResults.listen((r) {
        if (mounted) setState(() => _found = [...r]..sort((a, b) => b.rssi.compareTo(a.rssi)));
      });
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 8));
      if (mounted) setState(() => _status = 'Đang quét 8 giây, chọn thiết bị cần khảo sát');
    } catch (e) {
      if (mounted) setState(() => _status = 'Lỗi quét: $e');
    }
  }

  Future<void> _survey(BluetoothDevice d, String name, AdvertisementData? adv) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = 'Đang khảo sát $name…';
    });
    final wasConnected = d.isConnected;
    _log.writeln('\n=== ${redact(name)} | ${DateTime.now()} ===');
    if (adv != null) {
      _log.writeln('quang ba service: ${adv.serviceUuids.join(', ')}');
      adv.manufacturerData.forEach((id, v) => _log.writeln('manufacturer $id: ${describeValue(v)}'));
    }
    try {
      await FlutterBluePlus.stopScan();
      if (!wasConnected) {
        await d.connect(license: License.nonprofit, timeout: const Duration(seconds: 15), mtu: null, autoConnect: false);
      }
      for (final s in await d.discoverServices()) {
        final known = _known.contains(s.uuid.str128.toLowerCase());
        _log.writeln('SERVICE ${s.uuid.str128}${known ? ' (đã biết)' : ''}');
        for (final c in s.characteristics) {
          final p = c.properties;
          final props = [
            if (p.read) 'read',
            if (p.write) 'write',
            if (p.writeWithoutResponse) 'writeNoResp',
            if (p.notify) 'notify',
            if (p.indicate) 'indicate',
          ].join(',');
          _log.writeln('  CHAR ${c.uuid.str128} [$props]');
          // Chỉ đọc giá trị ở service chưa biết, tránh chạm dữ liệu xác thực của xe.
          if (!known && p.read) {
            try {
              _log.writeln('    ${describeValue(await c.read(timeout: 3))}');
            } catch (e) {
              _log.writeln('    không đọc được: $e');
            }
          }
        }
      }
      _status = 'Xong $name. Bấm Chia sẻ để gửi log.';
    } catch (e) {
      _log.writeln('LOI: $e');
      _status = 'Lỗi: $e';
    } finally {
      // Không ngắt kết nối mà màn hình khác đang dùng.
      if (!wasConnected) {
        try {
          await d.disconnect();
        } catch (_) {}
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final devices = <(BluetoothDevice, String, AdvertisementData?)>[
      for (final d in FlutterBluePlus.connectedDevices) (d, '${d.platformName} (đang kết nối)', null),
      for (final r in _found)
        if (!r.device.isConnected)
          (r.device, r.device.platformName.isEmpty ? r.device.remoteId.str : r.device.platformName, r.advertisementData),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Khảo sát BLE (chỉ đọc)'), actions: [
        IconButton(
          icon: const Icon(Icons.share),
          onPressed: _log.isEmpty || _busy ? null : () => SharePlus.instance.share(ShareParams(text: _log.toString())),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(onPressed: _busy ? null : _scan, label: const Text('Quét')),
      body: ListView(children: [
        ListTile(title: Text(_status)),
        for (final (d, name, adv) in devices)
          ListTile(title: Text(name), subtitle: Text(d.remoteId.str), onTap: () => _survey(d, name, adv)),
      ]),
    );
  }
}
