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
  String get recoveryChecking =>
      'Checking the pending operation. No new trash request is sent.';

  @override
  String get recoveryPending =>
      'An earlier operation could not be fully verified. Moving more photos is blocked. Check its status without repeating the request.';

  @override
  String get recoveryCheckStatus => 'Check operation status';

  @override
  String get recoveryCheckFailed =>
      'The operation status could not be checked. Its result is still uncertain.';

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
  String get swpAction2 => 'Add candidate';

  @override
  String get swpAction3 => 'Undo';

  @override
  String get swipeGestureHelp =>
      'Swipe left to mark for trash. Swipe right to keep.';

  @override
  String get swipeReviewAction => 'Finish and review';

  @override
  String get candidateHelp =>
      'The photo stays in your library until you review and confirm moving it to trash.';

  @override
  String get favoriteExplanation =>
      'This photo is a favorite. Swipe right to keep it.';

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
  String get permissionTitle => 'Access to your photos';

  @override
  String get permissionBody =>
      'Allow access to choose an album and review photos. Your photos stay on your device.';

  @override
  String get permissionAction => 'Allow access';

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
  String get welcomeTitle => 'Organize your photos. Make room for more.';

  @override
  String get welcomeBody =>
      'Your photos stay on your device. Review candidates before the system asks for confirmation.';

  @override
  String get homeTitle => 'Home';

  @override
  String get homeStart => 'Start cleaning';

  @override
  String get homeNewSession => 'New session';

  @override
  String get homeHistory => 'History';

  @override
  String get homeSettings => 'Settings';

  @override
  String get filterTitle => 'Photo selection';

  @override
  String get sessionTitle => 'Review photo';

  @override
  String get reviewTitle => 'Review candidates';

  @override
  String get reviewConfirmTitle => 'Move to trash?';

  @override
  String reviewConfirmCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
      zero: 'No photos',
    );
    return '$_temp0';
  }

  @override
  String get reviewDetailsTitle => 'Good to know';

  @override
  String get reviewSaveExit => 'Save and exit';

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
  String get homeIntro => 'Your photo archive, ready.';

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
  String get reviewEmpty => 'No candidates to review.';

  @override
  String get reviewLoadError => 'Candidates could not be loaded. Try again.';

  @override
  String get reviewRemove => 'Remove candidate';

  @override
  String get reviewClear => 'Cancel all candidates';

  @override
  String get reviewClearTitle => 'Remove all candidates?';

  @override
  String get reviewClearBody =>
      'Your candidate list will be cleared. Your photos stay in the gallery.';

  @override
  String get reviewClearConfirm => 'Keep all candidates';

  @override
  String reviewBytesSummary(int bytes, int unknown) {
    return 'Known size (estimated): $bytes bytes. Unknown sizes: $unknown.';
  }

  @override
  String reviewPhotoLabel(int number) {
    return 'Photo $number';
  }

  @override
  String get reviewNext => 'Next candidates';

  @override
  String get reviewPrevious => 'Previous candidates';

  @override
  String get reviewProtected =>
      'Favorite or unknown favorite status: excluded from trash selection.';

  @override
  String get reviewMissing =>
      'Photo unavailable. You can remove it from candidates.';

  @override
  String get reviewLocked =>
      'This session cannot be edited because of a system operation.';

  @override
  String get reviewSaving => 'Saving candidates. Please wait.';

  @override
  String get reviewUnconfirmed =>
      'The list update could not be confirmed. Retry before continuing.';

  @override
  String get reviewEditError =>
      'The list could not be changed. Refresh and try again.';

  @override
  String get reviewPreparing =>
      'Checking candidate access and favorite protection.';

  @override
  String get reviewPrepareError =>
      'Candidates could not be verified. Refresh the list and remove unavailable or protected photos.';

  @override
  String get reviewNativeUnavailable =>
      'Moving to trash is not available in this version. Your candidates are saved.';

  @override
  String get reviewSystemAction => 'Confirm';

  @override
  String get reviewAfterPhotos =>
      'Review opens after all photo decisions in this session are complete.';

  @override
  String get trashConfirmBody =>
      'Each batch needs system approval. Cancelling stops later batches. Synced devices may also be affected.';

  @override
  String get trashExecuting =>
      'Waiting for system confirmation and saving the result. Keep the app open.';

  @override
  String get trashComplete =>
      'All requested photos were verified as moved to system trash.';

  @override
  String get trashPartial =>
      'The operation stopped before all photos were moved. Cancelled, failed and unrequested photos remain candidates.';

  @override
  String get trashUncertain =>
      'Some results could not be confirmed. Moving more photos is blocked until the operation is checked. Do not repeat the request.';

  @override
  String get trashStartFailed =>
      'The operation could not start. Refresh the candidate list and check photo access.';

  @override
  String trashCounts(
    int success,
    int cancelled,
    int failed,
    int unknown,
    int notRequested,
  ) {
    return 'Moved: $success. Cancelled: $cancelled. Failed: $failed. Uncertain: $unknown. Not requested: $notRequested.';
  }

  @override
  String get savedSessionsTitle => 'Saved sessions';

  @override
  String get savedSessionsEmpty => 'No other saved sessions.';

  @override
  String get savedSessionsLoadError =>
      'Saved sessions could not be loaded. Try again.';

  @override
  String get savedSessionsMore => 'Next saved sessions';

  @override
  String get savedSessionsPrevious => 'Previous saved sessions';

  @override
  String savedSessionLabel(int position, int total) {
    return 'Position in the fixed list: $position of $total.';
  }

  @override
  String get savedSessionsResume => 'Resume saved session';

  @override
  String get savedSessionSkip => 'Skip unavailable photo';

  @override
  String get savedSessionResumeFailed =>
      'The saved position could not be updated. Refresh and try again.';

  @override
  String resultDecisionCounts(
    int total,
    int processed,
    int kept,
    int candidates,
    int unreviewed,
  ) {
    return 'Total: $total. Decided: $processed. Kept: $kept. Candidates: $candidates. Undecided: $unreviewed.';
  }

  @override
  String resultPotentialBytes(int bytes, int unknown) {
    return 'Known size of verified moves: $bytes bytes. Unknown sizes: $unknown.';
  }

  @override
  String get resultPotentialHelp =>
      'This is a potential storage estimate from metadata. Moving photos to system trash may not free storage immediately.';

  @override
  String get resultNoOperation =>
      'No system move request was recorded for this session.';

  @override
  String get resultJournalUnrecognized =>
      'Some operation records could not be verified. These outcomes are not confirmed complete.';

  @override
  String get resultLoadError =>
      'The local session summary could not be read. You can try again.';

  @override
  String get resultCompleted => 'Session completed';

  @override
  String get resultPartial => 'Session partially completed';

  @override
  String get resultExecuting => 'Waiting for the operation outcome';

  @override
  String get resultRecoveryRequired =>
      'The operation outcome needs verification';

  @override
  String get historyEmpty => 'There is no completed session history yet.';

  @override
  String get historyClear => 'Clear local history';

  @override
  String get historyClearTitle => 'Clear local session history?';

  @override
  String get historyClearBody =>
      'Only completed local session records are removed. Photos and system trash stay unchanged. History cannot be cleared while operation outcomes are unresolved.';

  @override
  String get historyClearFailed =>
      'History could not be cleared. Check pending operations before trying again.';

  @override
  String historyCleared(int count) {
    return 'Removed $count local session records.';
  }

  @override
  String get historyMore => 'Older sessions';

  @override
  String historySessionDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Last updated: $dateString';
  }

  @override
  String get settingsLoading => 'Loading preferences…';

  @override
  String get settingsLoadError =>
      'Saved preferences could not be read. You can try again.';

  @override
  String get settingsSaveError =>
      'The preference could not be saved. The last saved choice is kept.';

  @override
  String get settingsSaving => 'Saving preference…';

  @override
  String get settingsLanguageSystem => 'Device language';

  @override
  String get settingsLanguageTurkish => 'Turkish';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsFavoriteProtection =>
      'Favorites are protected: known favorites cannot become move candidates. Items whose favorite status cannot be verified are protected too.';

  @override
  String get settingsHistoryRetention =>
      'Session history stays on this device. You can clear completed local records from History; this does not change photos.';

  @override
  String get settingsPrivacy =>
      'Photos are processed on this device. No account or server upload is used. You can manage photo access in system settings.';

  @override
  String get welcomePrivacy =>
      'Your photos stay on your device. No account or server upload is used. You can change photo access later in system settings.';

  @override
  String get welcomeControls =>
      'Swipe right to keep a photo. Swipe left to add it to the review list. Use the undo arrow on the photo screen to change your last choice.';

  @override
  String reviewSummary(int count, int bytes, int unknown) {
    return '$count candidates · $bytes B known size · $unknown unknown sizes';
  }

  @override
  String get reviewSizeHelp =>
      'Sizes are cached estimates. No photos have been moved to trash.';

  @override
  String reviewPhoto(int number) {
    return 'Photo $number';
  }

  @override
  String get reviewPrepare => 'Move to trash';

  @override
  String reviewSelection(int count, int protected, int missing) {
    return '$count photos · $protected protected · $missing unavailable';
  }

  @override
  String get reviewError => 'Candidates could not be updated. You can retry.';

  @override
  String get reviewBlocked =>
      'This session has an operation record. Candidates cannot be changed and no new operation can start.';

  @override
  String get reviewPreviewError => 'Preview unavailable.';

  @override
  String get reviewFinish => 'Prepare selection';

  @override
  String get brandTagline => 'More space.\nMore memories.';

  @override
  String get welcomeSkip => 'Skip';

  @override
  String get welcomeStart => 'Let’s get started';

  @override
  String get welcomeOrganize =>
      'Find the photos you no longer need, at your own pace.';

  @override
  String get welcomeSwipeTitle => 'One swipe. Your choice.';

  @override
  String get welcomeSafeTitle => 'You’re always in control.';

  @override
  String welcomePage(int current, int total) {
    return '$current of $total';
  }

  @override
  String get permissionNotNow => 'Not now';

  @override
  String get permissionPrivacy => 'Your privacy stays yours';

  @override
  String get permissionLocal => 'Your photos stay on your device';

  @override
  String get permissionNecessary => 'Only the access we need';

  @override
  String get homeGreeting => 'Hello';

  @override
  String get homeArchiveTitle => 'Your photo archive';

  @override
  String get homeArchiveBody =>
      'Choose the photos you want to review. Your photos stay on this device.';

  @override
  String get homeQuickSelection => 'Quick selection';

  @override
  String get homeAlbums => 'Albums';

  @override
  String get homeRecentActivity => 'Recent session';

  @override
  String get homeAccessiblePhotos => 'Accessible photos';

  @override
  String get filterAll => 'All';

  @override
  String get filterSelectionIntro => 'Where would you like to start reviewing?';

  @override
  String get filterChooseAlbum => 'Choose an album';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
      zero: 'No photos',
    );
    return '$_temp0';
  }

  @override
  String get swipePhotoDetailsLabel => 'Photo details';

  @override
  String get reviewPhotoDetails => 'View photo';

  @override
  String get reviewCandidateHelp => 'Remove any you want to keep.';

  @override
  String get resultTotal => 'Photos in session';

  @override
  String get resultInspected => 'Reviewed';

  @override
  String get resultKept => 'Kept';

  @override
  String get resultCandidates => 'Review candidates';

  @override
  String get resultUnreviewed => 'Not reviewed';

  @override
  String get resultVerifiedTrash => 'Verified moved to trash';

  @override
  String get resultCancelled => 'Cancelled';

  @override
  String get resultFailed => 'Failed';

  @override
  String get resultUnknown => 'Unverified';

  @override
  String get resultNotRequested => 'Not requested';

  @override
  String get resultPotentialSize => 'Known potential size';

  @override
  String get resultCancelledTitle => 'Operation cancelled';

  @override
  String get historyIntro =>
      'Your sessions and verified outcomes on this device.';

  @override
  String historyReviewed(int count) {
    return '$count photos reviewed';
  }

  @override
  String get settingsPreferences => 'Preferences';

  @override
  String get settingsManage => 'Manage';

  @override
  String get settingsInformation => 'Information';

  @override
  String get settingsAppData => 'App data';

  @override
  String get settingsPrivacyTitle => 'Privacy';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsLicenses => 'Open source licenses';

  @override
  String get settingsAboutBody =>
      'Gallery Cleaner helps you review photos on your device. Swiping only records a choice. Moving photos to system trash requires explicit confirmation.';

  @override
  String get commonClose => 'Close';
}
