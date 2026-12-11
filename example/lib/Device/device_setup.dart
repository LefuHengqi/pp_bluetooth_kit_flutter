import 'dart:async';

/// Runs the demo's connection setup after the SDK reports services ready.
/// The native SDK performs service discovery and MTU negotiation first.
class DemoDeviceSetup {
  DemoDeviceSetup(this.log);

  final void Function(String) log;
  int _generation = 0;
  bool _running = false;
  bool _ready = false;
  Timer? _keepAliveTimer;

  void disconnected() {
    _generation++;
    _running = false;
    _ready = false;
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
  }

  Future<void> basic(Future<bool?> Function() syncTime) async {
    if (_running || _ready) return;
    final generation = ++_generation;
    _running = true;
    try {
      log('服务发现完成，自动同步时间');
      final success = await syncTime().timeout(const Duration(seconds: 8));
      if (generation != _generation) return;
      if (success != true) throw StateError('同步时间失败');
      _ready = true;
      log('设备已就绪，可以上称测量');
    } catch (error) {
      if (generation == _generation) log('自动准备失败：$error');
    } finally {
      if (generation == _generation) _running = false;
    }
  }

  Future<void> advanced({
    required Future<bool?> Function() syncTime,
    required Future<bool> Function() syncUser,
    required Future<bool> Function() selectUser,
    required void Function() keepAlive,
    Future<bool> Function()? startMeasure,
  }) async {
    if (_running || _ready) return;
    final generation = ++_generation;
    _running = true;
    try {
      log('服务发现与 MTU 更新完成，自动准备设备');
      // Keep the BLE session alive throughout the setup and measurement.
      _keepAliveTimer?.cancel();
      _keepAliveTimer = Timer.periodic(const Duration(seconds: 10), (_) {
        if (generation == _generation) keepAlive();
      });

      // Harmony waits 500 ms after MTU setup before sending the first command.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (generation != _generation) return;

      Future<void> step(String name, Future<bool?> Function() action,
          {Duration timeout = const Duration(seconds: 10)}) async {
        if (generation != _generation) return;
        log(name);
        final success = await action().timeout(timeout);
        if (generation != _generation) return;
        if (success != true) throw StateError('$name失败');
      }

      await step('同步时间', syncTime);
      await step('同步成员', syncUser, timeout: const Duration(seconds: 30));
      await step('选择成员', selectUser);
      if (startMeasure != null) await step('开始测量', startMeasure);
      if (generation == _generation) {
        _ready = true;
        log('设备已就绪，可以上称测量');
      }
    } catch (error) {
      if (generation == _generation) log('自动准备失败：$error');
    } finally {
      if (generation == _generation) _running = false;
    }
  }
}
