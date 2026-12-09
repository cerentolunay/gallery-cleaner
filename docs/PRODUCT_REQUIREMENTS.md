# Ürün gereksinimleri — MVP 1

Amaç: büyük galerilerde manuel seçimi hızlandırmak. Sağ KEEP, sol CANDIDATE; aday gerçek silme değildir. Kullanıcı adayları düzenler, açıkça onaylar ve sistemin yetkilendirmesinden geçer. Favoriler varsayılan korunur; favori durumu bilinmiyorsa güvenli davranılır.

| ID | Gereksinim | Kabul |
|---|---|---|
| FR-01 | Galeri izni | denied, limited, revoked güvenli yönetilir |
| FR-02 | Albüm/tarih ve sayfalama | erişilebilir fotoğraflar, stabil sıra, tekrar yok |
| FR-03 | Swipe ve alternatif buton | tek karar; native taşıma/silme çağrısı sıfır |
| FR-04 | Undo | son geçerli karar geri alınır, tamamlanan silme geri alınmış sayılmaz |
| FR-05 | Review | adaylar çıkarılabilir; favori koruması |
| FR-06 | Sistem çöp kutusuna taşıma | açık uygulama ve sistem onayı; kalıcı silme yok; destek doğrulanmadıysa işlem kapalı; iptal/partial/unknown ayrı sonuç |
| FR-07 | Resume | kapanma sonrası tutarlı oturum |
| FR-08 | Favori koruması | bilinmeyen durum açıkça ele alınır |
| FR-09 | Sonuç/geçmiş | doğrulanmış sonuçlar, tahmini bayt ayrı |
| FR-10 | Erişilebilirlik | TR/EN, ekran okuyucu, büyük yazı, butonlar |
| NFR-01 | Offline/privacy | fotoğraf yükleme ve hassas log yok |
| NFR-02 | Performans | sayfalama, sınırlı cache, 60 FPS hedefi |
| NFR-03 | Yayın | cihaz testi, imzalı beta, politika kontrolü |

Ekranlar: onboarding, permission, home, filtre, swipe, review, result, history, settings. Boş/izin yok/yükleniyor/hata durumları her ilgili ekranda tanımlanır. Çöp kutusuna taşınan dosya hemen alan açmayabilir; potansiyel alan tasarrufu gerçek boş alan olarak sunulmaz.

Kapsam dışı: AI, video, hesap, bulut, backend, abonelik, reklam, oyunlaştırma. MVP 2 ancak beta geri bildirimi ve yeni ürün onayı ile başlar. Başarı hedefleri: 30–50 beta kullanıcı, sıfır izinsiz silme, %70 oturum tamamlama ve %99,5 çökmesiz oturum (öneri; küçük örneklemde belirsizlik belirtilir). Telemetri yoksa gönüllü beta raporlarıyla ölçülür.


## Kalıcı silme yasağı · 9 Aralık 2026

Kullanıcının açık kararı: uygulama galeri fotoğraflarını kalıcı olarak silmez. Yalnız kullanıcının inceleyip onayladığı fotoğraflar, platform yetkilendirmesinden sonra sistemin çöp kutusuna taşınır. Çöp kutusu davranışı doğrulanmamış cihaz/platformda bu işlem kapalı kalır; doğrudan silmeye veya kalıcı silmeye fallback yapılmaz. Çöp kutusunu boşaltma da uygulama kapsamı dışındadır. Saklama süresi ve geri yükleme kuralları cihazın galeri/sistem davranışına bağlıdır; uygulama koşulsuz geri yükleme garantisi vermez. [Ayrıntılı sözleşme](design/trash-policy.md).
