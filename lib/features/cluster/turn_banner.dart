import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/cockpit/turn_guide.dart';
import '../../core/services/route_service.dart';

class TurnBanner extends StatefulWidget {
  final Position position;
  final LatLng destination;
  final VoidCallback onClose;
  const TurnBanner({super.key, required this.position, required this.destination, required this.onClose});

  @override
  State<TurnBanner> createState() => _TurnBannerState();
}

class _TurnBannerState extends State<TurnBanner> {
  RouteResult? _route;
  TurnGuide? _guide;
  final _gate = RerouteGate();
  bool _busy = false;
  DateTime? _failedAt;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(TurnBanner old) {
    super.didUpdateWidget(old);
    final now = DateTime.now();
    if (old.destination != widget.destination) {
      _route = null;
      _guide = null;
      _failedAt = null;
      _fetch();
    } else if (old.position.timestamp != widget.position.timestamp) {
      final g = _guide;
      if (g == null) {
        if (_failedAt == null || now.difference(_failedAt!) > const Duration(seconds: 20)) _fetch();
      } else if (_gate.update(g.locate(_here).offRouteM, widget.position.accuracy, now)) {
        _fetch();
      }
    }
  }

  Geo get _here => (lat: widget.position.latitude, lng: widget.position.longitude);

  Future<void> _fetch() async {
    if (_busy) return;
    _busy = true;
    final dest = widget.destination;
    try {
      final r = await RouteService.fetch([LatLng(_here.lat, _here.lng), dest]);
      if (!mounted || dest != widget.destination) return;
      setState(() {
        _route = r;
        _failedAt = null;
        _guide = TurnGuide(
          [for (final p in r.points) (lat: p.latitude, lng: p.longitude)],
          [for (final s in r.steps) (lat: s.location.latitude, lng: s.location.longitude)],
        );
      });
    } catch (_) {
      if (mounted) setState(() => _failedAt = DateTime.now());
    } finally {
      _busy = false;
      // Đích đổi trong lúc đang tải thì lập lại cho đích mới.
      if (mounted && dest != widget.destination) _fetch();
    }
  }

  static String _dist(double m) => m < 1000 ? '${(m / 10).round() * 10} m' : '${(m / 1000).toStringAsFixed(1)} km';

  @override
  Widget build(BuildContext context) {
    var title = _failedAt != null ? 'Chưa lập được tuyến, sẽ thử lại' : 'Đang lập tuyến…';
    var detail = '';
    final r = _route, g = _guide;
    if (r != null && g != null) {
      final s = g.locate(_here);
      final step = s.step;
      final minutes = g.line.length < 2 || r.distanceM <= 0 ? 0 : (r.durationS * s.remainingM / r.distanceM / 60).ceil();
      if (s.offRouteM > 50) {
        title = 'Đang lệch tuyến';
      } else if (s.remainingM < 30) {
        title = 'Đã tới nơi';
      } else {
        title = '${_dist(s.toStepM)} · ${step == null ? 'Đến nơi' : r.steps[step].instruction}';
      }
      detail = 'Còn ${_dist(s.remainingM)} · khoảng $minutes phút · tuyến ô tô, hãy theo biển báo';
      if (_failedAt != null) detail = 'Không lập lại được tuyến (kiểm tra mạng)';
    }
    return Material(
      color: const Color(0xFF0D47A1),
      child: ListTile(
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
        subtitle: detail.isEmpty ? null : Text(detail, style: const TextStyle(color: Colors.white70)),
        trailing: IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: widget.onClose),
      ),
    );
  }
}
