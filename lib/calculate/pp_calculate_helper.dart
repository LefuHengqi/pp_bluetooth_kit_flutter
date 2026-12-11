import '../channel/pp_bluetooth_kit_flutter_platform_interface.dart';

/// Body composition calculation using the platform calculation library.
/// [baseModel] follows the same field names as a device measurement, with
/// weight in kg and encrypted impedance values from one measurement.
class PPCalculateHelper {
  static Future<Map<String, dynamic>?> fetchBodyFat({
    required Map<String, dynamic> user,
    required Map<String, dynamic> baseModel,
    Map<String, dynamic>? inputLastModel,
  }) {
    return PPBluetoothKitFlutterPlatform.instance.fetchBodyFat({
      'user': user,
      'baseModel': baseModel,
      if (inputLastModel != null) 'inputLastModel': inputLastModel,
    });
  }
}
