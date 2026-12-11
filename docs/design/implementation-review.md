# Kısmi Flutter uygulama/tasarım kabulü

11 Aralık 2026 · Spec 0.8 / token 0.2. Bu belge UI-04/#50 için tamamlanmış ürün onayı değildir. [Gerçek Android filtre/izin kanıtı](../android-filter-acceptance.md) tarih, kaynak ve çalıştırılan senaryoları ayırır.

| Screen ID / kapsam | Kanıt ve durum |
|---|---|
| ONB / PER / route kabuğu | Üretim welcome/permission/home geçişleri, kullanıcı eylemiyle izin, gerçek ret, limited 1→5 genişletme, ayarlardan iptal ve same-process resume Android'de doğrulandı. Kalıcı onboarding ENG-25 işi açık. |
| FIL / FIL-EMPTY / FLT | Gerçek fixture albümü, ay/gün aralığı, son gün, boş sonuç, temizleme/iptal, native önizleme; TR/EN açık/koyu, portrait ve sistem 2.0 font/landscape 9 Aralıkta PASS. 11 Aralık f06ae85 üzerinde gerçek limited izin + landscape/2.0 font ile 7/7 ve güncel 265/265 host PASS; tarih/source ayrımı kabul raporundadır. |
| HOM / SET | Navigasyon ve izin ayarlarına giriş doğrulandı; Home/oturum kartları ve kalıcı ayarlar nihai ürün kabulü değildir. |
| SWP / REV / RES / HIS | Bu teslimde son uygulama ekranları tamamlanmadı; ilgili ENG/UI bağımlılıkları açık. |
| Galeri/pagination/performance | Bu fiziksel test yalnız beş fixture kullanır. ENG-11'in ayrı sayfalama/cache kanıtı ve son performans kabulü yerine geçmez. |
| TalkBack / VoiceOver / iOS | TalkBack kullanıcı isteğiyle kapalı; ekran okuyucu/VoiceOver/iOS native bu oturumda NOT RUN. |

Bundan dolayı #50 ve #37 kapanmaz. ENG-10/#11 zaten kod kabulüyle kapalıdır; tablet filtre takip maddeleri kanıtla güncellenir. ENG-08/#9 için Android kabulü genişletilir, iOS adaptör/gerçek cihaz kapsamı açık kalır. Gerçek albüm kaybolması, donanım klavyesi/focus ve tüm MVP ekranlarının son matrisi bu beş-fixture cihaz testinde yapılmış gibi sunulmaz.