import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pp_bluetooth_kit_flutter/calculate/pp_calculate_helper.dart';
import 'package:pp_bluetooth_kit_flutter/enums/pp_scale_enums.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_body_base_model.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_device_model.dart';

class MeasurementMetric {
  const MeasurementMetric(
      this.key, this.name, this.value, this.unit, this.standard);

  final String key;
  final String name;
  final String value;
  final String unit;
  final String standard;
}

/// One instance per device page. Duplicate completed packets within two seconds
/// lead to only one dialog; a later measurement of the same weight is allowed.
class MeasurementDetailsPresenter {
  bool _processing = false;
  DateTime? _lastCompletedAt;
  String? _lastSignature;

  Future<void> show(
      BuildContext context, PPBodyBaseModel body, PPDeviceModel device) async {
    if (_processing ||
        body.weight <= 0 ||
        ModalRoute.of(context)?.isCurrent != true) return;
    final signature = '${body.weight}:${body.impedance}:${body.measureTime}:'
        '${body.z100KhzLeftArmEnCode}:${body.z20KhzLeftArmEnCode}';
    final now = DateTime.now();
    if (signature == _lastSignature &&
        _lastCompletedAt != null &&
        now.difference(_lastCompletedAt!) < const Duration(seconds: 2)) return;
    _lastSignature = signature;
    _lastCompletedAt = now;
    _processing = true;
    try {
      final metrics = await _calculate(body, device);
      if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final view = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('测量完成'),
          content: Text('已获得 ${metrics.length} 项身体数据，查看详细？'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('取消')),
            FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('查看')),
          ],
        ),
      );
      if (view == true && context.mounted) {
        Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => MeasurementDetailsPage(metrics: metrics),
            ));
      }
    } finally {
      _processing = false;
    }
  }

  Future<List<MeasurementMetric>> _calculate(
      PPBodyBaseModel body, PPDeviceModel device) async {
    final fallback = <MeasurementMetric>[
      MeasurementMetric(
          'weight', '体重', (body.weight / 100).toStringAsFixed(2), 'kg', ''),
      if (body.heartRate > 0)
        MeasurementMetric('heartRate', '心率', '${body.heartRate}', 'bpm', ''),
    ];
    final type = device.deviceCalculateType ?? PPDeviceCalculateType.unknown;
    if (type == PPDeviceCalculateType.needNot ||
        type == PPDeviceCalculateType.unknown ||
        type == PPDeviceCalculateType.inScale) return fallback;
    final isEight = type.value == 4 ||
        (type.value >= 7 && type.value <= 8) ||
        (type.value >= 11 && type.value <= 14);
    if (isEight && body.z100KhzLeftArmEnCode == 0) return fallback;
    if (!isEight && body.impedance == 0) return fallback;

    final baseModel = <String, dynamic>{
      'weight': body.weight / 100.0,
      'impedance': body.impedance,
      'impedance100EnCode': body.impedance100EnCode,
      'heartRate': body.heartRate,
      'footLen': 0,
      'unit': 0,
      'deviceCalcuteType': type.value,
      'timeStamp': body.measureTime,
      'deviceMac': device.deviceMac ?? '',
      'z100KhzLeftArmEnCode': body.z100KhzLeftArmEnCode,
      'z100KhzRightArmEnCode': body.z100KhzRightArmEnCode,
      'z100KhzLeftLegEnCode': body.z100KhzLeftLegEnCode,
      'z100KhzRightLegEnCode': body.z100KhzRightLegEnCode,
      'z100KhzTrunkEnCode': body.z100KhzTrunkEnCode,
      'z20KhzLeftArmEnCode': body.z20KhzLeftArmEnCode,
      'z20KhzRightArmEnCode': body.z20KhzRightArmEnCode,
      'z20KhzLeftLegEnCode': body.z20KhzLeftLegEnCode,
      'z20KhzRightLegEnCode': body.z20KhzRightLegEnCode,
      'z20KhzTrunkEnCode': body.z20KhzTrunkEnCode,
    };
    try {
      final response = await PPCalculateHelper.fetchBodyFat(
        user: const {'height': 160, 'age': 20, 'sex': 0, 'unit': 0},
        baseModel: baseModel,
      );
      if (response?['detail'] is! List) return fallback;
      final translations = await _translations;
      final result = <MeasurementMetric>[];
      for (final raw in response!['detail'] as List) {
        if (raw is! Map) continue;
        final value = raw['value']?.toString().trim() ?? '';
        final number = num.tryParse(value);
        if (value.isEmpty ||
            (number != null && (!number.isFinite || number == 0))) continue;
        final nameKey = raw['name']?.toString() ?? '';
        result.add(MeasurementMetric(
          raw['key']?.toString() ?? nameKey,
          translations[nameKey] ?? nameKey,
          value,
          raw['unit']?.toString() ?? '',
          translations[raw['standard']] ?? raw['standard']?.toString() ?? '',
        ));
      }
      return result.isEmpty ? fallback : result;
    } on MissingPluginException {
      return fallback;
    } catch (error) {
      debugPrint('体成分计算失败：$error');
      return fallback;
    }
  }

  static final Future<Map<String, String>> _translations = () async {
    try {
      final json =
          jsonDecode(await rootBundle.loadString('config/body_lang_zh.json'))
              as Map;
      return json
          .map((key, value) => MapEntry(key.toString(), value.toString()));
    } catch (_) {
      return <String, String>{};
    }
  }();
}

class MeasurementDetailsPage extends StatelessWidget {
  const MeasurementDetailsPage({super.key, required this.metrics});

  final List<MeasurementMetric> metrics;

  String _displayValue(String value) {
    final number = double.tryParse(value);
    return number != null && number.isFinite ? number.toStringAsFixed(2) : value;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('身体数据 · ${metrics.length} 项')),
        body: GridView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: metrics.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            final metric = metrics[index];
            return Card(
                child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(metric.name,
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    const Spacer(),
                    Text(_displayValue(metric.value),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(metric.unit, style: const TextStyle(fontSize: 11)),
                    if (metric.standard.isNotEmpty)
                      Text(metric.standard,
                          maxLines: 1,
                          style: const TextStyle(color: Colors.teal, fontSize: 11)),
                  ]),
            ));
          },
        ),
      );
}
