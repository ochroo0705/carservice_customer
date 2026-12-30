import 'package:carservice_customer/core/device/login_device_info.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockPlugin extends Mock implements DeviceInfoPlugin {}

class _MockAndroidInfo extends Mock implements AndroidDeviceInfo {}

class _MockAndroidVersion extends Mock implements AndroidBuildVersion {}

class _MockIosInfo extends Mock implements IosDeviceInfo {}

void main() {
  late _MockPlugin plugin;

  setUp(() => plugin = _MockPlugin());

  test('android: type, brand, model, os and osVersion are sent separately', () async {
    final version = _MockAndroidVersion();
    when(() => version.release).thenReturn('14');
    final info = _MockAndroidInfo();
    when(() => info.manufacturer).thenReturn(' samsung ');
    when(() => info.model).thenReturn('SM-S918B');
    when(() => info.version).thenReturn(version);
    when(() => plugin.androidInfo).thenAnswer((_) async => info);

    final device = LoginDeviceInfo(plugin: plugin, platform: TargetPlatform.android);

    expect(await device.fields(), {
      'type': 'android',
      'brand': 'samsung',
      'model': 'SM-S918B',
      'os': 'Android',
      'osVersion': '14',
    });
    // Read once, then served from memory.
    await device.fields();
    verify(() => plugin.androidInfo).called(1);
  });

  test('ios: brand is Apple and the OS name comes from the device', () async {
    final info = _MockIosInfo();
    when(() => info.modelName).thenReturn('iPad Pro 11');
    when(() => info.systemName).thenReturn('iPadOS');
    when(() => info.systemVersion).thenReturn('18.1');
    when(() => plugin.iosInfo).thenAnswer((_) async => info);

    final device = LoginDeviceInfo(plugin: plugin, platform: TargetPlatform.iOS);

    expect(await device.fields(), {
      'type': 'ios',
      'brand': 'Apple',
      'model': 'iPad Pro 11',
      'os': 'iPadOS',
      'osVersion': '18.1',
    });
  });

  test('a plugin failure never throws: the known fields still go out and the read is retried', () async {
    when(() => plugin.androidInfo).thenThrow(Exception('no plugin'));
    final device = LoginDeviceInfo(plugin: plugin, platform: TargetPlatform.android);

    expect(await device.fields(), {'type': 'android', 'os': 'Android'});
    await device.fields();
    verify(() => plugin.androidInfo).called(2);
  });

  test('empty values are dropped and long ones are cut to the server limit', () async {
    final version = _MockAndroidVersion();
    when(() => version.release).thenReturn('  ');
    final info = _MockAndroidInfo();
    when(() => info.manufacturer).thenReturn('');
    when(() => info.model).thenReturn('x' * 140);
    when(() => info.version).thenReturn(version);
    when(() => plugin.androidInfo).thenAnswer((_) async => info);

    final fields = await LoginDeviceInfo(plugin: plugin, platform: TargetPlatform.android).fields();

    expect(fields.keys, unorderedEquals(['type', 'os', 'model']));
    expect(fields['model'], hasLength(100));
  });

  test('other platforms send nothing', () async {
    final device = LoginDeviceInfo(plugin: plugin, platform: TargetPlatform.windows);
    expect(await device.fields(), isEmpty);
  });
}
