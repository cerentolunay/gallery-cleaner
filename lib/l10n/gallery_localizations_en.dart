// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gallery_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class GalleryLocalizationsEn extends GalleryLocalizations {
  GalleryLocalizationsEn([String locale = 'en']) : super(locale);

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
  String get swpAction2 => 'Mark for removal review';

  @override
  String get swpAction3 => 'Undo';

  @override
  String get candidateHelp =>
      'The photo stays in your library until you review and confirm.';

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
}
