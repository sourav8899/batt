import 'package:flutter/services.dart';

class BatteryData {
  final int cycleCount;
  final int batteryLevel;
  final bool isCharging;
  final double voltage;
  final double currentMa;
  final double wattage;

  BatteryData({
    required this.cycleCount,
    required this.batteryLevel,
    required this.isCharging,
    required this.voltage,
    required this.currentMa,
    required this.wattage,
  });

  factory BatteryData.fromMap(Map<dynamic, dynamic> map) {
    return BatteryData(
      cycleCount: map['cycleCount'] as int? ?? -1,
      batteryLevel: map['batteryLevel'] as int? ?? -1,
      isCharging: map['isCharging'] as bool? ?? false,
      voltage: (map['voltage'] as num?)?.toDouble() ?? 0.0,
      currentMa: (map['currentMa'] as num?)?.toDouble() ?? 0.0,
      wattage: (map['wattage'] as num?)?.toDouble() ?? 0.0,
    );
  }

  factory BatteryData.empty() {
    return BatteryData(
      cycleCount: -1,
      batteryLevel: -1,
      isCharging: false,
      voltage: 0.0,
      currentMa: 0.0,
      wattage: 0.0,
    );
  }
}

class BatteryService {
  static const _methodChannel = MethodChannel('com.example.flutter_batt/battery');
  static const _eventChannel = EventChannel('com.example.flutter_batt/battery_stream');

  /// Returns a stream of real-time battery updates.
  Stream<BatteryData> get batteryStream {
    return _eventChannel.receiveBroadcastStream().map((event) {
      return BatteryData.fromMap(event as Map<dynamic, dynamic>);
    });
  }

  Future<int> getCycleCount() async {
    try {
      final int result = await _methodChannel.invokeMethod('getCycleCount');
      return result;
    } on PlatformException {
      return -1;
    }
  }

  Future<int> getBatteryLevel() async {
    try {
      final int result = await _methodChannel.invokeMethod('getBatteryLevel');
      return result;
    } on PlatformException {
      return -1;
    }
  }

  Future<bool> getChargingStatus() async {
    try {
      final bool result = await _methodChannel.invokeMethod('getChargingStatus');
      return result;
    } on PlatformException {
      return false;
    }
  }

  Future<void> syncWidgetData() async {
    try {
      await _methodChannel.invokeMethod('syncWidgetData');
    } on PlatformException {
      // Ignore
    }
  }

  Future<bool> isBackgroundMonitorEnabled() async {
    try {
      final bool result = await _methodChannel.invokeMethod('isBackgroundMonitorEnabled');
      return result;
    } on PlatformException {
      return false;
    }
  }

  Future<void> setBackgroundMonitorEnabled(bool enabled) async {
    try {
      await _methodChannel.invokeMethod('setBackgroundMonitorEnabled', {'enabled': enabled});
    } on PlatformException {
      // Ignore
    }
  }
}
