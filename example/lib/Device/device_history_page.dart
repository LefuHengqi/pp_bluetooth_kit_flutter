import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_apple.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_borre.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_dorre.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_ice.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_torre.dart';
import 'package:pp_bluetooth_kit_flutter/enums/pp_scale_enums.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_body_base_model.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_device_model.dart';
import 'device_member_page.dart';
import 'device_member_store.dart';
import 'device_wifi_page.dart';

List<Widget> deviceMoreActions(BuildContext context, PPDeviceModel device,
    {String? userID, DemoMemberStore? members, VoidCallback? onMembersClosed}) => [
  PopupMenuButton<String>(
    tooltip: '更多',
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Center(child: Text('更多')),
    ),
    onSelected: (value) async {
      if (value == 'wifi') {
        if (!context.mounted) return;
        Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => DeviceWifiPage(device: device),
        ));
        return;
      }
      if (members != null) await members.load();
      if (!context.mounted) return;
      if (value == 'history') {
        Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => DeviceHistoryPage(device: device,
              userID: members?.selected?.userID ?? userID),
        ));
      } else if (value == 'members' && members != null) {
        await Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => DeviceMemberPage(store: members),
        ));
        if (context.mounted) onMembersClosed?.call();
      }
    },
    itemBuilder: (_) => [
      const PopupMenuItem(value: 'history', child: Text('历史数据')),
      const PopupMenuItem(value: 'wifi', child: Text('设备配网')),
      PopupMenuItem(value: 'members', enabled: members != null,
          child: const Text('成员管理')),
    ],
  ),
];

class DeviceHistoryPage extends StatefulWidget {
  const DeviceHistoryPage({super.key, required this.device, this.userID});

  final PPDeviceModel device;
  final String? userID;

  @override
  State<DeviceHistoryPage> createState() => _DeviceHistoryPageState();
}

class _DeviceHistoryPageState extends State<DeviceHistoryPage> {
  List<PPBodyBaseModel> _records = [];
  bool _loading = false;
  String _status = '';
  Timer? _timeout;
  int _requestSerial = 0;

  PPDevicePeripheralType get _type => widget.device.getDevicePeripheralType();
  bool get _advanced => _type == PPDevicePeripheralType.torre ||
      _type == PPDevicePeripheralType.borre ||
      _type == PPDevicePeripheralType.dorre;

  @override
  void dispose() {
    _requestSerial++;
    _timeout?.cancel();
    super.dispose();
  }

