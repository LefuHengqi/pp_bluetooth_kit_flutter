import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pp_bluetooth_kit_flutter/enums/pp_scale_enums.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_device_model.dart';
import 'package:pp_bluetooth_kit_flutter/model/pp_torre_user_model.dart';

/// Local member profiles for Torre, Borre, and Dorre demo pages.
class DemoMemberStore {
  DemoMemberStore(this.device);

  final PPDeviceModel device;
  final List<PPTorreUserModel> members = [];
  String selectedId = '';
  Future<void>? _loading;
  File? _file;

  PPTorreUserModel? get selected {
    for (final member in members) {
      if (member.memberID == selectedId) return member;
    }
    return null;
  }

  Future<void> load() => _loading ??= _read();

  PPTorreUserModel _defaultMember() => PPTorreUserModel(
      userID: '00000000',
      memberID: '1111111111111',
      userName: 'zx',
      age: 30,
      userHeight: 170,
      sex: PPUserGender.male,
      unitType: PPUnitType.Unit_KG,
      currentWeight: 65,
      pIndex: 1,
      targetWeight: 60,
      idealWeight: 60);

  bool _ensureSelectedMember() {
    var changed = false;
    if (!members.any((member) => member.memberID == '1111111111111')) {
      members.insert(0, _defaultMember());
      changed = true;
    }
    if (!members.any((member) => member.memberID == selectedId)) {
      selectedId = members.first.memberID;
      changed = true;
    }
    return changed;
  }

  Future<void> _read() async {
    final directory = await getApplicationDocumentsDirectory();
    final id =
        '${device.getDevicePeripheralType().value}_${device.deviceMac ?? ''}'
            .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    _file = File('${directory.path}/demo_members_$id.json');
    if (!await _file!.exists()) {
      _ensureSelectedMember();
      await save();
      return;
    }
    final decoded =
        jsonDecode(await _file!.readAsString()) as Map<String, dynamic>;
    selectedId = decoded['selectedId'] as String? ?? '';
    for (final item in decoded['members'] as List<dynamic>? ?? []) {
      members.add(PPTorreUserModel.fromJson(item as Map<String, dynamic>));
    }
    // Remove the old sample profile so its fixed IDs cannot be sent again.
    const legacyId = '962964232243125914_390703042925826050_JCRingPro';
    final countBeforeMigration = members.length;
    members.removeWhere(
        (member) => member.userID == legacyId && member.memberID == legacyId);
    final migrated = members.length != countBeforeMigration;
    final seeded = _ensureSelectedMember();
    if (migrated || seeded) {
      await save();
    }
  }

  Future<void> save() async {
    final file = _file;
    if (file == null) return;
    await file.writeAsString(
        jsonEncode({
          'selectedId': selectedId,
          'members': members.map((member) => member.toJson()).toList(),
        }),
        flush: true);
  }

  Future<void> upsert(PPTorreUserModel member) async {
    final index =
        members.indexWhere((item) => item.memberID == member.memberID);
    if (index < 0) {
      members.add(member);
    } else {
      members[index] = member;
    }
    if (selectedId.isEmpty) selectedId = member.memberID;
    await save();
  }

  Future<void> select(PPTorreUserModel member) async {
    selectedId = member.memberID;
    await save();
  }

  Future<void> remove(PPTorreUserModel member) async {
    members.removeWhere((item) => item.memberID == member.memberID);
    if (selectedId == member.memberID) {
      selectedId = members.isEmpty ? '' : members.first.memberID;
    }
    await save();
  }
}
