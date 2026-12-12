// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gallery_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class GalleryLocalizationsEn extends GalleryLocalizations {
  GalleryLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get undoSaving => 'Undoing your choice. Please wait.';

  @override
  String get undoError => 'Your choice could not be undone. Try again.';

  @override
  String get undoLoadError =>
      'Undo availability could not be checked. Try again.';

  @override
  String get undoUnconfirmed =>
      'The undo result could not be confirmed. Retry undo before continuing.';

  @override
  String get undoUnavailable =>
      'There is no eligible choice to undo right now.';

  @override
  String get swipeSaving => 'Saving your choice. Please wait.';

  @override
  String get swipeUnconfirmed =>
      'The save result could not be confirmed. Retry your last choice before continuing.';

  @override
  String get appTitle => 'Gallery Cleaner';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonBack => 'Back';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonWorking => 'Working…';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsLanguage => 'App language';

  @override
  String get settingsTheme => 'Appearance';

  @override
  String get swpAction1 => 'Keep';

  @override
  String get swpAction2 => 'Mark for trash review';

  @override
  String get swpAction3 => 'Undo';

  @override
  String get candidateHelp =>
      'The photo stays in your library until you review and confirm moving it to trash.';

  @override
  String get favoriteExplanation =>
      'This photo is marked as a favorite with a heart or star in your gallery. Candidate selection is disabled to protect it from accidental removal. Choose Keep or swipe right to continue.';

  @override
  String get photoPreviewUnavailable => 'Preview unavailable';

  @override
  String get photoPreviewLoading => 'Loading photo preview';

  @override
  String get photoPreviewLabel => 'Photo preview';

  @override
  String get galleryLoading => 'Loading photos';

  @override
  String get galleryEmpty => 'No photos to review';

  @override
  String get galleryError => 'Photos could not be loaded. Try again.';

  @override
  String get permissionTitle => 'Photo access';

  @override
  String get permissionBody =>
      'Allow access to choose an album and review photos. Your photos stay on your device.';

  @override
  String get permissionAction => 'Request photo access';

  @override
  String get permissionLimited => 'Only the photos you selected are available.';

  @override
  String get permissionDenied =>
      'Photo access is off. You can grant access when you are ready.';

  @override
  String get permissionSettings => 'Open app settings';

  @override
  String get permissionRevoked =>
      'Photo access changed. Allow access to continue.';

  @override
  String get previewTitle => 'Design system preview';

  @override
  String get previewBody =>
      'Sample components. This screen does not read or change your photo library.';

  @override
  String get previewLargeText => 'Large text';

  @override
  String get previewDisabledReason =>
      'Review the selected photos before continuing.';

  @override
  String get previewConfirmTitle => 'Review your choices';

  @override
  String get previewConfirmBody =>
      'This component preview does not request deletion.';

  @override
  String sessionProgress(int index, int total) {
    return 'Photo $index of $total';
  }

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count candidates',
      one: '1 candidate',
      zero: 'No candidates',
    );
    return '$_temp0';
  }

  @override
  String photoSizeEstimate(String formattedSize) {
    return 'Estimated size: $formattedSize';
  }

  @override
  String photoCaptureDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get welcomeTitle => 'Review your photos';

  @override
  String get welcomeBody =>
      'Your photos stay on your device. Review candidates before the system asks for confirmation.';

  @override
  String get homeTitle => 'Gallery cleanup';

  @override
  String get homeStart => 'New session';

  @override
  String get homeHistory => 'History';

  @override
  String get homeSettings => 'Settings';

  @override
  String get filterTitle => 'Photos to review';

  @override
  String get sessionTitle => 'Review photo';

  @override
  String get reviewTitle => 'Review candidates';

  @override
  String get resultTitle => 'Session result';

  @override
  String get historyTitle => 'History';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get sessionResume => 'Continue session';

  @override
  String get goHome => 'Return to home';

  @override
  String get sessionUnavailableTitle => 'Session unavailable';

  @override
  String get sessionUnavailableBody =>
      'This session could not be opened. Return to home and try again.';

  @override
  String get routeNotFoundTitle => 'Page unavailable';

  @override
  String get routeNotFoundBody => 'This page could not be opened.';

  @override
  String get featurePendingTitle => 'Development preview';

  @override
  String get featurePendingBody =>
      'This screen is not ready to use yet. No changes are made to your library.';

  @override
  String get startupLoading => 'Opening your app';

  @override
  String get startupError =>
      'The app could not load its saved state. Try again.';

  @override
  String get permissionChecking => 'Checking photo access';

  @override
  String get permissionUnsupported =>
      'Photo access is not available on this platform yet.';

  @override
  String get permissionRestricted =>
      'Photo access is restricted by the system.';

  @override
  String get permissionFull =>
      'Your accessible gallery photos can be reviewed.';

  @override
  String get permissionSelection => 'Manage selected photos';

  @override
  String get permissionRefresh => 'Check photo access';

  @override
  String get permissionActionError =>
      'Photo access could not be updated. Try again.';

  @override
  String get navigationPauseFailed =>
      'The session could not be paused. You are still on this screen; try again.';

  @override
  String get navigationResumeFailed =>
      'The session could not be resumed. Try again.';

  @override
  String get sessionReadOnly =>
      'This is a read-only result view. No system action is started.';

  @override
  String get recoveryReadOnly =>
      'An operation is pending or could not be verified. Starting another cleanup is unavailable.';

  @override
  String get previewConfirmationAction => 'Preview the confirmation step';

  @override
  String get reviewContinueConfirmation => 'Continue to confirmation';

  @override
  String get trashPolicy =>
      'This app never permanently deletes your photos. Confirmed selections are moved to the system trash.';

  @override
  String get trashRetention =>
      'Your device\'s gallery controls trash retention and restoration.';

  @override
  String get filterAlbum => 'Album';

  @override
  String get filterAllPhotos => 'All accessible photos';

  @override
  String get filterDate => 'Date';

  @override
  String get filterAllDates => 'All dates';

  @override
  String get filterMonth => 'Month';

  @override
  String get filterYear => 'Year';

  @override
  String get filterDateRange => 'Date range';

  @override
  String get filterChooseRange => 'Choose dates';

  @override
  String get filterShowPhotos => 'Show photos';

  @override
  String get filterDateHelp =>
      'When a date filter is selected, photos with an unknown date are excluded.';

  @override
  String get filterAlbumsLoading => 'Loading albums';

  @override
  String get filterAlbumsError => 'Albums could not be loaded. Try again.';

  @override
  String get filterAlbumUnavailable =>
      'This album is no longer accessible. Choose another album.';

  @override
  String get filterRangeRequired =>
      'Choose a start and end date to show photos.';

  @override
  String get filterUnknownDate => 'Date unknown';

  @override
  String get filterSessionPending =>
      'Photo review will be available in a later update.';

  @override
  String get sessionPreparing => 'Preparing your library';

  @override
  String get sessionPreparingBody => 'Checking which photos are available.';

  @override
  String get sessionPreparationError =>
      'The session could not be prepared. Your photos have not changed. Try again.';

  @override
  String get filterPreviewLimit => 'More matching photos are available.';

  @override
  String filterMatchingPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matching photos',
      one: '1 matching photo',
      zero: 'No matching photos',
    );
    return '$_temp0';
  }

  @override
  String filterRangeValue(String start, String end) {
    return '$start – $end';
  }

  @override
  String filterPhotoLabel(int number) {
    return 'Photo $number';
  }

  @override
  String get galleryLoadMore => 'Load more photos';

  @override
  String get galleryPageError =>
      'More photos could not be loaded. Try again or reload the results.';

  @override
  String get galleryReload => 'Reload from the beginning';

  @override
  String galleryWindow(int first, int last) {
    return 'Showing photos $first–$last. Earlier previews are released to limit memory use.';
  }

  @override
  String get galleryPreviewRetry => 'Reload preview';

  @override
  String get homeIntro => 'A little space, a clearer gallery.';

  @override
  String get homeReady =>
      'Choose an album or date range to start reviewing your photos.';

  @override
  String get homeLoading => 'Loading your session…';

  @override
  String get homeLoadError =>
      'The saved session could not be loaded. Try again.';

  @override
  String get homeAccessLost =>
      'Photo access is unavailable. Your saved session is kept; check access to continue.';

  @override
  String get homeSessionMissing =>
      'This saved session is unavailable. You can start a new session.';

  @override
  String get homeActive => 'Session in progress';

  @override
  String get homePaused => 'Paused session';

  @override
  String get homeReview => 'Ready to review';

  @override
  String get homePending => 'Pending operation';

  @override
  String get homePrevious => 'Previous session';

  @override
  String get homeSelectedAlbum => 'Your selected album';

  @override
  String homePosition(int current, int total) {
    return 'Photo $current of $total';
  }

  @override
  String get homePositionUnknown => 'Current position is unavailable.';

  @override
  String homePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos in this session',
      one: '1 photo in this session',
      zero: 'No photos in this session',
    );
    return '$_temp0';
  }

  @override
  String get homeSaved => 'Your choices are saved on this device.';

  @override
  String get homeViewSession => 'View session';

  @override
  String get swipeLoading => 'Loading your photo…';

  @override
  String get swipeLoadError =>
      'The photo session could not be loaded. Try again.';

  @override
  String get swipeMissing =>
      'This photo is no longer accessible. Check access or return home; your session is kept.';

  @override
  String get swipeFavoriteUnknown =>
      'Favorite status is unavailable. Marking this photo as a candidate is disabled.';

  @override
  String get swipeProtected => 'This photo is protected';

  @override
  String get swipeBusy => 'Processing your choice…';

  @override
  String get swipeDecisionError =>
      'Your choice could not be saved. This photo has not advanced. Try again.';

  @override
  String get swipeDecisionUnavailable =>
      'Photo decisions are currently unavailable.';

  @override
  String get swipeUndoUnavailable => 'Undo is currently unavailable.';

  @override
  String get swipeReviewUnavailable =>
      'Candidate review is currently unavailable.';

  @override
  String reviewSummary(int count, int bytes, int unknown) {
    return '$count candidates · $bytes B known size · $unknown unknown sizes';
  }

  @override
  String get reviewSizeHelp =>
      'Sizes are cached estimates. No photos have been moved to trash.';

  @override
  String get reviewRemove => 'Remove candidate';

  @override
  String get reviewClear => 'Cancel all candidates';

  @override
  String get reviewClearTitle => 'Remove all candidates?';

  @override
  String get reviewClearBody =>
      'Photos stay in your gallery and are saved as Keep. Undo applies only to remaining eligible swipes.';

  @override
  String get reviewEmpty => 'No candidates to review.';

  @override
  String get reviewNext => 'Next candidates';

  @override
  String get reviewPrevious => 'Previous candidates';

  @override
  String reviewPhoto(int number) {
    return 'Photo $number';
  }

  @override
  String get reviewPrepare => 'Check selection';

  @override
  String reviewSelection(int count, int protected, int missing) {
    return '$count eligible · $protected protected · $missing unavailable. System trash is not available yet.';
  }

  @override
  String get reviewError => 'Candidates could not be updated. You can retry.';

  @override
  String get reviewBlocked =>
      'This session has an operation record. Candidates cannot be changed and no new operation can start.';

  @override
  String get reviewMissing =>
      'Photo unavailable. You can remove it from candidates.';

  @override
  String get reviewProtected =>
      'Favorite or unknown favorite status: excluded from trash selection.';

  @override
  String get reviewPreviewError => 'Preview unavailable.';

  @override
  String get reviewFinish => 'Prepare selection';
}
