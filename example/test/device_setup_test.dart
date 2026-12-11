import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pp_bluetooth_kit_flutter_example/Device/device_setup.dart';

void main() {
  test('advanced setup follows measurement order once', () async {
    final calls = <String>[];
    final setup = DemoDeviceSetup(calls.add);
    Future<bool> step(String name) async {
      calls.add(name);
      return true;
    }

    await setup.advanced(
      syncTime: () => step('time'),
      syncUser: () => step('member'),
      selectUser: () => step('select'),
      startMeasure: () => step('measure'),
      keepAlive: () => calls.add('keepAlive'),
    );
    await setup.advanced(
      syncTime: () => step('duplicate'),
      syncUser: () => step('duplicate'),
      selectUser: () => step('duplicate'),
      keepAlive: () {},
    );
    setup.disconnected();
    expect(
        calls.where(
            (call) => ['time', 'member', 'select', 'measure'].contains(call)),
        ['time', 'member', 'select', 'measure']);
    expect(calls, isNot(contains('duplicate')));
  });

  test('disconnect stops remaining setup commands', () async {
    final waitForTime = Completer<bool>();
    final calls = <String>[];
    final setup = DemoDeviceSetup(calls.add);
    final run = setup.advanced(
      syncTime: () => waitForTime.future,
      syncUser: () async {
        calls.add('member');
        return true;
      },
      selectUser: () async => true,
      keepAlive: () {},
    );
    setup.disconnected();
    waitForTime.complete(true);
    await run;
    expect(calls, isNot(contains('member')));
  });
}
