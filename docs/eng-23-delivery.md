> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-23 — Kalıcı oturumdan devam teslimi

## Kapsam ve yerel durum

`feature/eng-23`, önceki yerel ENG-22 ve bağımlılıkları üzerine geliştirilir.
Home kayıtlı active/paused/review oturumlarını DB'den sayfalı gösterir. Kullanıcı
Devam veya erişilemeyen öğeyi atla dediğinde güncel izin, scope ve kalıcı cursor
yeniden kontrol edilir. Yeni fotoğraf eski snapshot'a eklenmez; erişilemeyen
öğe atlandığında karar/event uydurulmaz. Unresolved sistem işlemi önce güvenli
recovery/result yolunda tutulur.

Kaynak uygulaması ve ilk analiz tamamlandı; **nihai doğrulama PENDING**.
İlk tam test koşusu **713 PASS / 5 FAIL** verdi; düzeltmeler sürüyor. Bu ilk
sonuç başarı diye sunulmaz. Commit/push/PR/merge/issue kapanışı, yeni commit'in
temiz checkout doğrulaması veya cihaz kabulü yapılmış sayılmaz.

## Dosyalar ve teknik gerekçe

| Dosya / grup | Sonuç |
|---|---|
| `lib/features/cleaning/domain/resume_repository.dart` | Saf Dart ResumeCursor/Page/Outcome ve activate/skip portu |
| `lib/features/cleaning/data/drift_resume_repository.dart` | 20 varsayılan/50 maksimum keyset sayfa; mevcut snapshot ve cursor için transaction/CAS |
| `lib/features/cleaning/application/resume_session.dart` | Açık devamda yeniden izin/resolve kontrolü; yalnız doğrulanmış erişilemezlikte cursor atlama |
| `lib/features/cleaning/resume_providers.dart` | Repository/use case ve autoDispose kayıtlı oturum sayfa composition'ı |
| `lib/features/cleaning/application/swipe_controller.dart` | Ortak write/native kilidi, permission/scope pin, resume/skip ve projection yenileme |
| `lib/features/cleaning/session_providers.dart` | Üretim lifecycle resume girişinin güvenli application akışına bağlanması |
| `lib/app/data/drift_launch_state_source.dart` | Cold-start için DB metadata projeksiyonu; unresolved işlem önceliği |
| `lib/app/navigation/launch_controller.dart` | Discovery composition ve recovery kesinleştikten sonra başlangıç verisini yeniden okuma |
| Home, `SavedSessionsSection`, uygulama route ve swipe sunumu | Kayıtlı oturum kartları, açık eylemler, safe navigation ve erişilemeyen öğe yolu |
| `lib/l10n/` ve ilgili testler | TR/EN oturum/pozisyon metinleri, repository/controller/screen/launch regresyonları |
| `docs/resume-sessions.md`, bu teslim belgesi | Sözleşme, doğrulama sınırları ve PR taslağı |

Mevcut v1 tabloları, frozen şema ve paket kararları korunur. Fotoğraf, hesap,
backend veya yeni native API eklenmez. Welcome tamamlanmasının kalıcılığı bu
ENG-23 keşfinden ayrı ENG-25 kapsamıdır.

## Güvenlik ve tutarlılık

- `Success(null)` yalnız mevcut erişim altında erişilemeyen referans demektir;
  silme/başarı kanıtı sayılmaz. Snapshot item'ı ve NULL kararı korunur.
- Cursor/revision/status/current identity toplam/ordinal ile tekrar karşılaştırılır;
  stale karşılaştırma veya SQL hatası karar geçmişini değiştirmez.
- Aktif/paused listede yeni galeri fotoğrafı aranmaz; mevcut toplam sabittir.
  Güncel fotoğraflar yeni temizlik oturumuyla incelenir.
- Permission revision ve gallery scope işlem boyunca sabittir. Recovery/native
  yürütmeyle ortak sahiplik kilidi vardır; geç cevap başka route'a taşımaz.
- Bitmemiş işlem, recoveryRequired/executing oturum veya ilgili native geçmişi
  resume/skip yazımını engeller. Otomatik native çağrı, kalıcı silme, background
  retry ya da journal temizleme yoktur.
- Fotoğraf kimliği/album native kimliği, içerik ve yol UI/log mesajlarına çıkmaz.

Tam davranış ve sınırlar [resume sözleşmesindedir](resume-sessions.md).

## Yerel doğrulama

