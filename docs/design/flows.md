# UX-02 · Navigasyon ve kullanıcı akışları

[UX-02 #39](https://github.com/cerentolunay/gallery-cleaner/issues/39) · Taslak · [Spesifikasyon](UI_UX_DESIGN_SPEC.md) · [Wireframe export](wireframes/index.html)

## Ekran ve yol envanteri

| ID | Taslak yol veya sunum | Giriş | Çıkış ve geri davranışı |
|---|---|---|---|
| ONB | /welcome · sayfa | İlk açılış | Devam → PER. Geri → platform çıkış davranışı |
| PER | /permission · sayfa | İlk kullanım, Ayarlar veya izin kaybı | Tam ya da kısıtlı erişimde HOM. Reddedildiyse açıklama ve ayarlar. Geri → önceki güvenli ekran veya çıkış |
| HOM | /home · kök sayfa | İzin kontrolü ve normal açılış | Yeni → FIL. Devam → yeniden izin/öğe kontrolü, ardından kayıtlı SWP veya REV. Geçmiş veya ayarlar ayrı yollar |
| FIL | /filter · sayfa | HOM → yeni oturum | Uygula → erişilebilir sonuç varsa SWP. Boş sonuçta filtreyi değiştir. Geri → HOM |
| SWP | /session/:id · sayfa | Geçerli filtre veya devam | İncele → REV. Android geri, iOS geri hareketi ve üst geri düğmesi kararı kaydedilmiş oturumu duraklatıp HOM’a döndürür |
| REV | /session/:id/review · sayfa | SWP → incele veya kayıtlı review’a devam | Aday çıkar veya tümünü iptal et. Geri → SWP. Bir aday varsa açık onaya geç |
| REV-CONFIRM | REV üzerinde uygulama modali | Uygun, yeniden doğrulanmış adaylar | Vazgeç veya geri → REV. Açık onay → OS-AUTH. Modal dışına dokunma onay vermez |
| OS-AUTH | Sistem tarafından sunulan katman | Açık uygulama onayı sonrası | Sistem iptali → RES-CANCELLED. Tamamlanma → RES-BUSY veya doğrulanmış sonuç. Kontroller işletim sistemine aittir |
| RES | /session/:id/result · sayfa | Sistem dönüşü veya bekleyen işlem kaydı | Bitti → HOM. Geçmiş → HIS. İşlem sürerken ikinci istek kapalı. Bilinmeyen sonuçta yalnız durumu kontrol et veya çık |
| HIS | /history · sayfa | HOM veya RES | Sonuç özeti → RES salt okunur. Geri → geldiği ekran |
| SET | /settings · sayfa | HOM | Dil, görünüm, erişim ve favori koruması bilgisi. Sistem ayarlarından dönüşte izin yenilenir. Geri → HOM |

İlk açılış ONB ile başlar. Sonraki açılışlar önce erişimi kontrol eder. Geçerli erişim varsa HOM ve varsa devam kartı görünür. Çözülmemiş işlem varsa HOM’dan yalnız doğrulama durumuna gidilir. Oturum verisi korunur ve inceleme/aday eylemleri izin geri geldiğinde yeniden değerlendirilir. Native işlem üzerindeki geri hareketini sistem yönetir.

```mermaid
flowchart TD
  Start([Açılış]) --> First{İlk kullanım?}
  First -->|Evet| ONB[ONB]
  ONB --> PER[PER]
  First -->|Hayır| Gate{Erişim geçerli mi?}
  Gate -->|Hayır| PER
  Gate -->|Tam veya kısıtlı| HOM[HOM]
  PER -->|Tam veya kısıtlı| HOM
  PER -->|Reddedilmiş veya restricted| Access[İzin açıklaması ve sistem ayarları]
  HOM -->|Yeni| FIL[FIL]
  HOM -->|Devam| Resume{İzin ve öğeleri doğrula}
  Resume -->|Geçerli| SWP[SWP]
  Resume -->|Kayıtlı inceleme| REV[REV]
  Resume -->|İzin kayıp| PER
  FIL -->|Sonuç var| SWP
  HOM --> HIS[HIS]
  HOM --> SET[SET]
  SWP -->|İncele| REV
  SWP -->|Duraklat| HOM
  REV -->|Geri| SWP
  REV -->|Uygun aday| Confirm[REV-CONFIRM]
  Confirm -->|Vazgeç| REV
  Confirm -->|Açık onay| OS[OS-AUTH]
  OS --> RES[RES]
  HOM -->|Bekleyen işlem| RES
  RES -->|Bitti| HOM
```

## Karar ve sistem işlemi

| Senaryo | Adımlar ve alternatif |
|---|---|
| İlk kullanım ve sınırlı izin | ONB → PER. Nedeni açıkla ve kullanıcı eylemiyle sistem iznini aç. Limited erişimde yalnız seçili medya listelenir. Erişim genişletme desteği yoksa sistem ayarlarına yönlendir. Reddedilmiş erişimde otomatik tekrar istek gönderme. Restricted durumda yeniden istemek yerine kullanılabilir yolu açıkla. |
| Normal temizleme | HOM → FIL → SWP. Stabil sırada sayfala. Sağ/Tut veya sol/Aday tek karar kaydeder. Görsel yükleme hatasında yeniden önizle veya atla. Kaldırılmış öğeyi adaylardan ayır. Çevrim dışı iCloud öğesini erişilemez olarak açıkla. |
| Undo ve oturumu sürdürme | SWP’de son geçerli kararı geri al. Oturum duraklatıldığında cursor ve kararlar kaydedilir. HOM’daki Devam, erişimi ve sıradaki öğeyi doğrular. Kayıt hatasında son başarılı durum korunur ve kaydedilmemiş eylem başarılı gösterilmez. |
| Favori / bilinmeyen favori | Favori varsayılan korunur. Taslak öneri olarak favori durumu bilinmeyen öğede Aday pasif ve neden görünür. Nihai istek öncesi nitelikler tekrar doğrulanır ve uygun olmayan öğe istekten çıkarılır. |
| Review ve açık onay | REV’de aday adedini göster, tek öğeyi çıkar veya aday listesini iptal et. Sıfır adayla onay kapalı. REVIEW ve REV-CONFIRM aşamalarında sistem çağrısı yok. Açık uygulama onayı sonrasında yalnız bir OS-AUTH isteği. |
| Sistem iptali ve sonuç | Sistem iptalini başarıdan ayır. Başarılı, iptal, hata ve UNKNOWN sayıları ayrı. Birden çok sonuç varsa partial özeti göster. Doğrulanmış sonuç sayısı ile varsa potansiyel alan tahmini ayrı. Doğrulanamayan öğe silindi olarak gösterilmez. |
| Recovery | Kayıtlı işlem durumunu açılışta yükle. Yalnız durumun yeniden sorgulanması kullanılabilir. UNKNOWN durumunda sistem işlemi otomatik veya recovery üzerinden tekrar gönderilmez. Kalıcı silmeye geçilmez. |

Android ve iOS aynı aday/inceleme/onay sözleşmesini paylaşır. OS-AUTH taslakta yalnız harici sistem adımıdır. Android sınırlı erişim ve iOS seçili fotoğraflar işletim sistemi yeteneklerine göre yönetilir. iOS/iCloud ve Android cihaz doğrulamaları kendi ENG kayıtlarında izlenir. [Teknik tasarım](../TECHNICAL_DESIGN.md)

## Gereksinim izlenebilirliği

| ID | Screen ID ve akış | Kritik durum | Doğrulama planı |
|---|---|---|---|
| FR-01 | ONB → PER → HOM | Limited, denied, restricted, revoked | İzin matrisi ve geri dönüş senaryosu |
| FR-02 | FIL → SWP | Boş filtre, geç yükleme, eksik thumbnail | Desteklenen filtre kombinasyonları ve tekrar etmeyen sayfalar |
| FR-03 | SWP | Sağ/sol, eşdeğer buton | Tek karar ve 0 native istek |
| FR-04 | SWP → Undo | Son karar yok veya sistem işlemi başlamış | Tek kararın geri alınabildiğini doğrula |
| FR-05 | REV | Aday yok ve aday çıkarma | Aday listesi ve sayı birlikte güncellenir |
| FR-06 | REV-CONFIRM → OS-AUTH → RES | İptal, hata, partial, UNKNOWN | Açık çift onay ve sonuç matrisi |
| FR-07 | HOM → SWP / REV / RES | Yarım oturum, izin iptali, DB hatası | Kesinti, kayıttan dönme, güvenli recovery |
| FR-08 | SWP → REV | Favori ve bilinmeyen favori | Korunan öğe isteğe girmiyor |
| FR-09 | RES → HIS | Bilinmeyen durum ve alan tahmini | Sayıların ve belirsizlik metninin tutarlılığı |
| FR-10 | Tüm ekranlar | TR/EN, büyük yazı, renk dışı eylem | Yerleşim incelemesi, VoiceOver/TalkBack ve alternatif butonlar |
| NFR-01 | ONB ve tüm veri akışı | Çevrim dışı, erişilemeyen fotoğraf | Fotoğraf yükleme yok ve hassas log denetimi |
| NFR-02 | FIL ve SWP | Büyük albüm, hızlı gezinme | Sayfalama, sınırlı önbellek ve 60 FPS hedefi cihazda ölçülür |
| NFR-03 | Tüm ana akışlar ve dağıtım | Beta derlemesi ve platform kabulü | Cihaz, signing ve mağaza politikası kontrolü ilgili yayın görevinde |
