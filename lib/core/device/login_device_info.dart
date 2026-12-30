import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// Нэвтрэх хүсэлтийн body-д нэмэх төхөөрөмжийн талбаруудыг буцаадаг функц.
typedef LoginDeviceFields = Future<Map<String, String>> Function();

/// Нэвтэрч буй утасны мэдээлэл: `type` (ios / android), `brand` (марк —
/// "samsung", "Apple"), `model` ("SM-S918B", "iPhone 15 Pro"), `os` (нэр —
/// "Android", "iOS") ба `osVersion` ("14", "18.1").
///
/// `POST /auth/verify-otp` болон `POST /auth/login-password`-ийн body-д
/// нэмэгдэж, сервер нэвтрэлт бүрийн түүхэнд хадгална. Бүх талбар серверт
/// заавал биш тул энэ класс хэзээ ч throw хийхгүй: уншиж чадаагүй талбар
/// зүгээр л орхигдоно, нэвтрэлт хэвийн үргэлжилнэ.
class LoginDeviceInfo {
  LoginDeviceInfo({DeviceInfoPlugin? plugin, TargetPlatform? platform})
    : _plugin = plugin ?? DeviceInfoPlugin(),
      _platformOverride = platform;

  final DeviceInfoPlugin _plugin;
  final TargetPlatform? _platformOverride;

  /// Утасны мэдээлэл нэг session-д өөрчлөгдөхгүй тул нэг л удаа уншина.
  Map<String, String>? _cached;

  Future<Map<String, String>> fields() async {
    final cached = _cached;
    if (cached != null) return cached;
    if (kIsWeb) return const {};

    final platform = _platformOverride ?? defaultTargetPlatform;
    final fields = <String, String>{};
    try {
      if (platform == TargetPlatform.android) {
        fields['type'] = 'android';
        fields['os'] = 'Android';
        final info = await _plugin.androidInfo;
        _put(fields, 'brand', info.manufacturer);
        _put(fields, 'model', info.model);
        _put(fields, 'osVersion', info.version.release);
      } else if (platform == TargetPlatform.iOS) {
        fields['type'] = 'ios';
        fields['brand'] = 'Apple';
        fields['os'] = 'iOS';
        final info = await _plugin.iosInfo;
        _put(fields, 'model', info.modelName);
        // "iOS" эсвэл "iPadOS" — plugin-ий өгсөн нэрийг илүүд үзнэ.
        _put(fields, 'os', info.systemName);
        _put(fields, 'osVersion', info.systemVersion);
      } else {
        return const {};
      }
    } catch (error) {
      // Plugin бүртгэгдээгүй (тест) эсвэл платформ алдаа өгсөн: аль хэдийн
      // мэдэгдэж буй талбаруудыг (type г.м.) илгээнэ, кэшлэхгүй — дараагийн
      // нэвтрэлтээр дахин оролдоно.
      if (kDebugMode) debugPrint('LoginDeviceInfo could not read device info.');
      return fields;
    }
    return _cached = Map.unmodifiable(fields);
  }

  /// Хоосон утга илгээхгүй; сервер 100 тэмдэгтээс уртыг хүлээн авахгүй.
  static void _put(Map<String, String> fields, String key, String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    fields[key] = trimmed.length > 100 ? trimmed.substring(0, 100) : trimmed;
  }
}
