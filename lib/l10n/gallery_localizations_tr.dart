// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gallery_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class GalleryLocalizationsTr extends GalleryLocalizations {
  GalleryLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Gallery Cleaner';

  @override
  String get commonContinue => 'Devam';

  @override
  String get commonCancel => 'Vazgeç';

  @override
  String get commonBack => 'Geri';

  @override
  String get commonRetry => 'Tekrar dene';

  @override
  String get commonLoading => 'Yükleniyor';

  @override
  String get commonWorking => 'İşleniyor…';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get settingsLanguage => 'Uygulama dili';

  @override
  String get settingsTheme => 'Görünüm';

  @override
  String get swpAction1 => 'Tut';

  @override
  String get swpAction2 => 'Silme adayı yap';

  @override
  String get swpAction3 => 'Geri al';

  @override
  String get candidateHelp =>
      'Fotoğraf, adayları inceleyip onaylayana kadar galerinde kalır.';

  @override
  String get favoriteExplanation =>
      'Bu fotoğraf galeride kalp/yıldız ile favori işaretlenmiş. Yanlışlıkla silme listesine girmesini önlemek için aday seçimi kapalı. Tut veya sağa kaydır ile devam et.';

  @override
  String get photoPreviewUnavailable => 'Önizleme kullanılamıyor';

  @override
  String get photoPreviewLoading => 'Fotoğraf önizlemesi yükleniyor';

  @override
  String get photoPreviewLabel => 'Fotoğraf önizlemesi';

  @override
  String get galleryLoading => 'Fotoğraflar yükleniyor';

  @override
  String get galleryEmpty => 'İncelenecek fotoğraf yok';

  @override
  String get galleryError => 'Fotoğraflar yüklenemedi. Tekrar deneyebilirsin.';

  @override
  String get permissionTitle => 'Fotoğraf erişimi';

  @override
  String get permissionBody =>
      'Albüm seçip fotoğrafları incelemek için erişim gerekiyor. Fotoğrafların cihazında kalır.';

  @override
  String get permissionAction => 'Fotoğraf erişimi iste';

  @override
  String get permissionLimited =>
      'Yalnızca seçtiğin fotoğraflara erişilebilir.';

  @override
  String get permissionDenied =>
      'Fotoğraf erişimi kapalı. Hazır olduğunda izin verebilirsin.';

  @override
  String get permissionSettings => 'Uygulama ayarlarını aç';

  @override
  String get permissionRevoked =>
      'Fotoğraf erişimi değişti. Devam etmek için erişime izin ver.';

  @override
  String get previewTitle => 'Tasarım sistemi önizlemesi';

  @override
  String get previewBody =>
      'Örnek bileşenler. Bu ekran galeri fotoğraflarını okumaz veya değiştirmez.';

  @override
  String get previewLargeText => 'Büyük yazı';

  @override
  String get previewDisabledReason =>
      'Devam etmeden önce seçilen fotoğrafları incele.';

  @override
  String get previewConfirmTitle => 'Seçimlerini incele';

  @override
  String get previewConfirmBody =>
      'Bu bileşen önizlemesi silme isteği göndermez.';

  @override
  String sessionProgress(int index, int total) {
    return '$total fotoğraftan $index. fotoğraf';
  }

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aday',
      zero: 'Aday yok',
    );
    return '$_temp0';
  }

  @override
  String photoSizeEstimate(String formattedSize) {
    return 'Tahmini boyut: $formattedSize';
  }

  @override
  String photoCaptureDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }
}
