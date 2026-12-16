# Gallery Cleaner · Kullanıcı akışları

15 Aralık 2026 · Swiss Modern × Everyday Blue · [Navigasyon](NAVIGATION.md) · [Ekranlar](screens.md)

## Ekran ve yol envanteri

Güncel 12 görünüm ve GoRouter yolları [NAVIGATION.md](NAVIGATION.md#route-envanteri) içinde tek yerde tutulur. Home/Geçmiş/Ayarlar ekran durumunu korur. Giriş, filtre, swipe, review ve sonuç sekme kabuğunun dışındadır.

```mermaid
flowchart TD
  Start([Açılış]) --> Load[Başlangıç kayıtlarını oku]
  Load --> Pending{Çözülmemiş işlem?}
  Pending -->|Evet| RES[Salt okunur sonuç / recovery]
  Pending -->|Hayır| First{Onboarding tamam mı?}
  First -->|Hayır| ONB[Üç sayfa veya Atla]
  ONB --> Gate{Erişim geçerli mi?}
  First -->|Evet| Gate
  Gate -->|Hayır| PER[İzin açıklaması]
  PER -->|Kullanıcı ister| OSREAD[Sistem fotoğraf erişimi]
  OSREAD --> Gate
  PER -->|Şimdi değil| SET[Ayarlar sekmesi]
  Gate -->|Tam veya limited| HOM[Ana Sayfa sekmesi]
  HOM <--> HIS[Geçmiş sekmesi]
  HOM <--> SET
  HIS --> RES
  SET -->|Erişimi yönet| PER
  HOM -->|Yeni / Albümler / Tarih| FIL[Fotoğraf seçimi]
  FIL -->|Geçerli kapsam| SWP[Swipe kararları]
  HOM -->|Kayıtlı oturuma devam| Validate{Erişim / kayıt / öğe kontrolü}
  Validate -->|Aktif / duraklatılmış| SWP
  Validate -->|İnceleme| REV[Aday inceleme]
  Validate -->|İşlem / recovery| RES
  SWP -->|İncele| REV
  SWP -->|Kapat / geri| HOM
  REV -->|Geri| SWP
  REV -->|Cursor kalmadıysa geri| HOM
  REV -->|İşlem / recovery| RES
  REV -->|Uygun aday| Confirm[Ayrı uygulama onayı]
  Confirm -->|Vazgeç| REV
  Confirm -->|Açık onay ve ürün kapısı| OSTRASH[Sistem yetkilendirmesi]
  OSTRASH --> RES
  RES --> HOM
```

## Karar ve sistem işlemi

| Senaryo | Uygulanan akış ve sınır |
|---|---|
| İlk kullanım | Açılış kayıt/mevcut erişimi kontrol eder. Üç sayfa, Atla/Başlayalım; sistem izni kendiliğinden açılmaz. |
| Denied / restricted | PER'de uygun istek/ayarlar/yenile. Şimdi değil Ayarlar'a gider; korunan route izin kapısını geçmez. |
| Limited / seçim değişimi | Yalnız seçili medya; destekleniyorsa yönet. Dönüşte revizyon değişir, eski görsel/geç sonuç kabul edilmez. |
| Filtre | Tümü/Albüm/Tarih → uygula → sayfalı önizleme. Albüm+tarih birleşebilir; Tümü temizler. Boş albüm seçimi tüm galeri değildir. |
| Karar | Sağa/Sakla veya sola/Aday aynı engine/application yoludur: tek yerel kayıt, sıfır native taşıma. Decode/uygunluk korunur. |
| Undo | Son uygun karar geri gelir; kayıt/geçişte ikinci eylem yok. Hatalı kayıt başarı gibi ilerlemez. |
| Duraklat / devam | Kapat/geri cursor ve kararları saklar. Home'dan erişim/durum tekrar doğrulanır; yeni session yaratılmaz. |
| Review | Tek adayı çıkar veya tümünü ayrı onayla iptal. Ayrıntı salt okunur. Uygun aday yoksa işlem kapalı. |
| Çift onay | Ayrı uygulama dialogu, sonra açık onay ve mevcut ürün/platform kapılarıyla tek native istek. Geri/vazgeç istek değildir. |
| Sonuç | Başarı/iptal/hata/kısmi/UNKNOWN ayrıdır. Boyut potansiyeldir; boş alan garantisi yoktur. Result salt okunurdur. |
| Recovery | Açılışta öncelikli; yalnız önceki durum sorgulanır. UNKNOWN retry/kalıcı silme yolu açmaz. |
| Geçmiş / ayarlar | Metadata listesi ve kilitli temizleme fotoğraf silmez. Tercih kaydı doğrulanmadan başarı sayılmaz. |

## Gereksinim izlenebilirliği

| Gereksinim | Görünüm / kontrol | Kanıt türü |
|---|---|---|
| İzin / kapsam | ONB/PER, route gate, scope revision | Permission/router/application regresyonu; platform kabulü ayrı |
| Filtre / paging | FIL, gerçek metadata, lazy önizleme | Filtre/read-scope/paging testleri, album golden |
| Swipe / Undo | SWP, ortak gesture/button yolu | Eligibility/decode/animation lock/Undo regresyonları |
| Aday | REV, çıkarma/iptal/zoom | Review/recovery-scope testleri, golden |
| Güvenli işlem | Uygulama → OS → RES | Confirmation/native safe-trash testleri; golden native kanıt değildir |
| Devam / recovery | HOM → SWP/REV/RES | Admission/persistence/UNKNOWN testleri |
| Gerçek sonuç | RES/HIS | Kalıcı count/status/byte; sahte yüzde yok |
| Tema / dil / yerleşim | Bütün görünümler | Tema/l10n/dar-büyük-yazı/golden; screen-reader cihaz kabulü ayrı |
| Çevrimdışı / gizlilik | Yerel varlıklar ve portlar | Asset kaydı, hassas log/native gizlilik kontrolleri |

Gerçek komutlar [test-evidence.md](../test-evidence.md); farklar ve NOT RUN/BLOCKED [raporda](UI_REDESIGN_REPORT.md). Eski tarayıcı prototip kontrolü yeni Flutter veya cihaz testi sayılmaz.
