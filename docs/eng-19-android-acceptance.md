# ENG-19 — Güncel main üzerinde Android kabulü

12 Aralık 2026; issue [#20](https://github.com/cerentolunay/gallery-cleaner/issues/20).
Taban main `2466af867922aa2de3ac263f4a0206c843ee02d4` (PR #71).
Bu kayıt, önceki telefon/snapshot tesliminden ayrıdır: cihaz Samsung SM-X610
Android 16 / API 36 tablettir. Önceki ENG-16–18 kabul kanıtları korunur.

## Güvenli başlangıç

- ADB yetkisi doğrulandı; eski ENG-06 journal pending=false/status=success.
- Yeni köprü makbuz dizini başlangıçta yoktu; bekleyen üretim işlemi yoktu.
- Okuma izni önceki beş ENG-05 fixture ile limited; tam galeri izni verilmedi.
- Kullanıcı yalnız yeni 100 sentetik ENG-19 görseli için ayrıca test onayı verdi.
  Android'in sistem iptal/onay düğmeleri kullanıcıya bırakıldı.
- Debug yardımcı yalnız kendi ürettiği 100 cyan/magenta PNG'yi, özel katalog,
  ayrılmış albüm, MIME ve orijinal byte hash kontrolüyle kullanır. Kişisel medya
  enumerate edilmez; medya kimlikleri/URI/path/ham exception kayda alınmaz.
- Yalnız adb install -r kullanılır. Uninstall, app-data clear veya journal silme
  fallback'i yoktur. Belirsiz native işlem varken APK değişimi engellenir.

## Şimdiye kadarki gerçek sonuçlar

| Kontrol | Sonuç |
|---|---|
| Güncel main codegen/l10n/analyze | PASS; analiz sorun yok |
| Güncel main tüm host testleri | 792/792 PASS |
| Uygulama içi Keep fixtures | PASS; native kayıt 0, sistem isteği yok |
| İlk Android sistem iptali | PASS; 100 CANCELLED, 0 UNKNOWN, kalıcı callback |
| Eşzamanlı ikinci istek | PASS; Concurrent request: busy |
| 60 s Dart zaman aşımı | UNKNOWN gösterdi; tekrar istek gönderilmedi |
| İptalden sonra açık read-only reconcile | PASS; 100 CANCELLED, 0 UNKNOWN |
| İlk callback düzeltmesi Kotlin testleri | 29/29 PASS |
| Fiziksel kimlik ve launch-aware lease testleri | 35/35 PASS |
| Hatalı double sürüm regresyonu | Önce FAIL; int doğrulaması sonrası 18 kanal testi PASS |
| Son kaynak tüm host/native analiz ve APK | 794/794 host, 35/35 Kotlin PASS; analiz temiz; iki APK PASS |
| Activity recreation + sistem iptali | PASS; aynı process, yeni ekran; 100 CANCELLED, 0 UNKNOWN |
| 100 öğelik sistem onayı/IS_TRASHED | PASS; 100 SUCCESS, 0 UNKNOWN; ikinci istek busy |
| Normal APK'ya dönüş/ayarların geri alınması | PASS; önceki 5 fotoğraflık oturum ve limited izin korunuyor |

Bu Android köprü kabulü tamamlandı; teslim/temiz checkout sonuçları aşağıya eklenir. API<30 fiziksel cihaz,
başka üretici, gerçek OS-process-death-during-prompt ve iOS bu koşuda NOT RUN /
BLOCKED kalır. Fake/core testleri bu cihaz kabullerinin yerine geçmez.

Loglar Git dışında `build/eng19-current/` altındadır. Bir test hatası veya yarım
kalan komut başarılı diye sunulmaz; ilk yeni kanal testi hatası korunmuştur.
PowerShell'in yerel betik execution-policy engeli kurulumdan önce durdu;
yalnız child süreçte Bypass kullanıldı, bilgisayarın kalıcı politikası değişmedi.
İlk no_backup okumasında dizin yoktu; üst dizinden yokluğu doğrulandı.

Ürün taşıma kapısı kapalı kalır. Yeni native kontrol, bitmiş/yayıma hazır ürün
veya bütün Android cihazlarda 100 öğe garantisi olarak sunulmaz.
## Kalıcılık, son durum ve kapsam sınırı

Terminal native makbuzlar: 2 iptal + 1 başarı, 0 unresolved; üç callback kalıcı.
Son iki işlemde bütün 100 öğenin fiziksel kimliği kaydedilmiş. İlk iptal,
identity alanı eklenmeden önceki APK ile yapıldı; eski terminal receipt'in yeni
APK tarafından korunması ve dönmesi ayrıca doğrulandı.

Gerçek force-stop ve yeni process açılışından sonra hash doğrulamalı aynı katalog
ile read-only reconcile **100 SUCCESS / 0 UNKNOWN** döndürdü; yeni sistem
penceresi veya native kayıt oluşmadı. Bu, prompt sırasında process kill değildir.
Native receipt özeti süreç açılışından ve normal APK'ya dönüşten önce/sonra aynı:
`75213B0E9021040CD19D77E350751821E3FAB12D02C80E16145D71E0A4893D5F`.
Eski ENG-06 journal hash'i başlangıçla aynı; eski journal'a yazılmadı.

Normal lib/main.dart APK veriler korunarak geri kuruldu. Yeni main'in tek seferlik
bilgilendirme ekranından Devam ile ana ekran açıldı; eski oturum 5 fotoğraf ve
4. konum bilgisiyle korundu. Selected-media granted=true, READ_MEDIA_IMAGES=false;
tam galeri erişimi verilmedi. stayAwake=0, fontScale=1.0, rotation=0 ve
accelerometerRotation=0 başlangıçla aynı. TalkBack kapalı bırakıldı.

Test APK SHA-256:
`85A693744DB50D2276162087317D894B39EFF9AA03F884717E087A82AE91E89E`.
Geri kurulan normal APK SHA-256:
`CA91A0C2B5F3FC060BBA9DB3678385A847C075B4693F2830C4A55D2CF9A577CA`.
Bu artefact'lar son native/Dart kaynağını içerir; sonraki belge değişiklikleri
APK kaynaklarını değiştirmez. Yerel build klasörü Git'e eklenmez.

Normal uygulama açılışı tamamlanmadan yapılan ilk UI-helper çağrıları foreground
korumasında durdu; başka uygulama ekranı okunmadı veya tıklanmadı. Açılış sonrası
aynı adımlar başarıyla tamamlandı. İlk yeni double-version regresyonu 17 PASS /
1 FAIL verdi; int kontrolü sonrası 18/18 PASS. Fail logu korunur.

Temiz checkout / commit ve GitHub CI sonuçları teslimden önce kaydedilecek.