import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/android_core.dart';
import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../core/ports.dart';
import '../platform.dart';
import 'format.dart';
import 'widgets.dart';

const hotspotTitle = 'اشتراک VPN با هات‌اسپات';
const proxyShareTitle = 'اشتراک VPN با پروکسی';

String _hotspotHint(String state) => switch (state) {
  'starting' => 'در حال بررسی روت و مسیر اتصال…',
  'checking' => 'روت تأیید شد. در حال بررسی هات‌اسپات…',
  'su' => 'فرمان روت اجرا نشد. دسترسی برنامه به su را بررسی کنید.',
  'proxy' => 'حالت «فقط پروکسی» فعال است. حالت اتصال را به VPN تغییر دهید.',
  'tun' => 'رابط VPN پیدا نشد. VPN را قطع و دوباره وصل کنید.',
  'ip' => 'گوشی اجازهٔ خواندن آدرس‌های شبکه را نداد.',
  'subnet' => 'نشانی هات‌اسپات آماده نیست یا شبکهٔ خصوصی ‎/24 نیست.',
  'filter' => 'فایروال گوشی اجازهٔ تنظیم مسیر اشتراک را نداد (IPv4).',
  'ipv6' => 'مسدودسازی ترافیک خارج از VPN ممکن نشد (IPv6).',
  'dns' => 'تنظیم مسیر DNS هات‌اسپات ممکن نشد.',
  'nat' => 'گوشی تنظیم ترجمهٔ آدرس را نپذیرفت (NAT).',
  'route' => 'افزودن مسیر هات‌اسپات به VPN ممکن نشد (Route).',
  'policy' => 'اندروید قانون مسیریابی را نپذیرفت (IP Rule).',
  'return' => 'مسیر برگشت از VPN به هات‌اسپات برقرار نشد.',
  'outbound' => 'مسیر خروجی از هات‌اسپات به VPN برقرار نشد.',
  'slow' => 'بررسی شبکه طول کشید. هات‌اسپات را بررسی و دوباره تلاش کنید.',
  'stopping' => 'در حال بازگرداندن مسیر شبکه…',
  'on' => 'فعال برای هات‌اسپات وای‌فای · تا پایان این اتصال',
  'root' => 'دسترسی روت داده نشد. مجوز برنامه را در مدیریت روت بررسی کنید.',
  'wifi' => 'هات‌اسپات وای‌فای شناسایی نشد. آن را روشن و دوباره امتحان کنید.',
  'vpn' => 'اول در حالت VPN وصل شوید و هات‌اسپات گوشی را روشن کنید.',
  'offload' => 'شتاب‌دهی سخت‌افزاری اشتراک اینترنت را در گزینه‌های توسعه‌دهنده خاموش کنید و هات‌اسپات را دوباره روشن کنید.',
  'forward' => 'اشتراک اینترنت گوشی هنوز آماده نیست.',
  'conflict' => 'تداخل با مسیر شبکهٔ دیگری وجود دارد.',
  'timeout' => 'مهلت تأیید روت تمام شد. دوباره امتحان کنید.',
  'cleanup' => 'پاک‌سازی مسیرها کامل نشد. هات‌اسپات را خاموش و گوشی را راه‌اندازی مجدد کنید.',
  'rules' => 'روت تأیید شد اما اجرای فرمان‌های شبکه متوقف شد.',
  'off' => 'نیاز به روت و هات‌اسپات روشن · بدون تنظیم پروکسی',
  _ => 'اشتراک متوقف شد. روت و تنظیمات شبکه را بررسی کنید.',
};

class HotspotTile extends StatefulWidget {
  const HotspotTile({super.key});

  @override
  State<HotspotTile> createState() => _HotspotTileState();
}

class _HotspotTileState extends State<HotspotTile> {
  @override
  void initState() {
    super.initState();
    _request(null);
  }

  Future<void> _request(bool? on) async {
    try {
      if (on == null) {
        await AndroidCore.readHotspot();
      } else {
        await AndroidCore.shareHotspot(on);
      }
    } on PlatformException {
      AndroidCore.hotspot.value = 'lost';
    } on MissingPluginException {
      AndroidCore.hotspot.value = 'lost';
    }
  }

