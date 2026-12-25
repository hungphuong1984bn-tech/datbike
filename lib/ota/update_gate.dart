import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'update_service.dart';

class UpdateGate extends StatefulWidget {
  const UpdateGate({super.key, required this.child});
  final Widget child;
  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  final _service = UpdateService();
  UpdateManifest? _m;
  DateTime? _last;
  Timer? _timer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.cached().then((m) {
      if (mounted && m != null) setState(() => _m ??= m);
      _check();
    });
    _timer = Timer.periodic(const Duration(hours: 6), (_) => _check());
  }

  Future<void> _check() async {
    final now = DateTime.now();
    if (_last != null && now.difference(_last!).inMinutes < 15) return;
    _last = now;
    final m = await _service.check();
    if (mounted && m != null) setState(() => _m = m);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _check();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = _m;
    final must = m?.mustUpdate ?? false;
    final show = m != null && (must || (!_dismissed && (m.hasNewApk || m.banner.isNotEmpty)));
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(children: [
        // Giữ nguyên app bên dưới để không mất trạng thái; chặn hẳn khi bắt buộc.
        if (!must) Positioned.fill(child: widget.child),
        if (show)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            top: must ? 0 : null,
            child: _panel(m, must),
          ),
      ]),
    );
  }

  Widget _panel(UpdateManifest m, bool must) => Theme(
        data: ThemeData.dark(),
        child: Material(
          color: const Color(0xFF0B1426),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: must ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('THBIKE', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  if (m.hasNewApk) ...[
                    Text(must ? 'Bắt buộc cập nhật' : 'Đã có phiên bản mới'),
                    Text('$appVersion ($appBuild) → ${m.latestVersion} (${m.latestBuild})'),
                    Text(m.notes, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => launchUrl(m.apkUrl, mode: LaunchMode.externalApplication),
                      child: const Text('CẬP NHẬT NGAY'),
                    ),
                  ],
                  if (m.banner.isNotEmpty) Text(m.banner, textAlign: TextAlign.center),
                  if (!must)
                    TextButton(
                      onPressed: () => setState(() => _dismissed = true),
                      child: const Text('Đóng'),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}
