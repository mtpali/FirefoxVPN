import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/android_core.dart';
import '../core/core_controller.dart';
import '../core/core_api.dart';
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
  String _region = AppSettings.defaultRegion;
  bool _saving = false;

  Future<void> _start() async {
    setState(() => _saving = true);
    final region = _region;
    final saved = await runShowingErrors(
      context,
      () => widget.core.editSettings((config) {
        final routing = config['routing'] ??= <String, Object?>{};
        if (routing is! Map<String, Object?>) {
          throw const CoreApiException(500, 'ذخیرهٔ منطقه ممکن نشد.');
        }
        routing['enabled'] = region.isNotEmpty;
        if (region.isNotEmpty) routing['region'] = region;
      }),
    );
    if (!mounted) return;
    if (saved) {
      widget.settings.update(firstRun: false);
    } else {
      setState(() => _saving = false);
    }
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
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _region = v!),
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