  void _fetch({bool visitor = false}) {
    if (_loading) return;
    if (_advanced && !visitor && (widget.userID?.isEmpty ?? true)) {
      setState(() => _status = '缺少用户 ID，无法获取用户历史数据');
      return;
    }
    setState(() {
      _loading = true;
      _records = [];
      _status = '正在获取历史数据…';
    });
    final serial = ++_requestSerial;
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 20), () {
      if (mounted && _loading && serial == _requestSerial) {
        _requestSerial++;
        setState(() {
          _loading = false;
          _status = '获取超时，请检查设备连接';
        });
      }
    });
    void onResult(List<PPBodyBaseModel> data, bool success) {
      if (!mounted || serial != _requestSerial) return;
      _timeout?.cancel();
      final records = [...data]..sort((a, b) => b.measureTime.compareTo(a.measureTime));
      setState(() {
        _loading = false;
        _records = success ? records : [];
        _status = !success ? '获取历史数据失败' : records.isEmpty
            ? '设备中没有历史数据' : '获取完成，共 ${records.length} 条';
      });
    }
    try {
      switch (_type) {
        case PPDevicePeripheralType.apple:
          PPPeripheralApple.fetchHistoryData(callBack: onResult);
          break;
        case PPDevicePeripheralType.ice:
          PPPeripheralIce.fetchHistoryData(callBack: onResult);
          break;
        case PPDevicePeripheralType.torre:
          visitor ? PPPeripheralTorre.fetchTouristsHistoryData(callBack: onResult)
              : PPPeripheralTorre.fetchUserHistoryData(widget.userID!, callBack: onResult);
          break;
        case PPDevicePeripheralType.borre:
          visitor ? PPPeripheralBorre.fetchTouristsHistoryData(callBack: onResult)
              : PPPeripheralBorre.fetchUserHistoryData(widget.userID!, callBack: onResult);
          break;
        case PPDevicePeripheralType.dorre:
          visitor ? PPPeripheralDorre.fetchTouristsHistoryData(callBack: onResult)
              : PPPeripheralDorre.fetchUserHistoryData(widget.userID!, callBack: onResult);
          break;
        default:
          onResult([], false);
      }
    } catch (error) {
      _timeout?.cancel();
      if (mounted && serial == _requestSerial) {
        setState(() { _loading = false; _status = '获取失败：$error'; });
      }
    }
  }

  Future<void> _deleteHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除设备历史数据？'),
        content: const Text('此操作会删除设备中保存的离线测量记录。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('删除')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      if (_type == PPDevicePeripheralType.apple) PPPeripheralApple.deleteHistoryData();
      if (_type == PPDevicePeripheralType.ice) PPPeripheralIce.deleteHistoryData();
      setState(() { _records = []; _status = '已发送删除指令，请重新获取确认'; });
    } catch (error) {
      setState(() => _status = '删除失败：$error');
    }
  }

  String _time(int milliseconds) {
    if (milliseconds <= 0) return '时间未知';
    final time = DateTime.fromMillisecondsSinceEpoch(milliseconds);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${time.year}-${two(time.month)}-${two(time.day)} '
        '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }

  String _details(PPBodyBaseModel record) {
    final values = <String>[];
    void add(String name, int value) { if (value != 0) values.add('$name：$value'); }
    add('阻抗', record.impedance);
    add('100 kHz 阻抗', record.impedance100EnCode);
    add('心率', record.heartRate);
    add('20 kHz 左手', record.z20KhzLeftArmEnCode);
    add('20 kHz 右手', record.z20KhzRightArmEnCode);
    add('20 kHz 左脚', record.z20KhzLeftLegEnCode);
    add('20 kHz 右脚', record.z20KhzRightLegEnCode);
    add('20 kHz 躯干', record.z20KhzTrunkEnCode);
    add('100 kHz 左手', record.z100KhzLeftArmEnCode);
    add('100 kHz 右手', record.z100KhzRightArmEnCode);
    add('100 kHz 左脚', record.z100KhzLeftLegEnCode);
    add('100 kHz 右脚', record.z100KhzRightLegEnCode);
    add('100 kHz 躯干', record.z100KhzTrunkEnCode);
    return values.join('  ·  ');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('设备历史数据')),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: _advanced ? [
          Expanded(child: ElevatedButton(onPressed: _loading ? null : () => _fetch(), child: const Text('获取用户历史数据'))),
          const SizedBox(width: 8),
          Expanded(child: ElevatedButton(onPressed: _loading ? null : () => _fetch(visitor: true), child: const Text('获取游客历史数据'))),
        ] : [
          Expanded(child: ElevatedButton(onPressed: _loading ? null : () => _fetch(), child: const Text('获取设备历史数据'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(onPressed: _loading ? null : _deleteHistory, child: const Text('删除设备历史数据'))),
        ]),
      ),
      if (_loading) const LinearProgressIndicator(),
      if (_status.isNotEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(_status)),
      Expanded(child: _records.isEmpty && !_loading
        ? const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('设备断开蓝牙连接且未配网时，上称测量的数据会保存在设备中。下次连接后点击获取历史数据即可查看。'),
        ))
        : ListView.builder(
          itemCount: _records.length,
          itemBuilder: (context, index) {
            final record = _records[index];
            return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Padding(padding: const EdgeInsets.all(12), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_time(record.measureTime)}  ·  ${(record.weight / 100).toStringAsFixed(2)} kg',
                    style: Theme.of(context).textTheme.titleMedium),
                  if (_details(record).isNotEmpty) Text(_details(record)),
                ],
              )),
            );
          },
        )),
    ]),
  );
}