| Kontrol | Kayıtlı sonuç |
|---|---|
| `flutter analyze --no-pub` | **PASS**, 6.1 s; `build/eng23/analyze.log` |
| İlk tam host test koşusu | **713 PASS / 5 FAIL — FAIL**; test DB kapanışı ve ekran görünürlüğü düzeltildi |
| `flutter test --no-pub` (hedefli 5 dosya) | **106 PASS**, 11.3 s; `build/eng23/focused23.log` |
| `flutter test --no-pub --reporter expanded` | **718/718 PASS**, 27.3 s; `build/eng23/test.log` |
| Pub/l10n/format | Offline kilitli pub get, gen-l10n ve format **PASS**; codegen/token son toplu doğrulamada |
| Normal Android debug APK | ENG-22 tabanı PASS; ENG-23 sonrası son toplu derleme bekleniyor |
| Yeni commit/temiz checkout/manifest/hash | PENDING; mevcut olmadığı için iddia edilmez |
| Android gerçek force-stop/izin/lifecycle | **NOT RUN** |
| iOS/macOS derleme ve iPhone lifecycle | **BLOCKED** — Mac/Xcode ve cihaz doğrulaması yok |

Yeni repository/application testleri; DB keşfi, sabit snapshot, cursor atlama,
NULL kararların korunması, stale giriş, erişim kaybı, iki aşamalı permission
kontrolü, transaction rollback, global native kapıları, keyset sıralaması,
Undo'nun NULL öğeyi yeniden ziyaret etmesi, single-flight ve SQLite dosyasının
kapatılıp yeniden açılmasını içerir. Screen/launch/navigation regresyonları
bu 718 testlik pakette doğrulandı. Yazılmış test, geçmiş ENG sonucu veya temiz analiz tek
başına nihai suite başarısı değildir. İlk başarısız koşular son kayıtta korunur;
assertion kaldırma/skip ile kapatılmaz.

## Manuel kabul — NOT RUN / BLOCKED

Yalnız üretilmiş fixture'larla Android cihazda doğrulanacaklar:

1. Bir fixture oturumunda birkaç karar kaydet; sabit toplam/cursor'u not et,
   uygulamayı force-stop edip veriyi temizlemeden yeniden aç. Açık Devam aynı
   kayıtlı pozisyonu ve kararları kullansın; kendiliğinden karar/native istek
   oluşmasın.
2. Fixture öğesini uygulama dışında erişilemez yap; Devam/Atla akışında UI
   çökmesin, cursor kalıcı ilerlesin. Öğe snapshot'ta ve NULL kararda kalsın;
   tutulmuş/silinmiş sayılmasın.
3. İzin reddi, sınırlı seçimin değişmesi ve library epoch değişimi sırasında
   devamı durdur; geç cevap eski ekrana dönmesin. İzin tekrar verildiğinde
   yalnız açık kullanıcı eylemiyle yeniden değerlendirilsin.
4. Eski oturumdan sonra yeni fixture ekle; eski snapshot toplamı değişmesin.
   Review kaydı Review'a, unresolved işlem salt okunur recovery/result'a açılsın.
5. Çoklu kayıtlı oturum sayfaları, çift dokunma, büyük yazı, küçük ekran,
   azaltılmış hareket ve TalkBack ile açık eylemleri kontrol et.

Bu adımlar **NOT RUN**; cihazda veri temizleme/kişisel fotoğraf testi yapılmadı.
iOS/iPhone/VoiceOver **BLOCKED**. Üretim taşıma kapısı false kalır; ENG-19–22
sistem onayı ve platform kabulünün yerine bu host geliştirmesi geçmez.

## PR açıklaması taslağı

**Başlık:** `feat: discover and resume persisted sessions safely (ENG-23)`

Cold start, kayıtlı oturum metadata'sını DB'den keşfeder; Home active/paused/review
oturumlarını 20'lik keyset sayfalarında sunar. Açık Devam/Atla eylemi izin ve
galeri scope'unu sabitleyip mevcut referansı yeniden kontrol eder. Erişilemeyen
öğede yalnız cursor/revision CAS ile ilerler; item üyeliği, NULL kararı ve karar
event'leri korunur. Yeni fotoğraflar eski snapshot'a eklenmez. Unresolved native
işlem recovery kapısında kalır; hiçbir native istek tekrar gönderilmez.

Doğrulama: analiz temiz, hedefli 106 ve tam 718/718 host test PASS. İlk tam
koşudaki 5 hata düzeltildi. Gerçek Android force-stop/izin kabulü NOT RUN, iOS BLOCKED.
Şema/paket/native değişikliği veya veri temizleme yoktur. Bu metin PR açıldığı,
dalın yayımlandığı veya issue'nun kapandığı anlamına gelmez.
