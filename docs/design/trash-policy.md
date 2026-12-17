# Çöp kutusuna taşıma sözleşmesi

9 Aralık 2026 · Kullanıcının ürün netleştirmesi · spec 0.8 eki.

Uygulama kullanıcı fotoğraflarını kalıcı olarak silmez. Galeriden erişim izniyle okunan fotoğraflarda kaydırma ve buton yalnız aday kararını kaydeder. Kullanıcı aday listesini inceler, uygulamada açıkça onaylar, ardından platform yetkilendirmesiyle yalnız sistem çöp kutusuna taşıma yapılabilir.

- Doğrudan dosya silme, kalıcı silme, çöp kutusunu boşaltma ve bunlara fallback yoktur.
- Çöp kutusu davranışı doğrulanamayan platformda özellik kullanıma kapalı kalır. Başka bir API'nin adının delete/trash olması tek başına davranış kanıtı değildir.
- İptal, hata, kısmi ve UNKNOWN sonuçlar ayrı kalır. UNKNOWN yeniden otomatik taşıma isteği göndermez; yalnız mevcut işlem doğrulanır.
- Taşıma sonrası başarı, ilgili sistem durumunun doğrulanmasıyla gösterilir. Galeride görünmemek tek başına başarı kanıtı değildir.
- Saklama süresi, sonradan boşaltma ve geri yükleme cihazın galeri/sistem davranışına aittir. Uygulama sabit bir süre veya koşulsuz geri yükleme garantisi vermez; anlık boş alan kazanımı da garanti edilmez.

## Mevcut kodun durumu

Android ENG-06 prototipi yalnız üretilmiş fixture için `MediaStore.createTrashRequest(resolver, ..., true)` kullanır ve sonrasında IS_TRASHED kontrol eder. Doğrudan silme alternatifi yoktur. ENG-19/21 toplu işlem ve recovery orkestrasyonu mevcut kodda bağlıdır; bu, ürün güvenlik kapısının veya tüm platform kabulünün tamamlandığı anlamına gelmez.

iOS çöp kutusu eşdeğeri/Recently Deleted davranışı gerçek platformda doğrulanmadan özellik açılmaz. Platform kabulü hâlâ ayrıdır. Router hiçbir taşıma veya silme isteği başlatmaz. Güncel orkestrasyon bağlı olsa da `trashExecutionEnabledProvider` ürün kabulü tamamlanana kadar kapalıdır. 17 Aralık UX düzenlemesi bu kapıyı açmaz; kapalı sürümde çalışmayan bir onay penceresi yerine kısa açıklama ve adayları koruyan “Kaydet ve çık” eylemi gösterilir.

## Kullanıcıya gösterilen dil

Aday eylemi: **Çöp kutusuna aday yap / Mark for trash review**. Karar anında fotoğraf galeride kalır. Gerçek işlem onayı **Çöp kutusuna taşı / Move to trash** ifadesini kullanmalıdır; kalıcı silme çağrıştıran genel bir Sil/Delete etiketi kullanmayın.

Açılışta uygulamanın kalıcı silme yapmadığı ve saklama/geri yükleme kurallarının cihaz galerisine ait olduğu açıklanır. Önceki taslak/prototiplerdeki genel silme sözcükleri kalıcı silme yetkisi değildir; bu sözleşme üretim uygulaması ve sonraki UI/ENG teslimlerinde esas alınır.

## Kaynak

[Android MediaStore.createTrashRequest](https://developer.android.com/reference/android/provider/MediaStore#createTrashRequest(android.content.ContentResolver,%20java.util.Collection%3Candroid.net.Uri%3E,%20boolean)) ve mevcut AndroidTrashProbe kaynak kodu karşılaştırıldı. `true` çöp kutusu durumuna taşıma isteğidir; kalıcı silme isteği ayrı API'dir. Bu kontrol yeni bir cihaz testi olarak raporlanmaz.
