import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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
    Locale('gu'),
    Locale('hi'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'DigiMala'**
  String get appName;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @mala.
  ///
  /// In en, this message translates to:
  /// **'Mala'**
  String get mala;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @community.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get community;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose Language'**
  String get chooseLanguage;

  /// No description provided for @startJap.
  ///
  /// In en, this message translates to:
  /// **'Start Jap'**
  String get startJap;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @streak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get streak;

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @my.
  ///
  /// In en, this message translates to:
  /// **'My'**
  String get my;

  /// No description provided for @our.
  ///
  /// In en, this message translates to:
  /// **'Our'**
  String get our;

  /// No description provided for @world.
  ///
  /// In en, this message translates to:
  /// **'World'**
  String get world;

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// No description provided for @vibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get vibration;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme mode'**
  String get themeMode;

  /// No description provided for @primaryColor.
  ///
  /// In en, this message translates to:
  /// **'Primary color'**
  String get primaryColor;

  /// No description provided for @customColor.
  ///
  /// In en, this message translates to:
  /// **'Custom color'**
  String get customColor;

  /// No description provided for @reducedMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduced motion'**
  String get reducedMotion;

  /// No description provided for @appTour.
  ///
  /// In en, this message translates to:
  /// **'App Tour'**
  String get appTour;

  /// No description provided for @personalPractice.
  ///
  /// In en, this message translates to:
  /// **'Personal practice'**
  String get personalPractice;

  /// No description provided for @themeColorMotion.
  ///
  /// In en, this message translates to:
  /// **'Theme, color, motion'**
  String get themeColorMotion;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @hindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get hindi;

  /// No description provided for @gujarati.
  ///
  /// In en, this message translates to:
  /// **'ગુજરાતી'**
  String get gujarati;

  /// No description provided for @selected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get selected;

  /// No description provided for @splashLoading.
  ///
  /// In en, this message translates to:
  /// **'Opening DigiMala'**
  String get splashLoading;

  /// No description provided for @onboardingStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Start Your Jap'**
  String get onboardingStartTitle;

  /// No description provided for @onboardingStartBody.
  ///
  /// In en, this message translates to:
  /// **'Count every bead with ease.'**
  String get onboardingStartBody;

  /// No description provided for @onboardingHabitTitle.
  ///
  /// In en, this message translates to:
  /// **'Build a Daily Habit'**
  String get onboardingHabitTitle;

  /// No description provided for @onboardingHabitBody.
  ///
  /// In en, this message translates to:
  /// **'Track goals, malas and streaks.'**
  String get onboardingHabitBody;

  /// No description provided for @onboardingTogetherTitle.
  ///
  /// In en, this message translates to:
  /// **'Pray Together'**
  String get onboardingTogetherTitle;

  /// No description provided for @onboardingTogetherBody.
  ///
  /// In en, this message translates to:
  /// **'Join temples, groups and spiritual communities.'**
  String get onboardingTogetherBody;

  /// No description provided for @namaste.
  ///
  /// In en, this message translates to:
  /// **'Namaste'**
  String get namaste;

  /// No description provided for @japCount.
  ///
  /// In en, this message translates to:
  /// **'Jap count'**
  String get japCount;

  /// No description provided for @malas.
  ///
  /// In en, this message translates to:
  /// **'Malas'**
  String get malas;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get days;

  /// No description provided for @joinedWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Joined workspace'**
  String get joinedWorkspace;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'members'**
  String get members;

  /// No description provided for @sundayJap.
  ///
  /// In en, this message translates to:
  /// **'Sunday Jap'**
  String get sundayJap;

  /// No description provided for @dailyMantra.
  ///
  /// In en, this message translates to:
  /// **'Daily Mantra'**
  String get dailyMantra;

  /// No description provided for @currentCount.
  ///
  /// In en, this message translates to:
  /// **'Current count'**
  String get currentCount;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @tap.
  ///
  /// In en, this message translates to:
  /// **'Tap'**
  String get tap;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @announcement.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get announcement;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @join.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get join;

  /// No description provided for @achievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get achievements;

  /// No description provided for @workspaces.
  ///
  /// In en, this message translates to:
  /// **'Workspaces'**
  String get workspaces;

  /// No description provided for @viewOnboarding.
  ///
  /// In en, this message translates to:
  /// **'View onboarding'**
  String get viewOnboarding;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @saffron.
  ///
  /// In en, this message translates to:
  /// **'Saffron'**
  String get saffron;

  /// No description provided for @maroon.
  ///
  /// In en, this message translates to:
  /// **'Maroon'**
  String get maroon;

  /// No description provided for @lotus.
  ///
  /// In en, this message translates to:
  /// **'Lotus'**
  String get lotus;

  /// No description provided for @forest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get forest;

  /// No description provided for @royalBlue.
  ///
  /// In en, this message translates to:
  /// **'Royal Blue'**
  String get royalBlue;

  /// No description provided for @violet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get violet;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @hexColor.
  ///
  /// In en, this message translates to:
  /// **'Hex color'**
  String get hexColor;

  /// No description provided for @applyHexColor.
  ///
  /// In en, this message translates to:
  /// **'Apply hex color'**
  String get applyHexColor;

  /// No description provided for @calmerTransitions.
  ///
  /// In en, this message translates to:
  /// **'Calmer transitions'**
  String get calmerTransitions;

  /// No description provided for @livePreview.
  ///
  /// In en, this message translates to:
  /// **'Live preview'**
  String get livePreview;

  /// No description provided for @sevenDayStreak.
  ///
  /// In en, this message translates to:
  /// **'7 day streak'**
  String get sevenDayStreak;

  /// No description provided for @workspace.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get workspace;

  /// No description provided for @continueMala.
  ///
  /// In en, this message translates to:
  /// **'Continue Mala'**
  String get continueMala;

  /// No description provided for @digiMalaUser.
  ///
  /// In en, this message translates to:
  /// **'DigiMala User'**
  String get digiMalaUser;

  /// No description provided for @peacefulPractice.
  ///
  /// In en, this message translates to:
  /// **'Peaceful practice'**
  String get peacefulPractice;

  /// No description provided for @sessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get sessions;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @joined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joined;

  /// No description provided for @twoGroups.
  ///
  /// In en, this message translates to:
  /// **'2 groups'**
  String get twoGroups;

  /// No description provided for @fortyTwoMalas.
  ///
  /// In en, this message translates to:
  /// **'42 malas'**
  String get fortyTwoMalas;

  /// No description provided for @best.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get best;

  /// No description provided for @groupJap.
  ///
  /// In en, this message translates to:
  /// **'Group jap'**
  String get groupJap;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @contribution.
  ///
  /// In en, this message translates to:
  /// **'Contribution'**
  String get contribution;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @worldJap.
  ///
  /// In en, this message translates to:
  /// **'World jap'**
  String get worldJap;

  /// No description provided for @countries.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get countries;

  /// No description provided for @circles.
  ///
  /// In en, this message translates to:
  /// **'Circles'**
  String get circles;

  /// No description provided for @peaceGoal.
  ///
  /// In en, this message translates to:
  /// **'Peace goal'**
  String get peaceGoal;

  /// No description provided for @dailyTarget.
  ///
  /// In en, this message translates to:
  /// **'Daily target'**
  String get dailyTarget;

  /// No description provided for @mock.
  ///
  /// In en, this message translates to:
  /// **'Mock'**
  String get mock;

  /// No description provided for @sundaySankalp.
  ///
  /// In en, this message translates to:
  /// **'Sunday sankalp at 6:00 AM'**
  String get sundaySankalp;

  /// No description provided for @sevenDaySharedJap.
  ///
  /// In en, this message translates to:
  /// **'7 day shared jap'**
  String get sevenDaySharedJap;

  /// No description provided for @aartiShared.
  ///
  /// In en, this message translates to:
  /// **'Aarti shared'**
  String get aartiShared;

  /// No description provided for @malasCompletedToday.
  ///
  /// In en, this message translates to:
  /// **'24 malas completed today'**
  String get malasCompletedToday;

  /// No description provided for @morningJapGroup.
  ///
  /// In en, this message translates to:
  /// **'Morning Jap Group'**
  String get morningJapGroup;

  /// No description provided for @hue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get hue;

  /// No description provided for @beginYourJourney.
  ///
  /// In en, this message translates to:
  /// **'Begin Your Journey'**
  String get beginYourJourney;

  /// No description provided for @japTrackConnect.
  ///
  /// In en, this message translates to:
  /// **'Jap, track and connect.'**
  String get japTrackConnect;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as Guest'**
  String get continueAsGuest;

  /// No description provided for @mobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get mobile;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailAddress;

  /// No description provided for @mobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get mobileNumber;

  /// No description provided for @countryCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get countryCode;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password'**
  String get forgotPassword;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @preferredLanguage.
  ///
  /// In en, this message translates to:
  /// **'Preferred language'**
  String get preferredLanguage;

  /// No description provided for @basicDetails.
  ///
  /// In en, this message translates to:
  /// **'Basic Details'**
  String get basicDetails;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @consent.
  ///
  /// In en, this message translates to:
  /// **'Consent'**
  String get consent;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get terms;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @spiritualUpdates.
  ///
  /// In en, this message translates to:
  /// **'Spiritual updates'**
  String get spiritualUpdates;

  /// No description provided for @minimumEight.
  ///
  /// In en, this message translates to:
  /// **'8 characters'**
  String get minimumEight;

  /// No description provided for @oneLetter.
  ///
  /// In en, this message translates to:
  /// **'One letter'**
  String get oneLetter;

  /// No description provided for @oneNumber.
  ///
  /// In en, this message translates to:
  /// **'One number'**
  String get oneNumber;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email.'**
  String get invalidEmail;

  /// No description provided for @invalidMobile.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number.'**
  String get invalidMobile;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get requiredField;

  /// No description provided for @weakPassword.
  ///
  /// In en, this message translates to:
  /// **'Use a stronger password.'**
  String get weakPassword;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @termsRequired.
  ///
  /// In en, this message translates to:
  /// **'Accept terms to continue.'**
  String get termsRequired;

  /// No description provided for @privacyRequired.
  ///
  /// In en, this message translates to:
  /// **'Accept privacy to continue.'**
  String get privacyRequired;

  /// No description provided for @sendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get sendOtp;

  /// No description provided for @sendLink.
  ///
  /// In en, this message translates to:
  /// **'Send Link'**
  String get sendLink;

  /// No description provided for @verifyCode.
  ///
  /// In en, this message translates to:
  /// **'Verify Code'**
  String get verifyCode;

  /// No description provided for @enterSixDigit.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get enterSixDigit;

  /// No description provided for @resend.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get resend;

  /// No description provided for @changeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change Number'**
  String get changeNumber;

  /// No description provided for @changeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change Email'**
  String get changeEmail;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save Password'**
  String get savePassword;

  /// No description provided for @passwordSaved.
  ///
  /// In en, this message translates to:
  /// **'Password saved.'**
  String get passwordSaved;

  /// No description provided for @authSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get authSuccess;

  /// No description provided for @loginRequired.
  ///
  /// In en, this message translates to:
  /// **'Login Required'**
  String get loginRequired;

  /// No description provided for @createAccountToContinue.
  ///
  /// In en, this message translates to:
  /// **'Create an account to continue.'**
  String get createAccountToContinue;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not Now'**
  String get notNow;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @guest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get guest;

  /// No description provided for @guestMode.
  ///
  /// In en, this message translates to:
  /// **'Guest mode'**
  String get guestMode;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @termsPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Terms placeholder'**
  String get termsPlaceholder;

  /// No description provided for @privacyPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Privacy placeholder'**
  String get privacyPlaceholder;

  /// No description provided for @localAuthError.
  ///
  /// In en, this message translates to:
  /// **'Check your details.'**
  String get localAuthError;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid login details.'**
  String get invalidCredentials;

  /// No description provided for @invalidOtp.
  ///
  /// In en, this message translates to:
  /// **'Invalid code.'**
  String get invalidOtp;

  /// No description provided for @resetExpired.
  ///
  /// In en, this message translates to:
  /// **'Start recovery again.'**
  String get resetExpired;

  /// No description provided for @otpReady.
  ///
  /// In en, this message translates to:
  /// **'Code ready.'**
  String get otpReady;

  /// No description provided for @resetReady.
  ///
  /// In en, this message translates to:
  /// **'Recovery ready.'**
  String get resetReady;

  /// No description provided for @otpVerified.
  ///
  /// In en, this message translates to:
  /// **'Code verified.'**
  String get otpVerified;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get genericError;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success.'**
  String get success;

  /// No description provided for @emailOptional.
  ///
  /// In en, this message translates to:
  /// **'Email optional'**
  String get emailOptional;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good Afternoon'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good Evening'**
  String get goodEvening;

  /// No description provided for @personal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get personal;

  /// No description provided for @beads.
  ///
  /// In en, this message translates to:
  /// **'Beads'**
  String get beads;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @goals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goals;

  /// No description provided for @myWorkspace.
  ///
  /// In en, this message translates to:
  /// **'My Workspace'**
  String get myWorkspace;

  /// No description provided for @japToday.
  ///
  /// In en, this message translates to:
  /// **'Jap Today'**
  String get japToday;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @weeklyProgress.
  ///
  /// In en, this message translates to:
  /// **'Weekly Progress'**
  String get weeklyProgress;

  /// No description provided for @goalsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goalsCompleted;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming Soon'**
  String get comingSoon;

  /// No description provided for @noActivity.
  ///
  /// In en, this message translates to:
  /// **'No Activity'**
  String get noActivity;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @joinWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Join a Workspace'**
  String get joinWorkspace;

  /// No description provided for @ofText.
  ///
  /// In en, this message translates to:
  /// **'of'**
  String get ofText;

  /// No description provided for @mondayShort.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get mondayShort;

  /// No description provided for @tuesdayShort.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get tuesdayShort;

  /// No description provided for @wednesdayShort.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get wednesdayShort;

  /// No description provided for @thursdayShort.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get thursdayShort;

  /// No description provided for @fridayShort.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get fridayShort;

  /// No description provided for @saturdayShort.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get saturdayShort;

  /// No description provided for @sundayShort.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get sundayShort;

  /// No description provided for @ramNaam.
  ///
  /// In en, this message translates to:
  /// **'Ram Naam'**
  String get ramNaam;

  /// No description provided for @shreeRamMandir.
  ///
  /// In en, this message translates to:
  /// **'Shree Ram Mandir'**
  String get shreeRamMandir;

  /// No description provided for @eveningSatsang.
  ///
  /// In en, this message translates to:
  /// **'Evening Satsang'**
  String get eveningSatsang;

  /// No description provided for @resetMala.
  ///
  /// In en, this message translates to:
  /// **'Reset Mala?'**
  String get resetMala;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @malaComplete.
  ///
  /// In en, this message translates to:
  /// **'Mala Complete'**
  String get malaComplete;

  /// No description provided for @totalJap.
  ///
  /// In en, this message translates to:
  /// **'Total Jap'**
  String get totalJap;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @mantra.
  ///
  /// In en, this message translates to:
  /// **'Mantra'**
  String get mantra;

  /// No description provided for @selectMantra.
  ///
  /// In en, this message translates to:
  /// **'Select Mantra'**
  String get selectMantra;

  /// No description provided for @customJap.
  ///
  /// In en, this message translates to:
  /// **'Custom Jap'**
  String get customJap;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Enter Name'**
  String get enterName;

  /// No description provided for @session.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get session;

  /// No description provided for @omNamahShivaya.
  ///
  /// In en, this message translates to:
  /// **'Om Namah Shivaya'**
  String get omNamahShivaya;

  /// No description provided for @gayatriMantra.
  ///
  /// In en, this message translates to:
  /// **'Gayatri Mantra'**
  String get gayatriMantra;

  /// No description provided for @hareKrishna.
  ///
  /// In en, this message translates to:
  /// **'Hare Krishna'**
  String get hareKrishna;

  /// No description provided for @japName.
  ///
  /// In en, this message translates to:
  /// **'Jap Name'**
  String get japName;

  /// No description provided for @mantraText.
  ///
  /// In en, this message translates to:
  /// **'Mantra Text'**
  String get mantraText;

  /// No description provided for @beadCount.
  ///
  /// In en, this message translates to:
  /// **'Bead Count'**
  String get beadCount;

  /// No description provided for @voice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voice;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// No description provided for @speakEvery.
  ///
  /// In en, this message translates to:
  /// **'Speak Every'**
  String get speakEvery;

  /// No description provided for @everyBead.
  ///
  /// In en, this message translates to:
  /// **'Every Bead'**
  String get everyBead;

  /// No description provided for @every5.
  ///
  /// In en, this message translates to:
  /// **'Every 5'**
  String get every5;

  /// No description provided for @every10.
  ///
  /// In en, this message translates to:
  /// **'Every 10'**
  String get every10;

  /// No description provided for @completeOnly.
  ///
  /// In en, this message translates to:
  /// **'Complete Only'**
  String get completeOnly;

  /// No description provided for @addJap.
  ///
  /// In en, this message translates to:
  /// **'Add Jap'**
  String get addJap;

  /// No description provided for @editJap.
  ///
  /// In en, this message translates to:
  /// **'Edit Jap'**
  String get editJap;

  /// No description provided for @deleteJap.
  ///
  /// In en, this message translates to:
  /// **'Delete Jap'**
  String get deleteJap;

  /// No description provided for @changeJapQuestion.
  ///
  /// In en, this message translates to:
  /// **'Change Jap?'**
  String get changeJapQuestion;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice unavailable'**
  String get voiceUnavailable;

  /// No description provided for @japAndVoice.
  ///
  /// In en, this message translates to:
  /// **'Jap & Voice'**
  String get japAndVoice;

  /// No description provided for @defaultJap.
  ///
  /// In en, this message translates to:
  /// **'Default Jap'**
  String get defaultJap;

  /// No description provided for @defaultBeads.
  ///
  /// In en, this message translates to:
  /// **'Default Beads'**
  String get defaultBeads;

  /// No description provided for @voiceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Voice Language'**
  String get voiceLanguage;

  /// No description provided for @japVoiceSettings.
  ///
  /// In en, this message translates to:
  /// **'Jap, beads and voice'**
  String get japVoiceSettings;

  /// No description provided for @deviceDefault.
  ///
  /// In en, this message translates to:
  /// **'Device Default'**
  String get deviceDefault;

  /// No description provided for @enterValidDetails.
  ///
  /// In en, this message translates to:
  /// **'Enter valid details'**
  String get enterValidDetails;

  /// No description provided for @changeJapFromMala.
  ///
  /// In en, this message translates to:
  /// **'Change an active Jap from the Mala screen'**
  String get changeJapFromMala;

  /// No description provided for @japHistory.
  ///
  /// In en, this message translates to:
  /// **'Jap History'**
  String get japHistory;

  /// No description provided for @sevenDays.
  ///
  /// In en, this message translates to:
  /// **'7 Days'**
  String get sevenDays;

  /// No description provided for @thirtyDays.
  ///
  /// In en, this message translates to:
  /// **'30 Days'**
  String get thirtyDays;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @todayJap.
  ///
  /// In en, this message translates to:
  /// **'Today Jap'**
  String get todayJap;

  /// No description provided for @totalMalas.
  ///
  /// In en, this message translates to:
  /// **'Total Malas'**
  String get totalMalas;

  /// No description provided for @currentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current Streak'**
  String get currentStreak;

  /// No description provided for @bestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best Streak'**
  String get bestStreak;

  /// No description provided for @timeSpent.
  ///
  /// In en, this message translates to:
  /// **'Time Spent'**
  String get timeSpent;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit Goal'**
  String get editGoal;

  /// No description provided for @firstJap.
  ///
  /// In en, this message translates to:
  /// **'First Jap'**
  String get firstJap;

  /// No description provided for @firstMala.
  ///
  /// In en, this message translates to:
  /// **'First Mala'**
  String get firstMala;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start Time'**
  String get startTime;

  /// No description provided for @sessionType.
  ///
  /// In en, this message translates to:
  /// **'Session Type'**
  String get sessionType;

  /// No description provided for @silent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get silent;

  /// No description provided for @repeatJap.
  ///
  /// In en, this message translates to:
  /// **'Repeat Jap'**
  String get repeatJap;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteSessionQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete Session?'**
  String get deleteSessionQuestion;

  /// No description provided for @noJapYet.
  ///
  /// In en, this message translates to:
  /// **'No Jap Yet'**
  String get noJapYet;

  /// No description provided for @endSession.
  ///
  /// In en, this message translates to:
  /// **'End Session'**
  String get endSession;

  /// No description provided for @endSessionQuestion.
  ///
  /// In en, this message translates to:
  /// **'End Session?'**
  String get endSessionQuestion;

  /// No description provided for @end.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get end;

  /// No description provided for @myWorkspaces.
  ///
  /// In en, this message translates to:
  /// **'My Workspaces'**
  String get myWorkspaces;

  /// No description provided for @createWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Create Workspace'**
  String get createWorkspace;

  /// No description provided for @workspaceType.
  ///
  /// In en, this message translates to:
  /// **'Workspace Type'**
  String get workspaceType;

  /// No description provided for @workspaceName.
  ///
  /// In en, this message translates to:
  /// **'Workspace Name'**
  String get workspaceName;

  /// No description provided for @shortName.
  ///
  /// In en, this message translates to:
  /// **'Short Name'**
  String get shortName;

  /// No description provided for @primaryLanguage.
  ///
  /// In en, this message translates to:
  /// **'Primary Language'**
  String get primaryLanguage;

  /// No description provided for @logo.
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get logo;

  /// No description provided for @coverImage.
  ///
  /// In en, this message translates to:
  /// **'Cover Image'**
  String get coverImage;

  /// No description provided for @entranceImage.
  ///
  /// In en, this message translates to:
  /// **'Entrance Image'**
  String get entranceImage;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @state.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @pincode.
  ///
  /// In en, this message translates to:
  /// **'Pincode'**
  String get pincode;

  /// No description provided for @landmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark'**
  String get landmark;

  /// No description provided for @founder.
  ///
  /// In en, this message translates to:
  /// **'Founder'**
  String get founder;

  /// No description provided for @gadipati.
  ///
  /// In en, this message translates to:
  /// **'Gadipati / Guru'**
  String get gadipati;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get contact;

  /// No description provided for @website.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get website;

  /// No description provided for @openingTime.
  ///
  /// In en, this message translates to:
  /// **'Opening Time'**
  String get openingTime;

  /// No description provided for @closingTime.
  ///
  /// In en, this message translates to:
  /// **'Closing Time'**
  String get closingTime;

  /// No description provided for @autoEntry.
  ///
  /// In en, this message translates to:
  /// **'Auto Entry'**
  String get autoEntry;

  /// No description provided for @adminApproval.
  ///
  /// In en, this message translates to:
  /// **'Admin Approval'**
  String get adminApproval;

  /// No description provided for @inviteOnly.
  ///
  /// In en, this message translates to:
  /// **'Invite Only'**
  String get inviteOnly;

  /// No description provided for @codeJoining.
  ///
  /// In en, this message translates to:
  /// **'Code Joining'**
  String get codeJoining;

  /// No description provided for @qrJoining.
  ///
  /// In en, this message translates to:
  /// **'QR Joining'**
  String get qrJoining;

  /// No description provided for @memberLimit.
  ///
  /// In en, this message translates to:
  /// **'Member Limit'**
  String get memberLimit;

  /// No description provided for @saveDraft.
  ///
  /// In en, this message translates to:
  /// **'Save Draft'**
  String get saveDraft;

  /// No description provided for @workspaceReady.
  ///
  /// In en, this message translates to:
  /// **'Workspace Ready'**
  String get workspaceReady;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy Code'**
  String get copyCode;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @openWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Open Workspace'**
  String get openWorkspace;

  /// No description provided for @owner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get owner;

  /// No description provided for @groupTarget.
  ///
  /// In en, this message translates to:
  /// **'Group Target'**
  String get groupTarget;

  /// No description provided for @workspaceSettings.
  ///
  /// In en, this message translates to:
  /// **'Workspace Settings'**
  String get workspaceSettings;

  /// No description provided for @generateNewCodeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Generate New Code?'**
  String get generateNewCodeQuestion;

  /// No description provided for @deleteWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Delete Workspace'**
  String get deleteWorkspace;

  /// No description provided for @mandir.
  ///
  /// In en, this message translates to:
  /// **'Mandir'**
  String get mandir;

  /// No description provided for @sanstha.
  ///
  /// In en, this message translates to:
  /// **'Sanstha'**
  String get sanstha;

  /// No description provided for @trust.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get trust;

  /// No description provided for @ashram.
  ///
  /// In en, this message translates to:
  /// **'Ashram'**
  String get ashram;

  /// No description provided for @group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get group;

  /// No description provided for @family.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get family;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @identity.
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get identity;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @joiningSettings.
  ///
  /// In en, this message translates to:
  /// **'Joining Settings'**
  String get joiningSettings;

  /// No description provided for @mapLocation.
  ///
  /// In en, this message translates to:
  /// **'Map Location'**
  String get mapLocation;

  /// No description provided for @addMapLater.
  ///
  /// In en, this message translates to:
  /// **'Add Map Later'**
  String get addMapLater;

  /// No description provided for @spiritualFocus.
  ///
  /// In en, this message translates to:
  /// **'Deity / Spiritual Focus'**
  String get spiritualFocus;

  /// No description provided for @establishmentYear.
  ///
  /// In en, this message translates to:
  /// **'Establishment Year'**
  String get establishmentYear;

  /// No description provided for @showMemberCount.
  ///
  /// In en, this message translates to:
  /// **'Show Member Count'**
  String get showMemberCount;

  /// No description provided for @showJapPublicly.
  ///
  /// In en, this message translates to:
  /// **'Show Jap Publicly'**
  String get showJapPublicly;

  /// No description provided for @resumeDraft.
  ///
  /// In en, this message translates to:
  /// **'Resume Draft'**
  String get resumeDraft;

  /// No description provided for @discardDraftQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard Draft?'**
  String get discardDraftQuestion;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @requiredFields.
  ///
  /// In en, this message translates to:
  /// **'Complete required fields'**
  String get requiredFields;

  /// No description provided for @draftSaved.
  ///
  /// In en, this message translates to:
  /// **'Draft saved'**
  String get draftSaved;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallery;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @imageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get imageUnavailable;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get codeCopied;

  /// No description provided for @announcements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get announcements;

  /// No description provided for @qrCode.
  ///
  /// In en, this message translates to:
  /// **'QR Code'**
  String get qrCode;

  /// No description provided for @availableJoinPhase.
  ///
  /// In en, this message translates to:
  /// **'Available in Join Phase'**
  String get availableJoinPhase;

  /// No description provided for @workspaceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Workspace unavailable'**
  String get workspaceUnavailable;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @images.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get images;

  /// No description provided for @visibility.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get visibility;

  /// No description provided for @workspaceCode.
  ///
  /// In en, this message translates to:
  /// **'Workspace Code'**
  String get workspaceCode;

  /// No description provided for @regenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get regenerate;

  /// No description provided for @generate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get generate;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @joinWorkspaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Join Workspace'**
  String get joinWorkspaceTitle;

  /// No description provided for @enterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter Code'**
  String get enterCode;

  /// No description provided for @workspaceNotFound.
  ///
  /// In en, this message translates to:
  /// **'Workspace Not Found'**
  String get workspaceNotFound;

  /// No description provided for @requestJoin.
  ///
  /// In en, this message translates to:
  /// **'Request Join'**
  String get requestJoin;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Request Sent'**
  String get requestSent;

  /// No description provided for @inviteRequired.
  ///
  /// In en, this message translates to:
  /// **'Invite Required'**
  String get inviteRequired;

  /// No description provided for @alreadyJoined.
  ///
  /// In en, this message translates to:
  /// **'Already Joined'**
  String get alreadyJoined;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @membersTitle.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get membersTitle;

  /// No description provided for @requestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requestsTitle;

  /// No description provided for @invitedTitle.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get invitedTitle;

  /// No description provided for @invitations.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get invitations;

  /// No description provided for @addMember.
  ///
  /// In en, this message translates to:
  /// **'Add Member'**
  String get addMember;

  /// No description provided for @bulkAdd.
  ///
  /// In en, this message translates to:
  /// **'Bulk Add'**
  String get bulkAdd;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @addDirectly.
  ///
  /// In en, this message translates to:
  /// **'Add Directly'**
  String get addDirectly;

  /// No description provided for @sendInvite.
  ///
  /// In en, this message translates to:
  /// **'Send Invite'**
  String get sendInvite;

  /// No description provided for @inviteCreated.
  ///
  /// In en, this message translates to:
  /// **'Invite Created'**
  String get inviteCreated;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @cancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel Request'**
  String get cancelRequest;

  /// No description provided for @cancelInvite.
  ///
  /// In en, this message translates to:
  /// **'Cancel Invite'**
  String get cancelInvite;

  /// No description provided for @changeRole.
  ///
  /// In en, this message translates to:
  /// **'Change Role'**
  String get changeRole;

  /// No description provided for @suspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get suspend;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejected;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @suspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get suspended;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get removed;

  /// No description provided for @membershipNumber.
  ///
  /// In en, this message translates to:
  /// **'Membership Number'**
  String get membershipNumber;

  /// No description provided for @valid.
  ///
  /// In en, this message translates to:
  /// **'Valid'**
  String get valid;

  /// No description provided for @invalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid'**
  String get invalid;

  /// No description provided for @duplicates.
  ///
  /// In en, this message translates to:
  /// **'Duplicates'**
  String get duplicates;

  /// No description provided for @importLabel.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importLabel;

  /// No description provided for @qrScan.
  ///
  /// In en, this message translates to:
  /// **'QR Scan'**
  String get qrScan;

  /// No description provided for @enterManually.
  ///
  /// In en, this message translates to:
  /// **'Enter Manually'**
  String get enterManually;

  /// No description provided for @qrScanSoon.
  ///
  /// In en, this message translates to:
  /// **'QR scan will be added later.'**
  String get qrScanSoon;

  /// No description provided for @joiningClosed.
  ///
  /// In en, this message translates to:
  /// **'Joining Closed'**
  String get joiningClosed;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @moderator.
  ///
  /// In en, this message translates to:
  /// **'Moderator'**
  String get moderator;

  /// No description provided for @member.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get member;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @recentlyJoined.
  ///
  /// In en, this message translates to:
  /// **'Recently Joined'**
  String get recentlyJoined;

  /// No description provided for @pasteEntries.
  ///
  /// In en, this message translates to:
  /// **'Paste Entries'**
  String get pasteEntries;

  /// No description provided for @oneEntryPerLine.
  ///
  /// In en, this message translates to:
  /// **'One per line'**
  String get oneEntryPerLine;

  /// No description provided for @addAs.
  ///
  /// In en, this message translates to:
  /// **'Add As'**
  String get addAs;

  /// No description provided for @entryLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit 100'**
  String get entryLimit;

  /// No description provided for @noMembers.
  ///
  /// In en, this message translates to:
  /// **'No Members'**
  String get noMembers;

  /// No description provided for @noRequests.
  ///
  /// In en, this message translates to:
  /// **'No Requests'**
  String get noRequests;

  /// No description provided for @noInvites.
  ///
  /// In en, this message translates to:
  /// **'No Invites'**
  String get noInvites;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get displayName;

  /// No description provided for @suspendMemberQuestion.
  ///
  /// In en, this message translates to:
  /// **'Suspend Member?'**
  String get suspendMemberQuestion;

  /// No description provided for @removeMemberQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove Member?'**
  String get removeMemberQuestion;

  /// No description provided for @cancelRequestQuestion.
  ///
  /// In en, this message translates to:
  /// **'Cancel Request?'**
  String get cancelRequestQuestion;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @requested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get requested;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added;

  /// No description provided for @manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manage;

  /// No description provided for @reactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get reactivate;

  /// No description provided for @ourDashboard.
  ///
  /// In en, this message translates to:
  /// **'Our Dashboard'**
  String get ourDashboard;

  /// No description provided for @workspaceRequired.
  ///
  /// In en, this message translates to:
  /// **'Workspace Required'**
  String get workspaceRequired;

  /// No description provided for @selectWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Select Workspace'**
  String get selectWorkspace;

  /// No description provided for @activeToday.
  ///
  /// In en, this message translates to:
  /// **'Active Today'**
  String get activeToday;

  /// No description provided for @groupTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Group Target'**
  String get groupTargetLabel;

  /// No description provided for @remainingLabel.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remainingLabel;

  /// No description provided for @contributors.
  ///
  /// In en, this message translates to:
  /// **'Contributors'**
  String get contributors;

  /// No description provided for @participation.
  ///
  /// In en, this message translates to:
  /// **'Participation'**
  String get participation;

  /// No description provided for @groupProgress.
  ///
  /// In en, this message translates to:
  /// **'Group Progress'**
  String get groupProgress;

  /// No description provided for @yourRank.
  ///
  /// In en, this message translates to:
  /// **'Your Rank'**
  String get yourRank;

  /// No description provided for @anonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous'**
  String get anonymous;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent Activity'**
  String get recentActivity;

  /// No description provided for @editTarget.
  ///
  /// In en, this message translates to:
  /// **'Edit Target'**
  String get editTarget;

  /// No description provided for @resetTarget.
  ///
  /// In en, this message translates to:
  /// **'Reset Target'**
  String get resetTarget;

  /// No description provided for @resetTargetQuestion.
  ///
  /// In en, this message translates to:
  /// **'Reset Target?'**
  String get resetTargetQuestion;

  /// No description provided for @campaigns.
  ///
  /// In en, this message translates to:
  /// **'Campaigns'**
  String get campaigns;

  /// No description provided for @createCampaign.
  ///
  /// In en, this message translates to:
  /// **'Create Campaign'**
  String get createCampaign;

  /// No description provided for @campaignName.
  ///
  /// In en, this message translates to:
  /// **'Campaign Name'**
  String get campaignName;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get startDate;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End Date'**
  String get endDate;

  /// No description provided for @groupGoal.
  ///
  /// In en, this message translates to:
  /// **'Group Goal'**
  String get groupGoal;

  /// No description provided for @individualGoal.
  ///
  /// In en, this message translates to:
  /// **'Individual Goal'**
  String get individualGoal;

  /// No description provided for @anyJap.
  ///
  /// In en, this message translates to:
  /// **'Any Jap'**
  String get anyJap;

  /// No description provided for @selectedJapOnly.
  ///
  /// In en, this message translates to:
  /// **'Selected Jap'**
  String get selectedJapOnly;

  /// No description provided for @malaOnly.
  ///
  /// In en, this message translates to:
  /// **'Mala Only'**
  String get malaOnly;

  /// No description provided for @publicProgress.
  ///
  /// In en, this message translates to:
  /// **'Public Progress'**
  String get publicProgress;

  /// No description provided for @showLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'Show Leaderboard'**
  String get showLeaderboard;

  /// No description provided for @allowAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Allow Anonymous'**
  String get allowAnonymous;

  /// No description provided for @showMemberNames.
  ///
  /// In en, this message translates to:
  /// **'Show Names'**
  String get showMemberNames;

  /// No description provided for @showExactCount.
  ///
  /// In en, this message translates to:
  /// **'Show Exact Count'**
  String get showExactCount;

  /// No description provided for @autoCountSessions.
  ///
  /// In en, this message translates to:
  /// **'Auto Count'**
  String get autoCountSessions;

  /// No description provided for @approvalRequired.
  ///
  /// In en, this message translates to:
  /// **'Approval Required'**
  String get approvalRequired;

  /// No description provided for @manualEntry.
  ///
  /// In en, this message translates to:
  /// **'Manual Entry'**
  String get manualEntry;

  /// No description provided for @publish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publish;

  /// No description provided for @contribute.
  ///
  /// In en, this message translates to:
  /// **'Contribute'**
  String get contribute;

  /// No description provided for @contributionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Contributions'**
  String get contributionsLabel;

  /// No description provided for @pauseLabel.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseLabel;

  /// No description provided for @resumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeLabel;

  /// No description provided for @cancelCampaign.
  ///
  /// In en, this message translates to:
  /// **'Cancel Campaign'**
  String get cancelCampaign;

  /// No description provided for @completeCampaign.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get completeCampaign;

  /// No description provided for @noCampaigns.
  ///
  /// In en, this message translates to:
  /// **'No Campaigns'**
  String get noCampaigns;

  /// No description provided for @draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draft;

  /// No description provided for @approvals.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get approvals;

  /// No description provided for @basic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get basic;

  /// No description provided for @targetStep.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get targetStep;

  /// No description provided for @options.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get options;

  /// No description provided for @workspaceMode.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get workspaceMode;

  /// No description provided for @campaignMode.
  ///
  /// In en, this message translates to:
  /// **'Campaign'**
  String get campaignMode;

  /// No description provided for @countsToward.
  ///
  /// In en, this message translates to:
  /// **'Counts toward'**
  String get countsToward;

  /// No description provided for @invalidDateRange.
  ///
  /// In en, this message translates to:
  /// **'Check dates'**
  String get invalidDateRange;

  /// No description provided for @targetChangeWarning.
  ///
  /// In en, this message translates to:
  /// **'Change target?'**
  String get targetChangeWarning;

  /// No description provided for @readOnlyCampaign.
  ///
  /// In en, this message translates to:
  /// **'Read only'**
  String get readOnlyCampaign;

  /// No description provided for @noContributions.
  ///
  /// In en, this message translates to:
  /// **'No Contributions'**
  String get noContributions;

  /// No description provided for @noActivityYet.
  ///
  /// In en, this message translates to:
  /// **'No Activity'**
  String get noActivityYet;

  /// No description provided for @japCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Jap Count'**
  String get japCountLabel;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @notAllowed.
  ///
  /// In en, this message translates to:
  /// **'Not Allowed'**
  String get notAllowed;

  /// No description provided for @createPost.
  ///
  /// In en, this message translates to:
  /// **'Create Post'**
  String get createPost;

  /// No description provided for @postLabel.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postLabel;

  /// No description provided for @postsLabel.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get postsLabel;

  /// No description provided for @photoPost.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photoPost;

  /// No description provided for @prayerRequest.
  ///
  /// In en, this message translates to:
  /// **'Prayer Request'**
  String get prayerRequest;

  /// No description provided for @eventUpdate.
  ///
  /// In en, this message translates to:
  /// **'Event Update'**
  String get eventUpdate;

  /// No description provided for @spiritualQuote.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get spiritualQuote;

  /// No description provided for @importantLabel.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get importantLabel;

  /// No description provided for @pinLabel.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get pinLabel;

  /// No description provided for @pinnedLabel.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinnedLabel;

  /// No description provided for @unpinLabel.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpinLabel;

  /// No description provided for @commentsLabel.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get commentsLabel;

  /// No description provided for @commentLabel.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get commentLabel;

  /// No description provided for @addComment.
  ///
  /// In en, this message translates to:
  /// **'Add Comment'**
  String get addComment;

  /// No description provided for @likeLabel.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get likeLabel;

  /// No description provided for @prayLabel.
  ///
  /// In en, this message translates to:
  /// **'Pray'**
  String get prayLabel;

  /// No description provided for @respectLabel.
  ///
  /// In en, this message translates to:
  /// **'Respect'**
  String get respectLabel;

  /// No description provided for @reportLabel.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportLabel;

  /// No description provided for @editLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editLabel;

  /// No description provided for @moderation.
  ///
  /// In en, this message translates to:
  /// **'Moderation'**
  String get moderation;

  /// No description provided for @pendingPosts.
  ///
  /// In en, this message translates to:
  /// **'Pending Posts'**
  String get pendingPosts;

  /// No description provided for @reportsLabel.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsLabel;

  /// No description provided for @hiddenLabel.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get hiddenLabel;

  /// No description provided for @restoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreLabel;

  /// No description provided for @spamLabel.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get spamLabel;

  /// No description provided for @inappropriate.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate'**
  String get inappropriate;

  /// No description provided for @misleading.
  ///
  /// In en, this message translates to:
  /// **'Misleading'**
  String get misleading;

  /// No description provided for @dismissLabel.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissLabel;

  /// No description provided for @hideContent.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hideContent;

  /// No description provided for @searchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchLabel;

  /// No description provided for @communitySettings.
  ///
  /// In en, this message translates to:
  /// **'Community Settings'**
  String get communitySettings;

  /// No description provided for @communityEnabled.
  ///
  /// In en, this message translates to:
  /// **'Community Enabled'**
  String get communityEnabled;

  /// No description provided for @membersCanPost.
  ///
  /// In en, this message translates to:
  /// **'Members Can Post'**
  String get membersCanPost;

  /// No description provided for @postApproval.
  ///
  /// In en, this message translates to:
  /// **'Post Approval'**
  String get postApproval;

  /// No description provided for @commentsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Comments Enabled'**
  String get commentsEnabled;

  /// No description provided for @prayerEnabled.
  ///
  /// In en, this message translates to:
  /// **'Prayer Requests'**
  String get prayerEnabled;

  /// No description provided for @showRoleBadges.
  ///
  /// In en, this message translates to:
  /// **'Show Role Badges'**
  String get showRoleBadges;

  /// No description provided for @communityDisabled.
  ///
  /// In en, this message translates to:
  /// **'Community Disabled'**
  String get communityDisabled;

  /// No description provided for @communityQuiet.
  ///
  /// In en, this message translates to:
  /// **'Community is Quiet'**
  String get communityQuiet;

  /// No description provided for @approvalOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get approvalOff;

  /// No description provided for @approvalMembers.
  ///
  /// In en, this message translates to:
  /// **'Members Only'**
  String get approvalMembers;

  /// No description provided for @approvalNonAdmins.
  ///
  /// In en, this message translates to:
  /// **'Except Admins'**
  String get approvalNonAdmins;

  /// No description provided for @writeSomething.
  ///
  /// In en, this message translates to:
  /// **'Write something'**
  String get writeSomething;

  /// No description provided for @postType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get postType;

  /// No description provided for @awaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting Approval'**
  String get awaitingApproval;

  /// No description provided for @postPublished.
  ///
  /// In en, this message translates to:
  /// **'Posted'**
  String get postPublished;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Report Sent'**
  String get reportSent;

  /// No description provided for @alreadyReported.
  ///
  /// In en, this message translates to:
  /// **'Already Reported'**
  String get alreadyReported;

  /// No description provided for @deletePostQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete Post?'**
  String get deletePostQuestion;

  /// No description provided for @noComments.
  ///
  /// In en, this message translates to:
  /// **'No Comments'**
  String get noComments;

  /// No description provided for @nothingPending.
  ///
  /// In en, this message translates to:
  /// **'Nothing Pending'**
  String get nothingPending;

  /// No description provided for @noReports.
  ///
  /// In en, this message translates to:
  /// **'No Reports'**
  String get noReports;

  /// No description provided for @nothingHidden.
  ///
  /// In en, this message translates to:
  /// **'Nothing Hidden'**
  String get nothingHidden;

  /// No description provided for @permissionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissionsLabel;

  /// No description provided for @events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get events;

  /// No description provided for @myEvents.
  ///
  /// In en, this message translates to:
  /// **'My Events'**
  String get myEvents;

  /// No description provided for @past.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get past;

  /// No description provided for @createEvent.
  ///
  /// In en, this message translates to:
  /// **'Create Event'**
  String get createEvent;

  /// No description provided for @eventName.
  ///
  /// In en, this message translates to:
  /// **'Event Name'**
  String get eventName;

  /// No description provided for @eventType.
  ///
  /// In en, this message translates to:
  /// **'Event Type'**
  String get eventType;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @venue.
  ///
  /// In en, this message translates to:
  /// **'Venue'**
  String get venue;

  /// No description provided for @onlineEvent.
  ///
  /// In en, this message translates to:
  /// **'Online Event'**
  String get onlineEvent;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @registered.
  ///
  /// In en, this message translates to:
  /// **'Registered'**
  String get registered;

  /// No description provided for @waitlist.
  ///
  /// In en, this message translates to:
  /// **'Waitlist'**
  String get waitlist;

  /// No description provided for @cancelRegistration.
  ///
  /// In en, this message translates to:
  /// **'Cancel Registration'**
  String get cancelRegistration;

  /// No description provided for @capacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get capacity;

  /// No description provided for @attendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendance;

  /// No description provided for @checkIn.
  ///
  /// In en, this message translates to:
  /// **'Check In'**
  String get checkIn;

  /// No description provided for @attended.
  ///
  /// In en, this message translates to:
  /// **'Attended'**
  String get attended;

  /// No description provided for @noShow.
  ///
  /// In en, this message translates to:
  /// **'No Show'**
  String get noShow;

  /// No description provided for @completeEvent.
  ///
  /// In en, this message translates to:
  /// **'Complete Event'**
  String get completeEvent;

  /// No description provided for @cancelEvent.
  ///
  /// In en, this message translates to:
  /// **'Cancel Event'**
  String get cancelEvent;

  /// No description provided for @viewRegistrations.
  ///
  /// In en, this message translates to:
  /// **'View Registrations'**
  String get viewRegistrations;

  /// No description provided for @noEvents.
  ///
  /// In en, this message translates to:
  /// **'No Events'**
  String get noEvents;

  /// No description provided for @satsang.
  ///
  /// In en, this message translates to:
  /// **'Satsang'**
  String get satsang;

  /// No description provided for @aarti.
  ///
  /// In en, this message translates to:
  /// **'Aarti'**
  String get aarti;

  /// No description provided for @pooja.
  ///
  /// In en, this message translates to:
  /// **'Pooja'**
  String get pooja;

  /// No description provided for @katha.
  ///
  /// In en, this message translates to:
  /// **'Katha'**
  String get katha;

  /// No description provided for @festival.
  ///
  /// In en, this message translates to:
  /// **'Festival'**
  String get festival;

  /// No description provided for @yatra.
  ///
  /// In en, this message translates to:
  /// **'Yatra'**
  String get yatra;

  /// No description provided for @seva.
  ///
  /// In en, this message translates to:
  /// **'Seva'**
  String get seva;

  /// No description provided for @meeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get meeting;

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// No description provided for @spiritualLibrary.
  ///
  /// In en, this message translates to:
  /// **'Spiritual Library'**
  String get spiritualLibrary;

  /// No description provided for @chalisa.
  ///
  /// In en, this message translates to:
  /// **'Chalisa'**
  String get chalisa;

  /// No description provided for @bhajan.
  ///
  /// In en, this message translates to:
  /// **'Bhajan'**
  String get bhajan;

  /// No description provided for @shlok.
  ///
  /// In en, this message translates to:
  /// **'Shlok'**
  String get shlok;

  /// No description provided for @stotra.
  ///
  /// In en, this message translates to:
  /// **'Stotra'**
  String get stotra;

  /// No description provided for @scripture.
  ///
  /// In en, this message translates to:
  /// **'Scripture'**
  String get scripture;

  /// No description provided for @quoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get quoteLabel;

  /// No description provided for @audioLabel.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audioLabel;

  /// No description provided for @videoLabel.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get videoLabel;

  /// No description provided for @featured.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get featured;

  /// No description provided for @recentlyViewed.
  ///
  /// In en, this message translates to:
  /// **'Recently Viewed'**
  String get recentlyViewed;

  /// No description provided for @read.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get read;

  /// No description provided for @removeSaved.
  ///
  /// In en, this message translates to:
  /// **'Remove Saved'**
  String get removeSaved;

  /// No description provided for @addContent.
  ///
  /// In en, this message translates to:
  /// **'Add Content'**
  String get addContent;

  /// No description provided for @editContent.
  ///
  /// In en, this message translates to:
  /// **'Edit Content'**
  String get editContent;

  /// No description provided for @workspaceLibrary.
  ///
  /// In en, this message translates to:
  /// **'Workspace Library'**
  String get workspaceLibrary;

  /// No description provided for @digimalaLibrary.
  ///
  /// In en, this message translates to:
  /// **'DigiMala Library'**
  String get digimalaLibrary;

  /// No description provided for @noContent.
  ///
  /// In en, this message translates to:
  /// **'No Content'**
  String get noContent;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @deityTopic.
  ///
  /// In en, this message translates to:
  /// **'Deity / Topic'**
  String get deityTopic;

  /// No description provided for @localFileReference.
  ///
  /// In en, this message translates to:
  /// **'Local file path'**
  String get localFileReference;

  /// No description provided for @textContentLabel.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get textContentLabel;

  /// No description provided for @openVideo.
  ///
  /// In en, this message translates to:
  /// **'Open Video'**
  String get openVideo;

  /// No description provided for @sanskrit.
  ///
  /// In en, this message translates to:
  /// **'Sanskrit'**
  String get sanskrit;

  /// No description provided for @speakerLabel.
  ///
  /// In en, this message translates to:
  /// **'Singer / Speaker'**
  String get speakerLabel;

  /// No description provided for @sourceCreditLabel.
  ///
  /// In en, this message translates to:
  /// **'Source / Credit'**
  String get sourceCreditLabel;

  /// No description provided for @attachAudio.
  ///
  /// In en, this message translates to:
  /// **'Attach Audio'**
  String get attachAudio;

  /// No description provided for @audioAttached.
  ///
  /// In en, this message translates to:
  /// **'Audio Attached'**
  String get audioAttached;

  /// No description provided for @audioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Audio unavailable'**
  String get audioUnavailable;

  /// No description provided for @contentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Content unavailable'**
  String get contentUnavailable;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @dailyJap.
  ///
  /// In en, this message translates to:
  /// **'Daily Jap'**
  String get dailyJap;

  /// No description provided for @dailyGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily Goal'**
  String get dailyGoal;

  /// No description provided for @workspaceUpdates.
  ///
  /// In en, this message translates to:
  /// **'Workspace Updates'**
  String get workspaceUpdates;

  /// No description provided for @campaignUpdates.
  ///
  /// In en, this message translates to:
  /// **'Campaign Updates'**
  String get campaignUpdates;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder Time'**
  String get reminderTime;

  /// No description provided for @quietHours.
  ///
  /// In en, this message translates to:
  /// **'Quiet Hours'**
  String get quietHours;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark All Read'**
  String get markAllRead;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @activeUsers.
  ///
  /// In en, this message translates to:
  /// **'Active Users'**
  String get activeUsers;

  /// No description provided for @popularMantras.
  ///
  /// In en, this message translates to:
  /// **'Popular Mantras'**
  String get popularMantras;

  /// No description provided for @globalProgress.
  ///
  /// In en, this message translates to:
  /// **'Global Progress'**
  String get globalProgress;

  /// No description provided for @yourContribution.
  ///
  /// In en, this message translates to:
  /// **'Your Contribution'**
  String get yourContribution;

  /// No description provided for @globalCampaigns.
  ///
  /// In en, this message translates to:
  /// **'Global Campaigns'**
  String get globalCampaigns;

  /// No description provided for @dailyJapReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Time for your daily jap'**
  String get dailyJapReminderBody;

  /// No description provided for @eventReminder.
  ///
  /// In en, this message translates to:
  /// **'Event Reminder'**
  String get eventReminder;

  /// No description provided for @joinApproval.
  ///
  /// In en, this message translates to:
  /// **'Join Approval'**
  String get joinApproval;

  /// No description provided for @quietHoursStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get quietHoursStartLabel;

  /// No description provided for @quietHoursEndLabel.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get quietHoursEndLabel;

  /// No description provided for @fifteenMinBefore.
  ///
  /// In en, this message translates to:
  /// **'15 min before'**
  String get fifteenMinBefore;

  /// No description provided for @thirtyMinBefore.
  ///
  /// In en, this message translates to:
  /// **'30 min before'**
  String get thirtyMinBefore;

  /// No description provided for @oneHourBefore.
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get oneHourBefore;

  /// No description provided for @oneDayBefore.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get oneDayBefore;

  /// No description provided for @notificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Notification Settings'**
  String get notificationSettings;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No Notifications'**
  String get noNotifications;

  /// No description provided for @clearHistoryQuestion.
  ///
  /// In en, this message translates to:
  /// **'Clear Notifications?'**
  String get clearHistoryQuestion;

  /// No description provided for @countriesRegions.
  ///
  /// In en, this message translates to:
  /// **'Countries / Regions'**
  String get countriesRegions;

  /// No description provided for @publicLabel.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get publicLabel;

  /// No description provided for @permissionOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications Off'**
  String get permissionOff;

  /// No description provided for @advancedSettings.
  ///
  /// In en, this message translates to:
  /// **'Advanced Settings'**
  String get advancedSettings;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @emailMobile.
  ///
  /// In en, this message translates to:
  /// **'Email / Mobile'**
  String get emailMobile;

  /// No description provided for @activeSessions.
  ///
  /// In en, this message translates to:
  /// **'Active Sessions'**
  String get activeSessions;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @dynamicPrimaryColor.
  ///
  /// In en, this message translates to:
  /// **'Dynamic Primary Color'**
  String get dynamicPrimaryColor;

  /// No description provided for @fontSize.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get fontSize;

  /// No description provided for @small.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get small;

  /// No description provided for @normal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get normal;

  /// No description provided for @large.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get large;

  /// No description provided for @extraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra Large'**
  String get extraLarge;

  /// No description provided for @malaAndJap.
  ///
  /// In en, this message translates to:
  /// **'Mala & Jap'**
  String get malaAndJap;

  /// No description provided for @voiceSpeed.
  ///
  /// In en, this message translates to:
  /// **'Voice Speed'**
  String get voiceSpeed;

  /// No description provided for @speakInterval.
  ///
  /// In en, this message translates to:
  /// **'Speak Interval'**
  String get speakInterval;

  /// No description provided for @dailyJapReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily Jap Reminder'**
  String get dailyJapReminder;

  /// No description provided for @goalReminder.
  ///
  /// In en, this message translates to:
  /// **'Goal Reminder'**
  String get goalReminder;

  /// No description provided for @streakReminder.
  ///
  /// In en, this message translates to:
  /// **'Streak Reminder'**
  String get streakReminder;

  /// No description provided for @publicProfile.
  ///
  /// In en, this message translates to:
  /// **'Public Profile'**
  String get publicProfile;

  /// No description provided for @showJapCount.
  ///
  /// In en, this message translates to:
  /// **'Show Jap Count'**
  String get showJapCount;

  /// No description provided for @showLeaderboardRank.
  ///
  /// In en, this message translates to:
  /// **'Show Leaderboard Rank'**
  String get showLeaderboardRank;

  /// No description provided for @anonymousContribution.
  ///
  /// In en, this message translates to:
  /// **'Anonymous Contribution'**
  String get anonymousContribution;

  /// No description provided for @workspaceVisibility.
  ///
  /// In en, this message translates to:
  /// **'Workspace Visibility'**
  String get workspaceVisibility;

  /// No description provided for @activityStatus.
  ///
  /// In en, this message translates to:
  /// **'Activity Status'**
  String get activityStatus;

  /// No description provided for @data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get data;

  /// No description provided for @localDataStatus.
  ///
  /// In en, this message translates to:
  /// **'Local Data Status'**
  String get localDataStatus;

  /// No description provided for @preserved.
  ///
  /// In en, this message translates to:
  /// **'Preserved'**
  String get preserved;

  /// No description provided for @syncStatus.
  ///
  /// In en, this message translates to:
  /// **'Sync Status'**
  String get syncStatus;

  /// No description provided for @lastSync.
  ///
  /// In en, this message translates to:
  /// **'Last Sync'**
  String get lastSync;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @localOnly.
  ///
  /// In en, this message translates to:
  /// **'Local Only'**
  String get localOnly;

  /// No description provided for @synced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get synced;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get syncing;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export Data'**
  String get exportData;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear Cache'**
  String get clearCache;

  /// No description provided for @resetPreferences.
  ///
  /// In en, this message translates to:
  /// **'Reset Preferences'**
  String get resetPreferences;

  /// No description provided for @clearCacheQuestion.
  ///
  /// In en, this message translates to:
  /// **'Clear temporary cache?'**
  String get clearCacheQuestion;

  /// No description provided for @resetPreferencesQuestion.
  ///
  /// In en, this message translates to:
  /// **'Reset app preferences?'**
  String get resetPreferencesQuestion;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'App Lock'**
  String get appLock;

  /// No description provided for @biometricReady.
  ///
  /// In en, this message translates to:
  /// **'Biometric-ready'**
  String get biometricReady;

  /// No description provided for @connectedDevices.
  ///
  /// In en, this message translates to:
  /// **'Connected Devices'**
  String get connectedDevices;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get appVersion;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @feedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedback;

  /// No description provided for @backendReady.
  ///
  /// In en, this message translates to:
  /// **'Backend-ready'**
  String get backendReady;

  /// No description provided for @typeDelete.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE'**
  String get typeDelete;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @workspaceAdmin.
  ///
  /// In en, this message translates to:
  /// **'Workspace Admin'**
  String get workspaceAdmin;

  /// No description provided for @platformAdmin.
  ///
  /// In en, this message translates to:
  /// **'Platform Admin'**
  String get platformAdmin;

  /// No description provided for @auditLogs.
  ///
  /// In en, this message translates to:
  /// **'Audit Logs'**
  String get auditLogs;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync Failed'**
  String get syncFailed;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session Expired'**
  String get sessionExpired;

  /// No description provided for @fingerprintMala.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint Mala'**
  String get fingerprintMala;

  /// No description provided for @swipeToCount.
  ///
  /// In en, this message translates to:
  /// **'Swipe to Count'**
  String get swipeToCount;

  /// No description provided for @notSupported.
  ///
  /// In en, this message translates to:
  /// **'Not Supported'**
  String get notSupported;

  /// No description provided for @enableAccess.
  ///
  /// In en, this message translates to:
  /// **'Enable Access'**
  String get enableAccess;

  /// No description provided for @pendingRequests.
  ///
  /// In en, this message translates to:
  /// **'Pending Requests'**
  String get pendingRequests;

  /// No description provided for @activeMembers.
  ///
  /// In en, this message translates to:
  /// **'Active Members'**
  String get activeMembers;

  /// No description provided for @activeCampaigns.
  ///
  /// In en, this message translates to:
  /// **'Active Campaigns'**
  String get activeCampaigns;

  /// No description provided for @upcomingEvents.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Events'**
  String get upcomingEvents;

  /// No description provided for @pendingModeration.
  ///
  /// In en, this message translates to:
  /// **'Pending Moderation'**
  String get pendingModeration;

  /// No description provided for @systemHealth.
  ///
  /// In en, this message translates to:
  /// **'System Health'**
  String get systemHealth;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @fingerprintSensor.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint Sensor'**
  String get fingerprintSensor;

  /// No description provided for @fingerprintSwipeGesture.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint Swipe Gesture'**
  String get fingerprintSwipeGesture;

  /// No description provided for @accessibilityPermission.
  ///
  /// In en, this message translates to:
  /// **'Accessibility Permission'**
  String get accessibilityPermission;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get available;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailable;

  /// No description provided for @supported.
  ///
  /// In en, this message translates to:
  /// **'Supported'**
  String get supported;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @enabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get ready;

  /// No description provided for @accessRequired.
  ///
  /// In en, this message translates to:
  /// **'Access Required'**
  String get accessRequired;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'gu', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
