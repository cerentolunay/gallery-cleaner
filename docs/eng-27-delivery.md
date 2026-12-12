> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-27 — Uçtan uca güvenlik

Gerçek uygulama/router/controller ve dosya SQLite ile iki sentetik E2E eklendi.
İzin→filtre→swipe→undo→review uygulama iptali→açık onay→partial sonuç/geçmiş ve
UNKNOWN→DB yeniden açılışı→salt okunur reconcile akışları doğrulandı. Native
istek sayısı belirsizlikte artmıyor. [Sözleşme ve kanıt](e2e-safety.md).

Yeni dosyalar: `test/app/mvp_flow_test.dart`, E2E belgesi ve bu teslim. Mevcut
`integration_test/android_ui_test.dart` ve `android_filter_test.dart` fixture'a
özel bellek DB'si kullanacak şekilde ayrıldı; kalıcı onboarding önceki cihaz
verisine bağlı yanlış sonuç üretmez. Gerçek uygulama verisi temizlenmez.

`flutter analyze --no-pub`: PASS / 6.7 s. Hedefli E2E: 2 PASS / 20.8 s.
İlk eksik import analiz hataları düzeltildi. Tam regresyon son birleşik teslimde
tekrarlanır. Statik log/manifest incelemesi E2E belgesindedir.

Gerçek Android cihaz matrisi/sistem popup/force-stop/backup/logcat NOT RUN;
iOS BLOCKED. Ürün taşıma kapısı false. Kişisel fotoğraf/native cihaz kullanılmadı.

PR taslağı: `test: exercise persisted MVP flow and no-resend recovery`.
Host E2E gerçek OS kabulü yerine geçmez; CI ve fiziksel platform kanıtı ayrı
kapılardır. Commit/push/issue kapanışı yapılmadı.
