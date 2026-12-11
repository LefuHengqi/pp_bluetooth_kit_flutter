import 'package:flutter/material.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_apple.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_borre.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_dorre.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_ice.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_torre.dart';
import 'package:pp_bluetooth_kit_flutter/enums/pp_scale_enums.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_device_model.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_wifi_result.dart';
import 'package:pp_bluetooth_kit_flutter/utils/pp_scale_helper.dart';

class DeviceWifiPage extends StatefulWidget {
  const DeviceWifiPage({super.key, required this.device});
  final PPDeviceModel device;

  @override
  State<DeviceWifiPage> createState() => _DeviceWifiPageState();
}

class _DeviceWifiPageState extends State<DeviceWifiPage> {
  final _ssid = TextEditingController();
  final _password = TextEditingController();
  final _domain = TextEditingController();
  List<String> _networks = [];
  bool _busy = false;
  String _status = '';

  PPDevicePeripheralType get _type => widget.device.getDevicePeripheralType();
  bool get _needsScan => _type != PPDevicePeripheralType.apple;

  @override
  void initState() {
    super.initState();
    if (_needsScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
    }
  }

  @override
  void dispose() {
    _ssid.dispose();
    _password.dispose();
    _domain.dispose();
    super.dispose();
  }

  Future<List<String>?> _scanNetworks() {
    switch (_type) {
      case PPDevicePeripheralType.torre:
        return PPPeripheralTorre.scanWifiNetworks();
      case PPDevicePeripheralType.borre:
        return PPPeripheralBorre.scanWifiNetworks();
      case PPDevicePeripheralType.dorre:
        return PPPeripheralDorre.scanWifiNetworks();
      case PPDevicePeripheralType.ice:
        return PPPeripheralIce.scanWifiNetworks();
      default:
        return Future.value(null);
    }
  }

  Future<void> _scan() async {
    if (_busy || !_needsScan) return;
    setState(() { _busy = true; _status = '正在搜索附近 Wi-Fi…'; });
    try {
      final found = await _scanNetworks().timeout(const Duration(seconds: 20));
      if (!mounted) return;
      final names = (found ?? <String>[]).map((value) => value.trim())
          .where((value) => value.isNotEmpty).toSet().toList();
      setState(() {
        _networks = names;
        _status = names.isEmpty ? '未搜索到 Wi-Fi，请重试' : '请选择要连接的 Wi-Fi';
      });
    } catch (error) {
      if (mounted) setState(() => _status = '搜索 Wi-Fi 失败：$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<PPWifiResult> _configure(String domain, String ssid, String password) {
    switch (_type) {
      case PPDevicePeripheralType.apple:
        return PPPeripheralApple.configWifi(domain: domain, ssId: ssid, password: password);
      case PPDevicePeripheralType.ice:
        return PPPeripheralIce.configWifi(domain: domain, ssId: ssid, password: password);
      case PPDevicePeripheralType.torre:
        return PPPeripheralTorre.configWifi(domain: domain, ssId: ssid, password: password);
      case PPDevicePeripheralType.borre:
        return PPPeripheralBorre.configWifi(domain: domain, ssId: ssid, password: password);
      case PPDevicePeripheralType.dorre:
        return PPPeripheralDorre.configWifi(domain: domain, ssId: ssid, password: password);
      default:
        throw StateError('此设备不支持配网');
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    final ssid = _ssid.text.trim();
    final domainInput = _domain.text.trim();
    if (ssid.isEmpty || (_needsScan && !_networks.contains(ssid))) {
      setState(() => _status = _needsScan ? '请从搜索结果中选择 Wi-Fi' : '请填写 Wi-Fi 名称');
      return;
    }
    if (domainInput.isEmpty) {
      setState(() => _status = '请填写服务器域名');
      return;
    }
    final domain = _type == PPDevicePeripheralType.apple || _type == PPDevicePeripheralType.ice
        ? domainInput.replaceFirst(RegExp(r'^https?://', caseSensitive: false), '').split('/').first
        : domainInput;
    setState(() { _busy = true; _status = '正在配网…'; });
    try {
      final result = await _configure(domain, ssid, _password.text)
          .timeout(const Duration(seconds: 60));
      if (!mounted) return;
      setState(() => _status = result.success
          ? '配网成功${result.sn == null ? '' : '，SN：${result.sn}'}'
          : '配网失败${result.errorCode == null ? '' : '，错误码：${result.errorCode}'}');
    } catch (error) {
      if (mounted) setState(() => _status = '配网失败：$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('设备配网')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      if (!PPScaleHelper.isFuncTypeWifi(widget.device.deviceFuncType))
        const Text('设备功能标记未声明 Wi-Fi 支持，请确认设备型号。'),
      TextField(controller: _ssid, readOnly: _needsScan,
          decoration: const InputDecoration(labelText: 'Wi-Fi 名称')),
      TextField(controller: _password, obscureText: true,
          decoration: const InputDecoration(labelText: 'Wi-Fi 密码')),
      TextField(controller: _domain,
          decoration: const InputDecoration(labelText: '服务器域名')),
      const SizedBox(height: 18),
      ElevatedButton(onPressed: _busy ? null : _submit, child: const Text('开始配网')),
      if (_busy) const LinearProgressIndicator(),
      if (_status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_status)),
      if (_needsScan) ...[
        const SizedBox(height: 18),
        OutlinedButton(onPressed: _busy ? null : _scan, child: const Text('搜索附近 Wi-Fi')),
        const SizedBox(height: 8),
        for (final network in _networks)
          ListTile(
            leading: const Icon(Icons.wifi),
            title: Text(network),
            trailing: _ssid.text == network ? const Icon(Icons.check) : null,
            onTap: _busy ? null : () => setState(() => _ssid.text = network),
          ),
      ],
    ]),
  );
}
