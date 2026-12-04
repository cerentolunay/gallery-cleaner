# Agent çalışma sözleşmesi

Bu ticari ürün repository'sidir; eğitim ödevi değildir. Geliştirici junior olabilir; açıklamalar anlaşılır, iş standardı profesyonel olmalıdır. Önce README, ilgili ADR, teknik tasarım ve seçilen ENG görevini oku. Mevcut kodu, git status ve bağımlılıkları incele. Kullanıcı değişikliklerini ezme.

- Yalnızca seçilen issue kapsamını uygula; plan, dosyalar ve riskleri önce bildir. Belirsiz ürün kararını Tech Lead'e ilet.
- Flutter/Dart, Drift/SQLite, Riverpod, GoRouter, custom swipe ve feature-first pragmatic Clean Architecture/MVVM kararlarını koru. Domain saf Dart. UI doğrudan DB veya native API çağırmaz.
- AI, backend, hesap, reklam, abonelik ve oyunlaştırma ekleme. Paket sürümü ve platform davranışı uydurma; resmi belgeleri ve mevcut lockfile'ı doğrula.
- Swipe yalnızca karar kaydeder. Açık uygulama onayı ve platform yetkilendirmesi olmadan silme yok. Kalıcı silmeye fallback yok. Belirsiz sonuçta otomatik retry yok.
- Gerçek kişisel fotoğraflarla test yapma. Test fixture kullan. Fotoğraf içeriğini, kimliğini veya dosya yolunu loglama.
- Testleri özellik ile birlikte yaz. Başarısız testi gizleme. Çalıştırılmayan test NOT RUN, erişilemeyen platform BLOCKED.
- Git commit/push, merge, signing, mağaza yükleme ve yıkıcı işlemler için açık yetki al. Secret okuma veya paylaşma yok.
- Teslim: değişen dosyalar, teknik gerekçe, gerçek komut/sonuçlar, manuel doğrulama, riskler ve PR açıklaması. Akademik ödev, sınav, öğrenme raporu isteme.
- Sonraki issue'ya kendiliğinden geçme. Çelişkide güvenlik kuralları ve onaylı ADR önceliklidir; Tech Lead'e bildir.
- Her ENG görevi kendi dalında yürütülür. Flutter kodunu biçimlendir, analiz ve test sonuçlarını docs/test-evidence.md içinde kaydet ve temiz checkout adımlarını CONTRIBUTING.md ile doğrula.
