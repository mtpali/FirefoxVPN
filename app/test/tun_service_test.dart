import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vpn/core/tun_service.dart';
import 'package:vpn/l10n/app_localizations.dart';
import 'package:vpn/ui/connection_mode.dart';

void main() {
  test("a missing service file is named in the user's language", () async {
    final result = await TunService('/nowhere/vpn-tun').install();
    final problem = (result as TunServiceFailed).problem;
    expect(problem, TunServiceProblem.missing);
    expect(
      tunServiceProblemText(
        lookupAppLocalizations(const Locale('fa')),
        problem,
      ),
      'فایل سرویس TUN پیدا نشد. برنامه را دوباره نصب کنید.',
    );
    // The service's own words are shown as they are.
    expect(
      tunServiceProblemText(lookupAppLocalizations(const Locale('fa')), null),
      isNull,
    );
  });
}
