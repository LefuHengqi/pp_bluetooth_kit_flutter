import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_bluetooth_kit_manager.dart';
import 'package:pp_bluetooth_kit_flutter/utils/pp_bluetooth_kit_logger.dart';

import 'scan_page.dart';
import 'calculate_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Monitor logs
  PPBluetoothKitLogger.addListener(callBack: (log) {
    print('SDK-Log:$log');
  });

  // init SDK
  // final path = 'config/lefu.config';
  // String content = await rootBundle.loadString(path);
  // await PPBluetoothKitManager.initSDK('lefub60060202a15ac8a',
  //     'UCzWzna/eazehXaz8kKAC6WVfcL25nIPYlV9fXYzqDM=', content);

  final path = 'config/Device.json';
  String jsonStr = await rootBundle.loadString(path);
  print("jsonStr len:${jsonStr.length}");
  PPBluetoothKitManager.setDeviceSetting(jsonStr);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const DemoHomePage(),
    );
  }
}

class DemoHomePage extends StatelessWidget {
  const DemoHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PP Bluetooth Kit Demo')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const ScanPage(title: 'Scan Device'),
              )),
              child: const Text('Device · 扫描设备'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const CalculatePage(),
              )),
              child: const Text('Calculate · 体成分计算'),
            ),
          ],
        ),
      ),
    );
  }
}
