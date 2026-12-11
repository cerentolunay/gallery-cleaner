# Android filtre kabulü ve UX çalışma alanı temizliği

Bu kayıt 9 Aralık 2026 tarihli, kullanım sınırı nedeniyle GitHub'a gönderilemeyen sonuçları kalıcılaştırır. 11 Aralıkta güncel main ayrıca doğrulanır. Eski testin sonucu yeni commit'in cihaz testi olarak sunulmaz.

## Kaynak ve ortam

- 9 Aralık kaynak: main `25f02039bc9315bc25d855cdfd851c1efa539738` (ENG-10).
- 11 Aralık taban: main `f06ae856c420c1796e7f3fa2cbe420ec89f5e76b` (birleşmiş ENG-11/12). Açık ENG-13/14 PR'ları bu çalışma kapsamında birleştirilmez.
- Samsung Galaxy Tab S9 FE+ SM-X610, Android 16 / API 36; Flutter 3.44 / Dart 3.12; geçici geliştirme application ID.
- Fotoğraf ve thumbnail sorguları yalnız `GalleryCleaner_ENG05_Fixtures` adlı tek sentetik albüme gider. Albüm yoksa/eşsiz değilse test durur; tüm galeriye fallback yapılmaz. Medya ID/yol veya kişisel fotoğraf içeriği kaydedilmez.

## 9 Aralık fiziksel sonuçları — ENG-10 tabanı

| Koşu | Sonuç |
|---|---|
| Portrait, sistem yazı ölçeği 1.0; normal route → fixture önizleme, ay filtresi, gün aralığı/boş gelecek/temizleme/iptal, TR/EN × açık/koyu | 7/7 PASS |
| Landscape, gerçek Android yazı ölçeği 2.0; aynı yedi senaryo; viewport yönü ve gerçek MediaQuery ölçeği assertion ile doğrulandı | 7/7 PASS |
| Native limited grant, yalnız bir fixture seçilmiş; normal route/native repository ve tek decode edilen görüntü | 1/1 PASS |
| Host birim/widget regresyonu | 222/222 PASS |

Ay sorgusu fixture ayını dahil edip başka ayı dışladı. Takvim gün aralığında son seçili gün dahildi. 2099 boş aralığı sonuç vermedi; All dates geri dönüşünde aynı fixture'lar yeniden geldi. SDK tarih seçici input, iptal ve uygulama geri davranışı gerçek Flutter/Android yüzeyinde çalıştırıldı.

Kullanıcıyla yapılan ek kontroller:

- Sistem izin penceresinde gerçek İzin verme: iki okuma izni kapalı, güvenli permission ekranı, eski görsel veya otomatik tekrar popup yok.
- Tek fixture seçilince `READ_MEDIA_IMAGES=false`, `READ_MEDIA_VISUAL_USER_SELECTED=true`; uygulama limited olarak gösterdi. Yanlış ilk seçim kullanıcı isteğiyle tekrarlandı ve başarı diye sayılmadı.
- Üretim Settings → Permission → Seçilen fotoğrafları yönet yolu gerçek picker'ı açtı. Kullanıcı dört fixture daha ekledi; full izne dönüşmeden aynı süreçte sonuç 1→5 oldu. İzin bayrakları ve normal uygulamadaki beş sonuç doğrulandı.
- Beş sonuç açıkken gerçek Android Home → uygulamaya dönüş, aynı process: eski sonuç taslağı temizlendi, Home güvenli kaldı.
- Uygulama ayarlarından kullanıcı İzin verme seçti. Dönüşte iki izin false, eski fotoğraflar yok ve permission ekranı güvenliydi. Sonrasında kullanıcı beş fixture ile limited izni geri verdi.

Ret bayrakları yalnız geliştirme paketinde kontrollü test hazırlığı olarak temizlendi. Üretim kodu izin vermez, bayrak temizlemez; native seçimi kullanıcı yapar. SDK integration_test için `--no-uninstall` kullanıldı. Uygulama verisi ve ENG-06 journal silinmedi: pending=false/status=success korundu. Trash isteği tekrarlanmadı; yeni medya silme/taşıma yok.

## Tekrarlama

```powershell
flutter test integration_test/android_filter_test.dart -d DEVICE_ID --no-uninstall
# Gerçek Android limited seçiminde yalnız tek fixture varken:
flutter test integration_test/android_filter_test.dart -d DEVICE_ID --no-uninstall --dart-define=EXPECT_LIMITED=true --dart-define=EXPECT_COUNT=1 --plain-name 'fixture previews through production routes'
# Sistemin yatay görünümü ve 2.0 font ölçeği ayarlandıktan sonra:
flutter test integration_test/android_filter_test.dart -d DEVICE_ID --no-uninstall --dart-define=EXPECT_LIMITED=true --dart-define=EXPECT_LANDSCAPE=true --dart-define=EXPECT_LARGE_TEXT=true
```

