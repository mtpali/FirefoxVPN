import 'dart:async';

import 'package:flutter/widgets.dart';

/// Poll only while the UI is visible. Avoid overlapping slow responses.
class VisiblePoll {
  VisiblePoll(this.interval, this.read) {
    _lifecycle = AppLifecycleListener(onHide: _pause, onShow: _start);
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != AppLifecycleState.hidden &&
        state != AppLifecycleState.paused) {
      _start();
    }
  }

  final Duration interval;
  final Future<void> Function() read;
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _pending = false;

  Future<void> _tick() async {
    if (_pending) return;
    _pending = true;
    try {
      await read();
    } finally {
      _pending = false;
    }
  }

  void _start() {
    if (_timer != null) return;
    _timer = Timer.periodic(interval, (_) => _tick());
    _tick();
  }

  void _pause() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _pause();
    _lifecycle.dispose();
  }
}
