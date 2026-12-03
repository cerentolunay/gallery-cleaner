# Yayın rehberi

1. Ürün adı, kalıcı application ID/bundle ID, yayıncı hesabı ve marka onayı.
2. Güncel Google Play fotoğraf erişim politikası, target SDK, test gereksinimleri; Apple review, SDK ve privacy manifest şartları resmi kaynaklardan doğrulanır. Geniş galeri izni reddedilirse ürün kapsamı yeniden değerlendirilir.
3. İzin metinleri, gizlilik politikası, Data Safety ve App Privacy formları gerçek uygulama davranışına göre doldurulur. Fotoğraf yükleme yok; üçüncü taraf SDK davranışını denetle.
4. Signing anahtarları Git dışında, erişim sınırlı ve yedekli. CI secret yalnız yetkili release job'a verilir. Debug anahtarıyla yayın yok.
5. `flutter build appbundle --release` (Android); macOS üzerinde `flutter build ipa --release` (iOS). Önce signing yapılandırmasını doğrula. Versiyon/build numarası benzersiz olmalı.
6. Internal/closed test ve TestFlight; sentetik galeri ile regresyon. Mağaza ekran görüntüleri gerçek kişisel veri içermez. Yayın onayı Tech Lead ve ürün sahibinde.
7. Kritik hata varsa rollout durdur, düzeltme sürümü çıkar. Eski DB şemasına kör downgrade yapma. Release tag ve CHANGELOG güncelle.

30 gün hedefi mağazaya gönderilebilir beta; mağaza kabulü garanti değil. iOS cihaz kanıtı yoksa iOS yayınlanmaz. Güncel kaynaklar: https://support.google.com/googleplay/android-developer/ ve https://developer.apple.com/app-store/review/guidelines/ .
