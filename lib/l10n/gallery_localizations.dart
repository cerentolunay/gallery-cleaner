import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'gallery_localizations_en.dart';
import 'gallery_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of GalleryLocalizations
/// returned by `GalleryLocalizations.of(context)`.
///
/// Applications need to include `GalleryLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/gallery_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: GalleryLocalizations.localizationsDelegates,
///   supportedLocales: GalleryLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the GalleryLocalizations.supportedLocales
/// property.
abstract class GalleryLocalizations {
  GalleryLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static GalleryLocalizations of(BuildContext context) {
    return Localizations.of<GalleryLocalizations>(
      context,
      GalleryLocalizations,
    )!;
  }

  static const LocalizationsDelegate<GalleryLocalizations> delegate =
      _GalleryLocalizationsDelegate();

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
    Locale('tr'),
  ];

  /// No description provided for @undoSaving.
  ///
  /// In en, this message translates to:
  /// **'Undoing your choice. Please wait.'**
  String get undoSaving;

  /// No description provided for @undoError.
  ///
  /// In en, this message translates to:
  /// **'Your choice could not be undone. Try again.'**
  String get undoError;

  /// No description provided for @undoLoadError.
  ///
  /// In en, this message translates to:
  /// **'Undo availability could not be checked. Try again.'**
  String get undoLoadError;

  /// No description provided for @undoUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The undo result could not be confirmed. Retry undo before continuing.'**
  String get undoUnconfirmed;

  /// No description provided for @undoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'There is no eligible choice to undo right now.'**
  String get undoUnavailable;

  /// No description provided for @swipeSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving your choice. Please wait.'**
  String get swipeSaving;

  /// No description provided for @swipeUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The save result could not be confirmed. Retry your last choice before continuing.'**
  String get swipeUnconfirmed;

  /// No description provided for @recoveryChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the pending operation. No new trash request is sent.'**
  String get recoveryChecking;

  /// No description provided for @recoveryPending.
  ///
  /// In en, this message translates to:
  /// **'An earlier operation could not be fully verified. Moving more photos is blocked. Check its status without repeating the request.'**
  String get recoveryPending;

  /// No description provided for @recoveryCheckStatus.
  ///
  /// In en, this message translates to:
  /// **'Check operation status'**
  String get recoveryCheckStatus;

  /// No description provided for @recoveryCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'The operation status could not be checked. Its result is still uncertain.'**
  String get recoveryCheckFailed;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Gallery Cleaner'**
  String get appTitle;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @commonWorking.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get commonWorking;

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

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get settingsLanguage;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsTheme;

  /// No description provided for @swpAction1.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get swpAction1;

  /// No description provided for @swpAction2.
  ///
  /// In en, this message translates to:
  /// **'Add candidate'**
  String get swpAction2;

  /// No description provided for @swpAction3.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get swpAction3;

  /// No description provided for @swipeGestureHelp.
  ///
  /// In en, this message translates to:
  /// **'Swipe left to mark for trash. Swipe right to keep.'**
  String get swipeGestureHelp;

  /// No description provided for @swipeReviewAction.
  ///
  /// In en, this message translates to:
  /// **'Finish and review'**
  String get swipeReviewAction;

  /// No description provided for @candidateHelp.
  ///
  /// In en, this message translates to:
  /// **'The photo stays in your library until you review and confirm moving it to trash.'**
  String get candidateHelp;

  /// No description provided for @favoriteExplanation.
  ///
  /// In en, this message translates to:
  /// **'This photo is a favorite. Swipe right to keep it.'**
  String get favoriteExplanation;

  /// No description provided for @photoPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable'**
  String get photoPreviewUnavailable;

  /// No description provided for @photoPreviewLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading photo preview'**
  String get photoPreviewLoading;

  /// No description provided for @photoPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo preview'**
  String get photoPreviewLabel;

  /// No description provided for @galleryLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading photos'**
  String get galleryLoading;

  /// No description provided for @galleryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No photos to review'**
  String get galleryEmpty;

  /// No description provided for @galleryError.
  ///
  /// In en, this message translates to:
  /// **'Photos could not be loaded. Try again.'**
  String get galleryError;

  /// No description provided for @permissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Access to your photos'**
  String get permissionTitle;

  /// No description provided for @permissionBody.
  ///
  /// In en, this message translates to:
  /// **'Allow access to choose an album and review photos. Your photos stay on your device.'**
  String get permissionBody;

  /// No description provided for @permissionAction.
  ///
  /// In en, this message translates to:
  /// **'Allow access'**
  String get permissionAction;

  /// No description provided for @permissionLimited.
  ///
  /// In en, this message translates to:
  /// **'Only the photos you selected are available.'**
  String get permissionLimited;

  /// No description provided for @permissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Photo access is off. You can grant access when you are ready.'**
  String get permissionDenied;

  /// No description provided for @permissionSettings.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get permissionSettings;

  /// No description provided for @permissionRevoked.
  ///
  /// In en, this message translates to:
  /// **'Photo access changed. Allow access to continue.'**
  String get permissionRevoked;

  /// No description provided for @previewTitle.
  ///
  /// In en, this message translates to:
  /// **'Design system preview'**
  String get previewTitle;

  /// No description provided for @previewBody.
  ///
  /// In en, this message translates to:
  /// **'Sample components. This screen does not read or change your photo library.'**
  String get previewBody;

  /// No description provided for @previewLargeText.
  ///
  /// In en, this message translates to:
  /// **'Large text'**
  String get previewLargeText;

  /// No description provided for @previewDisabledReason.
  ///
  /// In en, this message translates to:
  /// **'Review the selected photos before continuing.'**
  String get previewDisabledReason;

  /// No description provided for @previewConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Review your choices'**
  String get previewConfirmTitle;

  /// No description provided for @previewConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This component preview does not request deletion.'**
  String get previewConfirmBody;

  /// No description provided for @sessionProgress.
  ///
  /// In en, this message translates to:
  /// **'Photo {index} of {total}'**
  String sessionProgress(int index, int total);

  /// No description provided for @reviewCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No candidates} one{1 candidate} other{{count} candidates}}'**
  String reviewCount(int count);

  /// No description provided for @photoSizeEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated size: {formattedSize}'**
  String photoSizeEstimate(String formattedSize);

  /// No description provided for @photoCaptureDate.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String photoCaptureDate(DateTime date);

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Organize your photos. Make room for more.'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Your photos stay on your device. Review candidates before the system asks for confirmation.'**
  String get welcomeBody;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// No description provided for @homeStart.
  ///
  /// In en, this message translates to:
  /// **'Start cleaning'**
  String get homeStart;

  /// No description provided for @homeNewSession.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get homeNewSession;

  /// No description provided for @homeHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get homeHistory;

  /// No description provided for @homeSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettings;

  /// No description provided for @filterTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo selection'**
  String get filterTitle;

  /// No description provided for @sessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Review photo'**
  String get sessionTitle;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review candidates'**
  String get reviewTitle;

  /// No description provided for @reviewConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to trash?'**
  String get reviewConfirmTitle;

  /// No description provided for @reviewConfirmCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No photos} one{1 photo} other{{count} photos}}'**
  String reviewConfirmCount(int count);

  /// No description provided for @reviewDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get reviewDetailsTitle;

  /// No description provided for @reviewSaveExit.
  ///
  /// In en, this message translates to:
  /// **'Save and exit'**
  String get reviewSaveExit;

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Session result'**
  String get resultTitle;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @sessionResume.
  ///
  /// In en, this message translates to:
  /// **'Continue session'**
  String get sessionResume;

  /// No description provided for @goHome.
  ///
  /// In en, this message translates to:
  /// **'Return to home'**
  String get goHome;

  /// No description provided for @sessionUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Session unavailable'**
  String get sessionUnavailableTitle;

  /// No description provided for @sessionUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'This session could not be opened. Return to home and try again.'**
  String get sessionUnavailableBody;

  /// No description provided for @routeNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page unavailable'**
  String get routeNotFoundTitle;

  /// No description provided for @routeNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This page could not be opened.'**
  String get routeNotFoundBody;

  /// No description provided for @featurePendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Development preview'**
  String get featurePendingTitle;

  /// No description provided for @featurePendingBody.
  ///
  /// In en, this message translates to:
  /// **'This screen is not ready to use yet. No changes are made to your library.'**
  String get featurePendingBody;

  /// No description provided for @startupLoading.
  ///
  /// In en, this message translates to:
  /// **'Opening your app'**
  String get startupLoading;

  /// No description provided for @startupError.
  ///
  /// In en, this message translates to:
  /// **'The app could not load its saved state. Try again.'**
  String get startupError;

  /// No description provided for @permissionChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking photo access'**
  String get permissionChecking;

  /// No description provided for @permissionUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Photo access is not available on this platform yet.'**
  String get permissionUnsupported;

  /// No description provided for @permissionRestricted.
  ///
  /// In en, this message translates to:
  /// **'Photo access is restricted by the system.'**
  String get permissionRestricted;

  /// No description provided for @permissionFull.
  ///
  /// In en, this message translates to:
  /// **'Your accessible gallery photos can be reviewed.'**
  String get permissionFull;

  /// No description provided for @permissionSelection.
  ///
  /// In en, this message translates to:
  /// **'Manage selected photos'**
  String get permissionSelection;

  /// No description provided for @permissionRefresh.
  ///
  /// In en, this message translates to:
  /// **'Check photo access'**
  String get permissionRefresh;

  /// No description provided for @permissionActionError.
  ///
  /// In en, this message translates to:
  /// **'Photo access could not be updated. Try again.'**
  String get permissionActionError;

  /// No description provided for @navigationPauseFailed.
  ///
  /// In en, this message translates to:
  /// **'The session could not be paused. You are still on this screen; try again.'**
  String get navigationPauseFailed;

  /// No description provided for @navigationResumeFailed.
  ///
  /// In en, this message translates to:
  /// **'The session could not be resumed. Try again.'**
  String get navigationResumeFailed;

  /// No description provided for @sessionReadOnly.
  ///
  /// In en, this message translates to:
  /// **'This is a read-only result view. No system action is started.'**
  String get sessionReadOnly;

  /// No description provided for @recoveryReadOnly.
  ///
  /// In en, this message translates to:
  /// **'An operation is pending or could not be verified. Starting another cleanup is unavailable.'**
  String get recoveryReadOnly;

  /// No description provided for @previewConfirmationAction.
  ///
  /// In en, this message translates to:
  /// **'Preview the confirmation step'**
  String get previewConfirmationAction;

  /// No description provided for @reviewContinueConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Continue to confirmation'**
  String get reviewContinueConfirmation;

  /// No description provided for @trashPolicy.
  ///
  /// In en, this message translates to:
  /// **'This app never permanently deletes your photos. Confirmed selections are moved to the system trash.'**
  String get trashPolicy;

  /// No description provided for @trashRetention.
  ///
  /// In en, this message translates to:
  /// **'Your device\'s gallery controls trash retention and restoration.'**
  String get trashRetention;

  /// No description provided for @filterAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get filterAlbum;

  /// No description provided for @filterAllPhotos.
  ///
  /// In en, this message translates to:
  /// **'All accessible photos'**
  String get filterAllPhotos;

  /// No description provided for @filterDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get filterDate;

  /// No description provided for @filterAllDates.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get filterAllDates;

  /// No description provided for @filterMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get filterMonth;

  /// No description provided for @filterYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get filterYear;

  /// No description provided for @filterDateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get filterDateRange;

  /// No description provided for @filterChooseRange.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get filterChooseRange;

  /// No description provided for @filterShowPhotos.
  ///
  /// In en, this message translates to:
  /// **'Show photos'**
  String get filterShowPhotos;

  /// No description provided for @filterDateHelp.
  ///
  /// In en, this message translates to:
  /// **'When a date filter is selected, photos with an unknown date are excluded.'**
  String get filterDateHelp;

  /// No description provided for @filterAlbumsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading albums'**
  String get filterAlbumsLoading;

  /// No description provided for @filterAlbumsError.
  ///
  /// In en, this message translates to:
  /// **'Albums could not be loaded. Try again.'**
  String get filterAlbumsError;

  /// No description provided for @filterAlbumUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This album is no longer accessible. Choose another album.'**
  String get filterAlbumUnavailable;

  /// No description provided for @filterRangeRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a start and end date to show photos.'**
  String get filterRangeRequired;

  /// No description provided for @filterUnknownDate.
  ///
  /// In en, this message translates to:
  /// **'Date unknown'**
  String get filterUnknownDate;

  /// No description provided for @filterSessionPending.
  ///
  /// In en, this message translates to:
  /// **'Photo review will be available in a later update.'**
  String get filterSessionPending;

  /// No description provided for @sessionPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing your library'**
  String get sessionPreparing;

  /// No description provided for @sessionPreparingBody.
  ///
  /// In en, this message translates to:
  /// **'Checking which photos are available.'**
  String get sessionPreparingBody;

  /// No description provided for @sessionPreparationError.
  ///
  /// In en, this message translates to:
  /// **'The session could not be prepared. Your photos have not changed. Try again.'**
  String get sessionPreparationError;

  /// No description provided for @filterPreviewLimit.
  ///
  /// In en, this message translates to:
  /// **'More matching photos are available.'**
  String get filterPreviewLimit;

  /// No description provided for @filterMatchingPhotos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No matching photos} =1{1 matching photo} other{{count} matching photos}}'**
  String filterMatchingPhotos(int count);

  /// No description provided for @filterRangeValue.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String filterRangeValue(String start, String end);

  /// No description provided for @filterPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}'**
  String filterPhotoLabel(int number);

  /// No description provided for @galleryLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more photos'**
  String get galleryLoadMore;

  /// No description provided for @galleryPageError.
  ///
  /// In en, this message translates to:
  /// **'More photos could not be loaded. Try again or reload the results.'**
  String get galleryPageError;

  /// No description provided for @galleryReload.
  ///
  /// In en, this message translates to:
  /// **'Reload from the beginning'**
  String get galleryReload;

  /// No description provided for @galleryWindow.
  ///
  /// In en, this message translates to:
  /// **'Showing photos {first}–{last}. Earlier previews are released to limit memory use.'**
  String galleryWindow(int first, int last);

  /// No description provided for @galleryPreviewRetry.
  ///
  /// In en, this message translates to:
  /// **'Reload preview'**
  String get galleryPreviewRetry;

  /// No description provided for @homeIntro.
  ///
  /// In en, this message translates to:
  /// **'Your photo archive, ready.'**
  String get homeIntro;

  /// No description provided for @homeReady.
  ///
  /// In en, this message translates to:
  /// **'Choose an album or date range to start reviewing your photos.'**
  String get homeReady;

  /// No description provided for @homeLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your session…'**
  String get homeLoading;

  /// No description provided for @homeLoadError.
  ///
  /// In en, this message translates to:
  /// **'The saved session could not be loaded. Try again.'**
  String get homeLoadError;

  /// No description provided for @homeAccessLost.
  ///
  /// In en, this message translates to:
  /// **'Photo access is unavailable. Your saved session is kept; check access to continue.'**
  String get homeAccessLost;

  /// No description provided for @homeSessionMissing.
  ///
  /// In en, this message translates to:
  /// **'This saved session is unavailable. You can start a new session.'**
  String get homeSessionMissing;

  /// No description provided for @homeActive.
  ///
  /// In en, this message translates to:
  /// **'Session in progress'**
  String get homeActive;

  /// No description provided for @homePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused session'**
  String get homePaused;

  /// No description provided for @homeReview.
  ///
  /// In en, this message translates to:
  /// **'Ready to review'**
  String get homeReview;

  /// No description provided for @homePending.
  ///
  /// In en, this message translates to:
  /// **'Pending operation'**
  String get homePending;

  /// No description provided for @homePrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous session'**
  String get homePrevious;

  /// No description provided for @homeSelectedAlbum.
  ///
  /// In en, this message translates to:
  /// **'Your selected album'**
  String get homeSelectedAlbum;

  /// No description provided for @homePosition.
  ///
  /// In en, this message translates to:
  /// **'Photo {current} of {total}'**
  String homePosition(int current, int total);

  /// No description provided for @homePositionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Current position is unavailable.'**
  String get homePositionUnknown;

  /// No description provided for @homePhotoCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No photos in this session} =1{1 photo in this session} other{{count} photos in this session}}'**
  String homePhotoCount(int count);

  /// No description provided for @homeSaved.
  ///
  /// In en, this message translates to:
  /// **'Your choices are saved on this device.'**
  String get homeSaved;

  /// No description provided for @homeViewSession.
  ///
  /// In en, this message translates to:
  /// **'View session'**
  String get homeViewSession;

  /// No description provided for @swipeLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your photo…'**
  String get swipeLoading;

  /// No description provided for @swipeLoadError.
  ///
  /// In en, this message translates to:
  /// **'The photo session could not be loaded. Try again.'**
  String get swipeLoadError;

  /// No description provided for @swipeMissing.
  ///
  /// In en, this message translates to:
  /// **'This photo is no longer accessible. Check access or return home; your session is kept.'**
  String get swipeMissing;

  /// No description provided for @swipeFavoriteUnknown.
  ///
  /// In en, this message translates to:
  /// **'Favorite status is unavailable. Marking this photo as a candidate is disabled.'**
  String get swipeFavoriteUnknown;

  /// No description provided for @swipeProtected.
  ///
  /// In en, this message translates to:
  /// **'This photo is protected'**
  String get swipeProtected;

  /// No description provided for @swipeBusy.
  ///
  /// In en, this message translates to:
  /// **'Processing your choice…'**
  String get swipeBusy;

  /// No description provided for @swipeDecisionError.
  ///
  /// In en, this message translates to:
  /// **'Your choice could not be saved. This photo has not advanced. Try again.'**
  String get swipeDecisionError;

  /// No description provided for @swipeDecisionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo decisions are currently unavailable.'**
  String get swipeDecisionUnavailable;

  /// No description provided for @swipeUndoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Undo is currently unavailable.'**
  String get swipeUndoUnavailable;

  /// No description provided for @swipeReviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Candidate review is currently unavailable.'**
  String get swipeReviewUnavailable;

  /// No description provided for @reviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'No candidates to review.'**
  String get reviewEmpty;

  /// No description provided for @reviewLoadError.
  ///
  /// In en, this message translates to:
  /// **'Candidates could not be loaded. Try again.'**
  String get reviewLoadError;

  /// No description provided for @reviewRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove candidate'**
  String get reviewRemove;

  /// No description provided for @reviewClear.
  ///
  /// In en, this message translates to:
  /// **'Cancel all candidates'**
  String get reviewClear;

  /// No description provided for @reviewClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove all candidates?'**
  String get reviewClearTitle;

  /// No description provided for @reviewClearBody.
  ///
  /// In en, this message translates to:
  /// **'Your candidate list will be cleared. Your photos stay in the gallery.'**
  String get reviewClearBody;

  /// No description provided for @reviewClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Keep all candidates'**
  String get reviewClearConfirm;

  /// No description provided for @reviewBytesSummary.
  ///
  /// In en, this message translates to:
  /// **'Known size (estimated): {bytes} bytes. Unknown sizes: {unknown}.'**
  String reviewBytesSummary(int bytes, int unknown);

  /// No description provided for @reviewPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}'**
  String reviewPhotoLabel(int number);

  /// No description provided for @reviewNext.
  ///
  /// In en, this message translates to:
  /// **'Next candidates'**
  String get reviewNext;

  /// No description provided for @reviewPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous candidates'**
  String get reviewPrevious;

  /// No description provided for @reviewProtected.
  ///
  /// In en, this message translates to:
  /// **'Favorite or unknown favorite status: excluded from trash selection.'**
  String get reviewProtected;

  /// No description provided for @reviewMissing.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable. You can remove it from candidates.'**
  String get reviewMissing;

  /// No description provided for @reviewLocked.
  ///
  /// In en, this message translates to:
  /// **'This session cannot be edited because of a system operation.'**
  String get reviewLocked;

  /// No description provided for @reviewSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving candidates. Please wait.'**
  String get reviewSaving;

  /// No description provided for @reviewUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The list update could not be confirmed. Retry before continuing.'**
  String get reviewUnconfirmed;

  /// No description provided for @reviewEditError.
  ///
  /// In en, this message translates to:
  /// **'The list could not be changed. Refresh and try again.'**
  String get reviewEditError;

  /// No description provided for @reviewPreparing.
  ///
  /// In en, this message translates to:
  /// **'Checking candidate access and favorite protection.'**
  String get reviewPreparing;

  /// No description provided for @reviewPrepareError.
  ///
  /// In en, this message translates to:
  /// **'Candidates could not be verified. Refresh the list and remove unavailable or protected photos.'**
  String get reviewPrepareError;

  /// No description provided for @reviewNativeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Moving to trash is not available in this version. Your candidates are saved.'**
  String get reviewNativeUnavailable;

  /// No description provided for @reviewSystemAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get reviewSystemAction;

  /// No description provided for @reviewAfterPhotos.
  ///
  /// In en, this message translates to:
  /// **'Review opens after all photo decisions in this session are complete.'**
  String get reviewAfterPhotos;

  /// No description provided for @trashConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Each batch needs system approval. Cancelling stops later batches. Synced devices may also be affected.'**
  String get trashConfirmBody;

  /// No description provided for @trashExecuting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for system confirmation and saving the result. Keep the app open.'**
  String get trashExecuting;

  /// No description provided for @trashComplete.
  ///
  /// In en, this message translates to:
  /// **'All requested photos were verified as moved to system trash.'**
  String get trashComplete;

  /// No description provided for @trashPartial.
  ///
  /// In en, this message translates to:
  /// **'The operation stopped before all photos were moved. Cancelled, failed and unrequested photos remain candidates.'**
  String get trashPartial;

  /// No description provided for @trashUncertain.
  ///
  /// In en, this message translates to:
  /// **'Some results could not be confirmed. Moving more photos is blocked until the operation is checked. Do not repeat the request.'**
  String get trashUncertain;

  /// No description provided for @trashStartFailed.
  ///
  /// In en, this message translates to:
  /// **'The operation could not start. Refresh the candidate list and check photo access.'**
  String get trashStartFailed;

  /// No description provided for @trashCounts.
  ///
  /// In en, this message translates to:
  /// **'Moved: {success}. Cancelled: {cancelled}. Failed: {failed}. Uncertain: {unknown}. Not requested: {notRequested}.'**
  String trashCounts(
    int success,
    int cancelled,
    int failed,
    int unknown,
    int notRequested,
  );

  /// No description provided for @savedSessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved sessions'**
  String get savedSessionsTitle;

  /// No description provided for @savedSessionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No other saved sessions.'**
  String get savedSessionsEmpty;

  /// No description provided for @savedSessionsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Saved sessions could not be loaded. Try again.'**
  String get savedSessionsLoadError;

  /// No description provided for @savedSessionsMore.
  ///
  /// In en, this message translates to:
  /// **'Next saved sessions'**
  String get savedSessionsMore;

  /// No description provided for @savedSessionsPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous saved sessions'**
  String get savedSessionsPrevious;

  /// No description provided for @savedSessionLabel.
  ///
  /// In en, this message translates to:
  /// **'Position in the fixed list: {position} of {total}.'**
  String savedSessionLabel(int position, int total);

  /// No description provided for @savedSessionsResume.
  ///
  /// In en, this message translates to:
  /// **'Resume saved session'**
  String get savedSessionsResume;

  /// No description provided for @savedSessionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip unavailable photo'**
  String get savedSessionSkip;

  /// No description provided for @savedSessionResumeFailed.
  ///
  /// In en, this message translates to:
  /// **'The saved position could not be updated. Refresh and try again.'**
  String get savedSessionResumeFailed;

  /// No description provided for @resultDecisionCounts.
  ///
  /// In en, this message translates to:
  /// **'Total: {total}. Decided: {processed}. Kept: {kept}. Candidates: {candidates}. Undecided: {unreviewed}.'**
  String resultDecisionCounts(
    int total,
    int processed,
    int kept,
    int candidates,
    int unreviewed,
  );

  /// No description provided for @resultPotentialBytes.
  ///
  /// In en, this message translates to:
  /// **'Known size of verified moves: {bytes} bytes. Unknown sizes: {unknown}.'**
  String resultPotentialBytes(int bytes, int unknown);

  /// No description provided for @resultPotentialHelp.
  ///
  /// In en, this message translates to:
  /// **'This is a potential storage estimate from metadata. Moving photos to system trash may not free storage immediately.'**
  String get resultPotentialHelp;

  /// No description provided for @resultNoOperation.
  ///
  /// In en, this message translates to:
  /// **'No system move request was recorded for this session.'**
  String get resultNoOperation;

  /// No description provided for @resultJournalUnrecognized.
  ///
  /// In en, this message translates to:
  /// **'Some operation records could not be verified. These outcomes are not confirmed complete.'**
  String get resultJournalUnrecognized;

  /// No description provided for @resultLoadError.
  ///
  /// In en, this message translates to:
  /// **'The local session summary could not be read. You can try again.'**
  String get resultLoadError;

  /// No description provided for @resultCompleted.
  ///
  /// In en, this message translates to:
  /// **'Session completed'**
  String get resultCompleted;

  /// No description provided for @resultPartial.
  ///
  /// In en, this message translates to:
  /// **'Session partially completed'**
  String get resultPartial;

  /// No description provided for @resultExecuting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the operation outcome'**
  String get resultExecuting;

  /// No description provided for @resultRecoveryRequired.
  ///
  /// In en, this message translates to:
  /// **'The operation outcome needs verification'**
  String get resultRecoveryRequired;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no completed session history yet.'**
  String get historyEmpty;

  /// No description provided for @historyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear local history'**
  String get historyClear;

  /// No description provided for @historyClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear local session history?'**
  String get historyClearTitle;

  /// No description provided for @historyClearBody.
  ///
  /// In en, this message translates to:
  /// **'Only completed local session records are removed. Photos and system trash stay unchanged. History cannot be cleared while operation outcomes are unresolved.'**
  String get historyClearBody;

  /// No description provided for @historyClearFailed.
  ///
  /// In en, this message translates to:
  /// **'History could not be cleared. Check pending operations before trying again.'**
  String get historyClearFailed;

  /// No description provided for @historyCleared.
  ///
  /// In en, this message translates to:
  /// **'Removed {count} local session records.'**
  String historyCleared(int count);

  /// No description provided for @historyMore.
  ///
  /// In en, this message translates to:
  /// **'Older sessions'**
  String get historyMore;

  /// No description provided for @historySessionDate.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {date}'**
  String historySessionDate(DateTime date);

  /// No description provided for @settingsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading preferences…'**
  String get settingsLoading;

  /// No description provided for @settingsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Saved preferences could not be read. You can try again.'**
  String get settingsLoadError;

  /// No description provided for @settingsSaveError.
  ///
  /// In en, this message translates to:
  /// **'The preference could not be saved. The last saved choice is kept.'**
  String get settingsSaveError;

  /// No description provided for @settingsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving preference…'**
  String get settingsSaving;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageTurkish.
  ///
  /// In en, this message translates to:
  /// **'Turkish'**
  String get settingsLanguageTurkish;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsFavoriteProtection.
  ///
  /// In en, this message translates to:
  /// **'Favorites are protected: known favorites cannot become move candidates. Items whose favorite status cannot be verified are protected too.'**
  String get settingsFavoriteProtection;

  /// No description provided for @settingsHistoryRetention.
  ///
  /// In en, this message translates to:
  /// **'Session history stays on this device. You can clear completed local records from History; this does not change photos.'**
  String get settingsHistoryRetention;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Photos are processed on this device. No account or server upload is used. You can manage photo access in system settings.'**
  String get settingsPrivacy;

  /// No description provided for @welcomePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your photos stay on your device. No account or server upload is used. You can change photo access later in system settings.'**
  String get welcomePrivacy;

  /// No description provided for @welcomeControls.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to keep a photo. Swipe left to add it to the review list. Use the undo arrow on the photo screen to change your last choice.'**
  String get welcomeControls;

  /// No description provided for @reviewSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} candidates · {bytes} B known size · {unknown} unknown sizes'**
  String reviewSummary(int count, int bytes, int unknown);

  /// No description provided for @reviewSizeHelp.
  ///
  /// In en, this message translates to:
  /// **'Sizes are cached estimates. No photos have been moved to trash.'**
  String get reviewSizeHelp;

  /// No description provided for @reviewPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}'**
  String reviewPhoto(int number);

  /// No description provided for @reviewPrepare.
  ///
  /// In en, this message translates to:
  /// **'Move to trash'**
  String get reviewPrepare;

  /// No description provided for @reviewSelection.
  ///
  /// In en, this message translates to:
  /// **'{count} photos · {protected} protected · {missing} unavailable'**
  String reviewSelection(int count, int protected, int missing);

  /// No description provided for @reviewError.
  ///
  /// In en, this message translates to:
  /// **'Candidates could not be updated. You can retry.'**
  String get reviewError;

  /// No description provided for @reviewBlocked.
  ///
  /// In en, this message translates to:
  /// **'This session has an operation record. Candidates cannot be changed and no new operation can start.'**
  String get reviewBlocked;

  /// No description provided for @reviewPreviewError.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable.'**
  String get reviewPreviewError;

  /// No description provided for @reviewFinish.
  ///
  /// In en, this message translates to:
  /// **'Prepare selection'**
  String get reviewFinish;

  /// No description provided for @brandTagline.
  ///
  /// In en, this message translates to:
  /// **'More space.\nMore memories.'**
  String get brandTagline;

  /// No description provided for @welcomeSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get welcomeSkip;

  /// No description provided for @welcomeStart.
  ///
  /// In en, this message translates to:
  /// **'Let’s get started'**
  String get welcomeStart;

  /// No description provided for @welcomeOrganize.
  ///
  /// In en, this message translates to:
  /// **'Find the photos you no longer need, at your own pace.'**
  String get welcomeOrganize;

  /// No description provided for @welcomeSwipeTitle.
  ///
  /// In en, this message translates to:
  /// **'One swipe. Your choice.'**
  String get welcomeSwipeTitle;

  /// No description provided for @welcomeSafeTitle.
  ///
  /// In en, this message translates to:
  /// **'You’re always in control.'**
  String get welcomeSafeTitle;

  /// No description provided for @welcomePage.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String welcomePage(int current, int total);

  /// No description provided for @permissionNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get permissionNotNow;

  /// No description provided for @permissionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your privacy stays yours'**
  String get permissionPrivacy;

  /// No description provided for @permissionLocal.
  ///
  /// In en, this message translates to:
  /// **'Your photos stay on your device'**
  String get permissionLocal;

  /// No description provided for @permissionNecessary.
  ///
  /// In en, this message translates to:
  /// **'Only the access we need'**
  String get permissionNecessary;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get homeGreeting;

  /// No description provided for @homeArchiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Your photo archive'**
  String get homeArchiveTitle;

  /// No description provided for @homeArchiveBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the photos you want to review. Your photos stay on this device.'**
  String get homeArchiveBody;

  /// No description provided for @homeQuickSelection.
  ///
  /// In en, this message translates to:
  /// **'Quick selection'**
  String get homeQuickSelection;

  /// No description provided for @homeAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get homeAlbums;

  /// No description provided for @homeRecentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent session'**
  String get homeRecentActivity;

  /// No description provided for @homeAccessiblePhotos.
  ///
  /// In en, this message translates to:
  /// **'Accessible photos'**
  String get homeAccessiblePhotos;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterSelectionIntro.
  ///
  /// In en, this message translates to:
  /// **'Where would you like to start reviewing?'**
  String get filterSelectionIntro;

  /// No description provided for @filterChooseAlbum.
  ///
  /// In en, this message translates to:
  /// **'Choose an album'**
  String get filterChooseAlbum;

  /// No description provided for @photoCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No photos} =1{1 photo} other{{count} photos}}'**
  String photoCount(int count);

  /// No description provided for @swipePhotoDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo details'**
  String get swipePhotoDetailsLabel;

  /// No description provided for @reviewPhotoDetails.
  ///
  /// In en, this message translates to:
  /// **'View photo'**
  String get reviewPhotoDetails;

  /// No description provided for @reviewCandidateHelp.
  ///
  /// In en, this message translates to:
  /// **'Remove any you want to keep.'**
  String get reviewCandidateHelp;

  /// No description provided for @resultTotal.
  ///
  /// In en, this message translates to:
  /// **'Photos in session'**
  String get resultTotal;

  /// No description provided for @resultInspected.
  ///
  /// In en, this message translates to:
  /// **'Reviewed'**
  String get resultInspected;

  /// No description provided for @resultKept.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get resultKept;

  /// No description provided for @resultCandidates.
  ///
  /// In en, this message translates to:
  /// **'Review candidates'**
  String get resultCandidates;

  /// No description provided for @resultUnreviewed.
  ///
  /// In en, this message translates to:
  /// **'Not reviewed'**
  String get resultUnreviewed;

  /// No description provided for @resultVerifiedTrash.
  ///
  /// In en, this message translates to:
  /// **'Verified moved to trash'**
  String get resultVerifiedTrash;

  /// No description provided for @resultCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get resultCancelled;

  /// No description provided for @resultFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get resultFailed;

  /// No description provided for @resultUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unverified'**
  String get resultUnknown;

  /// No description provided for @resultNotRequested.
  ///
  /// In en, this message translates to:
  /// **'Not requested'**
  String get resultNotRequested;

  /// No description provided for @resultPotentialSize.
  ///
  /// In en, this message translates to:
  /// **'Known potential size'**
  String get resultPotentialSize;

  /// No description provided for @resultCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Operation cancelled'**
  String get resultCancelledTitle;

  /// No description provided for @historyIntro.
  ///
  /// In en, this message translates to:
  /// **'Your sessions and verified outcomes on this device.'**
  String get historyIntro;

  /// No description provided for @historyReviewed.
  ///
  /// In en, this message translates to:
  /// **'{count} photos reviewed'**
  String historyReviewed(int count);

  /// No description provided for @settingsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsPreferences;

  /// No description provided for @settingsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get settingsManage;

  /// No description provided for @settingsInformation.
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get settingsInformation;

  /// No description provided for @settingsAppData.
  ///
  /// In en, this message translates to:
  /// **'App data'**
  String get settingsAppData;

  /// No description provided for @settingsPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get settingsLicenses;

  /// No description provided for @settingsAboutBody.
  ///
  /// In en, this message translates to:
  /// **'Gallery Cleaner helps you review photos on your device. Swiping only records a choice. Moving photos to system trash requires explicit confirmation.'**
  String get settingsAboutBody;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;
}

class _GalleryLocalizationsDelegate
    extends LocalizationsDelegate<GalleryLocalizations> {
  const _GalleryLocalizationsDelegate();

  @override
  Future<GalleryLocalizations> load(Locale locale) {
    return SynchronousFuture<GalleryLocalizations>(
      lookupGalleryLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_GalleryLocalizationsDelegate old) => false;
}

GalleryLocalizations lookupGalleryLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return GalleryLocalizationsEn();
    case 'tr':
      return GalleryLocalizationsTr();
  }

  throw FlutterError(
    'GalleryLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