  Future<void> _help() async {
    try {
      if (await AndroidCore.openHotspotHelp()) return;
    } on PlatformException {
      // Some ROMs hide the system page until developer mode is enabled.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('این بخش را از تنظیمات گوشی باز کنید.')),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: AndroidCore.hotspot,
    builder: (context, state, _) {
      final busy = const {'starting', 'checking', 'stopping'}.contains(state);
      final tile = SwitchListTile(
        secondary: const Icon(Icons.wifi_tethering_rounded),
        title: const Text(hotspotTitle),
        subtitle: Text(_hotspotHint(state)),
        value: state == 'on',
        onChanged: busy ? null : _request,
      );
      if (state != 'wifi' && state != 'offload') return tile;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tile,
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16),
            child: TextButton(
              onPressed: _help,
              child: Text(
                state == 'offload'
                    ? 'باز کردن گزینه‌های توسعه‌دهنده'
                    : 'باز کردن تنظیمات شبکه',
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// The proxy's existing listener is the source of truth even when the VPN
/// is stopped. There is no second preference or separate proxy server.
class ProxyShareTile extends StatefulWidget {
  const ProxyShareTile({super.key, required this.core});
  final CoreController core;

  @override
  State<ProxyShareTile> createState() => _ProxyShareTileState();
}

class _ProxyShareTileState extends State<ProxyShareTile> {
  String? _listen;
  String? _ip;
  bool _requiresLogin = false;
  bool _busy = false;
  bool _failed = false;
  bool _visible = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_visible && !_busy) _read();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    if (visible && !_visible && !_busy) _read();
    _visible = visible;
  }

  Future<void> _read() async {
    _busy = true;
    try {
      final config = await widget.core.settings();
      final proxy = config['proxy'];
      final listen = proxy is Map ? proxy['listen'] : null;
      if (listen is! String || portOf(listen) == null) {
        throw const FormatException();
      }
      final shared = sharedWithLan(listen);
      if (!mounted) return;
      _listen = listen;
      _requiresLogin = proxy is Map && (proxy['username'] ?? '') != '';
      _ip = null;
      if (shared) {
        lanAddress().then((ip) {
          if (mounted && _listen == listen && ip != null) {
            setState(() => _ip = ip);
          }
        });
      }
      _failed = false;
    } on Exception {
      _failed = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggle(bool enabled) async {
    if (_busy) return;
    setState(() => _busy = true);
    await runShowingErrors(
      context,
      () => widget.core.editSettings((config) {
        final proxy = config['proxy'];
        if (proxy is! Map<String, Object?> || proxy['listen'] is! String) {
          throw const CoreApiException(500, 'تنظیمات پروکسی در دسترس نیست.');
        }
        final port = portOf(proxy['listen'] as String);
        if (port == null) {
          throw const CoreApiException(500, 'پورت پروکسی معتبر نیست.');
        }
        proxy['listen'] = enabled ? '0.0.0.0:$port' : '127.0.0.1:$port';
      }),
    );
    if (mounted) await _read();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return ListTile(
        leading: const Icon(Icons.share_outlined),
        title: const Text(proxyShareTitle),
        subtitle: const Text('برای دریافت دوبارهٔ تنظیمات بزنید.'),
        trailing: const Icon(Icons.refresh_rounded),
        onTap: _busy ? null : _read,
      );
    }
    final enabled = sharedWithLan(_listen ?? '');
    final port = portOf(_listen ?? '');
    final info = _ip == null
        ? 'پیشنهادی ${ltr('$preferredHotspotIp:$port')}'
        : ltr('$_ip:$port');
    return SwitchListTile(
      secondary: const Icon(Icons.share_outlined),
      title: const Text(proxyShareTitle),
      subtitle: Text(
        _listen == null
            ? 'در حال خواندن تنظیمات…'
            : enabled
            ? 'همهٔ شبکه‌ها (LAN) · $info\n${_requiresLogin ? 'با رمز پروکسی' : 'بدون رمز · فقط در شبکهٔ مطمئن'}'
            : 'فقط همین دستگاه · برای اشتراک در شبکه روشن کنید',
      ),
      value: enabled,
      onChanged: _busy ? null : _toggle,
    );
  }
}
