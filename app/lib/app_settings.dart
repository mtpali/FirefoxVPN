import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// How a new account signs in: with the email and password form or through
/// the in-app browser on supported platforms.
enum SignInMethod { api, browser }

/// The app's own Android preferences, kept in
/// `app-settings.json` in the data folder beside the core's files. The VPN
/// settings belong to the core.
class AppSettings extends ChangeNotifier {
  AppSettings({this.file});

  final File? file;

  /// True until the user finished the welcome page.
  bool firstRun = false;

  /// Android's first-run routing suggestion, prepared before the welcome
  /// page opens. Empty means no region; null keeps desktop suggestions.
  /// This is derived locally for this run and is not saved as a preference.
  String? firstRunRegion;

  /// Shows the public IP (the address websites see). Off by default: the
  /// location is shown by its country either way.
  bool showPublicIp = false;

  /// Android: the per-app mode switch on the home screen (all apps,
  /// selected apps, proxy). Off by default: most people never change it,
  /// and it takes the room the location and quota cards want.
  bool showAppModeSwitch = false;

  /// How a new account signs in (the accounts page's row).
  SignInMethod signInMethod = SignInMethod.api;

  /// When the user closed the "account running out" notice; it stays away
  /// for a day after.
  DateTime? lowQuotaDismissedAt;

  Future<void> _saveTail = Future.value();
  bool _saveQueued = false;

  /// The home page's card when TUN mode refused a program's call or game
  /// (UDP); on unless the user turned it off.
  bool udpNotice = true;

  /// The columns the Logs page's Connections tab hides (ConnectionsView):
  /// at first all but the time, the destination, the rule, and the
  /// protocol. Kept in this file.
  Set<String> hiddenConnectionColumns = {'inbound', 'traffic', 'duration'};

  /// The core's routing regions (`routing.region`); empty is none.
  static const regions = ['ir', 'cn', 'ru', 'af', 'tr', 'id', 'br', ''];

  /// Prefer the current network country, then the SIM's country, then the
  /// system country. A known unsupported country means no regional bypass:
  /// an Iranian SIM roaming in another country must not imply Iran.
  static String regionForCountries(Iterable<String?> countries) {
    for (final value in countries) {
      final country = (value ?? '').trim().toLowerCase();
      if (!RegExp(r'^[a-z]{2}$').hasMatch(country)) continue;
      return regions.contains(country) ? country : '';
    }
    return '';
  }

  Locale get locale => const Locale('fa');
  static String? regionForLanguage(String language) =>
      language == 'fa' ? 'ir' : null;

  /// The region to offer first: from [language], else from the system's
  /// country ([countryCode], such as IR), else none.
  static String suggestedRegion(String language, String? countryCode) {
    final byLanguage = regionForLanguage(language);
    if (byLanguage != null) return byLanguage;
    final country = (countryCode ?? '').toLowerCase();
    return regions.contains(country) ? country : '';
  }

  static Future<AppSettings> load(String dataDir) async {
    final s = AppSettings(
      file: File('$dataDir${Platform.pathSeparator}app-settings.json'),
    );
    final String raw;
    try {
      raw = await s.file!.readAsString();
    } on FileSystemException {
      // First run: defaults, and the welcome page.
      s.firstRun = true;
      return s;
    }
    try {
      final j = jsonDecode(raw);
      if (j is Map<String, Object?>) {
        s.firstRun = j['welcome_done'] != true;
        s.showPublicIp = j['show_public_ip'] == true;
        s.showAppModeSwitch = j['show_app_mode_switch'] == true;
        s.signInMethod =
            SignInMethod.values.asNameMap()[j['signin_method']] ??
            s.signInMethod;
        s.lowQuotaDismissedAt = switch (j['low_quota_dismissed_at']) {
          final String t => DateTime.tryParse(t),
          _ => null,
        };
        s.udpNotice = j['udp_notice'] != false;
        if (j['hidden_connection_columns'] case final List<Object?> v) {
          s.hiddenConnectionColumns = {...v.whereType<String>()};
        }
      }
    } on FormatException {
      // A broken (torn) file: defaults, rewritten on the next change.
    }
    return s;
  }

  void update({
    SignInMethod? signInMethod,
    bool? firstRun,
    bool? showPublicIp,
    bool? showAppModeSwitch,
    DateTime? lowQuotaDismissedAt,
    bool? udpNotice,
    Set<String>? hiddenConnectionColumns,
  }) {
    this.hiddenConnectionColumns =
        hiddenConnectionColumns ?? this.hiddenConnectionColumns;
    this.udpNotice = udpNotice ?? this.udpNotice;
    this.showPublicIp = showPublicIp ?? this.showPublicIp;
    this.showAppModeSwitch = showAppModeSwitch ?? this.showAppModeSwitch;
    this.lowQuotaDismissedAt = lowQuotaDismissedAt ?? this.lowQuotaDismissedAt;
    this.firstRun = firstRun ?? this.firstRun;

    this.signInMethod = signInMethod ?? this.signInMethod;
    notifyListeners();
    _queueSave();
  }

  /// Saves in the background, coalesced: a save already queued reads the
  /// latest state when it runs, so rapid updates write once. The tail
  /// also recovers from a failed save instead of staying poisoned.
  void _queueSave() {
    if (_saveQueued) return;
    _saveQueued = true;
    _saveTail = _saveTail.then(
      (_) async {
        _saveQueued = false;
        await _save();
      },
      onError: (_) async {
        _saveQueued = false;
        await _save();
      },
    );
  }

  Future<void> _save() async {
    final f = file;
    if (f == null) return;
    try {
      await f.parent.create(recursive: true);
      final data = jsonEncode({
        'signin_method': signInMethod.name,
        'welcome_done': !firstRun,
        'show_public_ip': showPublicIp,
        'show_app_mode_switch': showAppModeSwitch,
        'low_quota_dismissed_at': lowQuotaDismissedAt?.toIso8601String(),
        'udp_notice': udpNotice,
        'hidden_connection_columns': hiddenConnectionColumns.toList(),
      });
      // Write beside the file, then rename over it: a crash mid-write
      // can tear the temp file, never the settings themselves.
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(data, flush: true);
      try {
        await tmp.rename(f.path);
      } on FileSystemException {
        // The rename could not replace (locked destination): write
        // through, and leave the temp file for the next save to reuse.
        await f.writeAsString(data, flush: true);
      }
    } catch (_) {
      // Not fatal: the choice holds until the app quits, and the next
      // update saves again. Never throw: a failed save completing the
      // chain with an error would swallow every later save.
    }
  }
}
