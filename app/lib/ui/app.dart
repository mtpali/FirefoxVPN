import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/android_core.dart';
import '../core/core_api.dart';
import '../core/core_controller.dart';

import '../l10n/app_localizations.dart';
import 'focus_ring.dart';
import 'mobile_shell.dart';
import 'port_dialog.dart';
import 'still_when_hidden.dart';
import 'welcome_page.dart';
import 'widgets.dart';

final ThemeData oledTheme = _buildOledTheme();

class _InstantPages extends PageTransitionsBuilder {
  const _InstantPages();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

ThemeData _buildOledTheme() {
  const scheme = ColorScheme.dark(
    primary: Colors.white,
    onPrimary: Colors.black,
    primaryContainer: Color(0xFF252525),
    onPrimaryContainer: Colors.white,
    secondary: Color(0xFFCDCDCD),
    onSecondary: Colors.black,
    secondaryContainer: Color(0xFF232323),
    onSecondaryContainer: Colors.white,
    tertiary: Color(0xFFBDBDBD),
    onTertiary: Colors.black,
    tertiaryContainer: Color(0xFF202020),
    onTertiaryContainer: Colors.white,
    error: Colors.white,
    onError: Colors.black,
    errorContainer: Color(0xFF313131),
    onErrorContainer: Colors.white,
    surface: Colors.black,
    surfaceDim: Colors.black,
    surfaceBright: Color(0xFF272727),
    surfaceContainerLowest: Colors.black,
    surfaceContainerLow: Color(0xFF0D0D0D),
    surfaceContainer: Color(0xFF141414),
    surfaceContainerHigh: Color(0xFF1C1C1C),
    surfaceContainerHighest: Color(0xFF262626),
    onSurface: Color(0xFFF5F5F5),
    onSurfaceVariant: Color(0xFFBDBDBD),
    outline: Color(0xFF909090),
    outlineVariant: Color(0xFF303030),
    surfaceTint: Colors.transparent,
    inverseSurface: Color(0xFFEDEDED),
    onInverseSurface: Colors.black,
    inversePrimary: Color(0xFF191919),
  );
  return ThemeData(
    colorScheme: scheme,
    brightness: Brightness.dark,
    fontFamily: 'Vazirmatn',
    scaffoldBackgroundColor: Colors.black,
    canvasColor: Colors.black,
    splashFactory: NoSplash.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Colors.white,
      selectionColor: Color(0x557F7F7F),
      selectionHandleColor: Colors.white,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: _InstantPages()},
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: Colors.black,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.black,
      elevation: 0,
      indicatorColor: Color(0xFF292929),
      height: 68,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
  );
}

class VpnApp extends StatelessWidget {
  const VpnApp({
    super.key,
    required this.core,
    required this.settings,
    this.navigatorKey,
  });

  final CoreController core;
  final AppSettings settings;
  final GlobalKey<NavigatorState>? navigatorKey;

  static const localizationsDelegates = [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => MaterialApp(
      navigatorKey: navigatorKey,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: localizationsDelegates,
      theme: oledTheme,
      themeMode: ThemeMode.dark,
      themeAnimationDuration: Duration.zero,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          // A clear ring around what a remote or the keyboard chose.
          child: FocusRing(
            atStart: Platform.isAndroid && AndroidCore.isTv,
            child: StillWhenHidden(
              child: Platform.isAndroid && AndroidCore.isTv
                  ? Shortcuts(shortcuts: _tvArrows, child: child!)
                  : child!,
            ),
          ),
        );
      },
      home: Shell(core: core, settings: settings),
    ),
  );
}

/// On a TV the remote's up and down leave a text field too. Flutter keeps
/// them inside a field for its cursor, and a remote has no other way out:
/// the settings' search and the sign-in's email field held it. Left and
/// right still move the cursor.
const _tvArrows = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
    TraversalDirection.up,
    ignoreTextFields: false,
  ),
  SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
    TraversalDirection.down,
    ignoreTextFields: false,
  ),
};

class Shell extends StatefulWidget {
  const Shell({super.key, required this.core, required this.settings});

  final CoreController core;
  final AppSettings settings;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  @override
  void initState() {
    super.initState();
    AndroidCore.homeRequests.addListener(_openHome);
  }

  void _openHome() => Navigator.of(context).popUntil((route) => route.isFirst);

  @override
  void dispose() {
    AndroidCore.homeRequests.removeListener(_openHome);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.core,
    builder: (context, _) {
      final core = widget.core;
      final status = core.status;
      if (widget.settings.firstRun && status != null) {
        return WelcomePage(core: core, settings: widget.settings);
      }
      return MobileShell(
        core: core,
        settings: widget.settings,
        banner: core.unavailable != null && status != null
            ? const _LostBanner()
            : null,
        noCore: status == null ? _NoCore(core: core) : null,
      );
    },
  );
}

class _LostBanner extends StatelessWidget {
  const _LostBanner();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: StatusColors.bad.withValues(alpha: 0.14),
    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
    child: Row(
      children: [
        const Icon(Icons.link_off_rounded, size: 18, color: StatusColors.bad),
        const SizedBox(width: 10),
        Expanded(child: Text(AppLocalizations.of(context).coreLost)),
      ],
    ),
  );
}

class _NoCore extends StatelessWidget {
  const _NoCore({required this.core});

  final CoreController core;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final problem = core.unavailable;
    final portTaken =
        problem != null &&
        (problem.problem == CoreProblem.portInUse ||
            problem.problem == CoreProblem.refused);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (problem == null || problem.problem == CoreProblem.starting) ...[
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(l.startingCore, style: theme.textTheme.titleMedium),
            ] else ...[
              Icon(
                Icons.power_off_rounded,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(l.cantReachCore, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                describeProblem(l, problem),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  if (portTaken && core.moveStoppedCore != null)
                    FilledButton.icon(
                      onPressed: () async {
                        final port = await showPortDialog(
                          context,
                          taken: problem.detail,
                        );
                        if (port != null && context.mounted) {
                          await runShowingErrors(
                            context,
                            () => core.setAppPort(port),
                          );
                        }
                      },
                      icon: const Icon(Icons.settings_ethernet_rounded),
                      label: Text(l.changePort),
                    ),
                  FilledButton.tonalIcon(
                    onPressed: core.retry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l.retry),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
