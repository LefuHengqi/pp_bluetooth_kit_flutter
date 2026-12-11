import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pp_bluetooth_kit_flutter/calculate/pp_calculate_helper.dart';

class CalculatePage extends StatefulWidget {
  const CalculatePage({super.key});

  @override
  State<CalculatePage> createState() => _CalculatePageState();
}

class _CalculatePageState extends State<CalculatePage> {
  final _formKey = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{
    'height': TextEditingController(text: '170'),
    'age': TextEditingController(text: '30'),
    'weight': TextEditingController(text: '77.30'),
    'impedance': TextEditingController(text: '0'),
    'heartRate': TextEditingController(text: '83'),
    'z100KhzRightLegEnCode': TextEditingController(text: '1087904985'),
    'z100KhzRightArmEnCode': TextEditingController(text: '1346230984'),
    'z100KhzLeftLegEnCode': TextEditingController(text: '537385376'),
    'z100KhzLeftArmEnCode': TextEditingController(text: '1349413465'),
    'z100KhzTrunkEnCode': TextEditingController(text: '1075844596'),
    'z20KhzLeftArmEnCode': TextEditingController(text: '545066048'),
    'z20KhzRightArmEnCode': TextEditingController(text: '853000'),
    'z20KhzLeftLegEnCode': TextEditingController(text: '553409705'),
    'z20KhzRightLegEnCode': TextEditingController(text: '836807893'),
    'z20KhzTrunkEnCode': TextEditingController(text: '14264490'),
  };
  int _sex = 0;
  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _numberField(String key, String label, {bool decimal = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: _fields[key],
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        validator: (value) {
          final number = decimal
              ? double.tryParse(value ?? '')
              : int.tryParse(value ?? '');
          if (number == null || number < 0) return '请输入有效的非负数';
          if (key == 'height' && number == 0) return '请输入身高';
          if (key == 'age' && number == 0) return '请输入年龄';
          if (key == 'weight' && number == 0) return '请输入体重';
          return null;
        },
      ),
    );
  }

  Future<void> _calculate() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final user = <String, dynamic>{
        'height': int.parse(_fields['height']!.text),
        'age': int.parse(_fields['age']!.text),
        'sex': _sex,
        'unit': 0,
      };
      final baseModel = <String, dynamic>{
        'weight': double.parse(_fields['weight']!.text),
        'impedance': int.parse(_fields['impedance']!.text),
        'impedance100EnCode': 0,
        'heartRate': int.parse(_fields['heartRate']!.text),
        'footLen': 0,
        'unit': 0,
        'deviceCalcuteType': 12,
        'timeStamp': 0,
        'deviceMac': 'CF:EA:07:16:42:23',
      };
      for (final entry in _fields.entries) {
        if (entry.key.startsWith('z')) {
          baseModel[entry.key] = int.parse(entry.value.text);
        }
      }
      final result = await PPCalculateHelper.fetchBodyFat(
        user: user,
        baseModel: baseModel,
      );
      if (!mounted) return;
      setState(() => _result = result);
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _error = '当前平台尚未接入体成分计算库；鸿蒙端已支持。');
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Calculate · 体成分计算')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('CF577 示例测量数据。请改为实际用户资料后计算。'),
            const SizedBox(height: 16),
            _numberField('height', '身高 (cm)'),
            _numberField('age', '年龄'),
            DropdownButtonFormField<int>(
              value: _sex,
              decoration: const InputDecoration(
                  labelText: '性别', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 0, child: Text('女')),
                DropdownMenuItem(value: 1, child: Text('男')),
              ],
              onChanged: (value) => setState(() => _sex = value ?? 0),
            ),
            const SizedBox(height: 12),
            _numberField('weight', '体重 (kg)', decimal: true),
            _numberField('impedance', '阻抗'),
            _numberField('heartRate', '心率'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('八电极加密阻抗',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            for (final key in _fields.keys.where((key) => key.startsWith('z')))
              _numberField(key, key),
            ElevatedButton(
              onPressed: _loading ? null : _calculate,
              child: Text(_loading ? '计算中…' : 'fetchBodyFat 计算'),
            ),
            if (_error != null)
              SelectableText('计算失败：$_error',
                  style: const TextStyle(color: Colors.red)),
            if (_result != null) ...[
              const SizedBox(height: 16),
              const Text('计算结果', style: TextStyle(fontWeight: FontWeight.bold)),
              SelectableText(
                  const JsonEncoder.withIndent('  ').convert(_result)),
            ],
          ],
        ),
      ),
    );
  }
}
