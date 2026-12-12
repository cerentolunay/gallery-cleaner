# ENG-25 — Kalıcı uygulama tercihleri

## Sözleşme ve varsayılanlar

Tercihler `features/settings` içinde saf Dart domain, application controller,
Drift data adaptörü ve Settings sunumu olarak ayrılır. Ekran DB veya native API
çağırmaz; izin ekranına geçiş `onPermission`, geri dönüş `onBack` callback'i
üzerinden uygulama katmanına bırakılır.

Mevcut v1 `settings(key,value)` tablosu kullanılır. Şema sürümü, frozen şema,
migration ve paket bağımlılıkları değiştirilmez.

| Anahtar | Geçerli değerler | Eksik/geçersiz kayıtta okunan değer |
|---|---|---|
| `preferences.v1.theme` | `system`, `light`, `dark` | `system` |
| `preferences.v1.language` | `system`, `tr`, `en` | `system` |
| `preferences.v1.welcomeCompleted` | `true`, `false` | `false` |

Tema varsayılanı onaylı [tasarım teslimindeki](design/handoff.md) Sistem
kararıdır. Dil için Sistem, mevcut cihaz dili davranışını korur:
`AppLanguage.system.code == null`; açık TR/EN tercihi sırasıyla `tr`/`en`
döndürür. `MaterialApp` locale/theme bağlantısının doğrulanması uygulama
entegrasyonuna aittir; bu domain dönüşümü tek başına ekranda dilin değiştiği
kanıtı değildir.

Enum değerleri büyük/küçük harf dahil tam eşleşmeyle okunur. Yalnız tam `true`
değeri onboarding tamamlandı sayılır. Okuma sırasında bozuk değerler düzeltilmez;
bilinmeyen anahtarlar ve gelecekteki sürüm kayıtları korunur. Kullanıcının açık
tercihi yalnız ilgili bilinen anahtarı değiştirir.

## Yazma ve hata davranışı

`PreferencesRepository` şu dört işlemi sunar:

- `read()` güncel tercihleri okur.
- `setTheme(theme)` yalnız tema anahtarını değiştirir.
- `setLanguage(language)` yalnız dil anahtarını değiştirir.
- `markWelcomeComplete()` tamamlanmayı kalıcı olarak `true` yapar.

Repository işlemleri sırayla yürür. Her yazma transaction içinde mevcut anahtarı
kontrol eder, gerekirse upsert yapar ve güncel tercihlerin tamamını yeniden okur.
Diğer alanların eski bir kopyasıyla bütün kayıtlar yeniden yazılmaz; ardışık veya
eşzamanlı tema/dil değişiklikleri birbirini geri almaz. Aynı değer yeniden
istenirse gereksiz upsert yapılmaz.

Welcome tamamlanması tek yönlü ve idempotent'tir. Ürün portunda welcome reset
işlemi yoktur. Repository'nin bu metodu, açık Devam eyleminin kalıcı kaydını
sağlamak içindir; onboarding ekranı/launch source bağlantısının ayrıca
doğrulanması gerekir.

`PreferencesController` ilk okuma, refresh ve yazmaları sıraya koyar. State içinde
son onaylanmış `value`, `loading`, `saving`, `failure` ve load/save problem türü
bulunur. Yeni tema veya dil, yalnız başarılı repository yanıtından sonra
yayımlanır. Bekleyen veya başarısız kayıtta önceki onaylı seçim korunur; ilk
okuma başarısızsa uydurma kayıtlı tercih gösterilmez. Kapanan scope'a geç gelen
yanıt state yayımlamaz.

DB hatası `Failure.storageUnavailable` olarak döner; private hata metni UI'ye
taşınmaz. Settings içindeki Tekrar dene eylemi **yalnız yeniden okur**; önceki
yazmayı otomatik tekrar etmez. Commit yanıtı kaybolmuşsa diskteki gerçek değer
sonraki başarılı okumada görülür; hata, kesin olarak hiçbir yazma olmadığı
şeklinde sunulmaz.

## Settings ekranı

Tema ve dil ayrı radio gruplarıdır. Kaydetme/yükleme sırasında tercih kontrolleri
pasif, mevcut onaylı seçim görünür kalır. Hata ve yükleme metinleri yerelleştirme
anahtarlarıyla sunulur. Ekran dikey kaydırılabilir, SafeArea kullanır ve tablet
içeriğini 608 mantıksal piksele sınırlar. Başlıklar semantik olarak etiketlidir;
radio grupları klavye ve erişilebilirlik davranışını Flutter bileşeninden alır.
[RadioGroup resmi belgesi](https://api.flutter.dev/flutter/widgets/RadioGroup-class.html),
[RadioListTile resmi belgesi](https://api.flutter.dev/flutter/material/RadioListTile-class.html).

Favori koruma, gizlilik ve geçmiş saklama metinleri bilgilendirmedir. Favori
korumasını kapatan bir kontrol, geçmiş/veri sıfırlama, hesap veya backend
işlemi yoktur. Bu ekran galeriye, fotoğraflara veya native çöp kutusu köprüsüne
erişmez. Fotoğraf izni eylemi izin yönetimi ekranına yönlendirilir; kendiliğinden
izin penceresi açmaz.

## Doğrulama sınırları

Yeni testler gerçek SQLite close/reopen, eksik/bozuk anahtarlar, bilinmeyen
kayıtların korunması, bağımsız patch'ler, DB yazma reddi, welcome idempotency,
controller sıralaması ve başarısız/bekleyen kayıt durumlarını kapsar. Widget
senaryoları TR/EN, açık/koyu, 320 piksel, %200 metin, radio etiketleri ve dokunma
hedeflerini içerir. Gerçek sonuçlar [teslim kaydında](eng-25-delivery.md) yer alır;
testlerin yazılmış olması çalıştırıldıkları anlamına gelmez.

Gerçek Android yeniden açılış, sistem tema/dil değişimi, izin ayarlarından dönüş
ve TalkBack kontrolleri **NOT RUN**. iOS derleme, iPhone kalıcılık/izin ve
VoiceOver kontrolleri Mac/Xcode ve cihaz erişimi olmadan **BLOCKED**. Host widget
semantik testi gerçek ekran okuyucu kabulünün yerine geçmez.
