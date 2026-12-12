> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-25 — Tercihler ve Settings teslim kaydı

## Yerel kapsam

Dal: `feature/eng-25`. Tema, dil ve welcome tamamlanması mevcut v1 settings
tablosunda kalıcı tutulur. Settings ekranında Sistem/Açık/Koyu ve Sistem/TR/EN
seçimi, izin ekranına geçiş ve favori/gizlilik/geçmiş bilgilendirmesi vardır.
Favori koruma değiştirilemez; geçmiş temizleme veya veri reset işlemi eklenmedi.

Bu kayıt öncelikle settings modülünün teslimini belgeler. `MaterialApp` tema/dil,
gerçek Settings route ve kalıcı welcome launch bağlantısı için aşağıdaki
entegrasyon bölümü tamamlanmadan uygulamanın bütün akışının bittiği iddia edilmez.
Uygulama onayı ve native taşıma güvenlik kapıları bu modül tarafından açılmaz.

## Dosyalar ve teknik gerekçe

| Dosya grubu | Sonuç |
|---|---|
| `lib/features/settings/domain/app_preferences.dart` | Flutter bağımsız tema/dil modeli; varsayılan Sistem/Sistem, welcome false |
| `lib/features/settings/domain/preferences_repository.dart` | Ayrı alan patch'leri ve tek yönlü welcome tamamlama portu |
| `lib/features/settings/data/drift_preferences_repository.dart` | Sürümlü anahtarlar, seri transaction yazması, bozuk değerde güvenli okuma |
| `lib/features/settings/application/preferences_controller.dart` | Kalıcı yanıt sonrası state, önceki onaylı seçimin korunması, seri yazmalar |
| `lib/features/settings/preferences_providers.dart` | Mevcut app DB sahipliğine bağlanan Riverpod composition |
| `lib/features/settings/presentation/settings_screen.dart` | Yerelleştirilmiş, kaydırılabilir ve erişilebilir tercih/izin yüzeyi |
| `test/features/settings/` | Gerçek SQLite, controller, widget ve kontrollü fake senaryoları |
| `docs/preferences.md` | Anahtar, hata, UI ve kabul sınırlarının sözleşmesi |

Kalıcı anahtarlar `preferences.v1.theme`, `preferences.v1.language`,
`preferences.v1.welcomeCompleted` olur. Bilinmeyen kayıtlar korunur; değişiklik
yalnız seçilen anahtarı etkiler. Şema/migration/paket değişikliği yoktur.

Başarısız save yeni seçimi başarılı göstermez. Settings hata sonrası Tekrar dene
ile yalnız okuma yapar; otomatik tekrar yazma yoktur. Welcome tamamlandıktan
sonra port üzerinden geri alınamaz. Detaylar [tercih sözleşmesindedir](preferences.md).

## Tamamlanan uygulama entegrasyonu

Aşağıdaki bağlantılar uygulandı ve otomatik testlerle doğrulandı:

- `MaterialApp` themeMode/locale değerlerinin kalıcı tercihlerden türetilmesi.
- Route üzerinden gerçek Settings ekranına giriş, geri dönüş ve izin yönetimi.
- Kalıcı welcome bilgisinin başlangıç/oturum keşfiyle birlikte okunması ve yalnız
  açık Devam eylemiyle kaydedilmesi.
- TR/EN ARB metinlerinin üretilmesi; locale/tema değişiminin Navigator'ı yeniden
  yaratmadan açık ekranda uygulanması.

## Yerel otomatik doğrulama

| Komut/kontrol | Sonuç |
|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS; paket/lockfile değişmedi |
| `flutter gen-l10n` ve `dart format lib test integration_test test_driver` | PASS |
| `flutter analyze --no-pub` | PASS / 6.6 s |
| Hedefli feature/navigasyon testleri | PASS / 75 test / 10.9 s |
| `flutter test --no-pub --reporter expanded` | **772/772 PASS / 28.9 s** |
| Loglar | `build/eng25/` (ignored, yerel doğrulama çıktısı) |
| Codegen/token/debug APK/yeni verification snapshot | Son birleşik kaynakta tekrar doğrulanacak; bu aşamada ayrıca PASS iddiası yok |
| Gerçek Android manuel kabul/TalkBack | NOT RUN |
| iOS build/cihaz/VoiceOver | BLOCKED — Mac/Xcode ve doğrulanmış native destek yok |

İlk koşuda 5 test hatası ve tamamlanmayan 1 test vardı. Ekran görünürlüğü, semantics handle kapanışı ve fake-async IO bekleyişi düzeltildi; assertion kaldırılmadı.

Üretim taşıma kapısı false kalır. Yeni commit/push/merge veya issue kapanışı yapılmadı.

## Manuel kabul ve sınırlar

Android cihaz adımları **NOT RUN**:

1. Uygulama verisini temizlemeden welcome Devam → normal akış → uygulamayı
   kapat/aç; welcome tamamlanmasının korunduğunu doğrula.
2. Açık/Koyu tercihini değiştir, uygulamayı kapat/aç; kaydedilen görünümü kontrol
   et. Sistem seçeneğinde OS temasını değiştirerek takip davranışını doğrula.
3. TR, EN ve cihaz dili seçeneklerini değiştir; açık ekrandaki metin ve tekrar
   açılışta kalıcılık kontrolü yap.
4. Settings'ten izin ekranını aç, sistem ayarlarından dön; permission yenilensin,
   kendiliğinden izin veya taşıma isteği açılmasın. Yalnız üretilmiş fixture kullan.
5. Büyük yazı, klavye/odak, azaltılmış hareket, TalkBack ve küçük ekran kaydırmasını
   gerçek cihazda doğrula.

iOS/macOS derlemesi, iPhone kalıcılığı, izin dönüşü ve VoiceOver kabulü
**BLOCKED — Mac/Xcode ve gerçek cihaz doğrulaması yok**. Host testleri bu kabulün
yerine geçmez. SQLite kullanımı şifreleme veya OS yedekleme garantisi değildir.
ENG-19–22 gerçek sistem onayları ve iOS native destek kapıları ayrı açık kalır.

## PR açıklaması taslağı

**Başlık:** `feat: persist appearance, language and welcome preferences`

Tema/dil seçimleri ve welcome tamamlanması mevcut settings tablosunda kalıcı
saklanır. Settings ekranı Sistem/Açık/Koyu ve Sistem/TR/EN seçeneklerini, izin
yönetimine geçişi ve favori/gizlilik/geçmiş bilgisini sunar. Bağımsız tercihler
seri, anahtar bazlı transaction'larla yazılır; hata durumunda onaylanmamış seçim
başarılı gösterilmez ve bilinmeyen ayar kayıtları korunur.

Doğrulama: analiz temiz, 75 hedefli ve 772/772 tam host test PASS. Gerçek Android kabulü NOT RUN, iOS BLOCKED. Şema
ve paket değişikliği, hesap/backend, veri sıfırlama veya fotoğraf işlemi yoktur.
Bu doküman commit, push, PR açma veya issue kapatma kanıtı değildir.
