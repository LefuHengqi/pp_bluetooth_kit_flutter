import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pp_bluetooth_kit_flutter/channel/pp_bluetooth_kit_flutter_method_channel.dart';

void main() {
  MethodChannelPpBluetoothKitFlutter platform = MethodChannelPpBluetoothKitFlutter();
  const MethodChannel channel = MethodChannel('pp_bluetooth_kit_flutter');

  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    channel.setMockMethodCallHandler((MethodCall methodCall) async {
      return '42';
    });
  });

  tearDown(() {
    channel.setMockMethodCallHandler(null);
  });

  test('getPlatformVersion', () async {
    expect(await platform.getPlatformVersion(), '42');
  });

  test('fetchBodyFat sends measurement to the BLE method channel', () async {
    const bleChannel = MethodChannel('pp_ble_channel');
    MethodCall? received;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(bleChannel, (call) async {
      received = call;
      return <String, dynamic>{'bodyFatModel': <String, dynamic>{'fat': 20.0}};
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(bleChannel, null));

    final result = await platform.fetchBodyFat(<String, dynamic>{
      'user': <String, dynamic>{'height': 170},
      'baseModel': <String, dynamic>{'weight': 77.3},
    });

    expect(received?.method, 'fetchBodyFat');
    expect((received?.arguments as Map)['baseModel']['weight'], 77.3);
    expect((result?['bodyFatModel'] as Map)['fat'], 20.0);
  });
}
