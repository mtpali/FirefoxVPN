import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vpn/app_settings.dart';
import 'package:vpn/core/android_core.dart';
import 'package:vpn/core/core_controller.dart';
import 'package:vpn/core/models.dart';
import 'package:vpn/ui/app.dart';
import 'package:vpn/ui/sharing.dart';

class _Core extends CoreController {
  _Core() : super(() => throw StateError('offline')) {
    status = CoreStatus.fromJson({
      'state': {'phase': 'off'},
    });
  }
  final proxy = <String, Object?>{
    'listen': '0.0.0.0:10990',
    'username': 'test',
    'password': 'example',
  };
  @override
  Future<Map<String, Object?>> settings() async => {'proxy': proxy};
  @override
  Future<void> editSettings(void Function(Map<String, Object?>) edit) async {
    edit(await settings());
  }
}

void main() {
  const channel = MethodChannel('app/android');
  testWidgets(
    'Settings begins with hotspot and LAN. Only hotspot can request root.',
    (tester) async {
      final core = _Core();
      addTearDown(core.dispose);
      final calls = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'hotspotHelp') return true;
        if (call.method == 'vpnHotspot') return 'off';
        if (call.method == 'setVpnHotspot') return 'root';
        fail('Unexpected: ${call.method}');
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        AndroidCore.hotspot.value = 'off';
      });
      await tester.binding.setSurfaceSize(const Size(340, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(VpnApp(core: core, settings: AppSettings()));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      final hotspot = find.text(hotspotTitle);
      final proxy = find.text(proxyShareTitle);
      expect(
        tester.getTopLeft(hotspot).dy,
        lessThan(tester.getTopLeft(proxy).dy),
      );
      expect(
        tester.getTopLeft(proxy).dy,
        lessThan(tester.getTopLeft(find.byType(TextField)).dy),
      );
      expect(calls, ['vpnHotspot']);
      bool value(int i) => tester
          .widget<SwitchListTile>(find.byType(SwitchListTile).at(i))
          .value;
      expect(value(0), isFalse);
      expect(value(1), isTrue);
      expect(find.textContaining('LAN'), findsOneWidget);
      await tester.tap(proxy);
      await tester.pumpAndSettle();
      expect(core.proxy['listen'], '127.0.0.1:10990');
      expect(value(1), isFalse);
      await tester.tap(proxy);
      await tester.pumpAndSettle();
      expect(core.proxy['listen'], '0.0.0.0:10990');
      expect(core.proxy['username'], 'test');
      expect(core.proxy['password'], 'example');
      expect(calls, ['vpnHotspot']);
      await tester.tap(hotspot);
      await tester.pumpAndSettle();
      expect(calls.last, 'setVpnHotspot');
      expect(value(0), isFalse);
      expect(find.textContaining('دسترسی روت داده نشد'), findsOneWidget);
      AndroidCore.hotspot.value = 'checking';
      await tester.pumpAndSettle();
      expect(find.textContaining('روت تأیید شد'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).onChanged, isNull);
      AndroidCore.hotspot.value = 'offload';
      await tester.pumpAndSettle();
      await tester.tap(find.text('باز کردن گزینه‌های توسعه‌دهنده'));
      await tester.pumpAndSettle();
      expect(calls.last, 'hotspotHelp');
      expect(value(0), isFalse);
      AndroidCore.hotspot.value = 'on';
      await tester.pumpAndSettle();
      expect(value(0), isTrue);
      AndroidCore.hotspot.value = 'off';
      await tester.pumpAndSettle();
      expect(value(0), isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
