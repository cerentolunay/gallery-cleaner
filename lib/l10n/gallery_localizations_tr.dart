// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'gallery_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class GalleryLocalizationsTr extends GalleryLocalizations {
  GalleryLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get undoSaving => 'Seçimin geri alınıyor. Lütfen bekle.';

  @override
  String get undoError => 'Seçimin geri alınamadı. Tekrar deneyebilirsin.';

  @override
  String get undoLoadError =>
      'Geri alma durumu kontrol edilemedi. Tekrar deneyebilirsin.';

  @override
  String get undoUnconfirmed =>
      'Geri alma sonucu doğrulanamadı. Devam etmeden önce geri almayı yeniden dene.';

  @override
  String get undoUnavailable =>
      'Şu anda geri alınabilecek uygun bir seçim yok.';

  @override
  String get swipeSaving => 'Seçimin kaydediliyor. Lütfen bekle.';

  @override
  String get swipeUnconfirmed =>
      'Kaydetme sonucu doğrulanamadı. Devam etmeden önce son seçimini yeniden dene.';

  @override
  String get recoveryChecking =>
      'Bekleyen işlem kontrol ediliyor. Yeni taşıma isteği gönderilmez.';

  @override
  String get recoveryPending =>
      'Önceki işlem tam olarak doğrulanamadı. Yeni fotoğraf taşıma kapalı. İsteği tekrarlamadan işlem durumunu kontrol edebilirsin.';

  @override
  String get recoveryCheckStatus => 'İşlem durumunu kontrol et';

  @override
  String get recoveryCheckFailed =>
      'İşlem durumu kontrol edilemedi. Sonuç hâlâ belirsiz.';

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
  String get swpAction1 => 'Sakla';

  @override
  String get swpAction2 => 'Adaya ekle';

  @override
  String get swpAction3 => 'Geri al';

  @override
  String get swipeGestureHelp => 'Sola kaydır, aday yap. Sağa kaydır, tut.';

  @override
  String get swipeReviewAction => 'Bitir ve gözden geçir';

  @override
  String get candidateHelp =>
      'Fotoğraf, adayları inceleyip çöp kutusuna taşımayı onaylayana kadar galerinde kalır.';

  @override
  String get favoriteExplanation =>
      'Bu fotoğraf favorilerinde. Galerinde tutmak için sağa kaydır.';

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
  String get permissionTitle => 'Fotoğraflarına erişim izni';

  @override
  String get permissionBody =>
      'Albüm seçip fotoğrafları incelemek için erişim gerekiyor. Fotoğrafların cihazında kalır.';

  @override
  String get permissionAction => 'İzin ver';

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

  @override
  String get welcomeTitle => 'Fotoğraflarını düzenle, alanını özgürleştir.';

  @override
  String get welcomeBody =>
      'Fotoğrafların cihazında kalır. Adayları sistem onayından önce inceleyebilirsin.';

  @override
  String get homeTitle => 'Ana Sayfa';

  @override
  String get homeStart => 'Temizlemeye başla';

  @override
  String get homeNewSession => 'Yeni oturum';

  @override
  String get homeHistory => 'Geçmiş';

  @override
  String get homeSettings => 'Ayarlar';

  @override
  String get filterTitle => 'Fotoğraf seçimi';

  @override
  String get sessionTitle => 'Fotoğrafı incele';

  @override
  String get reviewTitle => 'Adayları incele';

  @override
  String get reviewConfirmTitle => 'Çöp kutusuna taşınsın mı?';

  @override
  String reviewConfirmCount(int count) {
    return '$count fotoğraf';
  }

  @override
  String get reviewDetailsTitle => 'Bilmen gerekenler';

  @override
  String get reviewSaveExit => 'Kaydet ve çık';

  @override
  String get resultTitle => 'Oturum sonucu';

  @override
  String get historyTitle => 'Geçmiş';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get sessionResume => 'Oturuma devam et';

  @override
  String get goHome => 'Ana sayfaya dön';

  @override
  String get sessionUnavailableTitle => 'Oturum kullanılamıyor';

  @override
  String get sessionUnavailableBody =>
      'Bu oturum açılamadı. Ana sayfaya dönüp tekrar deneyebilirsin.';

  @override
  String get routeNotFoundTitle => 'Sayfa kullanılamıyor';

  @override
  String get routeNotFoundBody => 'Bu sayfa açılamadı.';

  @override
  String get featurePendingTitle => 'Geliştirme önizlemesi';

  @override
  String get featurePendingBody =>
      'Bu ekranın işlevleri henüz tamamlanmadı. Galerinde değişiklik yapılmaz.';

  @override
  String get startupLoading => 'Uygulama açılıyor';

  @override
  String get startupError =>
      'Uygulamanın kayıtlı durumu yüklenemedi. Tekrar deneyebilirsin.';

  @override
  String get permissionChecking => 'Fotoğraf erişimi kontrol ediliyor';

  @override
  String get permissionUnsupported =>
      'Bu platformda fotoğraf erişimi henüz kullanılamıyor.';

  @override
  String get permissionRestricted =>
      'Fotoğraf erişimi sistem tarafından kısıtlanmış.';

  @override
  String get permissionFull =>
      'Erişim izni verilen galeri fotoğraflarını inceleyebilirsin.';

  @override
  String get permissionSelection => 'Seçilen fotoğrafları yönet';

  @override
  String get permissionRefresh => 'Fotoğraf erişimini kontrol et';

  @override
  String get permissionActionError =>
      'Fotoğraf erişimi güncellenemedi. Tekrar deneyebilirsin.';

  @override
  String get navigationPauseFailed =>
      'Oturum duraklatılamadı. Bu ekranda kaldın; tekrar deneyebilirsin.';

  @override
  String get navigationResumeFailed =>
      'Oturuma devam edilemedi. Tekrar deneyebilirsin.';

  @override
  String get sessionReadOnly =>
      'Bu sonuç ekranı salt okunur. Sistem işlemi başlatılmaz.';

  @override
  String get recoveryReadOnly =>
      'Bir işlem bekliyor veya doğrulanamadı. Yeni bir temizleme başlatılamaz.';

  @override
  String get previewConfirmationAction => 'Onay adımını önizle';

  @override
  String get reviewContinueConfirmation => 'Onaya geç';

  @override
  String get trashPolicy =>
      'Bu uygulama fotoğrafları kalıcı olarak silmez. Onayladıklarını sistemin çöp kutusuna taşır.';

  @override
  String get trashRetention =>
      'Çöp kutusundaki saklama ve geri yükleme kurallarını cihazın galerisi belirler.';

  @override
  String get filterAlbum => 'Albüm';

  @override
  String get filterAllPhotos => 'Erişilebilir tüm fotoğraflar';

  @override
  String get filterDate => 'Tarih';

  @override
  String get filterAllDates => 'Tüm tarihler';

  @override
  String get filterMonth => 'Ay';

  @override
  String get filterYear => 'Yıl';

  @override
  String get filterDateRange => 'Tarih aralığı';

  @override
  String get filterChooseRange => 'Tarih seç';

  @override
  String get filterShowPhotos => 'Fotoğrafları göster';

  @override
  String get filterDateHelp =>
      'Tarih filtresi seçildiğinde tarihi bilinmeyen fotoğraflar sonuçlara dahil edilmez.';

  @override
  String get filterAlbumsLoading => 'Albümler yükleniyor';

  @override
  String get filterAlbumsError =>
      'Albümler yüklenemedi. Tekrar deneyebilirsin.';

  @override
  String get filterAlbumUnavailable =>
      'Bu albüme artık erişilemiyor. Başka bir albüm seç.';

  @override
  String get filterRangeRequired =>
      'Fotoğrafları göstermek için başlangıç ve bitiş tarihi seç.';

  @override
  String get filterUnknownDate => 'Tarih bilinmiyor';

  @override
  String get filterSessionPending =>
      'Fotoğraf inceleme sonraki bir güncellemede kullanılabilecek.';

  @override
  String get sessionPreparing => 'Galeri hazırlanıyor';

  @override
  String get sessionPreparingBody =>
      'Erişilebilir fotoğraflar kontrol ediliyor.';

  @override
  String get sessionPreparationError =>
      'Oturum hazırlanamadı. Fotoğrafların değişmedi. Tekrar deneyebilirsin.';

  @override
  String get filterPreviewLimit => 'Eşleşen başka fotoğraflar da var.';

  @override
  String filterMatchingPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğraf eşleşti',
      one: '1 fotoğraf eşleşti',
      zero: 'Eşleşen fotoğraf yok',
    );
    return '$_temp0';
  }

  @override
  String filterRangeValue(String start, String end) {
    return '$start – $end';
  }

  @override
  String filterPhotoLabel(int number) {
    return 'Fotoğraf $number';
  }

  @override
  String get galleryLoadMore => 'Daha fazla fotoğraf yükle';

  @override
  String get galleryPageError =>
      'Diğer fotoğraflar yüklenemedi. Tekrar deneyebilir veya sonuçları yeniden yükleyebilirsin.';

  @override
  String get galleryReload => 'Baştan yükle';

  @override
  String galleryWindow(int first, int last) {
    return 'Fotoğraf $first–$last gösteriliyor. Belleği sınırlamak için önceki önizlemeler bırakılır.';
  }

  @override
  String get galleryPreviewRetry => 'Önizlemeyi yeniden yükle';

  @override
  String get homeIntro => 'Fotoğraf arşivin hazır.';

  @override
  String get homeReady =>
      'Fotoğraflarını incelemek için bir albüm veya tarih aralığı seç.';

  @override
  String get homeLoading => 'Oturumun yükleniyor…';

  @override
  String get homeLoadError =>
      'Kayıtlı oturum yüklenemedi. Yeniden deneyebilirsin.';

  @override
  String get homeAccessLost =>
      'Fotoğraflara erişilemiyor. Kayıtlı oturumun korunuyor; devam etmek için erişimi kontrol et.';

  @override
  String get homeSessionMissing =>
      'Bu kayıtlı oturuma ulaşılamıyor. Yeni bir oturum başlatabilirsin.';

  @override
  String get homeActive => 'Devam eden oturum';

  @override
  String get homePaused => 'Duraklatılmış oturum';

  @override
  String get homeReview => 'İncelemeye hazır';

  @override
  String get homePending => 'Bekleyen işlem';

  @override
  String get homePrevious => 'Önceki oturum';

  @override
  String get homeSelectedAlbum => 'Seçtiğin albüm';

  @override
  String homePosition(int current, int total) {
    return '$total fotoğraftan $current. fotoğraf';
  }

  @override
  String get homePositionUnknown => 'Kaldığın fotoğraf bilgisi kullanılamıyor.';

  @override
  String homePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu oturumda $count fotoğraf var',
      one: 'Bu oturumda 1 fotoğraf var',
      zero: 'Bu oturumda fotoğraf yok',
    );
    return '$_temp0';
  }

  @override
  String get homeSaved => 'Seçimlerin bu cihazda kayıtlı.';

  @override
  String get homeViewSession => 'Oturumu görüntüle';

  @override
  String get swipeLoading => 'Fotoğrafın yükleniyor…';

  @override
  String get swipeLoadError =>
      'Fotoğraf oturumu yüklenemedi. Yeniden deneyebilirsin.';

  @override
  String get swipeMissing =>
      'Bu fotoğrafa artık erişilemiyor. Erişimi kontrol et veya ana ekrana dön; oturumun korunuyor.';

  @override
  String get swipeFavoriteUnknown =>
      'Favori durumu bilinmiyor. Bu fotoğrafı aday olarak işaretleme kapalı.';

  @override
  String get swipeProtected => 'Bu fotoğraf korunuyor';

  @override
  String get swipeBusy => 'Seçimin işleniyor…';

  @override
  String get swipeDecisionError =>
      'Seçimin kaydedilemedi. Sonraki fotoğrafa geçilmedi. Yeniden deneyebilirsin.';

  @override
  String get swipeDecisionUnavailable =>
      'Fotoğraflar için karar verme şu anda kullanılamıyor.';

  @override
  String get swipeUndoUnavailable => 'Geri alma şu anda kullanılamıyor.';

  @override
  String get swipeReviewUnavailable =>
      'Adayları inceleme şu anda kullanılamıyor.';

  @override
  String get reviewEmpty => 'İncelenecek aday yok.';

  @override
  String get reviewLoadError =>
      'Aday listesi yüklenemedi. Tekrar deneyebilirsin.';

  @override
  String get reviewRemove => 'Adaydan çıkar';

  @override
  String get reviewClear => 'Tüm adayları iptal et';

  @override
  String get reviewClearTitle => 'Tüm adaylar çıkarılsın mı?';

  @override
  String get reviewClearBody =>
      'Aday listen boşalacak. Fotoğrafların galeride kalacak.';

  @override
  String get reviewClearConfirm => 'Tüm adayları tut';

  @override
  String reviewBytesSummary(int bytes, int unknown) {
    return 'Bilinen boyut (tahmini): $bytes bayt. Boyutu bilinmeyen: $unknown.';
  }

  @override
  String reviewPhotoLabel(int number) {
    return 'Fotoğraf $number';
  }

  @override
  String get reviewNext => 'Sonraki adaylar';

  @override
  String get reviewPrevious => 'Önceki adaylar';

  @override
  String get reviewProtected =>
      'Favori veya favori bilgisi bilinmiyor: çöp kutusu seçimine alınmaz.';

  @override
  String get reviewMissing =>
      'Fotoğrafa erişilemiyor. İstersen adaydan çıkarabilirsin.';

  @override
  String get reviewLocked =>
      'Bu oturum sistem işlemi nedeniyle düzenlenemiyor.';

  @override
  String get reviewSaving => 'Aday listesi kaydediliyor. Lütfen bekle.';

  @override
  String get reviewUnconfirmed =>
      'Liste güncellemesi doğrulanamadı. Devam etmeden önce yeniden dene.';

  @override
  String get reviewEditError =>
      'Liste değiştirilemedi. Yenileyip tekrar deneyebilirsin.';

  @override
  String get reviewPreparing =>
      'Adayların erişimi ve favori koruması kontrol ediliyor.';

  @override
  String get reviewPrepareError =>
      'Adaylar doğrulanamadı. Listeyi yenile; erişilemeyen veya korunan fotoğrafları çıkar.';

  @override
  String get reviewNativeUnavailable =>
      'Bu sürümde taşıma henüz kapalı. Adayların kaydedildi.';

  @override
  String get reviewSystemAction => 'Onayla';

  @override
  String get reviewAfterPhotos =>
      'İnceleme, oturumdaki fotoğraf kararları tamamlandığında açılır.';

  @override
  String get trashConfirmBody =>
      'Her grup için sistem onayı istenir. İptal, kalan grupları durdurur. Eşzamanlanan cihazlar da etkilenebilir.';

  @override
  String get trashExecuting =>
      'Sistem onayı bekleniyor ve sonuç kaydediliyor. Uygulamayı açık tut.';

  @override
  String get trashComplete =>
      'İstenen fotoğrafların tamamının sistem çöp kutusuna taşındığı doğrulandı.';

  @override
  String get trashPartial =>
      'Tüm fotoğraflar taşınmadan işlem durdu. İptal edilen, başarısız ve istenmemiş fotoğraflar aday olarak kalır.';

  @override
  String get trashUncertain =>
      'Bazı sonuçlar doğrulanamadı. İşlem kontrol edilene kadar yeni taşıma kapalı. İsteği tekrarlama.';

  @override
  String get trashStartFailed =>
      'İşlem başlatılamadı. Aday listesini yenile ve fotoğraf erişimini kontrol et.';

  @override
  String trashCounts(
    int success,
    int cancelled,
    int failed,
    int unknown,
    int notRequested,
  ) {
    return 'Taşınan: $success. İptal: $cancelled. Başarısız: $failed. Belirsiz: $unknown. İstenmemiş: $notRequested.';
  }

  @override
  String get savedSessionsTitle => 'Kayıtlı oturumlar';

  @override
  String get savedSessionsEmpty => 'Başka kayıtlı oturum yok.';

  @override
  String get savedSessionsLoadError =>
      'Kayıtlı oturumlar yüklenemedi. Tekrar deneyebilirsin.';

  @override
  String get savedSessionsMore => 'Sonraki kayıtlı oturumlar';

  @override
  String get savedSessionsPrevious => 'Önceki kayıtlı oturumlar';

  @override
  String savedSessionLabel(int position, int total) {
    return 'Sabit listedeki konum: $position / $total.';
  }

  @override
  String get savedSessionsResume => 'Kayıtlı oturuma devam et';

  @override
  String get savedSessionSkip => 'Erişilemeyen fotoğrafı atla';

  @override
  String get savedSessionResumeFailed =>
      'Kayıtlı konum güncellenemedi. Yenileyip tekrar deneyebilirsin.';

  @override
  String resultDecisionCounts(
    int total,
    int processed,
    int kept,
    int candidates,
    int unreviewed,
  ) {
    return 'Toplam: $total. Karar verilen: $processed. Tutulan: $kept. Aday: $candidates. Kararsız: $unreviewed.';
  }

  @override
  String resultPotentialBytes(int bytes, int unknown) {
    return 'Doğrulanmış taşımalarda bilinen boyut: $bytes bayt. Boyutu bilinmeyen: $unknown.';
  }

  @override
  String get resultPotentialHelp =>
      'Bu, metadata üzerinden potansiyel alan tahminidir. Sistem çöp kutusuna taşıma depolama alanını hemen boşaltmayabilir.';

  @override
  String get resultNoOperation =>
      'Bu oturumda sistem taşıma isteği kaydedilmedi.';

  @override
  String get resultJournalUnrecognized =>
      'Bazı işlem kayıtları doğrulanamıyor. Bu sonuçları kesin tamamlanmış sayma.';

  @override
  String get resultLoadError =>
      'Yerel oturum özeti okunamadı. Tekrar deneyebilirsin.';

  @override
  String get resultCompleted => 'Oturum tamamlandı';

  @override
  String get resultPartial => 'Oturum kısmen tamamlandı';

  @override
  String get resultExecuting => 'İşlem sonucu bekleniyor';

  @override
  String get resultRecoveryRequired => 'İşlem sonucu doğrulanmalı';

  @override
  String get historyEmpty => 'Henüz tamamlanmış oturum geçmişi yok.';

  @override
  String get historyClear => 'Yerel geçmişi temizle';

  @override
  String get historyClearTitle => 'Yerel oturum geçmişi temizlensin mi?';

  @override
  String get historyClearBody =>
      'Yalnız tamamlanmış oturum kayıtları kaldırılır. Fotoğraflar ve sistem çöp kutusu değişmez. Sonucu belirsiz işlemler varken geçmiş temizlenemez.';

  @override
  String get historyClearFailed =>
      'Geçmiş temizlenemedi. Bekleyen işlemleri kontrol edip tekrar deneyebilirsin.';

  @override
  String historyCleared(int count) {
    return '$count yerel oturum kaydı kaldırıldı.';
  }

  @override
  String get historyMore => 'Daha eski oturumlar';

  @override
  String historySessionDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Son güncelleme: $dateString';
  }

  @override
  String get settingsLoading => 'Tercihler yükleniyor…';

  @override
  String get settingsLoadError =>
      'Kayıtlı tercihler okunamadı. Tekrar deneyebilirsin.';

  @override
  String get settingsSaveError =>
      'Tercih kaydedilemedi. Son kayıtlı seçim korunuyor.';

  @override
  String get settingsSaving => 'Tercih kaydediliyor…';

  @override
  String get settingsLanguageSystem => 'Cihaz dili';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsLanguageEnglish => 'İngilizce';

  @override
  String get settingsFavoriteProtection =>
      'Favoriler korunur: favori olduğu bilinen fotoğraflar taşıma adayına eklenemez. Favori durumu doğrulanamayan öğeler de korunur.';

  @override
  String get settingsHistoryRetention =>
      'Oturum geçmişi bu cihazda saklanır. Tamamlanmış yerel kayıtları Geçmiş ekranından temizleyebilirsin; bu işlem fotoğrafları değiştirmez.';

  @override
  String get settingsPrivacy =>
      'Fotoğraflar cihazda işlenir. Hesap veya sunucuya yükleme yoktur. Fotoğraf erişimini sistem ayarlarından yönetebilirsin.';

  @override
  String get welcomePrivacy =>
      'Fotoğrafların cihazında kalır. Hesap veya sunucuya yükleme yoktur. Fotoğraf iznini daha sonra sistem ayarlarından değiştirebilirsin.';

  @override
  String get welcomeControls =>
      'Fotoğrafı tutmak için sağa, aday listesine eklemek için sola kaydır. Son kararını değiştirmek için fotoğraf ekranındaki geri al okunu kullan.';

  @override
  String reviewSummary(int count, int bytes, int unknown) {
    return '$count aday · $bytes B bilinen boyut · $unknown boyutu bilinmiyor';
  }

  @override
  String get reviewSizeHelp =>
      'Boyutlar kayıtlı tahminlerdir. Henüz hiçbir fotoğraf çöp kutusuna taşınmadı.';

  @override
  String reviewPhoto(int number) {
    return 'Fotoğraf $number';
  }

  @override
  String get reviewPrepare => 'Çöp kutusuna taşı';

  @override
  String reviewSelection(int count, int protected, int missing) {
    return '$count fotoğraf · $protected korunan · $missing erişilemiyor';
  }

  @override
  String get reviewError => 'Adaylar güncellenemedi. Tekrar deneyebilirsin.';

  @override
  String get reviewBlocked =>
      'Bu oturumda işlem kaydı var. Adaylar değiştirilemez ve yeni işlem başlatılamaz.';

  @override
  String get reviewPreviewError => 'Önizleme yüklenemedi.';

  @override
  String get reviewFinish => 'Seçimi hazırla';

  @override
  String get brandTagline => 'Daha fazla alan.\nDaha fazla anı.';

  @override
  String get welcomeSkip => 'Atla';

  @override
  String get welcomeStart => 'Başlayalım';

  @override
  String get welcomeOrganize => 'Gereksiz fotoğrafları kolayca bul ve temizle.';

  @override
  String get welcomeSwipeTitle => 'Bir kaydırmayla karar ver.';

  @override
  String get welcomeSafeTitle => 'Kontrol her zaman sende.';

  @override
  String welcomePage(int current, int total) {
    return '$current / $total';
  }

  @override
  String get permissionNotNow => 'Şimdi değil';

  @override
  String get permissionPrivacy => 'Gizliliğin her zaman sende';

  @override
  String get permissionLocal => 'Fotoğrafların cihazında kalır';

  @override
  String get permissionNecessary => 'Sadece gerekli izinler';

  @override
  String get homeGreeting => 'Merhaba';

  @override
  String get homeArchiveTitle => 'Fotoğraf arşivin';

  @override
  String get homeArchiveBody =>
      'İncelemek istediğin fotoğrafları seç. Fotoğrafların cihazında kalır.';

  @override
  String get homeQuickSelection => 'Hızlı seçim';

  @override
  String get homeAlbums => 'Albümler';

  @override
  String get homeRecentActivity => 'Son oturum';

  @override
  String get homeAccessiblePhotos => 'Erişilebilir fotoğraflar';

  @override
  String get filterAll => 'Tümü';

  @override
  String get filterSelectionIntro => 'İncelemeye nereden başlamak istersin?';

  @override
  String get filterChooseAlbum => 'Bir albüm seç';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğraf',
      one: '1 fotoğraf',
      zero: 'Fotoğraf yok',
    );
    return '$_temp0';
  }

  @override
  String get swipePhotoDetailsLabel => 'Fotoğraf bilgileri';

  @override
  String get reviewPhotoDetails => 'Fotoğrafı görüntüle';

  @override
  String get reviewCandidateHelp => 'Saklamak istediklerini listeden çıkar.';

  @override
  String get resultTotal => 'Oturumdaki fotoğraflar';

  @override
  String get resultInspected => 'İncelenen';

  @override
  String get resultKept => 'Saklanan';

  @override
  String get resultCandidates => 'İnceleme adayları';

  @override
  String get resultUnreviewed => 'İncelenmeyen';

  @override
  String get resultVerifiedTrash => 'Çöp kutusuna taşındığı doğrulanan';

  @override
  String get resultCancelled => 'İptal edilen';

  @override
  String get resultFailed => 'Başarısız';

  @override
  String get resultUnknown => 'Doğrulanamayan';

  @override
  String get resultNotRequested => 'İstek gönderilmeyen';

  @override
  String get resultPotentialSize => 'Bilinen potansiyel boyut';

  @override
  String get resultCancelledTitle => 'İşlem iptal edildi';

  @override
  String get historyIntro =>
      'Bu cihazdaki oturumların ve doğrulanmış sonuçları.';

  @override
  String historyReviewed(int count) {
    return '$count fotoğraf incelendi';
  }

  @override
  String get settingsPreferences => 'Tercihler';

  @override
  String get settingsManage => 'Yönetim';

  @override
  String get settingsInformation => 'Bilgi';

  @override
  String get settingsAppData => 'Uygulama verileri';

  @override
  String get settingsPrivacyTitle => 'Gizlilik';

  @override
  String get settingsAbout => 'Uygulama hakkında';

  @override
  String get settingsLicenses => 'Açık kaynak lisansları';

  @override
  String get settingsAboutBody =>
      'Gallery Cleaner, fotoğraflarını cihazında incelemeni sağlar. Kaydırma yalnızca karar kaydeder. Sistem çöp kutusuna taşıma için açık onay gerekir.';

  @override
  String get commonClose => 'Kapat';
}
