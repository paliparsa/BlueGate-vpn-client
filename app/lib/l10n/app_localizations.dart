import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_az.dart';
import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fa.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hu.dart';
import 'app_localizations_id.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_vi.dart';
import 'app_localizations_zh.dart';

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

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ar'),
    Locale('az'),
    Locale('bn'),
    Locale('es'),
    Locale('fa'),
    Locale('fr'),
    Locale('hu'),
    Locale('id'),
    Locale('pt'),
    Locale('ru'),
    Locale('tr'),
    Locale('vi'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'BlueGate VPN'**
  String get appTitle;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get navAccounts;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @stateConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get stateConnected;

  /// No description provided for @stateConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get stateConnecting;

  /// No description provided for @stateDisconnecting.
  ///
  /// In en, this message translates to:
  /// **'Disconnecting…'**
  String get stateDisconnecting;

  /// No description provided for @stateWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get stateWaiting;

  /// No description provided for @waitingForAccount.
  ///
  /// In en, this message translates to:
  /// **'Add a Firefox Account on the Accounts page to connect.'**
  String get waitingForAccount;

  /// Home hint while the proxy waits: accounts exist, but every one is turned off.
  ///
  /// In en, this message translates to:
  /// **'All accounts are turned off. Turn one on in Accounts.'**
  String get waitingForEnabledAccount;

  /// No description provided for @stateError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get stateError;

  /// No description provided for @stateUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get stateUnknown;

  /// No description provided for @restartProxy.
  ///
  /// In en, this message translates to:
  /// **'Restart the proxy'**
  String get restartProxy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied {value}'**
  String copied(String value);

  /// No description provided for @activeAccount.
  ///
  /// In en, this message translates to:
  /// **'Active account'**
  String get activeAccount;

  /// No description provided for @noActiveAccount.
  ///
  /// In en, this message translates to:
  /// **'No active account'**
  String get noActiveAccount;

  /// No description provided for @quotaNotRead.
  ///
  /// In en, this message translates to:
  /// **'Quota not read yet'**
  String get quotaNotRead;

  /// No description provided for @unlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get unlimited;

  /// No description provided for @usedOf.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit} used'**
  String usedOf(String used, String limit);

  /// No description provided for @resets.
  ///
  /// In en, this message translates to:
  /// **'resets {date}'**
  String resets(String date);

  /// No description provided for @switchAt.
  ///
  /// In en, this message translates to:
  /// **'Switches account at {percent}%'**
  String switchAt(int percent);

  /// No description provided for @publicIp.
  ///
  /// In en, this message translates to:
  /// **'Public IP'**
  String get publicIp;

  /// No description provided for @testConnection.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get testConnection;

  /// No description provided for @testing.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get testing;

  /// No description provided for @testFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get testFailed;

  /// No description provided for @milliseconds.
  ///
  /// In en, this message translates to:
  /// **'{value} ms'**
  String milliseconds(int value);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String minutesAgo(int n);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String hoursAgo(int n);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String daysAgo(int count);

  /// No description provided for @atTime.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String atTime(String time);

  /// No description provided for @durationDays.
  ///
  /// In en, this message translates to:
  /// **'{d}d {h}h'**
  String durationDays(int d, int h);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{h}h {m}m'**
  String durationHours(int h, int m);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{m}m {s}s'**
  String durationMinutes(int m, int s);

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{s}s'**
  String durationSeconds(int s);

  /// No description provided for @accountsGuide.
  ///
  /// In en, this message translates to:
  /// **'Each Firefox Account has {size} of data a month. You can add several: when one runs out, the app moves to the next one by itself.'**
  String accountsGuide(String size);

  /// No description provided for @accountsGuideUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Firefox Accounts have unlimited data at the moment.'**
  String get accountsGuideUnlimited;

  /// No description provided for @accountsOrderNote.
  ///
  /// In en, this message translates to:
  /// **'In the order of this list: each up to {percent}%, the last one until its data runs out.'**
  String accountsOrderNote(int percent);

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccount;

  /// No description provided for @lowQuotaNotice.
  ///
  /// In en, this message translates to:
  /// **'This account is running out of data. Add another account to get {size} more.'**
  String lowQuotaNotice(String size);

  /// No description provided for @noAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet'**
  String get noAccounts;

  /// No description provided for @noAccountsHint.
  ///
  /// In en, this message translates to:
  /// **'Add a Firefox Account to connect.'**
  String get noAccountsHint;

  /// No description provided for @delayTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t measure the servers\' delay. Check your internet.'**
  String get delayTestFailed;

  /// No description provided for @delayFromLastTest.
  ///
  /// In en, this message translates to:
  /// **'From the last test'**
  String get delayFromLastTest;

  /// No description provided for @createAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have a Firefox Account?'**
  String get createAccountTitle;

  /// No description provided for @createAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Create one for free at accounts.firefox.com, then come back and press Add account.'**
  String get createAccountHint;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveDown;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get statusReady;

  /// No description provided for @statusNeedsSignIn.
  ///
  /// In en, this message translates to:
  /// **'Needs sign-in'**
  String get statusNeedsSignIn;

  /// No description provided for @statusReserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get statusReserved;

  /// No description provided for @statusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get statusUnavailable;

  /// No description provided for @statusUnavailableUntil.
  ///
  /// In en, this message translates to:
  /// **'Unavailable until {date}'**
  String statusUnavailableUntil(String date);

  /// No description provided for @statusDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get statusDisabled;

  /// No description provided for @statusEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get statusEnabled;

  /// No description provided for @useNow.
  ///
  /// In en, this message translates to:
  /// **'Use now'**
  String get useNow;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// An account set aside at the switch threshold (percent, the setting) while the next account is used.
  ///
  /// In en, this message translates to:
  /// **'Used {percent}% of its data, so the next account took over.'**
  String reasonQuotaThreshold(int percent);

  /// No description provided for @reasonQuotaExhausted.
  ///
  /// In en, this message translates to:
  /// **'This month\'s data is used up; it is used again after the monthly reset.'**
  String get reasonQuotaExhausted;

  /// No description provided for @reasonSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to use this account.'**
  String get reasonSignInRequired;

  /// No description provided for @reasonSignInConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mozilla asks to confirm the sign-in: press Sign in again (only the code is needed).'**
  String get reasonSignInConfirm;

  /// No description provided for @reasonSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Automatic sign-in failed ({detail}). Sign in again.'**
  String reasonSignInFailed(String detail);

  /// No description provided for @reasonSignInWait.
  ///
  /// In en, this message translates to:
  /// **'The last automatic sign-in stopped working soon after; the next try is at {time}.'**
  String reasonSignInWait(String time);

  /// No description provided for @reasonSignInRetry.
  ///
  /// In en, this message translates to:
  /// **'Automatic sign-in could not finish ({detail}); trying again at {time}.'**
  String reasonSignInRetry(String detail, String time);

  /// No description provided for @reasonNotEntitled.
  ///
  /// In en, this message translates to:
  /// **'Mozilla refused this account; trying again later.'**
  String get reasonNotEntitled;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @refreshQuota.
  ///
  /// In en, this message translates to:
  /// **'Refresh quota'**
  String get refreshQuota;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @removeTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove account?'**
  String get removeTitle;

  /// No description provided for @removeBody.
  ///
  /// In en, this message translates to:
  /// **'{name} and its saved sign-in will be removed from this computer. You can add it again later.'**
  String removeBody(String name);

  /// No description provided for @unlimitedQuota.
  ///
  /// In en, this message translates to:
  /// **'Unlimited quota'**
  String get unlimitedQuota;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @signInIntro.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a Firefox Account.'**
  String get signInIntro;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the account email'**
  String get emailInvalid;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter the password'**
  String get passwordEmpty;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get show;

  /// No description provided for @hide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @noBrowserTitle.
  ///
  /// In en, this message translates to:
  /// **'No browser on this device'**
  String get noBrowserTitle;

  /// No description provided for @noBrowserText.
  ///
  /// In en, this message translates to:
  /// **'Open this address on your phone or computer:'**
  String get noBrowserText;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @accountReady.
  ///
  /// In en, this message translates to:
  /// **'Account ready'**
  String get accountReady;

  /// No description provided for @accountReadyHint.
  ///
  /// In en, this message translates to:
  /// **'It joined the end of the account order.'**
  String get accountReadyHint;

  /// No description provided for @captchaLabel.
  ///
  /// In en, this message translates to:
  /// **'Characters in the image'**
  String get captchaLabel;

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get codeLabel;

  /// No description provided for @captchaBroken.
  ///
  /// In en, this message translates to:
  /// **'The CAPTCHA image could not be shown.'**
  String get captchaBroken;

  /// No description provided for @stepEmailCode.
  ///
  /// In en, this message translates to:
  /// **'Mozilla emailed a code to {email}. Enter it here.'**
  String stepEmailCode(String email);

  /// No description provided for @stepTotp.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from your authenticator app.'**
  String get stepTotp;

  /// No description provided for @stepUnblockCode.
  ///
  /// In en, this message translates to:
  /// **'Mozilla finds this sign-in unusual and emailed an unblock code to {email}. Enter it here.'**
  String stepUnblockCode(String email);

  /// No description provided for @stepCaptcha.
  ///
  /// In en, this message translates to:
  /// **'Type the characters in the image.'**
  String get stepCaptcha;

  /// No description provided for @stepEmailLink.
  ///
  /// In en, this message translates to:
  /// **'Open the confirmation link Mozilla emailed to {email}. This continues by itself.'**
  String stepEmailLink(String email);

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'The account was not added.'**
  String get signInFailed;

  /// No description provided for @signInCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in cancelled.'**
  String get signInCancelled;

  /// No description provided for @signInNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No Firefox Account exists for this email.'**
  String get signInNoAccount;

  /// No description provided for @signInNoAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Check the email, or create a free Firefox Account with it on Mozilla\'s site, confirm it from your inbox, then add it here.'**
  String get signInNoAccountHint;

  /// No description provided for @createAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Create a Firefox Account'**
  String get createAccountButton;

  /// No description provided for @signInWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password.'**
  String get signInWrongPassword;

  /// Sign-in failed: the Firefox Account was made with Google or Apple sign-in and has no password (FxA errno 210).
  ///
  /// In en, this message translates to:
  /// **'This account has no password: it was made with Google or Apple sign-in. Set a password, then sign in here with it.'**
  String get signInNoPassword;

  /// Button in place of Try again after signInNoPassword; opens Mozilla's page to set a password.
  ///
  /// In en, this message translates to:
  /// **'Set a password'**
  String get setPasswordButton;

  /// No description provided for @signInTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a while and try again.'**
  String get signInTooManyAttempts;

  /// No description provided for @signInUnblockRejected.
  ///
  /// In en, this message translates to:
  /// **'The unblock code was not accepted. Use the code from the latest email from Mozilla.'**
  String get signInUnblockRejected;

  /// No description provided for @signInWrongCode.
  ///
  /// In en, this message translates to:
  /// **'Wrong or expired code. Use the code from the latest email from Mozilla; an older code stops working when a new one is sent.'**
  String get signInWrongCode;

  /// No description provided for @signInWrongTotp.
  ///
  /// In en, this message translates to:
  /// **'Wrong code. Enter the code the authenticator app shows now.'**
  String get signInWrongTotp;

  /// No description provided for @signInTooManyCodes.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Start the sign-in again.'**
  String get signInTooManyCodes;

  /// No description provided for @signInTimedOut.
  ///
  /// In en, this message translates to:
  /// **'The sign-in took too long. Start it again.'**
  String get signInTimedOut;

  /// No description provided for @signInNetwork.
  ///
  /// In en, this message translates to:
  /// **'Mozilla could not be reached. Check your internet and try again.'**
  String get signInNetwork;

  /// No description provided for @signInDns.
  ///
  /// In en, this message translates to:
  /// **'DNS did not answer. Turn on the system DNS in Settings, or reset the settings.'**
  String get signInDns;

  /// No description provided for @coreConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to the core…'**
  String get coreConnecting;

  /// No description provided for @coreLost.
  ///
  /// In en, this message translates to:
  /// **'Lost the connection to the core. Retrying…'**
  String get coreLost;

  /// No description provided for @cantReachCore.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the core'**
  String get cantReachCore;

  /// No description provided for @startingCore.
  ///
  /// In en, this message translates to:
  /// **'Starting the core…'**
  String get startingCore;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @errNoCore.
  ///
  /// In en, this message translates to:
  /// **'The core program was not found next to the app ({path}).'**
  String errNoCore(String path);

  /// No description provided for @errCoreExited.
  ///
  /// In en, this message translates to:
  /// **'The core stopped: {detail}'**
  String errCoreExited(String detail);

  /// No description provided for @errNotAnswering.
  ///
  /// In en, this message translates to:
  /// **'The core is not answering.'**
  String get errNotAnswering;

  /// No description provided for @errRefused.
  ///
  /// In en, this message translates to:
  /// **'The core refused the app; it may belong to another copy.'**
  String get errRefused;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that'**
  String get settingsNoMatch;

  /// No description provided for @sectionGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get sectionGeneral;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @closeBehavior.
  ///
  /// In en, this message translates to:
  /// **'When closing the window'**
  String get closeBehavior;

  /// No description provided for @closeAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask every time'**
  String get closeAsk;

  /// No description provided for @closeTray.
  ///
  /// In en, this message translates to:
  /// **'Minimize to the tray'**
  String get closeTray;

  /// No description provided for @closeQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit the app'**
  String get closeQuit;

  /// No description provided for @sectionConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get sectionConnection;

  /// No description provided for @localProxy.
  ///
  /// In en, this message translates to:
  /// **'Local proxy'**
  String get localProxy;

  /// No description provided for @systemProxy.
  ///
  /// In en, this message translates to:
  /// **'System proxy'**
  String get systemProxy;

  /// No description provided for @sectionRouting.
  ///
  /// In en, this message translates to:
  /// **'Routing'**
  String get sectionRouting;

  /// No description provided for @routingDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct connection for local sites'**
  String get routingDirect;

  /// No description provided for @routingDirectHint.
  ///
  /// In en, this message translates to:
  /// **'Sites and IPs of the chosen country skip the VPN: they open faster and save quota.'**
  String get routingDirectHint;

  /// No description provided for @region.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get region;

  /// No description provided for @regionIr.
  ///
  /// In en, this message translates to:
  /// **'Iran'**
  String get regionIr;

  /// No description provided for @regionCn.
  ///
  /// In en, this message translates to:
  /// **'China'**
  String get regionCn;

  /// No description provided for @regionRu.
  ///
  /// In en, this message translates to:
  /// **'Russia'**
  String get regionRu;

  /// No description provided for @regionAf.
  ///
  /// In en, this message translates to:
  /// **'Afghanistan'**
  String get regionAf;

  /// No description provided for @regionTr.
  ///
  /// In en, this message translates to:
  /// **'Turkey'**
  String get regionTr;

  /// No description provided for @regionId.
  ///
  /// In en, this message translates to:
  /// **'Indonesia'**
  String get regionId;

  /// No description provided for @regionBr.
  ///
  /// In en, this message translates to:
  /// **'Brazil'**
  String get regionBr;

  /// No description provided for @regionNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get regionNone;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @dataFolder.
  ///
  /// In en, this message translates to:
  /// **'Data folder'**
  String get dataFolder;

  /// No description provided for @openFolder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get openFolder;

  /// No description provided for @unofficialNote.
  ///
  /// In en, this message translates to:
  /// **'Unofficial client. Not affiliated with Mozilla.'**
  String get unofficialNote;

  /// No description provided for @closeTitle.
  ///
  /// In en, this message translates to:
  /// **'Close the window?'**
  String get closeTitle;

  /// No description provided for @closeBody.
  ///
  /// In en, this message translates to:
  /// **'In the tray, the VPN stays connected. Quitting turns it off.'**
  String get closeBody;

  /// No description provided for @rememberChoice.
  ///
  /// In en, this message translates to:
  /// **'Remember my choice'**
  String get rememberChoice;

  /// No description provided for @minimizeToTray.
  ///
  /// In en, this message translates to:
  /// **'Minimize to tray'**
  String get minimizeToTray;

  /// No description provided for @quit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get quit;

  /// No description provided for @trayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get trayOpen;

  /// No description provided for @trayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayQuit;

  /// No description provided for @trayProxyOnly.
  ///
  /// In en, this message translates to:
  /// **'Proxy service only'**
  String get trayProxyOnly;

  /// No description provided for @traySetSystemProxy.
  ///
  /// In en, this message translates to:
  /// **'Set system proxy'**
  String get traySetSystemProxy;

  /// No description provided for @errPortInUse.
  ///
  /// In en, this message translates to:
  /// **'Port {port} is used by another program, so the app cannot reach its core.'**
  String errPortInUse(String port);

  /// No description provided for @proxyPortInUse.
  ///
  /// In en, this message translates to:
  /// **'Port {port} is used by another program, so the proxy cannot start.'**
  String proxyPortInUse(String port);

  /// No description provided for @changePort.
  ///
  /// In en, this message translates to:
  /// **'Change port'**
  String get changePort;

  /// No description provided for @portDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a port'**
  String get portDialogTitle;

  /// No description provided for @portDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Port {port} is taken. A free port is suggested below; you can type another one.'**
  String portDialogBody(String port);

  /// No description provided for @portChangeBody.
  ///
  /// In en, this message translates to:
  /// **'Apps connect to this port. Choose one from 1024 to 65535.'**
  String get portChangeBody;

  /// No description provided for @portLabel.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get portLabel;

  /// No description provided for @portInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a port from 1024 to 65535'**
  String get portInvalid;

  /// No description provided for @portBusy.
  ///
  /// In en, this message translates to:
  /// **'This port is in use too'**
  String get portBusy;

  /// No description provided for @portInUse.
  ///
  /// In en, this message translates to:
  /// **'Another program uses this port'**
  String get portInUse;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @proxyPort.
  ///
  /// In en, this message translates to:
  /// **'Proxy port'**
  String get proxyPort;

  /// No description provided for @appPort.
  ///
  /// In en, this message translates to:
  /// **'App port'**
  String get appPort;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Choose your language and your country. Sites of your country open directly, without the VPN, which is faster and saves quota.'**
  String get welcomeBody;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @routingSuggestTitle.
  ///
  /// In en, this message translates to:
  /// **'Route {country} directly?'**
  String routingSuggestTitle(String country);

  /// No description provided for @routingSuggestBody.
  ///
  /// In en, this message translates to:
  /// **'Sites and IPs of {country} would open directly, without the VPN. You can change this in Routing.'**
  String routingSuggestBody(String country);

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @navServers.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get navServers;

  /// No description provided for @navLogs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get navLogs;

  /// No description provided for @realDelay.
  ///
  /// In en, this message translates to:
  /// **'Real delay'**
  String get realDelay;

  /// No description provided for @noticePort.
  ///
  /// In en, this message translates to:
  /// **'Mozilla\'s proxy does not connect to port {port}. Only ports 80, 443, 8080 and 8443 go through the VPN.'**
  String noticePort(String port);

  /// No description provided for @noticeCommand.
  ///
  /// In en, this message translates to:
  /// **'This type of connection isn\'t supported by the VPN.'**
  String get noticeCommand;

  /// No description provided for @noticeTimes.
  ///
  /// In en, this message translates to:
  /// **'{count} times, last {time}'**
  String noticeTimes(int count, String time);

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @modeRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get modeRecommended;

  /// No description provided for @modeFastest.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get modeFastest;

  /// No description provided for @modeRecommendedHint.
  ///
  /// In en, this message translates to:
  /// **'Mozilla picks the location for you.'**
  String get modeRecommendedHint;

  /// No description provided for @modeFastestHint.
  ///
  /// In en, this message translates to:
  /// **'The location with the lowest delay at each connection.'**
  String get modeFastestHint;

  /// No description provided for @testDelay.
  ///
  /// In en, this message translates to:
  /// **'Test real delay'**
  String get testDelay;

  /// No description provided for @testingDelay.
  ///
  /// In en, this message translates to:
  /// **'Testing… this can take a minute'**
  String get testingDelay;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @noAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get noAnswer;

  /// No description provided for @noLocationAnswered.
  ///
  /// In en, this message translates to:
  /// **'The servers are blocked on this internet. Press the connect button on the home page; the app will bypass the block. Then test again.'**
  String get noLocationAnswered;

  /// No description provided for @dataUsage.
  ///
  /// In en, this message translates to:
  /// **'Data usage'**
  String get dataUsage;

  /// No description provided for @usageToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get usageToday;

  /// No description provided for @usageYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get usageYesterday;

  /// No description provided for @usageNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing used yet.'**
  String get usageNone;

  /// No description provided for @usageDown.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get usageDown;

  /// No description provided for @usageUp.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get usageUp;

  /// No description provided for @usageVpn.
  ///
  /// In en, this message translates to:
  /// **'VPN traffic'**
  String get usageVpn;

  /// No description provided for @usageDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct traffic'**
  String get usageDirect;

  /// No description provided for @usageReset.
  ///
  /// In en, this message translates to:
  /// **'Reset data usage'**
  String get usageReset;

  /// No description provided for @usageResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset data usage'**
  String get usageResetTitle;

  /// No description provided for @usageResetBody.
  ///
  /// In en, this message translates to:
  /// **'All data usage history will be deleted. This cannot be undone.'**
  String get usageResetBody;

  /// No description provided for @usageResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get usageResetConfirm;

  /// No description provided for @usageTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get usageTotal;

  /// No description provided for @usageAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get usageAll;

  /// No description provided for @usageWeek.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get usageWeek;

  /// No description provided for @usageMonth.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get usageMonth;

  /// No description provided for @usagePage.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {pages}'**
  String usagePage(int page, int pages);

  /// No description provided for @usageNewer.
  ///
  /// In en, this message translates to:
  /// **'Newer days'**
  String get usageNewer;

  /// No description provided for @usageOlder.
  ///
  /// In en, this message translates to:
  /// **'Older days'**
  String get usageOlder;

  /// No description provided for @delayProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} tested'**
  String delayProgress(int done, int total);

  /// No description provided for @stopDelayTest.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopDelayTest;

  /// No description provided for @testedAgo.
  ///
  /// In en, this message translates to:
  /// **'Tested {ago}'**
  String testedAgo(String ago);

  /// No description provided for @delaySummary.
  ///
  /// In en, this message translates to:
  /// **'{answered} of {total} answered'**
  String delaySummary(int answered, int total);

  /// No description provided for @noServers.
  ///
  /// In en, this message translates to:
  /// **'No servers yet. They appear once the core reaches Mozilla.'**
  String get noServers;

  /// No description provided for @levelAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get levelAll;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Auto-scroll'**
  String get follow;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @copyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyAll;

  /// No description provided for @logsCopied.
  ///
  /// In en, this message translates to:
  /// **'Logs copied'**
  String get logsCopied;

  /// No description provided for @noLogs.
  ///
  /// In en, this message translates to:
  /// **'No log lines yet.'**
  String get noLogs;

  /// No description provided for @sectionAccounts.
  ///
  /// In en, this message translates to:
  /// **'Account switching'**
  String get sectionAccounts;

  /// No description provided for @switchThreshold.
  ///
  /// In en, this message translates to:
  /// **'Switch account at'**
  String get switchThreshold;

  /// No description provided for @switchThresholdHint.
  ///
  /// In en, this message translates to:
  /// **'The next account takes over when this share of the quota is used.'**
  String get switchThresholdHint;

  /// No description provided for @signInMethod.
  ///
  /// In en, this message translates to:
  /// **'Sign-in method'**
  String get signInMethod;

  /// No description provided for @signInMethodBrowser.
  ///
  /// In en, this message translates to:
  /// **'Sign in with the browser'**
  String get signInMethodBrowser;

  /// No description provided for @signInMethodApi.
  ///
  /// In en, this message translates to:
  /// **'Sign in directly'**
  String get signInMethodApi;

  /// No description provided for @browserSignInBroken.
  ///
  /// In en, this message translates to:
  /// **'The sign-in page could not be opened.'**
  String get browserSignInBroken;

  /// No description provided for @browserSignInBlocked.
  ///
  /// In en, this message translates to:
  /// **'Mozilla did not complete the final step of adding the account (HTTP 406).'**
  String get browserSignInBlocked;

  /// No description provided for @browserSignInFallback.
  ///
  /// In en, this message translates to:
  /// **'Sign in with email and password'**
  String get browserSignInFallback;

  /// No description provided for @backupExport.
  ///
  /// In en, this message translates to:
  /// **'Save a backup'**
  String get backupExport;

  /// No description provided for @backupImport.
  ///
  /// In en, this message translates to:
  /// **'Import a backup'**
  String get backupImport;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved: {name}'**
  String backupSaved(String name);

  /// No description provided for @backupImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Add these accounts?'**
  String get backupImportTitle;

  /// No description provided for @backupAccountExists.
  ///
  /// In en, this message translates to:
  /// **'Already added; it signs in from the file'**
  String get backupAccountExists;

  /// No description provided for @backupImportAction.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get backupImportAction;

  /// No description provided for @backupImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account added} other{{count} accounts added}}'**
  String backupImported(int count);

  /// No description provided for @sectionDns.
  ///
  /// In en, this message translates to:
  /// **'DNS'**
  String get sectionDns;

  /// No description provided for @dnsPreset.
  ///
  /// In en, this message translates to:
  /// **'DNS servers'**
  String get dnsPreset;

  /// No description provided for @dnsSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get dnsSystem;

  /// No description provided for @dnsAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto (Cloudflare, Google, Quad9)'**
  String get dnsAuto;

  /// No description provided for @dnsCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get dnsCustom;

  /// No description provided for @dnsCustomHint.
  ///
  /// In en, this message translates to:
  /// **'One per line: https://…/dns-query, tls://…, or an IP address.'**
  String get dnsCustomHint;

  /// No description provided for @dnsFallback.
  ///
  /// In en, this message translates to:
  /// **'Fall back to the system DNS'**
  String get dnsFallback;

  /// No description provided for @testDns.
  ///
  /// In en, this message translates to:
  /// **'Test DNS'**
  String get testDns;

  /// No description provided for @transport.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get transport;

  /// No description provided for @transportH3.
  ///
  /// In en, this message translates to:
  /// **'HTTP/3 (QUIC)'**
  String get transportH3;

  /// No description provided for @ipVersion.
  ///
  /// In en, this message translates to:
  /// **'IP version'**
  String get ipVersion;

  /// No description provided for @ipVersionAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto (IPv4, then IPv6)'**
  String get ipVersionAuto;

  /// No description provided for @ipVersionDual.
  ///
  /// In en, this message translates to:
  /// **'Both at once (dual-stack)'**
  String get ipVersionDual;

  /// No description provided for @ipVersionV6First.
  ///
  /// In en, this message translates to:
  /// **'IPv6 first, then IPv4'**
  String get ipVersionV6First;

  /// No description provided for @ipVersionV4.
  ///
  /// In en, this message translates to:
  /// **'IPv4 only'**
  String get ipVersionV4;

  /// No description provided for @ipVersionV6.
  ///
  /// In en, this message translates to:
  /// **'IPv6 only'**
  String get ipVersionV6;

  /// No description provided for @tunMtu.
  ///
  /// In en, this message translates to:
  /// **'MTU'**
  String get tunMtu;

  /// No description provided for @tunMtuHint.
  ///
  /// In en, this message translates to:
  /// **'The VPN interface\'s packet size, 1280 to 9000. Empty: automatic.'**
  String get tunMtuHint;

  /// No description provided for @tunMtuInvalid.
  ///
  /// In en, this message translates to:
  /// **'A number from 1280 to 9000, or empty'**
  String get tunMtuInvalid;

  /// No description provided for @transportH2.
  ///
  /// In en, this message translates to:
  /// **'HTTP/2 (TCP)'**
  String get transportH2;

  /// No description provided for @transportH1.
  ///
  /// In en, this message translates to:
  /// **'HTTP/1.1 (TLS)'**
  String get transportH1;

  /// No description provided for @directRules.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get directRules;

  /// No description provided for @directRulesHint.
  ///
  /// In en, this message translates to:
  /// **'Sites and addresses in this list open without the VPN, straight through your own internet. The chosen country\'s rules are already here: add, change, or remove lines. Choosing another country replaces them with its own.'**
  String get directRulesHint;

  /// No description provided for @restoreRegionRules.
  ///
  /// In en, this message translates to:
  /// **'Restore the region\'s rules'**
  String get restoreRegionRules;

  /// No description provided for @blockRules.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get blockRules;

  /// No description provided for @blockRulesHint.
  ///
  /// In en, this message translates to:
  /// **'Sites and addresses in this list do not open at all, neither directly nor through the VPN: for ads, or sites you never want reached.'**
  String get blockRulesHint;

  /// No description provided for @rulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rulesTitle;

  /// No description provided for @ruleSyntaxTitle.
  ///
  /// In en, this message translates to:
  /// **'How to write a rule'**
  String get ruleSyntaxTitle;

  /// No description provided for @resolveDomains.
  ///
  /// In en, this message translates to:
  /// **'Look up names for IP rules'**
  String get resolveDomains;

  /// No description provided for @routingLists.
  ///
  /// In en, this message translates to:
  /// **'Geo files'**
  String get routingLists;

  /// No description provided for @listSource.
  ///
  /// In en, this message translates to:
  /// **'List source'**
  String get listSource;

  /// No description provided for @listSourceCustom.
  ///
  /// In en, this message translates to:
  /// **'Set by hand'**
  String get listSourceCustom;

  /// No description provided for @listsUpdatedAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {ago}'**
  String listsUpdatedAgo(String ago);

  /// No description provided for @updateLists.
  ///
  /// In en, this message translates to:
  /// **'Update the geo files'**
  String get updateLists;

  /// No description provided for @listsUpdated.
  ///
  /// In en, this message translates to:
  /// **'The geo files were updated.'**
  String get listsUpdated;

  /// No description provided for @testDestination.
  ///
  /// In en, this message translates to:
  /// **'Test a destination'**
  String get testDestination;

  /// No description provided for @destinationHint.
  ///
  /// In en, this message translates to:
  /// **'A name, an address, or a URL'**
  String get destinationHint;

  /// No description provided for @check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// No description provided for @routeDirect.
  ///
  /// In en, this message translates to:
  /// **'Goes directly'**
  String get routeDirect;

  /// No description provided for @routeProxy.
  ///
  /// In en, this message translates to:
  /// **'Goes through the VPN'**
  String get routeProxy;

  /// No description provided for @routeBlock.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get routeBlock;

  /// No description provided for @ruleMatched.
  ///
  /// In en, this message translates to:
  /// **'Rule: {rule}'**
  String ruleMatched(String rule);

  /// No description provided for @portRefusedNote.
  ///
  /// In en, this message translates to:
  /// **'Mozilla\'s proxy does not connect to this port.'**
  String get portRefusedNote;

  /// No description provided for @sectionAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get sectionAdvanced;

  /// No description provided for @tlsFragment.
  ///
  /// In en, this message translates to:
  /// **'TLS fragmentation'**
  String get tlsFragment;

  /// No description provided for @tlsFragmentAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get tlsFragmentAuto;

  /// No description provided for @tlsFragmentAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Tries other methods if the normal connection fails.'**
  String get tlsFragmentAutoHint;

  /// No description provided for @tlsFragmentOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get tlsFragmentOff;

  /// No description provided for @tlsFragmentFirstByte.
  ///
  /// In en, this message translates to:
  /// **'First byte'**
  String get tlsFragmentFirstByte;

  /// No description provided for @tlsFragmentSni.
  ///
  /// In en, this message translates to:
  /// **'Server name (SNI)'**
  String get tlsFragmentSni;

  /// No description provided for @tlsFragmentFirstByteHint.
  ///
  /// In en, this message translates to:
  /// **'Splits the TLS header at the first byte (0x16)'**
  String get tlsFragmentFirstByteHint;

  /// No description provided for @tlsFragmentSniHint.
  ///
  /// In en, this message translates to:
  /// **'Splits the server name (SNI) across TCP packets'**
  String get tlsFragmentSniHint;

  /// No description provided for @tlsFragmentRecord.
  ///
  /// In en, this message translates to:
  /// **'TLS record'**
  String get tlsFragmentRecord;

  /// No description provided for @tlsFragmentRecordHint.
  ///
  /// In en, this message translates to:
  /// **'Splits the server name (SNI) across two TLS records'**
  String get tlsFragmentRecordHint;

  /// No description provided for @tlsFragmentOffHint.
  ///
  /// In en, this message translates to:
  /// **'Normal TLS connection'**
  String get tlsFragmentOffHint;

  /// No description provided for @sectionBypass.
  ///
  /// In en, this message translates to:
  /// **'Mozilla settings'**
  String get sectionBypass;

  /// No description provided for @sharedRelay.
  ///
  /// In en, this message translates to:
  /// **'Shared relay'**
  String get sharedRelay;

  /// No description provided for @sharedRelayHint.
  ///
  /// In en, this message translates to:
  /// **'Use the app\'s shared relays if Mozilla blocks your region. An enabled personal relay takes priority.'**
  String get sharedRelayHint;

  /// No description provided for @personalRelay.
  ///
  /// In en, this message translates to:
  /// **'Personal relay'**
  String get personalRelay;

  /// No description provided for @apiRelay.
  ///
  /// In en, this message translates to:
  /// **'Relay server'**
  String get apiRelay;

  /// No description provided for @apiRelayUse.
  ///
  /// In en, this message translates to:
  /// **'Use the relay server'**
  String get apiRelayUse;

  /// No description provided for @apiRelayHint.
  ///
  /// In en, this message translates to:
  /// **'Your own Cloudflare Worker, or relay.php on your own host.\nUsed only when Mozilla doesn\'t answer directly: the sign-in, accounts, and server list go through it, not the VPN traffic.'**
  String get apiRelayHint;

  /// No description provided for @upstreamProxy.
  ///
  /// In en, this message translates to:
  /// **'Upstream proxy'**
  String get upstreamProxy;

  /// No description provided for @upstreamProxyOn.
  ///
  /// In en, this message translates to:
  /// **'Upstream proxy is on'**
  String get upstreamProxyOn;

  /// No description provided for @upstreamProxyAddress.
  ///
  /// In en, this message translates to:
  /// **'Proxy address'**
  String get upstreamProxyAddress;

  /// No description provided for @upstreamProxyPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get upstreamProxyPort;

  /// No description provided for @upstreamProxyHint.
  ///
  /// In en, this message translates to:
  /// **'The connection to Mozilla goes through this proxy, for networks that block or slow Mozilla.\nIf the proxy runs on this device, leave it out of the VPN.'**
  String get upstreamProxyHint;

  /// No description provided for @upstreamProxyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the proxy\'s address, such as 127.0.0.1.'**
  String get upstreamProxyInvalid;

  /// No description provided for @upstreamProxyInvalidPort.
  ///
  /// In en, this message translates to:
  /// **'Enter a port from 1 to 65535.'**
  String get upstreamProxyInvalidPort;

  /// No description provided for @upstreamProxyOwn.
  ///
  /// In en, this message translates to:
  /// **'That\'s this app\'s own proxy. Enter another one.'**
  String get upstreamProxyOwn;

  /// No description provided for @apiRelayInvalid.
  ///
  /// In en, this message translates to:
  /// **'Must be an https:// address.'**
  String get apiRelayInvalid;

  /// No description provided for @listenAddress.
  ///
  /// In en, this message translates to:
  /// **'Listen on'**
  String get listenAddress;

  /// No description provided for @listenLocal.
  ///
  /// In en, this message translates to:
  /// **'127.0.0.1 · this device only'**
  String get listenLocal;

  /// No description provided for @listenAll.
  ///
  /// In en, this message translates to:
  /// **'0.0.0.0 · all networks (LAN)'**
  String get listenAll;

  /// No description provided for @proxyUsername.
  ///
  /// In en, this message translates to:
  /// **'Proxy username'**
  String get proxyUsername;

  /// No description provided for @proxyPassword.
  ///
  /// In en, this message translates to:
  /// **'Proxy password'**
  String get proxyPassword;

  /// No description provided for @proxyLoginHint.
  ///
  /// In en, this message translates to:
  /// **'Apps must sign in with these. Leave both empty for no login.'**
  String get proxyLoginHint;

  /// No description provided for @loginBothOrNone.
  ///
  /// In en, this message translates to:
  /// **'Fill in both, or leave both empty.'**
  String get loginBothOrNone;

  /// No description provided for @proxyLogin.
  ///
  /// In en, this message translates to:
  /// **'Proxy login'**
  String get proxyLogin;

  /// No description provided for @idleSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep when idle after'**
  String get idleSleep;

  /// No description provided for @sleepNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get sleepNever;

  /// No description provided for @sleepMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} minutes'**
  String sleepMinutes(int count);

  /// No description provided for @sleepHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get sleepHour;

  /// No description provided for @showPublicIp.
  ///
  /// In en, this message translates to:
  /// **'Show the public IP'**
  String get showPublicIp;

  /// No description provided for @speedInNotification.
  ///
  /// In en, this message translates to:
  /// **'Show speed in the notification'**
  String get speedInNotification;

  /// No description provided for @showAppModeSwitch.
  ///
  /// In en, this message translates to:
  /// **'Quick VPN mode switch'**
  String get showAppModeSwitch;

  /// No description provided for @liveTraffic.
  ///
  /// In en, this message translates to:
  /// **'Current speed'**
  String get liveTraffic;

  /// No description provided for @totalTraffic.
  ///
  /// In en, this message translates to:
  /// **'Total traffic'**
  String get totalTraffic;

  /// No description provided for @verboseLogs.
  ///
  /// In en, this message translates to:
  /// **'Detailed logs'**
  String get verboseLogs;

  /// No description provided for @webDashboard.
  ///
  /// In en, this message translates to:
  /// **'Web dashboard'**
  String get webDashboard;

  /// No description provided for @webDashboardOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get webDashboardOpen;

  /// No description provided for @webDashboardHint.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings and more tools'**
  String get webDashboardHint;

  /// No description provided for @numberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from {min} to {max}'**
  String numberInvalid(int min, int max);

  /// No description provided for @notifySwitchedTitle.
  ///
  /// In en, this message translates to:
  /// **'Switched account'**
  String get notifySwitchedTitle;

  /// No description provided for @notifySwitchedBody.
  ///
  /// In en, this message translates to:
  /// **'Now using {name}.'**
  String notifySwitchedBody(String name);

  /// No description provided for @notifySignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign-in needed'**
  String get notifySignInTitle;

  /// No description provided for @notifySignInBody.
  ///
  /// In en, this message translates to:
  /// **'An account must be signed in again on the Accounts page.'**
  String get notifySignInBody;

  /// No description provided for @navAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get navAbout;

  /// No description provided for @appVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersionLabel;

  /// No description provided for @coreVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Core version'**
  String get coreVersionLabel;

  /// No description provided for @checkUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkUpdates;

  /// No description provided for @checkingUpdates.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checkingUpdates;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version.'**
  String get upToDate;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available.'**
  String updateAvailable(String version);

  /// No description provided for @updateRequired.
  ///
  /// In en, this message translates to:
  /// **'Please update to version {version}. This update is required.'**
  String updateRequired(String version);

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates: {error}'**
  String updateCheckFailed(String error);

  /// The update check could not reach the update server (no connection, a timeout, or a refused TLS handshake).
  ///
  /// In en, this message translates to:
  /// **'Could not reach the update server. Check your internet connection and try again.'**
  String get updateCheckNoNetwork;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading version {version}…'**
  String updateDownloading(String version);

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is ready to install.'**
  String updateReady(String version);

  /// No description provided for @updateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing version {version}. The app will close and open again.'**
  String updateInstalling(String version);

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update to version {version}.'**
  String updateFailed(String version);

  /// No description provided for @updateDone.
  ///
  /// In en, this message translates to:
  /// **'Updated to version {version}.'**
  String updateDone(String version);

  /// No description provided for @updateRolledBack.
  ///
  /// In en, this message translates to:
  /// **'The update to version {version} didn\'t finish, so the app went back to the previous version.'**
  String updateRolledBack(String version);

  /// No description provided for @tapToConnect.
  ///
  /// In en, this message translates to:
  /// **'Click to connect'**
  String get tapToConnect;

  /// No description provided for @tapToDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Click to disconnect'**
  String get tapToDisconnect;

  /// No description provided for @startOnBoot.
  ///
  /// In en, this message translates to:
  /// **'Start on boot'**
  String get startOnBoot;

  /// No description provided for @connectOnStartup.
  ///
  /// In en, this message translates to:
  /// **'Connect on startup'**
  String get connectOnStartup;

  /// No description provided for @autostartShowsWindow.
  ///
  /// In en, this message translates to:
  /// **'Show the app\'s window'**
  String get autostartShowsWindow;

  /// No description provided for @proxyServiceActive.
  ///
  /// In en, this message translates to:
  /// **'Proxy service active'**
  String get proxyServiceActive;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @groupApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get groupApp;

  /// No description provided for @groupNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get groupNetwork;

  /// No description provided for @stateOff.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get stateOff;

  /// No description provided for @tapToConnectPhone.
  ///
  /// In en, this message translates to:
  /// **'Tap to connect'**
  String get tapToConnectPhone;

  /// No description provided for @tapToDisconnectPhone.
  ///
  /// In en, this message translates to:
  /// **'Tap to disconnect'**
  String get tapToDisconnectPhone;

  /// Under the switch on a TV, worked with a remote: its middle button is OK.
  ///
  /// In en, this message translates to:
  /// **'Press OK to connect'**
  String get tapToConnectTv;

  /// No description provided for @tapToDisconnectTv.
  ///
  /// In en, this message translates to:
  /// **'Press OK to disconnect'**
  String get tapToDisconnectTv;

  /// No description provided for @lanAddress.
  ///
  /// In en, this message translates to:
  /// **'LAN {address}'**
  String lanAddress(String address);

  /// No description provided for @recommendedLocation.
  ///
  /// In en, this message translates to:
  /// **'Recommended location'**
  String get recommendedLocation;

  /// No description provided for @dataLeftOf.
  ///
  /// In en, this message translates to:
  /// **'of {limit}'**
  String dataLeftOf(String limit);

  /// No description provided for @homeLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get homeLocation;

  /// No description provided for @connectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected to'**
  String get connectedTo;

  /// No description provided for @vpnNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'The VPN needs your permission. Tap the button again and allow it.'**
  String get vpnNotAllowed;

  /// No description provided for @dataUsedTitle.
  ///
  /// In en, this message translates to:
  /// **'Data used'**
  String get dataUsedTitle;

  /// No description provided for @monthlyData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get monthlyData;

  /// No description provided for @bypassApps.
  ///
  /// In en, this message translates to:
  /// **'Per-app proxy'**
  String get bypassApps;

  /// No description provided for @appClipboardImport.
  ///
  /// In en, this message translates to:
  /// **'Import from Clipboard'**
  String get appClipboardImport;

  /// No description provided for @appClipboardExport.
  ///
  /// In en, this message translates to:
  /// **'Export to Clipboard'**
  String get appClipboardExport;

  /// No description provided for @appClipboardUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t access the clipboard.'**
  String get appClipboardUnavailable;

  /// No description provided for @appClipboardNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No installed apps match the package names in the clipboard.'**
  String get appClipboardNoMatches;

  /// No description provided for @appClipboardMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get appClipboardMerge;

  /// No description provided for @appClipboardReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get appClipboardReplace;

  /// No description provided for @appClipboardImportPrompt.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Found 1 installed app.} other{Found {count} installed apps.}} Add the matches to the current selection or replace it?'**
  String appClipboardImportPrompt(int count);

  /// No description provided for @appClipboardImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Imported 1 app.} other{Imported {count} apps.}}'**
  String appClipboardImported(int count);

  /// No description provided for @appClipboardExported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Copied 1 package name.} other{Copied {count} package names.}}'**
  String appClipboardExported(int count);

  /// No description provided for @connectRetrying.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect. Check your internet.'**
  String get connectRetrying;

  /// No description provided for @failUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach Mozilla\'s servers. Try another internet connection.'**
  String get failUnreachable;

  /// No description provided for @failUpstreamProxy.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach Mozilla through your upstream proxy. Check that it\'s running.'**
  String get failUpstreamProxy;

  /// No description provided for @failInsideVpn.
  ///
  /// In en, this message translates to:
  /// **'This internet already goes through a VPN. Turn it off.'**
  String get failInsideVpn;

  /// No description provided for @failRefused.
  ///
  /// In en, this message translates to:
  /// **'Mozilla\'s server refused the connection. Try again in a few minutes.'**
  String get failRefused;

  /// No description provided for @failLocationRefused.
  ///
  /// In en, this message translates to:
  /// **'This country isn\'t open to your account. Choose another country.'**
  String get failLocationRefused;

  /// No description provided for @useRecommendedLocation.
  ///
  /// In en, this message translates to:
  /// **'Use the recommended location'**
  String get useRecommendedLocation;

  /// No description provided for @exitMismatch.
  ///
  /// In en, this message translates to:
  /// **'You chose {chosen}, but your IP is in {exit}.'**
  String exitMismatch(String exit, String chosen);

  /// No description provided for @failSignIn.
  ///
  /// In en, this message translates to:
  /// **'This account\'s sign-in has expired. Sign in again on the Accounts page.'**
  String get failSignIn;

  /// No description provided for @failQuota.
  ///
  /// In en, this message translates to:
  /// **'This month\'s data is used up. Add another account.'**
  String get failQuota;

  /// No description provided for @failNotEntitled.
  ///
  /// In en, this message translates to:
  /// **'Mozilla doesn\'t let this account use the VPN. Add another account.'**
  String get failNotEntitled;

  /// No description provided for @failRegion.
  ///
  /// In en, this message translates to:
  /// **'Mozilla doesn\'t offer its service in your country.'**
  String get failRegion;

  /// No description provided for @failServer.
  ///
  /// In en, this message translates to:
  /// **'Mozilla\'s service has a temporary problem. The app tries again by itself.'**
  String get failServer;

  /// No description provided for @failNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account is ready. Open the Accounts page.'**
  String get failNoAccount;

  /// No description provided for @failTestSite.
  ///
  /// In en, this message translates to:
  /// **'Connected to the server, but sites don\'t open. Try another country.'**
  String get failTestSite;

  /// No description provided for @failOther.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect. Try again.'**
  String get failOther;

  /// No description provided for @failNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet. Check Wi-Fi or mobile data.'**
  String get failNoInternet;

  /// The home page while the core waits for a network before connecting (state code waiting_for_network).
  ///
  /// In en, this message translates to:
  /// **'Waiting for an internet connection…'**
  String get waitingForNetwork;

  /// The home page after the proxy failed to start on its port for a reason other than another program holding it, such as a port Windows reserves (state code start_failed), with a Change port button.
  ///
  /// In en, this message translates to:
  /// **'The proxy couldn\'t start on port {port}. Choose another port.'**
  String proxyStartFailed(String port);

  /// No description provided for @connectionSettings.
  ///
  /// In en, this message translates to:
  /// **'Connection settings'**
  String get connectionSettings;

  /// No description provided for @appModeExclude.
  ///
  /// In en, this message translates to:
  /// **'Bypass selected apps'**
  String get appModeExclude;

  /// No description provided for @appModeInclude.
  ///
  /// In en, this message translates to:
  /// **'Proxy selected apps'**
  String get appModeInclude;

  /// No description provided for @appModeExcludeHint.
  ///
  /// In en, this message translates to:
  /// **'Selected apps connect directly, not through the VPN: for example banking apps that refuse foreign addresses.'**
  String get appModeExcludeHint;

  /// No description provided for @appModeIncludeHint.
  ///
  /// In en, this message translates to:
  /// **'Only the selected apps go through the VPN; the others connect directly.'**
  String get appModeIncludeHint;

  /// No description provided for @modeAllApps.
  ///
  /// In en, this message translates to:
  /// **'All apps'**
  String get modeAllApps;

  /// No description provided for @modeAllAppsHint.
  ///
  /// In en, this message translates to:
  /// **'All apps go through the VPN'**
  String get modeAllAppsHint;

  /// No description provided for @modeSelectedApps.
  ///
  /// In en, this message translates to:
  /// **'Selected apps'**
  String get modeSelectedApps;

  /// No description provided for @modeSelectedAppsHint.
  ///
  /// In en, this message translates to:
  /// **'Only the selected apps'**
  String get modeSelectedAppsHint;

  /// No description provided for @selectedAppsCount.
  ///
  /// In en, this message translates to:
  /// **'Selected apps  {count}'**
  String selectedAppsCount(String count);

  /// No description provided for @allTrafficThroughVpn.
  ///
  /// In en, this message translates to:
  /// **'All of the phone\'s traffic goes through the VPN.'**
  String get allTrafficThroughVpn;

  /// No description provided for @fromRegionList.
  ///
  /// In en, this message translates to:
  /// **'Suggested: on the {region} list'**
  String fromRegionList(String region);

  /// No description provided for @modeProxy.
  ///
  /// In en, this message translates to:
  /// **'Proxy'**
  String get modeProxy;

  /// No description provided for @connectionMode.
  ///
  /// In en, this message translates to:
  /// **'Connection mode'**
  String get connectionMode;

  /// No description provided for @modeProxyHint.
  ///
  /// In en, this message translates to:
  /// **'Only apps set up to use the proxy go through it.'**
  String get modeProxyHint;

  /// No description provided for @modeSystemProxyHint.
  ///
  /// In en, this message translates to:
  /// **'Windows and most apps go through the proxy.'**
  String get modeSystemProxyHint;

  /// No description provided for @modeSystemProxyHintOther.
  ///
  /// In en, this message translates to:
  /// **'Browsers and most apps go through the proxy.'**
  String get modeSystemProxyHintOther;

  /// No description provided for @suggestedApps.
  ///
  /// In en, this message translates to:
  /// **'Suggested apps'**
  String get suggestedApps;

  /// No description provided for @showSystemApps.
  ///
  /// In en, this message translates to:
  /// **'Show system apps'**
  String get showSystemApps;

  /// No description provided for @suggestedAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The suggested apps are already selected} =1{1 suggested app selected} other{{count} suggested apps selected}}'**
  String suggestedAdded(int count);

  /// No description provided for @autoSection.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get autoSection;

  /// No description provided for @locationsSection.
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get locationsSection;

  /// No description provided for @dnsSummaryOk.
  ///
  /// In en, this message translates to:
  /// **'Encrypted DNS works'**
  String get dnsSummaryOk;

  /// No description provided for @dnsSummaryFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 name did not resolve} other{{count} names did not resolve}}'**
  String dnsSummaryFailed(int count);

  /// No description provided for @dnsVia.
  ///
  /// In en, this message translates to:
  /// **'via {server}'**
  String dnsVia(String server);

  /// No description provided for @dnsSummaryDiffers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your network\'s DNS answered 1 name with a filtering address. This app does not use it for them.} other{Your network\'s DNS answered {count} names with a filtering address. This app does not use it for them.}}'**
  String dnsSummaryDiffers(int count);

  /// No description provided for @dnsAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer:'**
  String get dnsAnswer;

  /// No description provided for @dnsNetworkAnswer.
  ///
  /// In en, this message translates to:
  /// **'Network DNS:'**
  String get dnsNetworkAnswer;

  /// No description provided for @dnsFiltered.
  ///
  /// In en, this message translates to:
  /// **'filtered'**
  String get dnsFiltered;

  /// No description provided for @rulesSyntaxTitle.
  ///
  /// In en, this message translates to:
  /// **'One rule per line'**
  String get rulesSyntaxTitle;

  /// No description provided for @ruleDomain.
  ///
  /// In en, this message translates to:
  /// **'The site and its subdomains'**
  String get ruleDomain;

  /// No description provided for @ruleFull.
  ///
  /// In en, this message translates to:
  /// **'Exactly this name'**
  String get ruleFull;

  /// No description provided for @ruleKeyword.
  ///
  /// In en, this message translates to:
  /// **'Names that contain the word'**
  String get ruleKeyword;

  /// No description provided for @ruleGeosite.
  ///
  /// In en, this message translates to:
  /// **'Sites of a tag in the geo files'**
  String get ruleGeosite;

  /// No description provided for @ruleGeoip.
  ///
  /// In en, this message translates to:
  /// **'Addresses of a country in the geo files'**
  String get ruleGeoip;

  /// No description provided for @ruleIp.
  ///
  /// In en, this message translates to:
  /// **'An address or a network'**
  String get ruleIp;

  /// Phone connection mode: every app on the phone goes through the VPN.
  ///
  /// In en, this message translates to:
  /// **'VPN'**
  String get modeVpn;

  /// Phone connection mode: no VPN; only apps set up to use the local proxy. Also shown before the proxy address on the home page.
  ///
  /// In en, this message translates to:
  /// **'Proxy only'**
  String get modeProxyOnly;

  /// Shown at once, in red, when the phone has neither Wi-Fi nor mobile data.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Turn on Wi-Fi or mobile data.'**
  String get noNetwork;

  /// No description provided for @blockAds.
  ///
  /// In en, this message translates to:
  /// **'Block ads'**
  String get blockAds;

  /// The home page when another program (another VPN or proxy) replaced the system proxy the app set (status system_proxy_taken).
  ///
  /// In en, this message translates to:
  /// **'Another program set the system proxy to {address}, so traffic doesn\'t go through the VPN.'**
  String systemProxyTakenBy(String address);

  /// No description provided for @systemProxyTakenOff.
  ///
  /// In en, this message translates to:
  /// **'Another program turned the system proxy off, so traffic doesn\'t go through the VPN.'**
  String get systemProxyTakenOff;

  /// No description provided for @setSystemProxyAgain.
  ///
  /// In en, this message translates to:
  /// **'Set it again'**
  String get setSystemProxyAgain;

  /// The connection mode that sends every app through the VPN with a TUN adapter (system_proxy.mode tun).
  ///
  /// In en, this message translates to:
  /// **'TUN'**
  String get modeTun;

  /// Under the TUN mode on the home page; os is osWindows, osLinux, or osMacos.
  ///
  /// In en, this message translates to:
  /// **'All {os} traffic goes through the VPN.'**
  String modeTunHint(String os);

  /// No description provided for @osWindows.
  ///
  /// In en, this message translates to:
  /// **'Windows'**
  String get osWindows;

  /// No description provided for @osLinux.
  ///
  /// In en, this message translates to:
  /// **'Linux'**
  String get osLinux;

  /// No description provided for @osMacos.
  ///
  /// In en, this message translates to:
  /// **'macOS'**
  String get osMacos;

  /// No description provided for @tunInstallWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for permission to install the TUN service…'**
  String get tunInstallWaiting;

  /// No description provided for @tunInstallCancelled.
  ///
  /// In en, this message translates to:
  /// **'TUN mode needs administrator permission once. It wasn\'t given, so the mode didn\'t change.'**
  String get tunInstallCancelled;

  /// No description provided for @tunInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t install the TUN service: {error}'**
  String tunInstallFailed(String error);

  /// No description provided for @tunStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting TUN mode…'**
  String get tunStarting;

  /// No description provided for @tunFailed.
  ///
  /// In en, this message translates to:
  /// **'TUN mode couldn\'t start. Trying again…'**
  String get tunFailed;

  /// No description provided for @tunLost.
  ///
  /// In en, this message translates to:
  /// **'TUN mode stopped unexpectedly. Trying again…'**
  String get tunLost;

  /// No description provided for @tunNotRunning.
  ///
  /// In en, this message translates to:
  /// **'The TUN service isn\'t running. Trying again…'**
  String get tunNotRunning;

  /// No description provided for @tunMissing.
  ///
  /// In en, this message translates to:
  /// **'The TUN service isn\'t installed.'**
  String get tunMissing;

  /// No description provided for @tunOutdated.
  ///
  /// In en, this message translates to:
  /// **'The TUN service is older than this app. Install it again to use TUN mode.'**
  String get tunOutdated;

  /// No description provided for @tunAppOutdated.
  ///
  /// In en, this message translates to:
  /// **'The TUN service is newer than this app. Update the app to use TUN mode.'**
  String get tunAppOutdated;

  /// No description provided for @tunBusy.
  ///
  /// In en, this message translates to:
  /// **'Another copy of BlueGate VPN is using TUN mode.'**
  String get tunBusy;

  /// No description provided for @tunNoDriver.
  ///
  /// In en, this message translates to:
  /// **'The system\'s TUN driver isn\'t available. Restart the computer and try again.'**
  String get tunNoDriver;

  /// No description provided for @tunInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get tunInstall;

  /// No description provided for @tunInstallAgain.
  ///
  /// In en, this message translates to:
  /// **'Install again'**
  String get tunInstallAgain;

  /// No description provided for @trayTunMode.
  ///
  /// In en, this message translates to:
  /// **'TUN mode (all apps)'**
  String get trayTunMode;

  /// No description provided for @removeTunService.
  ///
  /// In en, this message translates to:
  /// **'Remove the TUN service'**
  String get removeTunService;

  /// No description provided for @removeTunServiceHint.
  ///
  /// In en, this message translates to:
  /// **'Removes the system service that TUN mode uses. Choosing TUN again installs it again.'**
  String get removeTunServiceHint;

  /// No description provided for @tunServiceRemoved.
  ///
  /// In en, this message translates to:
  /// **'The TUN service was removed.'**
  String get tunServiceRemoved;

  /// macOS: the reason its administrator password prompt shows when the app installs the TUN mode's service.
  ///
  /// In en, this message translates to:
  /// **'BlueGate VPN wants to install the service for TUN mode.'**
  String get tunInstallPrompt;

  /// macOS: the reason its administrator password prompt shows when the app removes the TUN mode's service while the service does not run.
  ///
  /// In en, this message translates to:
  /// **'BlueGate VPN wants to remove the service for TUN mode.'**
  String get tunRemovePrompt;

  /// No description provided for @tunRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove the TUN service: {error}'**
  String tunRemoveFailed(String error);

  /// The computer's settings section for TUN mode, after Routing.
  ///
  /// In en, this message translates to:
  /// **'TUN settings'**
  String get sectionTun;

  /// No description provided for @tunPrograms.
  ///
  /// In en, this message translates to:
  /// **'Programs that bypass the VPN'**
  String get tunPrograms;

  /// No description provided for @tunProgramsHint.
  ///
  /// In en, this message translates to:
  /// **'They connect directly, not through Mozilla. Only for programs that work without a VPN.'**
  String get tunProgramsHint;

  /// No description provided for @tunProgramsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No programs yet.'**
  String get tunProgramsEmpty;

  /// No description provided for @addProgram.
  ///
  /// In en, this message translates to:
  /// **'Add program'**
  String get addProgram;

  /// The kind of file the program picker shows (on Windows, .exe files).
  ///
  /// In en, this message translates to:
  /// **'Programs'**
  String get programFiles;

  /// No description provided for @tunProgramAll.
  ///
  /// In en, this message translates to:
  /// **'All traffic'**
  String get tunProgramAll;

  /// No description provided for @tunProgramAllHint.
  ///
  /// In en, this message translates to:
  /// **'The whole program connects directly.'**
  String get tunProgramAllHint;

  /// No description provided for @tunProgramUdp.
  ///
  /// In en, this message translates to:
  /// **'UDP only'**
  String get tunProgramUdp;

  /// No description provided for @tunProgramUdpHint.
  ///
  /// In en, this message translates to:
  /// **'Only its UDP connects directly; the rest goes through the VPN.'**
  String get tunProgramUdpHint;

  /// No description provided for @udpNoticeSetting.
  ///
  /// In en, this message translates to:
  /// **'Notice when UDP is blocked'**
  String get udpNoticeSetting;

  /// A card on the home page in TUN mode when a program's UDP was refused.
  ///
  /// In en, this message translates to:
  /// **'{program}\'s UDP traffic can\'t go through the VPN.'**
  String udpNoticeBody(String program);

  /// No description provided for @dontShowAgain.
  ///
  /// In en, this message translates to:
  /// **'Don\'t show again'**
  String get dontShowAgain;

  /// TUN settings, Add program: the first of three ways (then a file, then a name).
  ///
  /// In en, this message translates to:
  /// **'From running programs'**
  String get addRunningProgram;

  /// No description provided for @addProgramFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file…'**
  String get addProgramFile;

  /// No description provided for @addProgramName.
  ///
  /// In en, this message translates to:
  /// **'Type a name…'**
  String get addProgramName;

  /// No description provided for @programNameHint.
  ///
  /// In en, this message translates to:
  /// **'A program\'s file name, such as steam.exe; * stands for any text (steam* is every Steam program).'**
  String get programNameHint;

  /// No description provided for @runningProgramsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No other programs are running.'**
  String get runningProgramsEmpty;

  /// No description provided for @tabLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get tabLog;

  /// Logs page: the tab that lists the proxy's connections (GET /api/connections).
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get tabConnections;

  /// No description provided for @connectionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No connections yet.'**
  String get connectionsEmpty;

  /// No description provided for @connectionsOpen.
  ///
  /// In en, this message translates to:
  /// **'{count} open'**
  String connectionsOpen(int count);

  /// No description provided for @connTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get connTime;

  /// No description provided for @connRoute.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get connRoute;

  /// No description provided for @connDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get connDestination;

  /// How the client came: SOCKS5, HTTP, or TUN.
  ///
  /// In en, this message translates to:
  /// **'Inbound'**
  String get connInbound;

  /// TCP or UDP.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get connProtocol;

  /// No description provided for @connColumns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get connColumns;

  /// No description provided for @connTraffic.
  ///
  /// In en, this message translates to:
  /// **'Traffic'**
  String get connTraffic;

  /// No description provided for @connDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get connDuration;

  /// No description provided for @connRouteVpn.
  ///
  /// In en, this message translates to:
  /// **'Proxy'**
  String get connRouteVpn;

  /// No description provided for @connRouteDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get connRouteDirect;

  /// No description provided for @connRouteBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get connRouteBlocked;

  /// Mozilla's proxy connects to ports 80, 443, 8080, and 8443 only.
  ///
  /// In en, this message translates to:
  /// **'Port refused'**
  String get connRoutePort;

  /// No description provided for @connRouteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get connRouteFailed;

  /// No description provided for @testRelay.
  ///
  /// In en, this message translates to:
  /// **'Test relay health'**
  String get testRelay;

  /// No description provided for @relayTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Relay health test'**
  String get relayTestTitle;

  /// No description provided for @relayTestHint.
  ///
  /// In en, this message translates to:
  /// **'Checks only the relay. No Mozilla request or account information is sent.'**
  String get relayTestHint;

  /// No description provided for @relayTestPassed.
  ///
  /// In en, this message translates to:
  /// **'Relay is ready'**
  String get relayTestPassed;

  /// No description provided for @relayTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Relay health could not be confirmed'**
  String get relayTestFailed;

  /// No description provided for @relayTestCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy report'**
  String get relayTestCopy;

  /// No description provided for @relayTestInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The test ended before a complete result was received.'**
  String get relayTestInterrupted;

  /// Settings section: Cloudflare's WARP as the way to Mozilla.
  ///
  /// In en, this message translates to:
  /// **'WARP'**
  String get warp;

  /// What WARP does, under the switch.
  ///
  /// In en, this message translates to:
  /// **'When your network blocks Mozilla, the connection goes through Cloudflare\'s WARP.'**
  String get warpHint;

  /// This build has no WARP engine.
  ///
  /// In en, this message translates to:
  /// **'WARP is not included in this build.'**
  String get warpUnavailable;

  /// Label before the Cloudflare address WARP uses.
  ///
  /// In en, this message translates to:
  /// **'WARP server'**
  String get warpServer;

  /// Label before the exit country's flag and name.
  ///
  /// In en, this message translates to:
  /// **'Sites see'**
  String get warpSitesSee;

  /// Expandable list of the WARP engine's log lines.
  ///
  /// In en, this message translates to:
  /// **'WARP log'**
  String get warpLog;

  /// Home page, under the location: the connection goes through WARP.
  ///
  /// In en, this message translates to:
  /// **'Connected through WARP'**
  String get warpHelped;

  /// Label before this network's operator, e.g. AS44244 Irancell.
  ///
  /// In en, this message translates to:
  /// **'Your network'**
  String get warpNetwork;

  /// Button: send one request through WARP.
  ///
  /// In en, this message translates to:
  /// **'Test WARP'**
  String get warpTest;

  /// The WARP test is running.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get warpTesting;

  /// WARP page: the WARP test failed; why is said under it.
  ///
  /// In en, this message translates to:
  /// **'Did not work'**
  String get warpTestFailed;

  /// Connections list: a routing rule sent it through WARP alone.
  ///
  /// In en, this message translates to:
  /// **'WARP'**
  String get connRouteWarp;

  /// Label before where WARP itself comes out (its flag, data center, address).
  ///
  /// In en, this message translates to:
  /// **'WARP\'s own exit'**
  String get warpExit;

  /// Button: copy the WARP log.
  ///
  /// In en, this message translates to:
  /// **'Copy the log'**
  String get warpLogCopy;

  /// Button: clear the WARP log.
  ///
  /// In en, this message translates to:
  /// **'Clear the log'**
  String get warpLogClear;

  /// Title of the steps the connection takes: network, WARP, exit.
  ///
  /// In en, this message translates to:
  /// **'Connection path'**
  String get warpPath;

  /// Warning dialog title before turning WARP-only on.
  ///
  /// In en, this message translates to:
  /// **'Use WARP only?'**
  String get warpOnlyWarnTitle;

  /// Warning dialog text before turning WARP-only on.
  ///
  /// In en, this message translates to:
  /// **'Mozilla won\'t be used, and all connections will go through WARP. Are you sure?'**
  String get warpOnlyWarn;

  /// Warning dialog button that turns WARP-only on.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get warpOnlyConfirm;

  /// A connection through WARP failed: WARP is not up yet, or refused it.
  ///
  /// In en, this message translates to:
  /// **'WARP is finding a way through. Please wait.'**
  String get failWarp;

  /// Upstream proxy: the button that tests the proxy as the form holds it.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get upstreamProxyTest;

  /// Upstream proxy test: traffic came back through the proxy.
  ///
  /// In en, this message translates to:
  /// **'The proxy works'**
  String get upstreamProxyWorks;

  /// Upstream proxy test: nothing came back through the proxy.
  ///
  /// In en, this message translates to:
  /// **'Nothing came back through this proxy. Check the address, the port, and the login.'**
  String get upstreamProxyNoAnswer;

  /// WARP settings: the choice of how WARP is used (network.warp_enabled, warp_always, warp_only).
  ///
  /// In en, this message translates to:
  /// **'WARP mode'**
  String get warpMode;

  /// No description provided for @warpModeAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get warpModeAuto;

  /// No description provided for @warpModeAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Connects to Mozilla directly first, and through WARP if that fails.'**
  String get warpModeAutoHint;

  /// No description provided for @warpModeAlways.
  ///
  /// In en, this message translates to:
  /// **'Always through WARP'**
  String get warpModeAlways;

  /// No description provided for @warpModeAlwaysHint.
  ///
  /// In en, this message translates to:
  /// **'The connection to Mozilla always goes through WARP.'**
  String get warpModeAlwaysHint;

  /// No description provided for @warpModeOnly.
  ///
  /// In en, this message translates to:
  /// **'WARP only'**
  String get warpModeOnly;

  /// No description provided for @warpModeOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Mozilla is skipped and everything goes through WARP.'**
  String get warpModeOnlyHint;

  /// No description provided for @warpModeOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get warpModeOff;

  /// No description provided for @warpModeOffHint.
  ///
  /// In en, this message translates to:
  /// **'WARP isn\'t used.'**
  String get warpModeOffHint;

  /// Home page, after a connect through WARP was given up (the proxy is off again).
  ///
  /// In en, this message translates to:
  /// **'WARP couldn\'t connect. Try again.'**
  String get failWarpGaveUp;

  /// Settings list, the last row of the App group: puts the connection's settings back at their defaults, after a confirmation.
  ///
  /// In en, this message translates to:
  /// **'Reset settings'**
  String get resetSettings;

  /// No description provided for @resetSettingsText.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to go back to the default settings?'**
  String get resetSettingsText;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @resetSettingsDone.
  ///
  /// In en, this message translates to:
  /// **'Settings reset'**
  String get resetSettingsDone;

  /// No description provided for @navProfiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get navProfiles;

  /// No description provided for @engineMozilla.
  ///
  /// In en, this message translates to:
  /// **'Mozilla'**
  String get engineMozilla;

  /// No description provided for @engineBlueGate.
  ///
  /// In en, this message translates to:
  /// **'BlueGate'**
  String get engineBlueGate;

  /// No description provided for @profilesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No profiles yet'**
  String get profilesEmpty;

  /// No description provided for @profilesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add a profile link or a subscription to connect with BlueGate.'**
  String get profilesEmptyHint;

  /// No description provided for @addProfile.
  ///
  /// In en, this message translates to:
  /// **'Add profile'**
  String get addProfile;

  /// No description provided for @addSubscription.
  ///
  /// In en, this message translates to:
  /// **'Add subscription'**
  String get addSubscription;

  /// No description provided for @profileLinksHint.
  ///
  /// In en, this message translates to:
  /// **'Paste profile links, one per line (vless://, vmess://, trojan://, ss://)'**
  String get profileLinksHint;

  /// No description provided for @subscriptionName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get subscriptionName;

  /// No description provided for @subscriptionUrl.
  ///
  /// In en, this message translates to:
  /// **'Subscription URL (https)'**
  String get subscriptionUrl;

  /// No description provided for @testAllProfiles.
  ///
  /// In en, this message translates to:
  /// **'Test all'**
  String get testAllProfiles;

  /// No description provided for @updateSubscription.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateSubscription;

  /// No description provided for @deleteProfile.
  ///
  /// In en, this message translates to:
  /// **'Delete profile'**
  String get deleteProfile;

  /// No description provided for @deleteSubscription.
  ///
  /// In en, this message translates to:
  /// **'Delete subscription'**
  String get deleteSubscription;

  /// No description provided for @copyProfileLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyProfileLink;

  /// No description provided for @invalidProfileLink.
  ///
  /// In en, this message translates to:
  /// **'That is not a usable profile link.'**
  String get invalidProfileLink;

  /// No description provided for @profilesAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} profiles added'**
  String profilesAdded(int count);

  /// No description provided for @profilesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search profiles'**
  String get profilesSearchHint;

  /// No description provided for @subscriptionProfileCount.
  ///
  /// In en, this message translates to:
  /// **'{count} profiles'**
  String subscriptionProfileCount(int count);

  /// No description provided for @subscriptionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String subscriptionUpdated(String date);

  /// No description provided for @subscriptionNeverUpdated.
  ///
  /// In en, this message translates to:
  /// **'Not updated yet'**
  String get subscriptionNeverUpdated;

  /// No description provided for @noProfileSelected.
  ///
  /// In en, this message translates to:
  /// **'Choose a profile first.'**
  String get noProfileSelected;

  /// No description provided for @profilePing.
  ///
  /// In en, this message translates to:
  /// **'Ping'**
  String get profilePing;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profileLink.
  ///
  /// In en, this message translates to:
  /// **'Profile link'**
  String get profileLink;

  /// No description provided for @profilesManual.
  ///
  /// In en, this message translates to:
  /// **'My profiles'**
  String get profilesManual;

  /// No description provided for @licenseTitle.
  ///
  /// In en, this message translates to:
  /// **'BlueGate license'**
  String get licenseTitle;

  /// No description provided for @licenseActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate license'**
  String get licenseActivate;

  /// No description provided for @licenseCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'License code'**
  String get licenseCodeLabel;

  /// No description provided for @licenseCodeHint.
  ///
  /// In en, this message translates to:
  /// **'BG-XXXX-XXXX-XXXX-XXXX'**
  String get licenseCodeHint;

  /// No description provided for @licenseHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from the BlueGateShop bot to bring in your configs.'**
  String get licenseHint;

  /// No description provided for @licenseActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get licenseActive;

  /// No description provided for @licenseInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get licenseInactive;

  /// No description provided for @licenseExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String licenseExpiry(String date);

  /// No description provided for @licenseNoExpiry.
  ///
  /// In en, this message translates to:
  /// **'No expiry'**
  String get licenseNoExpiry;

  /// No description provided for @licenseQuota.
  ///
  /// In en, this message translates to:
  /// **'{used} of {total}'**
  String licenseQuota(String used, String total);

  /// No description provided for @licenseUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get licenseUnlimited;

  /// No description provided for @licenseDevices.
  ///
  /// In en, this message translates to:
  /// **'{count} of {cap} devices'**
  String licenseDevices(int count, int cap);

  /// No description provided for @licenseRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh configs'**
  String get licenseRefresh;

  /// No description provided for @licenseDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate this device'**
  String get licenseDeactivate;

  /// No description provided for @licenseDeactivateConfirm.
  ///
  /// In en, this message translates to:
  /// **'Deactivate the license on this device? Its configs will be removed.'**
  String get licenseDeactivateConfirm;

  /// No description provided for @licenseActivated.
  ///
  /// In en, this message translates to:
  /// **'License activated'**
  String get licenseActivated;

  /// No description provided for @licenseRefreshed.
  ///
  /// In en, this message translates to:
  /// **'Configs updated'**
  String get licenseRefreshed;

  /// No description provided for @licenseErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'That license code is not valid.'**
  String get licenseErrInvalid;

  /// No description provided for @licenseErrRevoked.
  ///
  /// In en, this message translates to:
  /// **'This license was revoked. Contact support.'**
  String get licenseErrRevoked;

  /// No description provided for @licenseErrExpired.
  ///
  /// In en, this message translates to:
  /// **'Your subscription has expired. Renew it in the shop to reconnect.'**
  String get licenseErrExpired;

  /// No description provided for @licenseErrDepleted.
  ///
  /// In en, this message translates to:
  /// **'Your traffic is used up. Renew or add traffic in the shop.'**
  String get licenseErrDepleted;

  /// No description provided for @licenseErrDisabled.
  ///
  /// In en, this message translates to:
  /// **'This subscription is disabled. Contact support.'**
  String get licenseErrDisabled;

  /// No description provided for @licenseErrDeviceLimit.
  ///
  /// In en, this message translates to:
  /// **'Device limit reached. Remove a device from the bot or panel, then try again.'**
  String get licenseErrDeviceLimit;

  /// No description provided for @licenseErrRate.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a bit and try again.'**
  String get licenseErrRate;

  /// No description provided for @licenseErrUpstream.
  ///
  /// In en, this message translates to:
  /// **'The shop could not fetch your configs right now. Try again soon.'**
  String get licenseErrUpstream;

  /// No description provided for @licenseErrBusy.
  ///
  /// In en, this message translates to:
  /// **'The shop is busy. Try again in a moment.'**
  String get licenseErrBusy;

  /// No description provided for @licenseErrUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'This device is no longer authorized. Activate the license again.'**
  String get licenseErrUnauthorized;

  /// No description provided for @licenseErrNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to the shop. Check your internet and try again.'**
  String get licenseErrNetwork;

  /// No description provided for @licenseErrUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get licenseErrUnknown;

  /// No description provided for @licenseErrUpgradeRequired.
  ///
  /// In en, this message translates to:
  /// **'This app version is too old. Update BlueGate VPN from the original source you installed it from, then open it again. Your license and personal data are kept.'**
  String get licenseErrUpgradeRequired;

  /// No description provided for @licenseErrUpgradeRequiredMin.
  ///
  /// In en, this message translates to:
  /// **'This app version is too old - version {version} or newer is required. Update BlueGate VPN from the original source you installed it from, then open it again. Your license and personal data are kept.'**
  String licenseErrUpgradeRequiredMin(String version);

  /// No description provided for @xraySettings.
  ///
  /// In en, this message translates to:
  /// **'BlueGate settings'**
  String get xraySettings;

  /// No description provided for @xrayRouting.
  ///
  /// In en, this message translates to:
  /// **'Routing'**
  String get xrayRouting;

  /// No description provided for @xrayRoutingGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get xrayRoutingGlobal;

  /// No description provided for @xrayRoutingBypassLan.
  ///
  /// In en, this message translates to:
  /// **'Bypass LAN'**
  String get xrayRoutingBypassLan;

  /// No description provided for @xrayRoutingBypassCnIr.
  ///
  /// In en, this message translates to:
  /// **'Bypass China/Iran'**
  String get xrayRoutingBypassCnIr;

  /// No description provided for @xrayRemoteDns.
  ///
  /// In en, this message translates to:
  /// **'Remote DNS'**
  String get xrayRemoteDns;

  /// No description provided for @xrayRemoteDnsHint.
  ///
  /// In en, this message translates to:
  /// **'Empty = default (1.1.1.1, 8.8.8.8). IP, hostname, or https:// DoH URL'**
  String get xrayRemoteDnsHint;

  /// No description provided for @xrayRemoteDnsInvalid.
  ///
  /// In en, this message translates to:
  /// **'That DNS server is not usable.'**
  String get xrayRemoteDnsInvalid;

  /// No description provided for @xraySniffing.
  ///
  /// In en, this message translates to:
  /// **'Sniffing'**
  String get xraySniffing;

  /// No description provided for @xraySniffingHint.
  ///
  /// In en, this message translates to:
  /// **'Read the real destination from the traffic (needed for bypass rules).'**
  String get xraySniffingHint;

  /// No description provided for @xrayMux.
  ///
  /// In en, this message translates to:
  /// **'Mux'**
  String get xrayMux;

  /// No description provided for @xrayMuxHint.
  ///
  /// In en, this message translates to:
  /// **'Multiplex connections over one link.'**
  String get xrayMuxHint;

  /// No description provided for @profilesSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get profilesSort;

  /// No description provided for @profilesSortNone.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get profilesSortNone;

  /// No description provided for @profilesSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profilesSortName;

  /// No description provided for @profilesSortDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get profilesSortDelay;

  /// No description provided for @profilesFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get profilesFilterAll;

  /// No description provided for @profilesSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get profilesSelect;

  /// No description provided for @profilesSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String profilesSelectedCount(int count);

  /// No description provided for @profilesTestSelected.
  ///
  /// In en, this message translates to:
  /// **'Test selected'**
  String get profilesTestSelected;

  /// No description provided for @profilesDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get profilesDeleteSelected;

  /// No description provided for @subscriptionAutoUpdate.
  ///
  /// In en, this message translates to:
  /// **'Subscription auto-update'**
  String get subscriptionAutoUpdate;

  /// No description provided for @subscriptionAutoUpdateOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get subscriptionAutoUpdateOff;

  /// No description provided for @subscriptionAutoUpdateHours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String subscriptionAutoUpdateHours(int hours);

  /// No description provided for @scanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR'**
  String get scanQr;

  /// No description provided for @showQr.
  ///
  /// In en, this message translates to:
  /// **'Show QR'**
  String get showQr;

  /// No description provided for @qrScanFailed.
  ///
  /// In en, this message translates to:
  /// **'No usable profile in that QR code.'**
  String get qrScanFailed;

  /// No description provided for @licenseStorefrontHint.
  ///
  /// In en, this message translates to:
  /// **'Get BlueGate configs ready to use — no links to copy or update by hand.'**
  String get licenseStorefrontHint;

  /// No description provided for @licenseBenefitAuto.
  ///
  /// In en, this message translates to:
  /// **'Configs update automatically'**
  String get licenseBenefitAuto;

  /// No description provided for @licenseBenefitQuota.
  ///
  /// In en, this message translates to:
  /// **'Quota and expiry always in view'**
  String get licenseBenefitQuota;

  /// No description provided for @licenseBenefitOneTap.
  ///
  /// In en, this message translates to:
  /// **'One-tap connect'**
  String get licenseBenefitOneTap;

  /// No description provided for @licenseBenefitDevices.
  ///
  /// In en, this message translates to:
  /// **'Works on up to 3 devices'**
  String get licenseBenefitDevices;

  /// No description provided for @licenseFreeTrial.
  ///
  /// In en, this message translates to:
  /// **'Free trial'**
  String get licenseFreeTrial;

  /// No description provided for @licenseBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy subscription'**
  String get licenseBuy;

  /// No description provided for @licenseHaveCode.
  ///
  /// In en, this message translates to:
  /// **'I have a code'**
  String get licenseHaveCode;

  /// No description provided for @licenseRenew.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get licenseRenew;

  /// No description provided for @licenseRenewSoon.
  ///
  /// In en, this message translates to:
  /// **'Your subscription is ending soon. Renew now to stay connected.'**
  String get licenseRenewSoon;

  /// No description provided for @licenseQuotaAlmost.
  ///
  /// In en, this message translates to:
  /// **'Your traffic is almost used up. Renew or add traffic to stay connected.'**
  String get licenseQuotaAlmost;

  /// No description provided for @licenseBotOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the bot. Try again.'**
  String get licenseBotOpenFailed;

  /// No description provided for @licenseHomeTrial.
  ///
  /// In en, this message translates to:
  /// **'Free trial'**
  String get licenseHomeTrial;

  /// No description provided for @licenseHomeTrialHint.
  ///
  /// In en, this message translates to:
  /// **'BlueGate · get configs from the bot'**
  String get licenseHomeTrialHint;

  /// No description provided for @licenseHomeRenewHint.
  ///
  /// In en, this message translates to:
  /// **'renew soon'**
  String get licenseHomeRenewHint;

  /// No description provided for @telegramChannel.
  ///
  /// In en, this message translates to:
  /// **'Telegram channel'**
  String get telegramChannel;

  /// No description provided for @importFromClipboard.
  ///
  /// In en, this message translates to:
  /// **'Import from clipboard'**
  String get importFromClipboard;

  /// No description provided for @clipboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'The clipboard is empty. Copy a subscription link or config links first.'**
  String get clipboardEmpty;

  /// No description provided for @clipboardIncompatible.
  ///
  /// In en, this message translates to:
  /// **'Nothing importable in the clipboard. Copy a subscription link or config links first.'**
  String get clipboardIncompatible;

  /// No description provided for @importReport.
  ///
  /// In en, this message translates to:
  /// **'{added} added, {skipped} skipped'**
  String importReport(int added, int skipped);

  /// No description provided for @licenseErrServer.
  ///
  /// In en, this message translates to:
  /// **'The shop server answered unexpectedly. Try again later, or contact support.'**
  String get licenseErrServer;

  /// No description provided for @addBlueGateLicense.
  ///
  /// In en, this message translates to:
  /// **'Add BlueGate license'**
  String get addBlueGateLicense;

  /// No description provided for @newProfile.
  ///
  /// In en, this message translates to:
  /// **'New profile'**
  String get newProfile;

  /// No description provided for @duplicateProfile.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicateProfile;

  /// No description provided for @profileCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} copy'**
  String profileCopyName(String name);

  /// No description provided for @editorProtocol.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get editorProtocol;

  /// No description provided for @editorSectionProtocol.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get editorSectionProtocol;

  /// No description provided for @editorSectionBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get editorSectionBasic;

  /// No description provided for @editorSectionNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get editorSectionNetwork;

  /// No description provided for @editorSectionSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get editorSectionSecurity;

  /// No description provided for @editorAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get editorAddress;

  /// No description provided for @editorPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get editorPort;

  /// No description provided for @editorUuid.
  ///
  /// In en, this message translates to:
  /// **'UUID'**
  String get editorUuid;

  /// No description provided for @editorUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get editorUsername;

  /// No description provided for @editorEncryption.
  ///
  /// In en, this message translates to:
  /// **'Encryption'**
  String get editorEncryption;

  /// No description provided for @editorFlow.
  ///
  /// In en, this message translates to:
  /// **'Flow'**
  String get editorFlow;

  /// No description provided for @editorMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get editorMethod;

  /// No description provided for @editorAlterId.
  ///
  /// In en, this message translates to:
  /// **'Alter ID'**
  String get editorAlterId;

  /// No description provided for @editorVmessSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security cipher'**
  String get editorVmessSecurity;

  /// No description provided for @editorTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get editorTransport;

  /// No description provided for @editorHost.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get editorHost;

  /// No description provided for @editorPath.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get editorPath;

  /// No description provided for @editorServiceName.
  ///
  /// In en, this message translates to:
  /// **'Service name'**
  String get editorServiceName;

  /// No description provided for @editorMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get editorMode;

  /// No description provided for @editorHeaderType.
  ///
  /// In en, this message translates to:
  /// **'Header type'**
  String get editorHeaderType;

  /// No description provided for @editorSeed.
  ///
  /// In en, this message translates to:
  /// **'Seed'**
  String get editorSeed;

  /// No description provided for @editorSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get editorSecurity;

  /// No description provided for @editorSni.
  ///
  /// In en, this message translates to:
  /// **'SNI'**
  String get editorSni;

  /// No description provided for @editorAlpn.
  ///
  /// In en, this message translates to:
  /// **'ALPN'**
  String get editorAlpn;

  /// No description provided for @editorFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint'**
  String get editorFingerprint;

  /// No description provided for @editorAllowInsecure.
  ///
  /// In en, this message translates to:
  /// **'Allow insecure'**
  String get editorAllowInsecure;

  /// No description provided for @editorCipherSuites.
  ///
  /// In en, this message translates to:
  /// **'Cipher suites'**
  String get editorCipherSuites;

  /// No description provided for @editorPublicKey.
  ///
  /// In en, this message translates to:
  /// **'Public key'**
  String get editorPublicKey;

  /// No description provided for @editorShortId.
  ///
  /// In en, this message translates to:
  /// **'Short ID'**
  String get editorShortId;

  /// No description provided for @editorSpiderX.
  ///
  /// In en, this message translates to:
  /// **'Spider X'**
  String get editorSpiderX;

  /// No description provided for @editorEch.
  ///
  /// In en, this message translates to:
  /// **'ECH config list'**
  String get editorEch;

  /// No description provided for @editorPlugin.
  ///
  /// In en, this message translates to:
  /// **'Plugin'**
  String get editorPlugin;

  /// No description provided for @editorCustomJson.
  ///
  /// In en, this message translates to:
  /// **'Outbound JSON'**
  String get editorCustomJson;

  /// No description provided for @editorErrorAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter the server address.'**
  String get editorErrorAddress;

  /// No description provided for @editorErrorRemarks.
  ///
  /// In en, this message translates to:
  /// **'Enter the profile name.'**
  String get editorErrorRemarks;

  /// No description provided for @editorErrorSecurity.
  ///
  /// In en, this message translates to:
  /// **'Choose the stream security.'**
  String get editorErrorSecurity;

  /// No description provided for @editorErrorPort.
  ///
  /// In en, this message translates to:
  /// **'Enter a port between 1 and 65535.'**
  String get editorErrorPort;

  /// No description provided for @editorErrorCredential.
  ///
  /// In en, this message translates to:
  /// **'Enter the UUID or password.'**
  String get editorErrorCredential;

  /// No description provided for @editorErrorMethod.
  ///
  /// In en, this message translates to:
  /// **'Enter the encryption method.'**
  String get editorErrorMethod;

  /// No description provided for @editorErrorAlterId.
  ///
  /// In en, this message translates to:
  /// **'Alter ID cannot be negative.'**
  String get editorErrorAlterId;

  /// No description provided for @editorErrorPublicKey.
  ///
  /// In en, this message translates to:
  /// **'Reality needs a public key.'**
  String get editorErrorPublicKey;

  /// No description provided for @editorErrorJson.
  ///
  /// In en, this message translates to:
  /// **'Enter valid outbound JSON with a protocol.'**
  String get editorErrorJson;

  /// No description provided for @editorDialMode.
  ///
  /// In en, this message translates to:
  /// **'Dial mode'**
  String get editorDialMode;

  /// No description provided for @editorTcpUserTimeout.
  ///
  /// In en, this message translates to:
  /// **'TCP user timeout (ms)'**
  String get editorTcpUserTimeout;

  /// No description provided for @editorTargetStrategy.
  ///
  /// In en, this message translates to:
  /// **'Target strategy'**
  String get editorTargetStrategy;

  /// No description provided for @editorBrowserDialer.
  ///
  /// In en, this message translates to:
  /// **'Browser dialer'**
  String get editorBrowserDialer;

  /// No description provided for @editorFinalMask.
  ///
  /// In en, this message translates to:
  /// **'Final mask (JSON)'**
  String get editorFinalMask;

  /// No description provided for @editorCurvePreferences.
  ///
  /// In en, this message translates to:
  /// **'Curve preferences'**
  String get editorCurvePreferences;

  /// No description provided for @editorSessionResumption.
  ///
  /// In en, this message translates to:
  /// **'Session resumption'**
  String get editorSessionResumption;

  /// No description provided for @editorVerifyPeerCertByName.
  ///
  /// In en, this message translates to:
  /// **'Verify peer cert by name'**
  String get editorVerifyPeerCertByName;

  /// No description provided for @editorPinnedCA256.
  ///
  /// In en, this message translates to:
  /// **'Pinned CA SHA-256'**
  String get editorPinnedCA256;

  /// No description provided for @editorErrorFinalMask.
  ///
  /// In en, this message translates to:
  /// **'Final mask must be valid JSON.'**
  String get editorErrorFinalMask;

  /// No description provided for @editorErrorTcpUserTimeout.
  ///
  /// In en, this message translates to:
  /// **'TCP user timeout cannot be negative.'**
  String get editorErrorTcpUserTimeout;

  /// No description provided for @licenseDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days} days left'**
  String licenseDaysLeft(int days);

  /// No description provided for @licenseRemaining.
  ///
  /// In en, this message translates to:
  /// **'{amount} remaining'**
  String licenseRemaining(String amount);

  /// No description provided for @licenseExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription expired'**
  String get licenseExpiredTitle;

  /// No description provided for @unsavedChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get unsavedChangesTitle;

  /// No description provided for @unsavedChangesBody.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Discard them?'**
  String get unsavedChangesBody;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardChanges;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @linkPreview.
  ///
  /// In en, this message translates to:
  /// **'Link preview'**
  String get linkPreview;

  /// No description provided for @linkPreviewInvalid.
  ///
  /// In en, this message translates to:
  /// **'Complete the required fields to preview the link.'**
  String get linkPreviewInvalid;

  /// No description provided for @addCustomJsonProfile.
  ///
  /// In en, this message translates to:
  /// **'Custom JSON profile'**
  String get addCustomJsonProfile;

  /// No description provided for @subscriptionSettings.
  ///
  /// In en, this message translates to:
  /// **'Subscription settings'**
  String get subscriptionSettings;

  /// No description provided for @subscriptionEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get subscriptionEnabled;

  /// No description provided for @subscriptionDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get subscriptionDisabled;

  /// No description provided for @subscriptionFilter.
  ///
  /// In en, this message translates to:
  /// **'Name filter (regex)'**
  String get subscriptionFilter;

  /// No description provided for @subscriptionFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Only configs whose name matches stay after an update'**
  String get subscriptionFilterHint;

  /// No description provided for @subscriptionUserAgent.
  ///
  /// In en, this message translates to:
  /// **'Custom User-Agent'**
  String get subscriptionUserAgent;

  /// No description provided for @subscriptionHeaders.
  ///
  /// In en, this message translates to:
  /// **'Custom headers'**
  String get subscriptionHeaders;

  /// No description provided for @subscriptionHeadersHint.
  ///
  /// In en, this message translates to:
  /// **'One header per line: Name: value. Sent only to this subscription link'**
  String get subscriptionHeadersHint;

  /// No description provided for @subscriptionAutoTest.
  ///
  /// In en, this message translates to:
  /// **'Test automatically after update'**
  String get subscriptionAutoTest;

  /// No description provided for @subscriptionOverrideAddress.
  ///
  /// In en, this message translates to:
  /// **'Override server address'**
  String get subscriptionOverrideAddress;

  /// No description provided for @subscriptionOverridePort.
  ///
  /// In en, this message translates to:
  /// **'Override port'**
  String get subscriptionOverridePort;

  /// No description provided for @subscriptionOverrideWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning: this changes the address or port of every config in this subscription. A wrong value breaks the connection.'**
  String get subscriptionOverrideWarning;

  /// No description provided for @subscriptionOverridePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview: {from} → {to}'**
  String subscriptionOverridePreview(String from, String to);

  /// No description provided for @subscriptionUsage.
  ///
  /// In en, this message translates to:
  /// **'{used} of {total}'**
  String subscriptionUsage(String used, String total);

  /// No description provided for @subscriptionExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String subscriptionExpires(String date);

  /// No description provided for @subscriptionExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get subscriptionExpired;

  /// No description provided for @subscriptionInvalidFilter.
  ///
  /// In en, this message translates to:
  /// **'That filter pattern is not valid.'**
  String get subscriptionInvalidFilter;

  /// No description provided for @subscriptionInvalidHeaders.
  ///
  /// In en, this message translates to:
  /// **'Those headers are not valid.'**
  String get subscriptionInvalidHeaders;

  /// No description provided for @subscriptionAutoUpdateDefault.
  ///
  /// In en, this message translates to:
  /// **'Global default'**
  String get subscriptionAutoUpdateDefault;

  /// No description provided for @licenseAutoRefresh.
  ///
  /// In en, this message translates to:
  /// **'BlueGate auto-refresh'**
  String get licenseAutoRefresh;

  /// No description provided for @licenseAutoRefreshEveryOpen.
  ///
  /// In en, this message translates to:
  /// **'Every open'**
  String get licenseAutoRefreshEveryOpen;

  /// No description provided for @licenseAutoTest.
  ///
  /// In en, this message translates to:
  /// **'Test automatically after refresh'**
  String get licenseAutoTest;

  /// No description provided for @policyGroups.
  ///
  /// In en, this message translates to:
  /// **'Policy groups'**
  String get policyGroups;

  /// No description provided for @policyGroupAdd.
  ///
  /// In en, this message translates to:
  /// **'New policy group'**
  String get policyGroupAdd;

  /// No description provided for @policyGroupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get policyGroupName;

  /// No description provided for @policyAutoFailover.
  ///
  /// In en, this message translates to:
  /// **'Auto failover'**
  String get policyAutoFailover;

  /// No description provided for @policyAutoFailoverHint.
  ///
  /// In en, this message translates to:
  /// **'All BlueGate configs run as one group; a dead config switches automatically.'**
  String get policyAutoFailoverHint;

  /// No description provided for @policyMembers.
  ///
  /// In en, this message translates to:
  /// **'{count} configs'**
  String policyMembers(int count);

  /// No description provided for @policyGroupNeedsTwo.
  ///
  /// In en, this message translates to:
  /// **'Pick at least two profiles.'**
  String get policyGroupNeedsTwo;

  /// No description provided for @policyGroupsAndChains.
  ///
  /// In en, this message translates to:
  /// **'Groups & chains'**
  String get policyGroupsAndChains;

  /// No description provided for @proxyChainAdd.
  ///
  /// In en, this message translates to:
  /// **'New proxy chain'**
  String get proxyChainAdd;

  /// No description provided for @proxyChainName.
  ///
  /// In en, this message translates to:
  /// **'Chain name'**
  String get proxyChainName;

  /// No description provided for @proxyChainHint.
  ///
  /// In en, this message translates to:
  /// **'Traffic goes through these in order; tap to add, arrows to reorder.'**
  String get proxyChainHint;

  /// No description provided for @proxyChainNeedsTwo.
  ///
  /// In en, this message translates to:
  /// **'Pick at least two profiles.'**
  String get proxyChainNeedsTwo;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to BlueGate'**
  String get loginTitle;

  /// No description provided for @loginHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Telegram to activate your free trial, or enter a license code.'**
  String get loginHint;

  /// No description provided for @loginTelegram.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Telegram'**
  String get loginTelegram;

  /// No description provided for @loginLicenseCode.
  ///
  /// In en, this message translates to:
  /// **'Sign in with License Code'**
  String get loginLicenseCode;

  /// No description provided for @loginWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval in the bot…'**
  String get loginWaiting;

  /// No description provided for @loginRejected.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was rejected in the bot.'**
  String get loginRejected;

  /// No description provided for @loginExpired.
  ///
  /// In en, this message translates to:
  /// **'The sign-in request expired. Try again.'**
  String get loginExpired;

  /// No description provided for @loginTrialUsed.
  ///
  /// In en, this message translates to:
  /// **'Your free trial was already used. Buy a subscription to continue.'**
  String get loginTrialUsed;

  /// No description provided for @loginTrialDisabled.
  ///
  /// In en, this message translates to:
  /// **'Free trials are off right now. Buy a subscription or enter a code.'**
  String get loginTrialDisabled;

  /// No description provided for @lockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get lockedTitle;

  /// No description provided for @lockedHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use this feature.'**
  String get lockedHint;

  /// No description provided for @licenseTrial.
  ///
  /// In en, this message translates to:
  /// **'Free trial'**
  String get licenseTrial;

  /// No description provided for @licenseSwitch.
  ///
  /// In en, this message translates to:
  /// **'Switch license'**
  String get licenseSwitch;

  /// No description provided for @licenseCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get licenseCurrent;

  /// No description provided for @backupPassphraseTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup passphrase'**
  String get backupPassphraseTitle;

  /// No description provided for @backupPassphraseHint.
  ///
  /// In en, this message translates to:
  /// **'At least 12 characters. Anyone with this file and passphrase can use these accounts. If you lose the passphrase, the backup cannot be opened.'**
  String get backupPassphraseHint;

  /// No description provided for @backupPassphraseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Repeat passphrase'**
  String get backupPassphraseConfirm;

  /// No description provided for @backupPassphraseMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passphrases do not match or are too short.'**
  String get backupPassphraseMismatch;

  /// No description provided for @backupLegacyWarning.
  ///
  /// In en, this message translates to:
  /// **'This is an old unencrypted backup. Anyone with this file can use these accounts.'**
  String get backupLegacyWarning;

  /// No description provided for @navPsiphon.
  ///
  /// In en, this message translates to:
  /// **'Psiphon'**
  String get navPsiphon;

  /// No description provided for @enginePsiphon.
  ///
  /// In en, this message translates to:
  /// **'Psiphon'**
  String get enginePsiphon;

  /// No description provided for @psiphonRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get psiphonRoute;

  /// No description provided for @psiphonRoutePsiphon.
  ///
  /// In en, this message translates to:
  /// **'Psiphon'**
  String get psiphonRoutePsiphon;

  /// No description provided for @psiphonRouteWarpPsiphon.
  ///
  /// In en, this message translates to:
  /// **'WARP -> Psiphon'**
  String get psiphonRouteWarpPsiphon;

  /// No description provided for @psiphonRoutePsiphonWarp.
  ///
  /// In en, this message translates to:
  /// **'Psiphon -> WARP'**
  String get psiphonRoutePsiphonWarp;

  /// No description provided for @psiphonStartCountry.
  ///
  /// In en, this message translates to:
  /// **'Psiphon start country'**
  String get psiphonStartCountry;

  /// No description provided for @psiphonFinalWarpExit.
  ///
  /// In en, this message translates to:
  /// **'Final WARP exit: {country}'**
  String psiphonFinalWarpExit(String country);

  /// No description provided for @psiphonWarpCountryAuto.
  ///
  /// In en, this message translates to:
  /// **'WARP country: automatic'**
  String get psiphonWarpCountryAuto;

  /// No description provided for @psiphonReverseProtocolNote.
  ///
  /// In en, this message translates to:
  /// **'Psiphon → WARP needs a MASQUE-layer protocol; switched to MASQUE.'**
  String get psiphonReverseProtocolNote;

  /// No description provided for @psiphonCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get psiphonCountry;

  /// No description provided for @psiphonAutomaticHint.
  ///
  /// In en, this message translates to:
  /// **'Psiphon picks the exit country for you.'**
  String get psiphonAutomaticHint;

  /// No description provided for @psiphonCountryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available now'**
  String get psiphonCountryUnavailable;

  /// No description provided for @psiphonExitBadge.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get psiphonExitBadge;

  /// No description provided for @psiphonActualExit.
  ///
  /// In en, this message translates to:
  /// **'Actual exit: {country}'**
  String psiphonActualExit(String country);

  /// No description provided for @psiphonNoCountries.
  ///
  /// In en, this message translates to:
  /// **'No countries yet'**
  String get psiphonNoCountries;

  /// No description provided for @psiphonNoCountriesHint.
  ///
  /// In en, this message translates to:
  /// **'Connect once and the available countries will appear here.'**
  String get psiphonNoCountriesHint;

  /// No description provided for @psiphonProtocol.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get psiphonProtocol;

  /// No description provided for @psiphonConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get psiphonConnect;

  /// No description provided for @psiphonDetailQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting to start…'**
  String get psiphonDetailQueued;

  /// No description provided for @psiphonDetailStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping the previous connection…'**
  String get psiphonDetailStopping;

  /// No description provided for @psiphonDetailStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting the engine…'**
  String get psiphonDetailStarting;

  /// No description provided for @psiphonDetailScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning for a server…'**
  String get psiphonDetailScanning;

  /// No description provided for @psiphonDetailHandshake.
  ///
  /// In en, this message translates to:
  /// **'Handshaking…'**
  String get psiphonDetailHandshake;

  /// No description provided for @psiphonDetailExitLoc.
  ///
  /// In en, this message translates to:
  /// **'Looking for the chosen exit country…'**
  String get psiphonDetailExitLoc;

  /// No description provided for @psiphonDetailProbing.
  ///
  /// In en, this message translates to:
  /// **'Testing the connection…'**
  String get psiphonDetailProbing;

  /// No description provided for @psiphonDetailRollingBack.
  ///
  /// In en, this message translates to:
  /// **'That did not work; returning to the previous settings…'**
  String get psiphonDetailRollingBack;

  /// No description provided for @psiphonDetailCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get psiphonDetailCancelling;

  /// No description provided for @psiphonCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled.'**
  String get psiphonCancelled;

  /// No description provided for @psiphonDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get psiphonDisconnect;

  /// No description provided for @psiphonAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings'**
  String get psiphonAdvanced;

  /// No description provided for @psiphonUdpNote.
  ///
  /// In en, this message translates to:
  /// **'On Psiphon routes only DNS uses UDP; other UDP (calls, games, QUIC) is blocked and never sent direct.'**
  String get psiphonUdpNote;

  /// No description provided for @psiphonErrorBusy.
  ///
  /// In en, this message translates to:
  /// **'Another Psiphon operation is already running.'**
  String get psiphonErrorBusy;

  /// No description provided for @psiphonErrorConnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnect before this action.'**
  String get psiphonErrorConnected;

  /// No description provided for @psiphonErrorEngineMissing.
  ///
  /// In en, this message translates to:
  /// **'The Psiphon engine is not available in this build.'**
  String get psiphonErrorEngineMissing;

  /// No description provided for @psiphonErrorConfig.
  ///
  /// In en, this message translates to:
  /// **'The Psiphon configuration is not available.'**
  String get psiphonErrorConfig;

  /// No description provided for @psiphonErrorProbe.
  ///
  /// In en, this message translates to:
  /// **'The connection did not carry traffic. Try another country or protocol.'**
  String get psiphonErrorProbe;

  /// No description provided for @psiphonErrorStart.
  ///
  /// In en, this message translates to:
  /// **'The connection engine could not start.'**
  String get psiphonErrorStart;

  /// No description provided for @psiphonErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get psiphonErrorGeneric;

  /// No description provided for @psiphonPencilCommon.
  ///
  /// In en, this message translates to:
  /// **'Common'**
  String get psiphonPencilCommon;

  /// No description provided for @psiphonPencilScan.
  ///
  /// In en, this message translates to:
  /// **'Scan mode'**
  String get psiphonPencilScan;

  /// No description provided for @psiphonScanTurbo.
  ///
  /// In en, this message translates to:
  /// **'Turbo'**
  String get psiphonScanTurbo;

  /// No description provided for @psiphonValueBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get psiphonValueBalanced;

  /// No description provided for @psiphonScanThorough.
  ///
  /// In en, this message translates to:
  /// **'Thorough'**
  String get psiphonScanThorough;

  /// No description provided for @psiphonScanVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get psiphonScanVerified;

  /// No description provided for @psiphonScanIronclad.
  ///
  /// In en, this message translates to:
  /// **'Ironclad'**
  String get psiphonScanIronclad;

  /// No description provided for @psiphonPencilObfuscation.
  ///
  /// In en, this message translates to:
  /// **'Obfuscation'**
  String get psiphonPencilObfuscation;

  /// No description provided for @psiphonValueAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get psiphonValueAuto;

  /// No description provided for @psiphonValueOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get psiphonValueOff;

  /// No description provided for @psiphonObfuscationLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get psiphonObfuscationLight;

  /// No description provided for @psiphonObfuscationFirewall.
  ///
  /// In en, this message translates to:
  /// **'Firewall'**
  String get psiphonObfuscationFirewall;

  /// No description provided for @psiphonObfuscationGfw.
  ///
  /// In en, this message translates to:
  /// **'GFW'**
  String get psiphonObfuscationGfw;

  /// No description provided for @psiphonObfuscationAggressive.
  ///
  /// In en, this message translates to:
  /// **'Aggressive'**
  String get psiphonObfuscationAggressive;

  /// No description provided for @psiphonPencilIpVersion.
  ///
  /// In en, this message translates to:
  /// **'IP version'**
  String get psiphonPencilIpVersion;

  /// No description provided for @psiphonIpBoth.
  ///
  /// In en, this message translates to:
  /// **'IPv4 + IPv6'**
  String get psiphonIpBoth;

  /// No description provided for @psiphonPencilDns.
  ///
  /// In en, this message translates to:
  /// **'DNS inside the tunnel'**
  String get psiphonPencilDns;

  /// No description provided for @psiphonPencilDnsHint.
  ///
  /// In en, this message translates to:
  /// **'Up to 4 IP addresses, separated by commas. Empty: default.'**
  String get psiphonPencilDnsHint;

  /// No description provided for @psiphonPencilExitCountry.
  ///
  /// In en, this message translates to:
  /// **'WARP exit country'**
  String get psiphonPencilExitCountry;

  /// No description provided for @psiphonPencilExitHint.
  ///
  /// In en, this message translates to:
  /// **'The WARP exit country is chosen automatically.'**
  String get psiphonPencilExitHint;

  /// No description provided for @psiphonPencilQuickReconnect.
  ///
  /// In en, this message translates to:
  /// **'Quick reconnect'**
  String get psiphonPencilQuickReconnect;

  /// No description provided for @psiphonPencilQuickReconnectHint.
  ///
  /// In en, this message translates to:
  /// **'Reconnect quickly after a drop.'**
  String get psiphonPencilQuickReconnectHint;

  /// No description provided for @psiphonPencilReconnectDelay.
  ///
  /// In en, this message translates to:
  /// **'Reconnect delay (seconds)'**
  String get psiphonPencilReconnectDelay;

  /// No description provided for @psiphonPencilZeroDefault.
  ///
  /// In en, this message translates to:
  /// **'0 or empty: default.'**
  String get psiphonPencilZeroDefault;

  /// No description provided for @psiphonPencilTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get psiphonPencilTransport;

  /// No description provided for @psiphonPencilEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get psiphonPencilEndpoint;

  /// No description provided for @psiphonPencilOuterEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Outer endpoint'**
  String get psiphonPencilOuterEndpoint;

  /// No description provided for @psiphonPencilInnerEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Inner endpoint'**
  String get psiphonPencilInnerEndpoint;

  /// No description provided for @psiphonPencilEndpointHint.
  ///
  /// In en, this message translates to:
  /// **'IP:port. Empty: automatic.'**
  String get psiphonPencilEndpointHint;

  /// No description provided for @psiphonPencilSni.
  ///
  /// In en, this message translates to:
  /// **'SNI'**
  String get psiphonPencilSni;

  /// No description provided for @psiphonPencilSniHint.
  ///
  /// In en, this message translates to:
  /// **'A preset or a hostname, e.g. example.com.'**
  String get psiphonPencilSniHint;

  /// No description provided for @psiphonPencilFragment.
  ///
  /// In en, this message translates to:
  /// **'TLS fragmentation'**
  String get psiphonPencilFragment;

  /// No description provided for @psiphonPencilFragmentSize.
  ///
  /// In en, this message translates to:
  /// **'Fragment size (bytes)'**
  String get psiphonPencilFragmentSize;

  /// No description provided for @psiphonPencilFragmentDelay.
  ///
  /// In en, this message translates to:
  /// **'Fragment delay (ms)'**
  String get psiphonPencilFragmentDelay;

  /// No description provided for @psiphonPencilEch.
  ///
  /// In en, this message translates to:
  /// **'ECH'**
  String get psiphonPencilEch;

  /// No description provided for @psiphonPencilOpener.
  ///
  /// In en, this message translates to:
  /// **'Opener'**
  String get psiphonPencilOpener;

  /// No description provided for @psiphonPencilKeepalive.
  ///
  /// In en, this message translates to:
  /// **'Keepalive (seconds)'**
  String get psiphonPencilKeepalive;

  /// No description provided for @psiphonPencilNat64.
  ///
  /// In en, this message translates to:
  /// **'NAT64'**
  String get psiphonPencilNat64;

  /// No description provided for @psiphonPencilNat64Custom.
  ///
  /// In en, this message translates to:
  /// **'Country list'**
  String get psiphonPencilNat64Custom;

  /// No description provided for @psiphonPencilNat64Hint.
  ///
  /// In en, this message translates to:
  /// **'Country codes separated by commas, e.g. DE, NL.'**
  String get psiphonPencilNat64Hint;

  /// No description provided for @psiphonPencilConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get psiphonPencilConnection;

  /// No description provided for @psiphonConnectionCdn.
  ///
  /// In en, this message translates to:
  /// **'CDN'**
  String get psiphonConnectionCdn;

  /// No description provided for @psiphonConnectionDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get psiphonConnectionDirect;

  /// No description provided for @psiphonPencilCdnSets.
  ///
  /// In en, this message translates to:
  /// **'CDN sets'**
  String get psiphonPencilCdnSets;

  /// No description provided for @psiphonPencilCdnHint.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one.'**
  String get psiphonPencilCdnHint;

  /// No description provided for @psiphonPencilReadyTimeout.
  ///
  /// In en, this message translates to:
  /// **'Ready timeout (seconds)'**
  String get psiphonPencilReadyTimeout;

  /// No description provided for @psiphonPencilReadyTimeoutHint.
  ///
  /// In en, this message translates to:
  /// **'10 to 600. Default: 180.'**
  String get psiphonPencilReadyTimeoutHint;

  /// No description provided for @psiphonPencilResetProtocol.
  ///
  /// In en, this message translates to:
  /// **'Reset {protocol}'**
  String psiphonPencilResetProtocol(String protocol);

  /// No description provided for @psiphonPencilResetAll.
  ///
  /// In en, this message translates to:
  /// **'Reset all advanced settings'**
  String get psiphonPencilResetAll;

  /// No description provided for @psiphonPencilResetProtocolBody.
  ///
  /// In en, this message translates to:
  /// **'This protocol\'s advanced settings go back to their defaults. Nothing is saved until you tap Save.'**
  String get psiphonPencilResetProtocolBody;

  /// No description provided for @psiphonPencilResetAllBody.
  ///
  /// In en, this message translates to:
  /// **'All advanced settings go back to their defaults. Route, protocol and country stay. Nothing is saved until you tap Save.'**
  String get psiphonPencilResetAllBody;

  /// No description provided for @psiphonPencilSaved.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings saved.'**
  String get psiphonPencilSaved;

  /// No description provided for @psiphonPencilSavedLive.
  ///
  /// In en, this message translates to:
  /// **'Saved and applied. The new settings carried traffic, so they stay.'**
  String get psiphonPencilSavedLive;

  /// No description provided for @psiphonPencilRolledBack.
  ///
  /// In en, this message translates to:
  /// **'Your previous settings are still in use.'**
  String get psiphonPencilRolledBack;

  /// No description provided for @psiphonPencilErrorDns.
  ///
  /// In en, this message translates to:
  /// **'Enter up to 4 valid DNS IP addresses.'**
  String get psiphonPencilErrorDns;

  /// No description provided for @psiphonPencilErrorReconnectDelay.
  ///
  /// In en, this message translates to:
  /// **'Reconnect delay must be 0 to 120 seconds.'**
  String get psiphonPencilErrorReconnectDelay;

  /// No description provided for @psiphonPencilErrorEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Enter an endpoint as IP:port, or leave it empty.'**
  String get psiphonPencilErrorEndpoint;

  /// No description provided for @psiphonPencilErrorEndpointsDiffer.
  ///
  /// In en, this message translates to:
  /// **'Outer and inner endpoints must be different.'**
  String get psiphonPencilErrorEndpointsDiffer;

  /// No description provided for @psiphonPencilErrorSni.
  ///
  /// In en, this message translates to:
  /// **'Enter a preset or a valid hostname for SNI.'**
  String get psiphonPencilErrorSni;

  /// No description provided for @psiphonPencilErrorFragmentSize.
  ///
  /// In en, this message translates to:
  /// **'Fragment size must be 0 to 512.'**
  String get psiphonPencilErrorFragmentSize;

  /// No description provided for @psiphonPencilErrorFragmentDelay.
  ///
  /// In en, this message translates to:
  /// **'Fragment delay must be 0 to 1000 ms.'**
  String get psiphonPencilErrorFragmentDelay;

  /// No description provided for @psiphonPencilErrorKeepalive.
  ///
  /// In en, this message translates to:
  /// **'Keepalive must be 0 to 120 seconds.'**
  String get psiphonPencilErrorKeepalive;

  /// No description provided for @psiphonPencilErrorNat64.
  ///
  /// In en, this message translates to:
  /// **'Enter country codes separated by commas, e.g. DE, NL.'**
  String get psiphonPencilErrorNat64;

  /// No description provided for @psiphonPencilErrorCdnSets.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one CDN set.'**
  String get psiphonPencilErrorCdnSets;

  /// No description provided for @psiphonPencilErrorReadyTimeout.
  ///
  /// In en, this message translates to:
  /// **'Ready timeout must be 10 to 600 seconds.'**
  String get psiphonPencilErrorReadyTimeout;

  /// No description provided for @psiphonErrorInvalidSettings.
  ///
  /// In en, this message translates to:
  /// **'Some settings are not valid. Check them and try again.'**
  String get psiphonErrorInvalidSettings;

  /// No description provided for @psiphonActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get psiphonActions;

  /// No description provided for @psiphonRenewKey.
  ///
  /// In en, this message translates to:
  /// **'New WARP key'**
  String get psiphonRenewKey;

  /// No description provided for @psiphonRenewKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Registers a fresh WARP identity. The key is never shown.'**
  String get psiphonRenewKeyHint;

  /// No description provided for @psiphonRenewConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Get a new WARP key?'**
  String get psiphonRenewConfirmTitle;

  /// No description provided for @psiphonRenewConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your current WARP identity is replaced only after the new one registers successfully. Stay disconnected while it runs.'**
  String get psiphonRenewConfirmBody;

  /// No description provided for @psiphonRenewDone.
  ///
  /// In en, this message translates to:
  /// **'New WARP key is ready.'**
  String get psiphonRenewDone;

  /// No description provided for @psiphonRenewFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not get a new WARP key. Your old key still works.'**
  String get psiphonRenewFailed;

  /// No description provided for @psiphonScanEndpoints.
  ///
  /// In en, this message translates to:
  /// **'Scan endpoints'**
  String get psiphonScanEndpoints;

  /// No description provided for @psiphonScanHint.
  ///
  /// In en, this message translates to:
  /// **'The engine scans for the best endpoint itself and saves it automatically. It can take a few minutes.'**
  String get psiphonScanHint;

  /// No description provided for @psiphonScanStart.
  ///
  /// In en, this message translates to:
  /// **'Start scan'**
  String get psiphonScanStart;

  /// No description provided for @psiphonScanCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel scan'**
  String get psiphonScanCancel;

  /// No description provided for @psiphonScanRunning.
  ///
  /// In en, this message translates to:
  /// **'Scanning… {elapsed}'**
  String psiphonScanRunning(String elapsed);

  /// No description provided for @psiphonScanFound.
  ///
  /// In en, this message translates to:
  /// **'Endpoint found and saved ({elapsed}).'**
  String psiphonScanFound(String elapsed);

  /// No description provided for @psiphonScanNotFound.
  ///
  /// In en, this message translates to:
  /// **'No endpoint found ({elapsed}). Your previous endpoint is kept.'**
  String psiphonScanNotFound(String elapsed);

  /// No description provided for @psiphonScanCancelled.
  ///
  /// In en, this message translates to:
  /// **'Scan cancelled. Your previous endpoint is kept.'**
  String get psiphonScanCancelled;

  /// No description provided for @psiphonScanFailed.
  ///
  /// In en, this message translates to:
  /// **'The scan could not finish.'**
  String get psiphonScanFailed;

  /// No description provided for @psiphonActionsDisconnectedOnly.
  ///
  /// In en, this message translates to:
  /// **'Disconnect before using these actions.'**
  String get psiphonActionsDisconnectedOnly;

  /// No description provided for @psiphonCatalogConfig.
  ///
  /// In en, this message translates to:
  /// **'Config'**
  String get psiphonCatalogConfig;

  /// No description provided for @psiphonCatalogHint.
  ///
  /// In en, this message translates to:
  /// **'Provided by your service. Your changes are saved separately for each config.'**
  String get psiphonCatalogHint;

  /// No description provided for @psiphonCatalogEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get psiphonCatalogEdited;

  /// No description provided for @psiphonCatalogResetProtocolBody.
  ///
  /// In en, this message translates to:
  /// **'This protocol\'s settings go back to the provided config. Nothing is saved until you tap Save.'**
  String get psiphonCatalogResetProtocolBody;

  /// No description provided for @psiphonCatalogResetAllBody.
  ///
  /// In en, this message translates to:
  /// **'All settings go back to the provided config, including route, protocol and country. Nothing is saved until you tap Save.'**
  String get psiphonCatalogResetAllBody;

  /// No description provided for @psiphonSettings.
  ///
  /// In en, this message translates to:
  /// **'Psiphon settings'**
  String get psiphonSettings;

  /// No description provided for @psiphonConnectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected to {country}'**
  String psiphonConnectedTo(String country);

  /// No description provided for @psiphonCountryWarpOnly.
  ///
  /// In en, this message translates to:
  /// **'Not used on the WARP-only route.'**
  String get psiphonCountryWarpOnly;

  /// No description provided for @psiphonErrorExitUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The requested WARP country was not found on this network. Try WARP + Psiphon for that country.'**
  String get psiphonErrorExitUnavailable;

  /// No description provided for @sniSpoofing.
  ///
  /// In en, this message translates to:
  /// **'SNI Spoofing'**
  String get sniSpoofing;

  /// No description provided for @sniSpoofingDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get sniSpoofingDirect;

  /// No description provided for @sniSpoofingOn.
  ///
  /// In en, this message translates to:
  /// **'Direct + SNI Spoofing'**
  String get sniSpoofingOn;

  /// No description provided for @sniSpoofingFallback.
  ///
  /// In en, this message translates to:
  /// **'SNI Spoofing failed; connected normally'**
  String get sniSpoofingFallback;

  /// No description provided for @sniSpoofingUnsupportedMacos.
  ///
  /// In en, this message translates to:
  /// **'Not available on macOS'**
  String get sniSpoofingUnsupportedMacos;

  /// No description provided for @sniSpoofingUnsupportedKernel.
  ///
  /// In en, this message translates to:
  /// **'Needs kernel 4.19 or newer'**
  String get sniSpoofingUnsupportedKernel;

  /// No description provided for @sniSpoofingUnsupportedWindows.
  ///
  /// In en, this message translates to:
  /// **'Needs Windows 11 (64-bit)'**
  String get sniSpoofingUnsupportedWindows;

  /// No description provided for @sniSpoofingWindowsAdmin.
  ///
  /// In en, this message translates to:
  /// **'Run as Administrator for the reliable method'**
  String get sniSpoofingWindowsAdmin;

  /// No description provided for @sniSpoofingUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Not available on this platform'**
  String get sniSpoofingUnsupported;

  /// No description provided for @groupConnectionNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connection & network'**
  String get groupConnectionNetwork;

  /// No description provided for @groupAppAdvanced.
  ///
  /// In en, this message translates to:
  /// **'App & advanced'**
  String get groupAppAdvanced;

  /// No description provided for @mozillaSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'These settings only affect the Mozilla connection.'**
  String get mozillaSettingsSubtitle;

  /// No description provided for @settingsStatusOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsStatusOn;

  /// No description provided for @settingsStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsStatusOff;

  /// No description provided for @settingsStatusAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get settingsStatusAuto;

  /// No description provided for @settingsGeneralSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Language, theme and app behavior'**
  String get settingsGeneralSubtitle;

  /// No description provided for @settingsServersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mozilla server locations'**
  String get settingsServersSubtitle;

  /// No description provided for @settingsProfilesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'BlueGate and personal profiles'**
  String get settingsProfilesSubtitle;

  /// No description provided for @settingsAccountsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts and licenses'**
  String get settingsAccountsSubtitle;

  /// No description provided for @settingsConnectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Connection mode and local proxy'**
  String get settingsConnectionSubtitle;

  /// No description provided for @settingsRoutingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose what goes through the VPN'**
  String get settingsRoutingSubtitle;

  /// No description provided for @settingsDnsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name resolution inside the tunnel'**
  String get settingsDnsSubtitle;

  /// No description provided for @settingsTunSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Programs that skip the VPN'**
  String get settingsTunSubtitle;

  /// No description provided for @settingsUsageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Traffic used by the app'**
  String get settingsUsageSubtitle;

  /// No description provided for @settingsWarpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Alternate route to Mozilla'**
  String get settingsWarpSubtitle;

  /// No description provided for @settingsRelaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reach Mozilla through a relay'**
  String get settingsRelaySubtitle;

  /// No description provided for @settingsFragmentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Split the first TLS handshake'**
  String get settingsFragmentSubtitle;

  /// No description provided for @settingsUpstreamProxySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send Mozilla traffic through a proxy'**
  String get settingsUpstreamProxySubtitle;

  /// No description provided for @settingsLogsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Connection and app messages'**
  String get settingsLogsSubtitle;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Version and app information'**
  String get settingsAboutSubtitle;

  /// No description provided for @settingsAdvancedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ports, dashboard and technical options'**
  String get settingsAdvancedSubtitle;

  /// No description provided for @settingsResetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore the default settings'**
  String get settingsResetSubtitle;

  /// No description provided for @licenseAccesses.
  ///
  /// In en, this message translates to:
  /// **'Plan access'**
  String get licenseAccesses;

  /// No description provided for @accessBlueGate.
  ///
  /// In en, this message translates to:
  /// **'BlueGate configs'**
  String get accessBlueGate;

  /// No description provided for @accessMozilla.
  ///
  /// In en, this message translates to:
  /// **'Mozilla'**
  String get accessMozilla;

  /// No description provided for @accessPsiphon.
  ///
  /// In en, this message translates to:
  /// **'Psiphon / WARP'**
  String get accessPsiphon;

  /// No description provided for @accessPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal profiles'**
  String get accessPersonal;

  /// No description provided for @accessDecoy.
  ///
  /// In en, this message translates to:
  /// **'SNI Spoofing'**
  String get accessDecoy;

  /// No description provided for @accessCatalog.
  ///
  /// In en, this message translates to:
  /// **'Admin catalog'**
  String get accessCatalog;

  /// No description provided for @accessNotInPlan.
  ///
  /// In en, this message translates to:
  /// **'Not included in your plan. Your data is kept.'**
  String get accessNotInPlan;

  /// No description provided for @licenseDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Active devices'**
  String get licenseDevicesTitle;

  /// No description provided for @licenseDeviceCurrent.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get licenseDeviceCurrent;

  /// No description provided for @licenseDeviceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove device'**
  String get licenseDeviceRemove;

  /// No description provided for @licenseDeviceRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this device? It will lose access until it signs in again.'**
  String get licenseDeviceRemoveConfirm;

  /// No description provided for @licenseDeviceRemoved.
  ///
  /// In en, this message translates to:
  /// **'Device removed'**
  String get licenseDeviceRemoved;

  /// No description provided for @licenseDevicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No device list yet. Refresh to load it.'**
  String get licenseDevicesEmpty;

  /// No description provided for @deviceLimitRemoveHint.
  ///
  /// In en, this message translates to:
  /// **'Remove an old device, then sign in again.'**
  String get deviceLimitRemoveHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'az',
    'bn',
    'en',
    'es',
    'fa',
    'fr',
    'hu',
    'id',
    'pt',
    'ru',
    'tr',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'az':
      return AppLocalizationsAz();
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fa':
      return AppLocalizationsFa();
    case 'fr':
      return AppLocalizationsFr();
    case 'hu':
      return AppLocalizationsHu();
    case 'id':
      return AppLocalizationsId();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'tr':
      return AppLocalizationsTr();
    case 'vi':
      return AppLocalizationsVi();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
