import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vpn/app_settings.dart';
import 'package:vpn/l10n/app_localizations.dart';
import 'package:vpn/ui/app.dart';
import 'package:vpn/ui/about_page.dart';

void main() {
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
