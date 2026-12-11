import 'package:flutter/material.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_borre.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_dorre.dart';
import 'package:pp_bluetooth_kit_flutter/ble/pp_peripheral_torre.dart';
import 'package:pp_bluetooth_kit_flutter/enums/pp_scale_enums.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_torre_user_model.dart';

import 'device_member_store.dart';

class DeviceMemberPage extends StatefulWidget {
  const DeviceMemberPage({super.key, required this.store});
  final DemoMemberStore store;

  @override
  State<DeviceMemberPage> createState() => _DeviceMemberPageState();
}

class _DeviceMemberPageState extends State<DeviceMemberPage> {
  bool _busy = false;
  String _status = '';

  PPDevicePeripheralType get _type => widget.store.device.getDevicePeripheralType();

  @override
  void initState() {
    super.initState();
    widget.store.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object error) {
      if (mounted) setState(() => _status = '读取本地成员失败：$error');
    });
  }

  Future<bool> _sync(PPTorreUserModel member) {
    switch (_type) {
      case PPDevicePeripheralType.torre:
        return PPPeripheralTorre.syncUserInfo(member);
      case PPDevicePeripheralType.borre:
        return PPPeripheralBorre.syncUserInfo(member);
      case PPDevicePeripheralType.dorre:
        return PPPeripheralDorre.syncUserInfo(member);
      default:
        throw StateError('此设备不支持成员管理');
    }
  }

  Future<bool> _select(PPTorreUserModel member) {
    switch (_type) {
      case PPDevicePeripheralType.torre:
        return PPPeripheralTorre.selectDeviceUser(member.userID, member.memberID);
      case PPDevicePeripheralType.borre:
        return PPPeripheralBorre.selectDeviceUser(member.userID, member.memberID);
      case PPDevicePeripheralType.dorre:
        return PPPeripheralDorre.selectDeviceUser(member.userID, member.memberID);
      default:
        throw StateError('此设备不支持成员管理');
    }
  }

  Future<bool> _delete(PPTorreUserModel member) {
    switch (_type) {
      case PPDevicePeripheralType.torre:
        return PPPeripheralTorre.deleteDeviceUser(member.userID, member.memberID);
      case PPDevicePeripheralType.borre:
        return PPPeripheralBorre.deleteDeviceUser(member.userID, member.memberID);
      case PPDevicePeripheralType.dorre:
        return PPPeripheralDorre.deleteDeviceUser(member.userID, member.memberID);
      default:
        throw StateError('此设备不支持成员管理');
    }
  }

  Future<void> _syncAll() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.store.load();
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = '读取本地成员失败：$error';
        });
      }
      return;
    }
    if (!mounted) return;
    final members = List<PPTorreUserModel>.of(widget.store.members);
    if (members.isEmpty) {
      setState(() {
        _busy = false;
        _status = '暂无成员，请先新增成员';
      });
      return;
    }
    setState(() => _status = '正在同步 0/${members.length} 位成员…');
    var successCount = 0;
    final failures = <String>[];
    final failedIds = <String>[];
    try {
      for (var index = 0; index < members.length; index++) {
        if (!mounted) return;
        final member = members[index];
        try {
          if (await _sync(member)) {
            successCount++;
          } else {
            failures.add(member.userName);
            failedIds.add(member.memberID);
          }
        } catch (_) {
          failures.add(member.userName);
          failedIds.add(member.memberID);
        }
        if (mounted) setState(() => _status = '正在同步 ${index + 1}/${members.length} 位成员…');
      }
      final selected = widget.store.selected;
      if (selected != null && !failedIds.contains(selected.memberID)) {
        try {
          if (!await _select(selected)) {
            failures.add('选择当前成员');
          }
        } catch (_) {
          failures.add('选择当前成员');
        }
      }
      if (mounted) {
        setState(() => _status = failures.isEmpty
            ? '已同步 $successCount 位成员${selected == null ? '' : '，当前成员已选择'}'
            : '成功 $successCount/${members.length} 位，失败：${failures.join('、')}');
      }
    } catch (error) {
      if (mounted) setState(() => _status = '同步成员列表失败：$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit([PPTorreUserModel? existing]) async {
    final userId = TextEditingController(text: existing?.userID ?? '');
    final memberId = TextEditingController(text: existing?.memberID ?? '');
    final name = TextEditingController(text: existing?.userName ?? '');
    final age = TextEditingController(text: '${existing?.age ?? 30}');
    final height = TextEditingController(text: '${existing?.userHeight ?? 170}');
    final weight = TextEditingController(text: '${existing?.currentWeight ?? 60}');
    var sex = existing?.sex ?? PPUserGender.female;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? '新增成员' : '编辑成员'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: userId, enabled: existing == null,
                decoration: const InputDecoration(labelText: 'User ID')),
            TextField(controller: memberId, enabled: existing == null,
                decoration: const InputDecoration(labelText: 'Member ID')),
            TextField(controller: name, decoration: const InputDecoration(labelText: '姓名')),
            TextField(controller: age, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '年龄')),
            TextField(controller: height, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '身高（cm）')),
            TextField(controller: weight, keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '体重（kg）')),
            DropdownButtonFormField<PPUserGender>(
              value: sex,
              decoration: const InputDecoration(labelText: '性别'),
              items: const [
                DropdownMenuItem(value: PPUserGender.female, child: Text('女')),
                DropdownMenuItem(value: PPUserGender.male, child: Text('男')),
              ],
              onChanged: (value) => setDialogState(() => sex = value ?? sex),
            ),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('取消')),
            TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('保存')),
          ],
        ),
      ),
    );
    if (!mounted || submitted != true) {
      userId.dispose(); memberId.dispose();
      name.dispose(); age.dispose(); height.dispose(); weight.dispose();
      return;
    }
    final userIdValue = userId.text.trim();
    final memberIdValue = memberId.text.trim();
    final memberName = name.text.trim();
    final memberAge = int.tryParse(age.text.trim());
    final memberHeight = int.tryParse(height.text.trim());
    final memberWeight = double.tryParse(weight.text.trim());
    userId.dispose(); memberId.dispose();
    name.dispose(); age.dispose(); height.dispose(); weight.dispose();
    if (userIdValue.isEmpty || memberIdValue.isEmpty) {
      setState(() => _status = '请填写 User ID 和 Member ID');
      return;
    }
    if (existing == null && widget.store.members.any((item) => item.memberID == memberIdValue)) {
      setState(() => _status = 'Member ID 已存在');
      return;
    }
    if (existing == null && _type == PPDevicePeripheralType.borre &&
        widget.store.members.any((item) => item.userID == userIdValue)) {
      setState(() => _status = 'Borre 设备要求每个成员使用不同的 User ID');
      return;
    }
    if (memberName.isEmpty || memberAge == null || memberAge < 1 || memberAge > 120 ||
        memberHeight == null || memberHeight < 50 || memberHeight > 250 ||
        memberWeight == null || !memberWeight.isFinite || memberWeight <= 0) {
      setState(() => _status = '请输入姓名、1–120 岁年龄、50–250 cm 身高及有效体重');
      return;
    }
    final member = existing == null ? PPTorreUserModel(
      userID: userIdValue,
      memberID: memberIdValue, userName: memberName,
      userHeight: memberHeight, age: memberAge, sex: sex,
      unitType: PPUnitType.Unit_KG, currentWeight: memberWeight,
    ) : PPTorreUserModel.fromJson(existing.toJson());
    if (existing == null) {
      final used = widget.store.members.map((item) => item.pIndex).toSet();
      var slot = 1;
      while (used.contains(slot)) { slot++; }
      member.pIndex = slot;
    }
    member.userName = memberName;
    member.age = memberAge;
    member.userHeight = memberHeight;
    member.currentWeight = memberWeight;
    member.sex = sex;
    setState(() { _busy = true; _status = '正在同步成员…'; });
    try {
      if (!await _sync(member)) throw StateError('设备同步失败');
      await widget.store.upsert(member);
      if (widget.store.selectedId == member.memberID && !await _select(member)) {
        throw StateError('资料已同步，选择成员失败');
      }
      if (mounted) setState(() => _status = existing == null ? '成员已新增' : '成员已修改');
    } catch (error) {
      if (mounted) setState(() => _status = '保存失败：$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _makeCurrent(PPTorreUserModel member) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = '正在下发在线当前测量用户指令…';
    });
    try {
      if (!await _select(member)) {
        throw StateError('设备未接受当前测量用户指令，请先同步成员列表');
      }
      await widget.store.select(member);
      if (mounted) setState(() => _status = '已选中当前用户：${member.userName}');
    } catch (error) {
      if (mounted) setState(() => _status = '选择失败：$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(PPTorreUserModel member) async {
    final confirmed = await showDialog<bool>(context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除成员？'),
        content: Text('将从设备和 Demo 中删除 ${member.userName}。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('删除')),
        ],
      ));
    if (!mounted || confirmed != true) return;
    if (_type == PPDevicePeripheralType.borre && widget.store.members.any((item) =>
        item.memberID != member.memberID && item.userID == member.userID)) {
      setState(() => _status = 'Borre 按用户 ID 删除；此成员与其他成员共用用户 ID，已阻止删除');
      return;
    }
    setState(() => _busy = true);
    try {
      if (!await _delete(member)) throw StateError('设备删除失败');
      await widget.store.remove(member);
      final next = widget.store.selected;
      if (next != null && !await _select(next)) throw StateError('删除成功，但切换当前成员失败');
      if (mounted) setState(() => _status = '成员已删除');
    } catch (error) {
      if (mounted) setState(() => _status = '删除失败：$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('成员管理')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: Row(children: [
          Expanded(child: ElevatedButton(onPressed: _busy ? null : () => _edit(),
              child: const Text('新增成员'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(onPressed: _busy ? null : _syncAll,
              child: const Text('同步成员列表'))),
        ])),
      if (_busy) const LinearProgressIndicator(),
      if (_status.isNotEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(_status)),
      Expanded(child: ListView(children: [
        const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text('本地成员列表')),
        for (final member in widget.store.members)
          Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              leading: CircleAvatar(child: Text('${member.pIndex}')),
              title: Text('${member.userName}${member.memberID == widget.store.selectedId ? '（当前）' : ''}'),
              subtitle: Text('${member.sex == PPUserGender.male ? '男' : '女'}  '
                '${member.age} 岁  ${member.userHeight} cm  ·  ${member.userID}'),
              trailing: PopupMenuButton<String>(
                enabled: !_busy,
                onSelected: (action) {
                  if (action == 'select') _makeCurrent(member);
                  if (action == 'edit') _edit(member);
                  if (action == 'delete') _remove(member);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'select', child: Text('选中当前用户')),
                  PopupMenuItem(value: 'edit', child: Text('编辑')),
                  PopupMenuItem(value: 'delete', child: Text('删除')),
                ],
              ),
            )),
        if (widget.store.members.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Text('暂无成员，点击新增成员')),
      ])),
    ]),
  );
}
