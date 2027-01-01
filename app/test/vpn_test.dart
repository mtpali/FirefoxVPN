import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vpn/app_settings.dart';
import 'package:vpn/l10n/app_localizations.dart';
import 'package:vpn/ui/app.dart';
import 'package:vpn/ui/overview_page.dart';
import 'package:vpn/core/models.dart';
import 'package:vpn/core/core_controller.dart';
import 'package:vpn/ui/visible_poll.dart';
import 'package:vpn/ui/about_page.dart';

void main() {
  test('OLED roles have no hue', () {
    final c = oledTheme.colorScheme;
    for (final ink in [
      c.primary,
      c.secondary,
      c.tertiary,
      c.error,
      c.onError,
      c.errorContainer,
      c.onPrimary,
      c.onSurface,
      c.surfaceContainerLow,
      c.surfaceContainer,
      c.surfaceContainerHigh,
      c.onSurfaceVariant,
      c.surfaceContainerHighest,
      c.outline,
      c.outlineVariant,
      c.inverseSurface,
    ]) {
      expect(ink.r, ink.g);
      expect(ink.g, ink.b);
    }
  });

  testWidgets(
    'Launch opens home without a country prompt even in another locale',
    (tester) async {
      tester.binding.platformDispatcher.localeTestValue = const Locale(
        'en',
        'US',
      );
      addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
      final core = CoreController(() => throw StateError('offline'));
      addTearDown(core.dispose);
      final settings = AppSettings();
      await tester.pumpWidget(VpnApp(core: core, settings: settings));
      core.status = CoreStatus.fromJson({
        'state': {'phase': 'off', 'message': 'off'},
      });
      settings.update(showPublicIp: false);
      await tester.pumpAndSettle();
      expect(find.byType(OverviewPage), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.text('VPN'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('detail reads pause on hide and exit on dispose', (tester) async {
    var count = 0;
    final poll = VisiblePoll(const Duration(seconds: 1), () async {
      count++;
    });
    await tester.pump();
    expect(count, 1);
    final binding = tester.binding;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 10));
    expect(count, 1);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(count, 2);
    poll.dispose();
    await tester.pump(const Duration(seconds: 3));
    expect(count, 2);
  });

  test('Persian only and true black', () {
    expect(AppSettings().locale, const Locale('fa'));
    expect(AppLocalizations.supportedLocales, const [Locale('fa')]);
    expect(lookupAppLocalizations(const Locale('fa')).appTitle, 'VPN');
    expect(oledTheme.brightness, Brightness.dark);
    expect(oledTheme.scaffoldBackgroundColor, Colors.black);
  });

  testWidgets('Store, contact buttons and RTL on a narrow phone', (
    tester,
  ) async {
    const channel = MethodChannel('app/android');
    final messenger = tester.binding.defaultBinaryMessenger;
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'storePage');
      calls++;
      return [
        for (var i = 0; i < 4; i++) 'https://example.org/$i',
        for (var i = 0; i < 4; i++) 'تماس $i',
        'موبایل تینا',
      ];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: oledTheme,
        locale: const Locale('fa'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: VpnApp.localizationsDelegates,
        home: const Scaffold(body: AboutPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(
      Directionality.of(tester.element(find.byType(AboutPage))),
      TextDirection.rtl,
    );
    expect(find.byIcon(Icons.open_in_new_rounded), findsNWidgets(4));
    expect(find.textContaining('شعبهٔ اول'), findsOneWidget);
    expect(find.textContaining('شعبهٔ دوم'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
