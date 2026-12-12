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
  /// **'Mark for trash review'**
  String get swpAction2;

  /// No description provided for @swpAction3.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get swpAction3;

  /// No description provided for @candidateHelp.
  ///
  /// In en, this message translates to:
  /// **'The photo stays in your library until you review and confirm moving it to trash.'**
  String get candidateHelp;

  /// No description provided for @favoriteExplanation.
  ///
  /// In en, this message translates to:
  /// **'This photo is marked as a favorite with a heart or star in your gallery. Candidate selection is disabled to protect it from accidental removal. Choose Keep or swipe right to continue.'**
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
  /// **'Photo access'**
  String get permissionTitle;

  /// No description provided for @permissionBody.
  ///
  /// In en, this message translates to:
  /// **'Allow access to choose an album and review photos. Your photos stay on your device.'**
  String get permissionBody;

  /// No description provided for @permissionAction.
  ///
  /// In en, this message translates to:
  /// **'Request photo access'**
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
  /// **'Review your photos'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Your photos stay on your device. Review candidates before the system asks for confirmation.'**
  String get welcomeBody;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Gallery cleanup'**
  String get homeTitle;

  /// No description provided for @homeStart.
  ///
  /// In en, this message translates to:
  /// **'New session'**
  String get homeStart;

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
  /// **'Photos to review'**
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
  /// **'A little space, a clearer gallery.'**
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
  /// **'Photos stay in your gallery and are saved as Keep. Undo applies only to remaining eligible swipes.'**
  String get reviewClearBody;

  /// No description provided for @reviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'No candidates to review.'**
  String get reviewEmpty;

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

  /// No description provided for @reviewPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}'**
  String reviewPhoto(int number);

  /// No description provided for @reviewPrepare.
  ///
  /// In en, this message translates to:
  /// **'Check selection'**
  String get reviewPrepare;

  /// No description provided for @reviewSelection.
  ///
  /// In en, this message translates to:
  /// **'{count} eligible · {protected} protected · {missing} unavailable. System trash is not available yet.'**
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

  /// No description provided for @reviewMissing.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable. You can remove it from candidates.'**
  String get reviewMissing;

  /// No description provided for @reviewProtected.
  ///
  /// In en, this message translates to:
  /// **'Favorite or unknown favorite status: excluded from trash selection.'**
  String get reviewProtected;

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
