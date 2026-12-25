import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const otaBaseUrl = String.fromEnvironment('OTA_BASE_URL');
const otaPublicKey = String.fromEnvironment('OTA_PUBLIC_KEY');
const appBuild = int.fromEnvironment('APP_BUILD');
const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: 'dev');

class UpdateManifest {
  UpdateManifest(Map<String, dynamic> j)
      : sequence = j['sequence'] as int,
        latestBuild = j['latestBuild'] as int,
        latestVersion = j['latestVersion'] as String,
        apkUrl = Uri.parse(j['apkUrl'] as String),
        minimumBuild = j['config']['minimumBuild'] as int,
        notes = j['config']['releaseNotes'] as String? ?? '',
        banner = j['config']['banner'] as String? ?? '',
        features = Map<String, dynamic>.from(j['config']['features'] as Map? ?? {}) {
    if (j['config']['schema'] != 1 || apkUrl.scheme != 'https') {
      throw const FormatException('manifest không hỗ trợ');
    }
  }
  final int sequence, latestBuild, minimumBuild;
  final String latestVersion, notes, banner;
  final Uri apkUrl;
  final Map<String, dynamic> features;

  bool get hasNewApk => latestBuild > appBuild;
  bool get mustUpdate => appBuild < minimumBuild;
}

class UpdateService {
  static const _body = 'ota_body', _sig = 'ota_sig';

  Future<UpdateManifest?> _verify(String? body, String? sig) async {
    if (body == null || sig == null) return null;
    try {
      final ok = await Ed25519().verify(
        utf8.encode(body),
        signature: Signature(base64Decode(sig.trim()),
            publicKey: SimplePublicKey(base64Decode(otaPublicKey),
                type: KeyPairType.ed25519)),
      );
      return ok ? UpdateManifest(jsonDecode(body)) : null;
    } catch (_) {
      return null;
    }
  }

  Future<UpdateManifest?> cached() async {
    final p = await SharedPreferences.getInstance();
    return _verify(p.getString(_body), p.getString(_sig));
  }

  /// Trả về manifest mới nhất đã xác minh; lỗi mạng/chữ ký → giữ bản cache.
  Future<UpdateManifest?> check() async {
    final old = await cached();
    if (!otaBaseUrl.startsWith('https://')) return old;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final t = DateTime.now().millisecondsSinceEpoch;
        Future<String> get(String f) async {
          final r = await http
              .get(Uri.parse('$otaBaseUrl/$f?t=$t'))
              .timeout(const Duration(seconds: 8));
          if (r.statusCode != 200) throw http.ClientException('${r.statusCode}');
          return utf8.decode(r.bodyBytes);
        }

        final body = await get('update_manifest.json');
        final sig = await get('update_manifest.sig');
        final m = await _verify(body, sig);
        // Chặn phát lại manifest cũ.
        if (m == null || (old != null && m.sequence < old.sequence)) continue;
        final p = await SharedPreferences.getInstance();
        await p.setString(_body, body);
        await p.setString(_sig, sig);
        return m;
      } catch (_) {}
    }
    return old;
  }
}
