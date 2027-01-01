import 'dart:io';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/android_core.dart';
import '../core/core_controller.dart';
import '../l10n/app_localizations.dart';
import 'widgets.dart';

/// The first run: the user picks a routing region, and the
/// country's sites go directly (the core's routing region).
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.core, required this.settings});

  final CoreController core;
  final AppSettings settings;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  late String _region;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final system = PlatformDispatcher.instance.locale;
    _region =
        widget.settings.firstRunRegion ??
        AppSettings.suggestedRegion('fa', system.countryCode);
  }

  Future<void> _start() async {
    setState(() => _saving = true);
    final region = _region;
    await runShowingErrors(
      context,
      () => widget.core.editSettings((config) {
        final routing = config['routing'];
        if (routing is! Map<String, Object?>) return;
        routing['enabled'] = region.isNotEmpty;
        if (region.isNotEmpty) routing['region'] = region;
      }),
    );
    widget.settings.update(firstRun: false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Panel(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.shield_rounded,
                    size: 56,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l.welcomeTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.welcomeBody,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_region),
                    initialValue: _region,
                    decoration: InputDecoration(
                      labelText: l.region,
                      helperText: l.routingDirectHint,
                      helperMaxLines: 3,
                      prefixIcon: const Icon(Icons.alt_route_rounded),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (v) => setState(() {
                      _region = v!;
                    }),
                    items: [
                      for (final r in AppSettings.regions)
                        DropdownMenuItem(
                          value: r,
                          child: Text(regionName(l, r)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    // A TV starts on Start: the remote's OK goes on with
                    // the language and the country it found.
                    autofocus: Platform.isAndroid && AndroidCore.isTv,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _saving ? null : _start,
                    child: Text(l.start),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
