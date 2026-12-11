# Android cihaz regresyonu — 9 Aralık 2026

Kapsam: main e3a17d5 + ENG-09 c00da7d + UI-01 7787ba7 + UI-02 cd95e09. Entegrasyon dalı integration/android-regression; README çatışması iki tarafın açıklamaları korunarak çözüldü. Kullanıcının mevcut diğer worktree değişiklikleri korunur.

Cihaz: Samsung Galaxy Tab S9 FE+ (SM-X610), Android 16 / API 36. Flutter 3.44 / Dart 3.12, debug geliştirme kimliği. Yalnız yeni üretilmiş geometrik PNG'ler kullanılır; kişisel fotoğraf veya çöp kutusu dökümü alınmaz. Ekran okuyucu kullanıcının tercihine göre kapalıdır.

## Tekrarlanabilir testler

```powershell
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run tools/generate_design_tokens.dart --check
flutter analyze --no-pub
flutter test test --no-pub --reporter expanded
.\android\gradlew.bat -p android :app:testDebugUnitTest --console=plain
# Cihazın fotoğraf izni açık ve beş fixture görünürken:
flutter test integration_test/android_gallery_test.dart -d DEVICE_ID --no-uninstall
flutter test integration_test/android_ui_test.dart -d DEVICE_ID --no-uninstall
# Yalnız geliştirme uygulamasının fotoğraf izinleri kapatıldıktan sonra:
flutter test integration_test/android_ui_test.dart -d DEVICE_ID --no-uninstall --dart-define=EXPECT_READ=false --plain-name 'real Android permission'
```

Cihaz testleri varsayılan galeri iznini kendi başına açmaz. Test hazırlığında verilen ADB izinleri sistem penceresinin kullanıcı tarafından onaylandığına dair kanıt sayılmaz. Limited erişimde beş fixture'ın tamamı seçilmelidir; test başarısızlığını gidermek için kişisel medya seçilmez.

Flutter integration_test varsayılan olarak uygulamayı kaldırıp uygulama verisini/izinleri silebilir. Bu yüzden --no-uninstall kullanılır. Bekleyen/belirsiz çöp kutusu işlemi varken test kurulumu, kaldırma veya veri sıfırlama yapılmaz. Native trash testi bu otomatik koşulardan sonra, veriler korunarak ayrı yürütülür.

Fixture üretmek için Python gerekmez:

```powershell
dart run tools/create_device_fixtures.dart build/new-gallery-fixtures
dart run tools/create_device_fixtures.dart build/new-trash-fixture --trash
```

Üretici mevcut çıktı dizinini reddeder. Dosyaları önce ENG-05/06 belgelerinde belirtilen ayrılmış test albümlerine aktarın; cihazda aynı isimli dosyayı ezmeyin. Test bitince otomatik dosya silinmez veya çöp kutusu boşaltılmaz.

## Doğrulanan sonuçlar

- PASS: 195/195 birim/widget testi; ENG-09 ve UI-02 aynı kaynak ağacında.
- PASS: 5/5 Kotlin trash politikası testi, sıfır hata.
- PASS: statik analiz, dil üretimi, token --check.
- PASS: 4/4 gerçek Android galeri testi: beş ayrı 256×256 PNG, bilinmeyen byte boyutu, UTC tarih, native kimlikle resolve, beş farklı decode edilen thumbnail, 2/2/1 cursor, boş tarih filtresi ve eski izin revision'ının reddedilmesi. Probe üzerinden beş resim render edildi.
- PASS: 9/9 gerçek Android UI testi: izinli açılış + TR/EN × açık/koyu × normal/2× yazı; kaydırılan bileşen ekranlarında Flutter layout hatası yok.
- PASS: gerçek izinler ADB ile kapatılınca 1/1 ret durumu; uygulama permission ekranında kalır, kendiliğinden native izin isteği başlatmaz.
- FIX: probe metadata ayraçlarının bozuk Unicode görünümü düzeltildi; widget regresyonu ENG-09 c00da7d içinde.

İlk cihaz denemeleri izin hazırlığı ve dinlenmeyen autoDispose provider nedeniyle başarısızdı; test provider aboneliği eklendi ve izin hazırlanarak dört test yeniden geçirildi. SDK'nın test sonunda uygulamayı kaldırması --no-uninstall ile engellendi. İlk UI koşusu sürekli busy animasyonunda pumpAndSettle beklediği için durduruldu; kare ilerletme sınırlanarak son dokuz test geçirildi. Bir ret testi bağlantı koptuğunda çalışmadı; USB yeniden bağlandıktan sonraki koşu PASS. Önceki başarısız/yarım koşular başarı diye sayılmaz.

## Ayrı takip edilen doğrulamalar

PASS: kullanıcı native izin penceresini onayladı; sistem full erişim bildirdi. Yalnız bir üretilmiş ENG-05 fixture favori yapıldığında açık ekranda Favorite: yes gözlendi; bayrak 0 olarak geri yüklendi. ENG-06 tek fixture için uygulama içi vazgeçme ready, sistem iptali cancelled/verified=true, kullanıcı onaylı taşıma success/verified=true oldu. Read-only reconcile ve uygulamayı kapatıp yeniden açma sonrası success korundu. Fixture çöp kutusunda bırakıldı; kişisel çöp kutusu arayüzü açılmadı.

NOT RUN: gerçek limited seçim ve yeniden seçim. ADB ile READ_MEDIA_IMAGES kapatılıp VISUAL_USER_SELECTED açık tutulduğunda probe limited gösterdi; Manage selected photos sonrasında seçim penceresi açılmadan authorized döndü. Kullanıcı sistem ayarlarında da sınırlı seçim seçeneğini doğrulayamadı. Bu hazırlık limited picker başarısı veya gerçek sınırlı okuma kanıtı sayılmaz; ENG-08/#9 açık kalır. EXPECT_LIMITED=true cihaz test seçeneği bu cihaz koşusunda çalıştırılmadı.

TalkBack, VoiceOver, katılımcılı UX ve iOS native/build NOT RUN/BLOCKED. Windows'ta Mac/Xcode/bağlı iOS ortamı yok. Home ve sonraki ürün ekranları UI-02 kapsamında açık yer tutuculardır; bu testler tam ürünün tamamlandığı anlamına gelmez. UI-03/UI-04 ve gelecekteki ENG işleri açık kalır.

Java native-access, photo_manager KGP, SDK XML 3/4 ve Gradle deprecation uyarıları mevcut; doğrulanan komutlar exit 0. Üretim/release veya iOS uyumluluğu garantisi verilmez.

PASS: normal main.dart debug APK tablete install -r kuruldu; Türkçe welcome → Home → Ayarlar → Android geri → Home doğrulandı. Test ayarı stay_on_while_plugged_in başlangıçtaki 0 değerine döndürüldü. Journal ve fixture'lar korundu.


## 11 Aralık izin/filtre kabul güncellemesi

9 Aralık ilk limited denemesinin NOT RUN sonucu, sonraki kontrollü kullanıcı seçimiyle güncellendi: gerçek limited 1 fixture ve 1→5 genişletme, ayarlardan ret, same-process resume PASS. 11 Aralıkta güncel f06ae85 üzerinde 265 host ve 7 limited/landscape/2.0 font native test PASS. [Tarihli ayrıntılar](android-filter-acceptance.md). UI-04 tüm ürün kabulü ve ENG-08 iOS kapsamı açık kalır; TalkBack kullanıcının tercihine göre kapalıdır.
