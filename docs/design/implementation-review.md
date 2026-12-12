# Kısmi Flutter uygulama/tasarım kabulü

11 Aralık 2026 · Spec 0.8 / token 0.2. Bu belge UI-04/#50 için tamamlanmış ürün onayı değildir. [Gerçek Android filtre/izin kanıtı](../android-filter-acceptance.md) tarih, kaynak ve çalıştırılan senaryoları ayırır.

| Screen ID / kapsam | Kanıt ve durum |
|---|---|
| ONB / PER / route kabuğu | Üretim welcome/permission/home geçişleri, kullanıcı eylemiyle izin, gerçek ret, limited 1→5 genişletme, ayarlardan iptal ve same-process resume Android'de doğrulandı. Kalıcı onboarding ENG-25 işi açık. |
| FIL / FIL-EMPTY / FLT | Gerçek fixture albümü, ay/gün aralığı, son gün, boş sonuç, temizleme/iptal, native önizleme; TR/EN açık/koyu, portrait ve sistem 2.0 font/landscape 9 Aralıkta PASS. 11 Aralık f06ae85 üzerinde gerçek limited izin + landscape/2.0 font ile 7/7 ve güncel 265/265 host PASS; tarih/source ayrımı kabul raporundadır. |
| HOM / HOM-RESUME | UI-03: gerçek SessionPosition kartı, same-process pause/resume, boş/yükleniyor/hata/limited/izin kaybı; 397/397 host, Android tablette EN/açık ve TR/koyu gerçek 2.0 font/landscape ile 2/2 Home kabulü PASS. Cold-start discovery ENG-23 açık. [Kapsam](ui-03.md). |
| SET | İzin yönetimine giriş mevcut; kalıcı ayarlar ve onboarding ENG-25 kapsamında açık. |
| SWP | ENG-15 gerçek fixture fotoğrafı ve ilerleme, favori/önizleme/izin durumları, custom swipe/button/semantics. 439/439 host, 3/3 fiziksel Android PASS. Üretimde gerçek karar ENG-16 beklediğinden kapalıdır; final SWP kabulü değildir. [Kapsam](eng-15-swipe.md). |
| REV / RES / HIS | Son ürün ekranları tamamlanmadı; ilgili ENG/UI bağımlılıkları açık. |
| Galeri/pagination/performance | Bu fiziksel test yalnız beş fixture kullanır. ENG-11'in ayrı sayfalama/cache kanıtı ve son performans kabulü yerine geçmez. |
| TalkBack / VoiceOver / iOS | TalkBack kullanıcı isteğiyle kapalı; ekran okuyucu/VoiceOver/iOS native bu oturumda NOT RUN. |

Bundan dolayı #50 ve #37 kapanmaz. ENG-10/#11 zaten kod kabulüyle kapalıdır; tablet filtre takip maddeleri kanıtla güncellenir. ENG-08/#9 için Android kabulü genişletilir, iOS adaptör/gerçek cihaz kapsamı açık kalır. Gerçek albüm kaybolması, donanım klavyesi/focus ve tüm MVP ekranlarının son matrisi bu beş-fixture cihaz testinde yapılmış gibi sunulmaz.

## 12 Aralık MVP entegrasyonu

Yukarıdaki tablo 11 Aralık kısmi kabulüdür. Kalıcı ONB/SET, cold-start HOM, RES/HIS ve recovery ekranları artık uygulanmıştır. Güncel Review main sözleşmesi ve gerçek cihaz önizleme düzeltmesi korunmuştur. 792 host regresyon ve Android16/API36 üzerinde sentetik uygulama/SQLite ile sekiz test PASS. Bunlar gerçek native onay/force-stop, TalkBack/VoiceOver veya tüm fiziksel UI matrisi değildir; #50/#37 açık kalır. [Güncel kapsam ve kalan kapılar](../mvp-completion-review.md).
