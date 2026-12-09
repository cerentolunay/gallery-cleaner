# ENG-06: Android güvenli çöp kutusu prototipi

Issue: [#7](https://github.com/cerentolunay/gallery-cleaner/issues/7). Üretim köprüsü ve silme orkestrasyonu değildir; bunlar ENG-19/21/22 kapsamındadır.

## Kapsam ve çalıştırma

Flutter 3.44.0 / Dart 3.12.0 ile Android **debug** hedefinde çalıştırılır:

```powershell
flutter pub get --offline --enforce-lockfile
flutter run --debug --target lib/main_android_trash_spike.dart -d DEVICE_ID
```

Normal uygulama girişi korunur. Kanal yalnız Android uygulaması debuggable ise kurulur; release, iOS ve web için prototip desteği yoktur. Android API 30 altı unsupported döner; mevcut uygulamanın minSdk değeri değiştirilmedi.

İlk ENG-06 prototipi main (084c388) tabanında, ENG-05 PR #36 kodu kopyalanmadan bağımsız hazırlandı. 7 Aralık 2026 entegrasyonunda iki prototip aynı kaynak ağacında birleştirilip analiz, 44 Flutter testi, 5 Kotlin testi ve üç Android debug hedefiyle doğrulandı. Prototip tek fixture için kendi dar okuma yolunu kullanır; trash tarafı yeni Dart paketi gerektirmez. Birleşik manifestte aynı üç okuma izni birer kez bulunur. Birleşik APK cihaz testi ADB cihazı bağlı olmadığı için BLOCKED; ayrıntı docs/test-evidence.md içindedir.

## Test fixture'ı

```powershell
python tools/create_eng06_fixture.py build/eng06-fixture
adb -d shell mkdir -p /sdcard/Pictures/GalleryCleaner_ENG06_Fixtures
adb -d push build/eng06-fixture/eng06_fixture.png /sdcard/Pictures/GalleryCleaner_ENG06_Fixtures/eng06_fixture.png
adb -d shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Pictures/GalleryCleaner_ENG06_Fixtures/eng06_fixture.png
```

Üretici yalnız renkli geometrik PNG oluşturur ve mevcut çıktı dizinini ezmez. Gerçek kişisel fotoğrafla test yapılmaz. Tek uygun kayıt external_primary Images koleksiyonunda, RELATIVE_PATH=Pictures/GalleryCleaner_ENG06_Fixtures/, DISPLAY_NAME=eng06_fixture.png ve MIME_TYPE=image/png şartlarını sağlamalıdır. Sıfır veya birden çok eşleşme reddedilir. Sabit isim/klasör güvenlik yetkilendirmesi veya dosya içeriği doğrulaması değildir; bu klasör yalnız üretilmiş fixture için ayrılmalıdır.

Dart kanalı medya URI'si, native ID veya dosya yolu almaz/göstermez. Native tarafta ContentUris ile üretilen URI content/media/external_primary/images/media/pozitif-id sözleşmesiyle doğrulanır. Kişisel albümler veya genel galeri sorgulanmaz; fotoğraf içeriği, kimliği, yolu ve native hata mesajı loglanmaz.

## Kullanıcı onayı ve gerçek cihaz testi

1. “Request photo read permission” ile yalnız fotoğraf erişimini kullanıcı eylemiyle iste. Erişim yoksa taşımayı başlatma.
2. Fixture hazırsa “Review fixture trash request” düğmesine bas. Uygulama içi onayda “Keep fixture” seçilirse native istek sıfır olmalı.
3. Uygulama içi onayı ver. Android sistem penceresinde önce **İptal** seç. CANCELLED yalnız callback iptal ve aynı kayıt için IS_TRASHED=0 birlikte doğrulanırsa döner.
4. Yeni ve açık kullanıcı eylemiyle tekrar iste. Uygulama ve Android sistem onayını kullanıcı verir. Yalnız üretilmiş tek fixture çöp kutusuna taşınabilir.
5. SUCCESS yalnız onay callback'i ve aynı kayıt için IS_TRASHED=1 ile döner. İzin/görünürlük kaybı, eksik kayıt, bilinmeyen callback veya sorgu hatası UNKNOWN'dır; silme kanıtı sayılmaz.
6. Sistem çöp kutusunda fixture'ı kullanıcı elle kontrol edebilir; kişisel çöp kutusu içeriğinin dökümü alınmaz. Sistem görünümü doğrulanamazsa bunu NOT RUN olarak kaydet. Geri yükleme veya dosya tutma süresi garanti edilmez.
7. “Reconcile without retry” yalnız önceden doğrulanan sabit URI'nin IS_TRASHED değerini sorgular. Çöp kutusu isteğini tekrar göndermez.

Gerçek cihazda çöp kutusuna taşıma için ayrıca açık test onayı alınır ve sistem onayı kullanıcıya bırakılır. Fixture otomatik temizlenmez, kalıcı silmeye başvurulmaz.

## Güvenlik ve recovery sınırı

- MediaStore.createTrashRequest(..., true) dışında yazma/silme API'si kullanılmaz. File.delete, createDeleteRequest, ContentResolver.delete veya kalıcı silmeye fallback yoktur.
- Bir anda tek native işlem; izin isteğiyle veya başka trash isteğiyle çakışma busy döner.
- İşlem ve doğrulanmış URI, sistem penceresi açılmadan önce özel SharedPreferences journal'ına commit edilir. Commit başarısızsa pencere açılmaz. Bu prototip journal'ı üretim Drift tasarımının yerine geçmez.
- Başlatma istisnası, process death veya Activity kaybı journal'ı unresolved bırakır. Yeni istek engellenir; otomatik retry yoktur. Aynı son operationId tekrar gelirse istek yeniden gönderilmez.
- Dart 45 saniyede yanıt alamazsa UNKNOWN döner; bu sistem işleminin iptal edildiği anlamına gelmez. Native journal ve tek işlem engeli korunur.
- Sonuç yalnız doğrulanmış başarı/iptalde resolved olur. UNKNOWN için explicit reconcile yalnız IS_TRASHED=1 kanıtıyla başarıya geçebilir; IS_TRASHED=0 veya görünmezlik kayıp callback'i iptal olarak çözmez.
- Önceden doğrulanmış iptal sonrasında yeni açık onaylı deneme yapılabilir. Doğrulanmış başarıdan sonra bu tek-fixture spike yeniden istek başlatmaz.
- Journal'ı veya uygulama verisini sıfırlayarak belirsiz işlemi gizleme. Fixture dosyasını aynı isimle değiştirip üretim idempotency garantisi varsayma.
- Activity Result için FlutterActivity'nin onActivityResult hook'u kullanılır; modern Activity Result kaydı ve tam lifecycle entegrasyonu ENG-19 kapsamıdır.
- Medya sorgusu prototipte tek fixture ile sınırlı platform thread'indedir; üretimde I/O yürütme ve lifecycle tasarımı ayrıca ele alınır.

## Otomatik testler

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub --target lib/main_android_trash_spike.dart
cd android
.\gradlew.bat :app:testDebugUnitTest --console=plain
```

Dart kanal testleri hatalı/sürümsüz yanıt, doğrulanmamış sonuç, native hata, onaysız çağrı ve read-only reconcile yolunu kapsar. Widget testleri uygulama onayını, iptalini ve çift tıklama kilidini doğrular. Saf Kotlin politika testleri callback + IS_TRASHED kombinasyonlarını, URI ve işlem kimliği sınırlarını doğrular; gerçek MediaStore veya journal/process death testlerinin yerine geçmez.

## Resmi kaynaklar

- [MediaStore.createTrashRequest](https://developer.android.com/reference/android/provider/MediaStore#createTrashRequest(android.content.ContentResolver,%20java.util.Collection%3Candroid.net.Uri%3E,%20boolean))
- [IS_TRASHED](https://developer.android.com/reference/android/provider/MediaStore.MediaColumns#IS_TRASHED)
- [QUERY_ARG_MATCH_TRASHED](https://developer.android.com/reference/android/provider/MediaStore#QUERY_ARG_MATCH_TRASHED)
- [FlutterActivity onActivityResult](https://api.flutter.dev/javadoc/io/flutter/embedding/android/FlutterActivity.html)

### 9 Aralık 2026 cihaz sonucu güncellemesi

[Birleşik Android regresyonu](../android-device-regression.md) ve [test kanıtı](../test-evidence.md) bu belgedeki önceki NOT RUN kaydını günceller. Android tablette tam erişim, beş farklı fixture/thumbnail ve Unicode metadata, native favori bildirimi, izin ret gate'i ve journal'lı sistem çöp kutusu iptal/onay doğrulandı. Gerçek limited seçim penceresi doğrulanamadı; iOS/TalkBack/VoiceOver kabulü yapılmadı. Geçmiş tarihli NOT RUN/BLOCKED kayıtları sonraki cihaz testinin yapılmadığı anlamına gelmez.