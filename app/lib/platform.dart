import 'dart:io';

import 'core/android_core.dart';
import 'desktop/desktop_bridge.dart';

/// Opens [url] in the system's handler: the browser, or the app for a
/// scheme such as tg://; false when nothing on Android opens it (a TV has
/// no browser). On Windows the runner opens it through the shell and
/// accepts only http and https links.
Future<bool> openUrl(String url) async {
  if (Platform.isAndroid) {
    return AndroidCore.openUrl(url);
  } else if (Platform.isWindows) {
    await DesktopBridge.openUrl(url);
  } else if (Platform.isMacOS) {
    await Process.start('open', [url]);
  } else {
    await Process.start('xdg-open', [url]);
  }
  return true;
}

/// Whether a proxy listen address accepts other devices.
bool sharedWithLan(String listen) =>
    listen.startsWith('0.0.0.0:') || listen.startsWith('[::]:');

const preferredHotspotIp = '192.168.43.1';

/// Pick only assigned addresses. Never advertise the VPN or mobile uplink.
String? selectLanAddress(Iterable<(String, String)> addresses) {
  String? best;
  int bestRank = 3;
  for (final (device, ip) in addresses) {
    final name = device.toLowerCase();
    if (const [
          'tun',
          'rmnet',
          'ccmni',
          'v4-',
          'wg',
          'dummy',
          'p2p',
          'clat',
        ].any(name.startsWith) ||
        !isPrivateIPv4(ip)) {
      continue;
    }
    if (ip == preferredHotspotIp) return ip;
    final rank = const ['ap', 'swlan', 'softap'].any(name.startsWith)
        ? 0
        : const ['wlan', 'eth', 'wi-fi', 'en'].any(name.startsWith)
        ? 1
        : 2;
    if (rank < bestRank) {
      bestRank = rank;
      best = ip;
    }
  }
  return best;
}

Future<String?> lanAddress() async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    );
    return selectLanAddress(
      interfaces.expand((i) => i.addresses.map((a) => (i.name, a.address))),
    );
  } on SocketException {
    return null;
  }
}

/// Whether [ip] is in 10/8, 172.16/12, or 192.168/16.
bool isPrivateIPv4(String ip) {
  final p = ip.split('.').map(int.tryParse).toList();
  if (p.length != 4 || p.contains(null)) return false;
  return p[0] == 10 ||
      (p[0] == 172 && p[1]! >= 16 && p[1]! <= 31) ||
      (p[0] == 192 && p[1] == 168);
}
