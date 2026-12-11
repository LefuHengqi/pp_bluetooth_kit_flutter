import 'package:flutter/material.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_bluetooth_kit_manager.dart';
import 'package:pp_bluetooth_kit_flutter/channel/pp_bluetooth_kit_flutter_platform_interface.dart';
import 'package:pp_bluetooth_kit_flutter/enums/pp_scale_enums.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_device_model.dart';

import 'device_setup.dart';
import 'measurement_details.dart';

class DeviceForre extends StatefulWidget {
  const DeviceForre({super.key, required this.device});

  final PPDeviceModel device;

  @override
  State<DeviceForre> createState() => _DeviceForreState();
}

class _DeviceForreState extends State<DeviceForre> {
  String _status = '连接中';
  String _weight = '--';
  String _log = '';
  late final DemoDeviceSetup _setup = DemoDeviceSetup(_appendLog);
  final MeasurementDetailsPresenter _details = MeasurementDetailsPresenter();

  @override
  void initState() {
    super.initState();
    PPBluetoothKitManager.connectDevice(widget.device, callBack: (state) {
      if (!mounted) return;
      setState(() => _status = state.name);
      if (state == PPDeviceConnectionState.connected) {
        _setup.basic(() => PPBluetoothKitFlutterPlatform.instance
            .syncTime(PPDevicePeripheralType.forre.value));
      } else {
        _setup.disconnected();
      }
    });
    PPBluetoothKitManager.addMeasurementListener(
        callBack: (state, data, device) {
      if (!mounted) return;
      setState(() => _weight = (data.weight / 100).toStringAsFixed(2));
      if (state == PPMeasurementDataState.completed) {
        _appendLog('测量完成：$_weight kg');
        _details.show(context, data, device);
      }
    });
  }

  void _appendLog(String message) {
    if (mounted) setState(() => _log += '$message\n');
  }

  @override
  void dispose() {
    _setup.disconnected();
    PPBluetoothKitManager.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Forre')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('连接状态：$_status'),
              Text('体重：$_weight kg',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              Expanded(
                  child: SingleChildScrollView(child: SelectableText(_log))),
            ],
          ),
        ),
      );
}