SDK varsayılan uninstall davranışı uygulama verisini kaldırabileceğinden test komutunda bu flag korunur. Pending/UNKNOWN native işlem varken kurulum/kaldırma veya journal sıfırlama yapılmaz. Ekran yönü/font/USB açık tutma değerleri test öncesi kaydedilir ve finally içinde geri alınır. Test beklentisi varsayılan beş fixture'dır; gerçek limited seçimde EXPECT_COUNT ayrıca verilir. Ay kontrolü ilk yılı cihazın güncel yılından aldığı için bu fixture koşusu güncel yılda üretilmiş metadata bekler.

## UX klasörleri ve GitHub durumu

Kullanıcı kaldırma yetkisiyle dokuz tamamlanmış UX worktree ve yerel dal kaldırıldı. Her HEAD'in main'in atası olduğu doğrulandı. Değiştirilmiş/untracked 122 taslak dosyası önce yerel ZIP'e alındı; her ZIP girdisi SHA-256 ile doğrulandı. Güncel ana dal dokümanları ve commit geçmişi korundu; eski taslaklar tekrar GitHub'a push edilmedi. Arşiv repository'ye eklenmedi.

UX-01–09 (#38–46) CLOSED; son kontrolde assignee yok, author cerentolunay. Author alanı issue'yu oluşturan GitHub hesabını gösterir ve kapanış durumundan ayrıdır. UI/UX üst takibi #37 ve final UI-04 #50 uygulama işleri için açık kalır.

## Kabul sınırı

Bu çalışma FIL/izin/ortak görünüm kabulünü kaydeder. Tam MVP, swipe/review/result/history, kalıcı onboarding ve son performans kabulü tamamlanmış sayılmaz. UI-03 ve ilerideki ENG işleri ayrıca izlenir. ENG-08'in iOS adaptör/native kısmı bu Android oturumuyla kapanmaz. TalkBack kullanıcı tercihine göre kapalıdır; VoiceOver ve gerçek ekran okuyucu/katılımcılı test NOT RUN. Windows üzerinde iOS build/native kabulü yapılmadı.
## 11 Aralık güncel main doğrulaması

Taban f06ae856c420c1796e7f3fa2cbe420ec89f5e76b, ENG-11/12 dahil; ürün koduna bu PR'da müdahale edilmedi. Kilitli paket kurulumu ve statik analiz PASS; güncel host suite 265/265 PASS, exit 0. Önceki 222 sonucu güncel toplam diye raporlanmadı.

Aynı tablette gerçek limited beş-fixture izniyle, sistem font_scale=2.0 ve landscape altında normal route/native repository üzerinden 7/7 PASS, 52 saniye. Gerçek locale/Theme brightness/textScaler/viewport yönü assertion ile doğrulandı. Native ay/gün/boş aralık/iptal/geri ve TR/EN açık/koyu bu güncel kaynak üzerinde tekrarlandı. Bu küçük fixture koşusu ENG-11 büyük galeri/performance kabulü yerine geçmez.

Derleme 312,2 saniye sürdü; yeni bağımlılığın gerektirdiği SDK Platform 35 ilk kez kuruldu ve mevcut kabul edilmiş lisans kullanıldı. SDK XML 3/4, Java native-access ve photo_manager KGP uyarıları sürdü; build ve test exit 0. Native kurulumda --no-uninstall korundu. Finally içinde font 1.0, rotation/accelerometer 0 ve USB açık tutma 0 olarak başlangıç değerlerine dönüldü.

9 Aralıkta kullanıcı beş fixture iznini son kez geri vermişti; otomatik onay incelemesinin kullanım sınırı nedeniyle o oturumun son cihaz/commit komutu çalışmadı. 11 Aralıkta READ_MEDIA_IMAGES=false, READ_MEDIA_VISUAL_USER_SELECTED=true, gerçek beş sonuç ve journal pending=false/status=success ayrıca doğrulandı. Native tarih testi yalnız üretilmiş görselleri okudu; kişisel medya veya çöp kutusu dökümü alınmadı.
Son normal uygulama doğrulaması (11 Aralık): main.dart debug APK 29,5 saniyede exit0 derlendi ve journal doğrulaması sonrası install -r ile kuruldu. Normal Türkçe UI'da yalnız fixture albümü seçilip beş sonuç görüldü. Gerçek Android Home→uygulama dönüşü aynı process içinde eski önizlemeyi kaldırdı ve güvenli Home'a döndü. Son değerler: stay_on_while_plugged_in=0, font_scale=1.0, accelerometer_rotation=0, user_rotation=0. Native journal ve kullanıcı limited tercihi korundu. Tablet için gereken bu tur işlemler tamamlandı.