import '../enums/pp_scale_enums.dart';

/// 体重单位转换工具；[formatWeight] 的输入体重统一使用 kg。
class PPUnitTool {
  PPUnitTool._();

  static const double poundsPerKg = 2.2046;
  static const double poundsPerStone = 14;

  /// 将 kg 体重转换为指定单位的显示字符串，不包含单位后缀。
  ///
  /// [kg] 为原始体重（kg），[unit] 为目标单位。
  /// [accuracyType] 为设备精度；[smallWeightCode] 为 1 时，10 kg 以下显示两位小数。
  /// [displayDecimalPlaces] 为 2 时，100 kg 以上的 kg 数值显示两位小数。
  static String formatWeight(
    double kg,
    PPUnitType unit, {
    PPDeviceAccuracyType accuracyType = PPDeviceAccuracyType.unknown,
    int smallWeightCode = 0,
    int displayDecimalPlaces = 1,
  }) {
    _checkWeight(kg);
    final fine = accuracyType == PPDeviceAccuracyType.point005;
    final small = kg < 10 && smallWeightCode == 1;

    switch (unit) {
      case PPUnitType.Unit_KG:
        if (small || fine || (kg > 100 && displayDecimalPlaces == 2)) {
          return kg.toStringAsFixed(2);
        }
        // 普通 kg 显示保留一位小数，直接截断，不四舍五入。
        return (kg * 10).truncateToDouble().toStringAsFixed(1);
      case PPUnitType.Unit_LB:
        if (small) {
          final centiKg = (kg * 100 + 0.5).truncate();
          final centiLb = ((centiKg * 22046 + 25000) ~/ 10000) ~/ 5 * 5;
          return (centiLb / 100).toStringAsFixed(2);
        }
        if (fine) {
          final roundedTenthKg = ((kg * 100 + 5) / 10 + 0.005).truncate();
          final tenthLb = (roundedTenthKg * 22046 / 10000).truncate();
          return (tenthLb / 10).toStringAsFixed(1);
        }
        var tenthLb = (kg * 10 * 22046 / 10000).truncate();
        if (tenthLb.isOdd) tenthLb++;
        return (tenthLb / 10).toStringAsFixed(1);
      case PPUnitType.UnitJin:
        return (kg * 2).toStringAsFixed(small ? 2 : 1);
      case PPUnitType.UnitST:
        final hundredthSt = (kg * poundsPerKg / poundsPerStone * 100).truncate();
        return (hundredthSt / 100).toStringAsFixed(2);
      case PPUnitType.UnitST_LB:
        final totalLb = kg * poundsPerKg;
        final stone = (totalLb / poundsPerStone).floor();
        final tenthLb = ((totalLb - stone * poundsPerStone) * 10).truncate();
        return '$stone:${(tenthLb / 10).toStringAsFixed(1)}';
      default:
        throw ArgumentError.value(unit, 'unit', 'Unsupported body-weight unit');
    }
  }

  /// 将指定单位的体重数值转换为 kg。
  ///
  /// [value] 为输入数值，[unit] 为输入单位；st:lb 时 [value] 填英石数，
  /// [pounds] 填不足一英石的磅数，范围为 0（含）到 14（不含）。
  static double toKg(double value, PPUnitType unit, {double pounds = 0}) {
    _checkWeight(value);
    switch (unit) {
      case PPUnitType.Unit_KG:
        return value;
      case PPUnitType.Unit_LB:
        return value / poundsPerKg;
      case PPUnitType.UnitJin:
        return value / 2;
      case PPUnitType.UnitST:
        return value * poundsPerStone / poundsPerKg;
      case PPUnitType.UnitST_LB:
        if (!pounds.isFinite || pounds < 0 || pounds >= poundsPerStone) {
          throw ArgumentError.value(pounds, 'pounds', 'Must be in [0, 14)');
        }
        return (value * poundsPerStone + pounds) / poundsPerKg;
      default:
        throw ArgumentError.value(unit, 'unit', 'Unsupported body-weight unit');
    }
  }

  /// 将 `英石:磅` 格式的体重字符串转换为 kg，例如 `10:5.2`。
  ///
  /// [value] 格式不正确时抛出 [FormatException]。
  static double stonePoundsToKg(String value) {
    final parts = value.split(':');
    if (parts.length != 2) throw FormatException('Expected st:lb', value);
    final stones = double.tryParse(parts[0]);
    final pounds = double.tryParse(parts[1]);
    if (stones == null || pounds == null || stones != stones.floorToDouble()) {
      throw FormatException('Expected st:lb', value);
    }
    return toKg(stones, PPUnitType.UnitST_LB, pounds: pounds);
  }

  static void _checkWeight(double kg) {
    if (!kg.isFinite || kg < 0) {
      throw ArgumentError.value(kg, 'weight', 'Must be a finite, nonnegative weight');
    }
  }
}
