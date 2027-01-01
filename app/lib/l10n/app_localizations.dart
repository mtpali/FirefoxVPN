import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  static const List<Locale> supportedLocales = <Locale>[Locale('fa')];

  String get appTitle;

  String get navOverview;

  String get navAccounts;

  String get navSettings;

  String get stateConnected;

  String get stateConnecting;

  String get stateWaiting;

  String get waitingForAccount;

  String get waitingForEnabledAccount;

  String get stateError;

  String get stateUnknown;

  String get restartProxy;

  String copied(String value);

  String get activeAccount;

  String get noActiveAccount;

  String get quotaNotRead;

  String get unlimited;

  String usedOf(String used, String limit);

  String resets(String date);

  String switchAt(int percent);

  String get publicIp;

  String get testConnection;

  String get testing;

  String get testFailed;

  String milliseconds(int value);

  String get justNow;

  String minutesAgo(int n);

  String hoursAgo(int n);

  String daysAgo(int count);

  String atTime(String time);

  String durationDays(int d, int h);

  String durationHours(int h, int m);

  String durationMinutes(int m, int s);

  String durationSeconds(int s);

  String accountsGuide(String size);

  String get accountsGuideUnlimited;

  String accountsOrderNote(int percent);

  String get addAccount;

  String lowQuotaNotice(String size);

  String get noAccounts;

  String get noAccountsHint;

  String get delayTestFailed;

  String get delayFromLastTest;

  String get createAccountTitle;

  String get createAccountHint;

  String get moveUp;

  String get moveDown;

  String get statusActive;

  String get statusReady;

  String get statusNeedsSignIn;

  String get statusRefused;

  String get statusReserved;

  String get statusUnavailable;

  String statusUnavailableUntil(String date);

  String get statusDisabled;

  String get statusEnabled;

  String get useNow;

  String get signInAgain;

  String reasonQuotaThreshold(int percent);

  String get reasonQuotaExhausted;

  String get reasonSignInRequired;

  String get reasonSignInConfirm;

  String reasonSignInFailed(String detail);

  String reasonSignInWait(String time);

  String reasonSignInRetry(String detail, String time);

  String get reasonNotEntitled;

  String get more;

  String get refreshQuota;

  String get remove;

  String get removeTitle;

  String removeBody(String name);

  String get unlimitedQuota;

  String get signInTitle;

  String get signInIntro;

  String get email;

  String get emailInvalid;

  String get password;

  String get passwordEmpty;

  String get show;

  String get hide;

  String get signIn;

  String get continueLabel;

  String get done;

  String get close;

  String get noBrowserTitle;

  String get noBrowserText;

  String get cancel;

  String get tryAgain;

  String get signingIn;

  String get accountReady;

  String get accountReadyHint;

  String get captchaLabel;

  String get codeLabel;

  String get captchaBroken;

  String stepEmailCode(String email);

  String get stepTotp;

  String stepUnblockCode(String email);

  String get stepCaptcha;

  String stepEmailLink(String email);

  String get signInFailed;

  String get signInCancelled;

  String get signInNoAccount;

  String get signInNoAccountHint;

  String get createAccountButton;

  String get signInWrongPassword;

  String get signInNoPassword;

  String get setPasswordButton;

  String get signInTooManyAttempts;

  String get signInUnblockRejected;

  String get signInWrongCode;

  String get signInWrongTotp;

  String get signInTooManyCodes;

  String get signInTimedOut;

  String get signInNetwork;

  String get signInDns;

  String get coreConnecting;

  String get coreLost;

  String get cantReachCore;

  String get startingCore;

  String get retry;

  String errNoCore(String path);

  String errCoreExited(String detail);

  String get errNotAnswering;

  String get errRefused;

  String get settingsTitle;

  String get settingsNoMatch;

  String get sectionGeneral;







  String get closeBehavior;

  String get closeAsk;

  String get closeTray;

  String get closeQuit;

  String get sectionConnection;

  String get localProxy;

  String get systemProxy;

  String get sectionRouting;

  String get routingDirect;

  String get routingDirectHint;

  String get region;

  String get regionIr;

  String get regionCn;

  String get regionRu;

  String get regionAf;

  String get regionTr;

  String get regionId;

  String get regionBr;

  String get regionNone;

  String get saved;

  String get dataFolder;

  String get openFolder;

  String get unofficialNote;

  String get closeTitle;

  String get closeBody;

  String get rememberChoice;

  String get minimizeToTray;

  String get quit;

  String get trayOpen;

  String get trayQuit;

  String get trayProxyOnly;

  String get traySetSystemProxy;

  String errPortInUse(String port);

  String proxyPortInUse(String port);

  String get changePort;

  String get portDialogTitle;

  String portDialogBody(String port);

  String get portChangeBody;

  String get portLabel;

  String get portInvalid;

  String get portBusy;

  String get portInUse;

  String get save;

  String get proxyPort;

  String get appPort;

  String get welcomeTitle;

  String get welcomeBody;

  String get start;

  String routingSuggestTitle(String country);

  String routingSuggestBody(String country);

  String get yes;

  String get notNow;

  String get navServers;

  String get navLogs;

  String get realDelay;

  String noticePort(String port);

  String get noticeCommand;

  String noticeTimes(int count, String time);

  String get dismiss;

  String get modeRecommended;

  String get modeFastest;

  String get modeRecommendedHint;

  String get modeFastestHint;

  String get testDelay;

  String get testingDelay;

  String get search;

  String get noAnswer;

  String get noLocationAnswered;

  String get noLocationAnsweredWarp;

  String get noLocationAnsweredPlain;

  String get noLocationAnsweredWarpLater;

  String get dataUsage;

  String get usageToday;

  String get usageYesterday;

  String get usageNone;

  String get usageDown;

  String get usageUp;

  String get usageVpn;

  String get usageDirect;

  String get usageReset;

  String get usageResetTitle;

  String get usageResetBody;

  String get usageResetConfirm;

  String get usageTotal;

  String get usageAll;

  String get usageWeek;

  String get usageMonth;

  String usagePage(int page, int pages);

  String get usageNewer;

  String get usageOlder;

  String delayProgress(int done, int total);

  String get stopDelayTest;

  String testedAgo(String ago);

  String delaySummary(int answered, int total);

  String get noServers;

  String get levelAll;

  String get filter;

  String get follow;

  String get clear;

  String get copyAll;

  String get logsCopied;

  String get noLogs;

  String get sectionAccounts;

  String get switchThreshold;

  String get switchThresholdHint;

  String get signInMethod;

  String get signInMethodBrowser;

  String get signInMethodApi;

  String get browserSignInBroken;

  String get browserSignInBlocked;

  String get browserSignInFallback;

  String get backupExport;

  String get backupImport;

  String backupSaved(String name);

  String get backupImportTitle;

  String get backupAccountExists;

  String get backupImportAction;

  String backupImported(int count);

  String get sectionDns;

  String get dnsPreset;

  String get dnsSystem;

  String get dnsAuto;

  String get dnsCustom;

  String get dnsCustomHint;

  String get dnsFallback;

  String get testDns;

  String get transport;

  String get transportH3;

  String get ipVersion;

  String get ipVersionAuto;

  String get ipVersionDual;

  String get ipVersionV6First;

  String get ipVersionV4;

  String get ipVersionV6;

  String get tunMtu;

  String get tunMtuHint;

  String get tunMtuInvalid;

  String get transportH2;

  String get transportH1;

  String get directRules;

  String get directRulesHint;

  String get restoreRegionRules;

  String get blockRules;

  String get blockRulesHint;

  String get proxyRules;

  String get proxyRulesHint;

  String get rulesTitle;

  String get ruleSyntaxTitle;

  String get resolveDomains;

  String get routingLists;

  String routingMissingTags(String rules);

  String get listSourceNoIranTitle;

  String listSourceNoIran(String source, String better);

  String get listSourceNoIranConfirm;

  String get listSource;

  String get listSourceCustom;

  String listsUpdatedAgo(String ago);

  String get updateLists;

  String get listsUpdated;

  String get testDestination;

  String get destinationHint;

  String get check;

  String get routeDirect;

  String get routeProxy;

  String get routeBlock;

  String ruleMatched(String rule);

  String get portRefusedNote;

  String get sectionAdvanced;

  String get tlsFragment;

  String get tlsFragmentAuto;

  String get tlsFragmentAutoHint;

  String get tlsFragmentOff;

  String get tlsFragmentFirstByte;

  String get tlsFragmentSni;

  String get tlsFragmentFirstByteHint;

  String get tlsFragmentSniHint;

  String get tlsFragmentRecord;

  String get tlsFragmentRecordHint;

  String get tlsFragmentOffHint;

  String get sectionBypass;

  String get sharedRelay;

  String get sharedRelayHint;

  String get personalRelay;

  String get apiRelay;

  String get apiRelayUse;

  String get apiRelayHint;

  String get upstreamProxy;

  String get upstreamProxyOn;

  String get upstreamProxyAddress;

  String get upstreamProxyPort;

  String get upstreamProxyHint;

  String get upstreamProxyInvalid;

  String get upstreamProxyInvalidPort;

  String get upstreamProxyOwn;

  String get apiRelayInvalid;

  String get listenAddress;

  String get listenLocal;

  String get listenAll;

  String get proxyUsername;

  String get proxyPassword;

  String get proxyLoginHint;

  String get loginBothOrNone;

  String get proxyLogin;

  String get idleSleep;

  String get sleepNever;

  String sleepMinutes(int count);

  String get sleepHour;

  String get showPublicIp;

  String get speedInNotification;

  String get showAppModeSwitch;

  String get liveTraffic;

  String get totalTraffic;

  String get verboseLogs;

  String get webDashboard;

  String get webDashboardOpen;

  String get webDashboardHint;

  String numberInvalid(int min, int max);

  String get notifySwitchedTitle;

  String notifySwitchedBody(String name);

  String get notifySignInTitle;

  String get notifySignInBody;

  String get navAbout;

  String get appVersionLabel;

  String get coreVersionLabel;

  String get checkUpdates;

  String get checkingUpdates;

  String get upToDate;

  String updateAvailable(String version);

  String updateRequired(String version);

  String get download;

  String updateCheckFailed(String error);

  String get updateCheckNoNetwork;

  String get updateNow;

  String updateDownloading(String version);

  String updateReady(String version);

  String updateInstalling(String version);

  String updateFailed(String version);

  String updateDone(String version);

  String updateRolledBack(String version);

  String updateDenied(String version);

  String updateDeniedMac(String version);

  String get repoNotSet;

  String get sourceCode;

  String get tapToConnect;

  String get tapToDisconnect;

  String get startOnBoot;

  String get connectOnStartup;

  String get autostartShowsWindow;

  String get proxyServiceActive;

  String get navHome;

  String get groupApp;

  String get groupNetwork;

  String get stateOff;

  String get tapToConnectPhone;

  String get tapToDisconnectPhone;

  String get tapToConnectTv;

  String get tapToDisconnectTv;

  String lanAddress(String address);

  String get recommendedLocation;

  String dataLeftOf(String limit);

  String get homeLocation;

  String get connectedTo;

  String get vpnNotAllowed;

  String get dataUsedTitle;

  String get monthlyData;

  String get bypassApps;

  String get appClipboardImport;

  String get appClipboardExport;

  String get appClipboardUnavailable;

  String get appClipboardNoMatches;

  String get appClipboardMerge;

  String get appClipboardReplace;

  String appClipboardImportPrompt(int count);

  String appClipboardImported(int count);

  String appClipboardExported(int count);

  String get connectRetrying;

  String get failUnreachable;

  String get failUpstreamProxy;

  String get failInsideVpn;

  String get failRefused;

  String get failLocationRefused;

  String get useRecommendedLocation;

  String exitMismatch(String exit, String chosen);

  String get failSignIn;

  String get failQuota;

  String get failNotEntitled;

  String get failRegion;

  String get failServer;

  String get failNoAccount;

  String get failTestSite;

  String get failOther;

  String get failNoInternet;

  String get waitingForNetwork;

  String proxyStartFailed(String port);

  String get connectionSettings;

  String get appModeExclude;

  String get appModeInclude;

  String get appModeExcludeHint;

  String get appModeIncludeHint;

  String get modeAllApps;

  String get modeAllAppsHint;

  String get modeSelectedApps;

  String get modeSelectedAppsHint;

  String selectedAppsCount(int count);

  String bypassAppsCount(int count);

  String get allTrafficThroughVpn;

  String fromRegionList(String region);

  String get modeProxy;

  String get connectionMode;

  String get modeProxyHint;

  String get modeSystemProxyHint;

  String get modeSystemProxyHintOther;

  String get suggestedApps;

  String get showSystemApps;

  String suggestedAdded(int count);

  String get autoSection;

  String get locationsSection;

  String get dnsSummaryOk;

  String dnsSummaryFailed(int count);

  String dnsVia(String server);

  String dnsSummaryDiffers(int count);

  String get dnsAnswer;

  String get dnsNetworkAnswer;

  String get dnsFiltered;

  String get rulesSyntaxTitle;

  String get ruleDomain;

  String get ruleFull;

  String get ruleKeyword;

  String get ruleGeosite;

  String get ruleGeoip;

  String get ruleIp;

  String get modeVpn;

  String get modeProxyOnly;

  String get noNetwork;

  String get blockAds;

  String systemProxyTakenBy(String address);

  String get systemProxyTakenOff;

  String get setSystemProxyAgain;

  String get modeTun;

  String modeTunHint(String os);

  String get osWindows;

  String get osLinux;

  String get osMacos;

  String get tunInstallWaiting;

  String get tunInstallCancelled;

  String tunInstallFailed(String error);

  String get tunServiceFileMissing;

  String get tunUnavailable;

  String get tunStarting;

  String get tunFailed;

  String get tunLost;

  String get tunNotRunning;

  String get tunMissing;

  String get tunOutdated;

  String get tunAppOutdated;

  String get tunBusy;

  String get tunNoDriver;

  String get tunInstall;

  String get tunInstallAgain;

  String get trayTunMode;

  String get removeTunService;

  String get removeTunServiceHint;

  String get tunServiceRemoved;

  String get tunInstallPrompt;

  String get tunRemovePrompt;

  String tunRemoveFailed(String error);

  String get sectionTun;

  String get tunPrograms;

  String get tunProgramsHint;

  String get tunProgramsEmpty;

  String get addProgram;

  String get programFiles;

  String get tunProgramAll;

  String get tunProgramAllHint;

  String get tunProgramUdp;

  String get tunProgramUdpHint;

  String get udpNoticeSetting;

  String udpNoticeBody(String program);

  String upstreamLoopBody(String address);

  String upstreamLoopBodyMac(String address);

  String get dontShowAgain;

  String get addRunningProgram;

  String get addProgramFile;

  String get addProgramName;

  String get programNameHint;

  String get runningProgramsEmpty;

  String get tabLog;

  String get tabConnections;

  String get connectionsEmpty;

  String connectionsOpen(int count);

  String get connTime;

  String get connRoute;

  String get connDestination;

  String get connInbound;

  String get connProtocol;

  String get connColumns;

  String get connTraffic;

  String get connDuration;

  String get connRouteVpn;

  String get connRouteDirect;

  String get connRouteBlocked;

  String get connRoutePort;

  String get connRouteFailed;

  String get testRelay;

  String get relayTestTitle;

  String get relayTestHint;

  String get relayTestPassed;

  String get relayTestFailed;

  String get relayTestCopy;

  String get relayTestInterrupted;

  String get warp;

  String get warpHint;

  String get warpUnavailable;

  String get warpServer;

  String get warpSitesSee;

  String get warpLog;

  String get warpHelped;

  String get warpNetwork;

  String get warpTest;

  String get warpTesting;

  String get warpTestFailed;

  String get connRouteWarp;

  String get warpExit;

  String get warpLogCopy;

  String get warpLogClear;

  String get warpPath;

  String get warpOnlyWarnTitle;

  String get warpOnlyWarn;

  String get warpOnlyConfirm;

  String get warpAdvanced;

  String get warpSni;

  String get warpSniInvalid;

  String get warpEndpoint;

  String get warpEndpointInvalid;

  String get warpWay;

  String get warpSniSuggested;

  String get warpSniInUse;

  String get warpScan;

  String get warpMtu;

  String get warpMtuInvalid;

  String get warpFingerprint;

  String get warpTransport;

  String get warpNoize;

  String get warpNoizeH3Only;

  String get warpServices;

  String get warpServicesHint;

  String get serviceTelegram;

  String get serviceInstagram;

  String get serviceWhatsapp;

  String get serviceYoutube;

  String get warpRules;

  String get warpRulesHint;

  String get warpOtherPorts;

  String get warpOtherPortsHint;

  String get failWarp;

  String get upstreamProxyTest;

  String get upstreamProxyWorks;

  String get upstreamProxyNoAnswer;

  String get warpMode;

  String get warpModeAuto;

  String get warpModeAutoHint;

  String get warpModeAlways;

  String get warpModeAlwaysHint;

  String get warpModeOnly;

  String get warpModeOnlyHint;

  String get warpModeOff;

  String get warpModeOffHint;

  String get failWarpGaveUp;

  String get resetSettings;

  String get resetSettingsText;

  String get reset;

  String get resetSettingsDone;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'fa';
  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) => AppLocalizationsFa();
