# SQLite + Drift veri tasarımı

Aşağıdaki tekil tablo adları kanonik öneridir; eski rapordaki çoğul isimler yerine bunları kullanın. UTC zaman, nullable bilinmeyen değerler, FK enforcement, migration testleri zorunludur. Fotoğraf BLOB veya orijinal dosya kopyası yok.

ENG-12 bağlantı bootstrap'ı [ayrı sözleşmede](database-bootstrap.md) tanımlıdır. `eng12_bootstrap.sqlite` ürün şeması değildir; ENG-13'ün ilk ürün sürüm1 tabloları farklı sabit ürün DB adıyla oluşturulur. Boş bootstrap dosyasına sürüm değiştirmeden tablo eklenmez ve migration hatası dosya silerek gizlenmez.

ENG-13'ün [uygulanan v1 sözleşmesi](database-schema.md), `gallery_cleaner.sqlite` ürün dosyası, epoch-ms UTC/converter seçimi, NULL karar/volume kuralları, RESTRICT davranışı ve frozen schema doğrulamasını açıklar. Ürün use case'leri bu şema tesliminden ayrı geliştirilir.

ENG-14 [oturum sözleşmesi](cleaning-sessions.md), ayrı özel `session_snapshot_stage.sqlite` hazırlığını ve tek ürün transaction'ında tam snapshot yayınlamayı uygular. Ürün v1/frozen şema değişmez; galeri okumaları bu transaction'ın dışında kalır. Geçici hazırlık tabloları ürün DB'sine eklenmez.

ENG-16 [karar motoru](decision-engine.md), aynı v1 şeması üzerinde event/decision/cursor/revision atomikliğini, payload kontrollü idempotent receipt'i ve belirsiz commit yanıtında açık aynı-command retry'ı uygular. Native taşıma ve undo bu yazımın parçası değildir.

ENG-17 [geri alma](undo-decisions.md), mevcut `decision_event.undo_target` alanıyla telafi olayı ekler; item kararını ve cursor/revision'ı aynı transaction'da geri yükler. Telafi olayları tekrar undo hedefi seçilmez. Şema/migration değişmez. Native işlem geçmişi olan oturumlar ve bitmemiş native işlem varlığı geri almayı engeller.


### Veritabanı şeması

| Tablo | Alanlar ve kısıtlar |
|---|---|
| media_ref | id PK, platform, native_id, volume normalize edilmiş, captured_at UTC nullable, width, height, bytes nullable, favorite nullable, last_seen_at; UNIQUE(platform,native_id,volume) |
| cleaning_session | id PK, status, filter_json, created_at, updated_at, cursor nullable, revision |
| session_item | session_id FK, media_id FK, ordinal, decision; PK(session_id,media_id), UNIQUE(session_id,ordinal) |
| decision_event | event_id PK, session_id FK, media_id FK, previous_decision, new_decision, sequence, created_at, undo_target nullable; UNIQUE(session_id,sequence) |
| trash_operation | id PK, session_id FK, state, requested_at, finished_at nullable |
| trash_item | operation_id FK, media_id FK, status, error_code nullable, verified_at nullable; PK(operation_id,media_id) |
| settings | key PK, value |

PK bir kaydı benzersiz tanımlar; FK başka bir tablodaki kayda bağlar. Transaction birden fazla değişikliğin birlikte başarılı veya başarısız olmasını sağlar. Migration eski kullanıcı verisini yeni şemaya taşır. Fotoğrafın kendisi değil referansı saklanır.

### Karar algoritması (pseudocode, doğrudan derlenebilir kod değildir)

```text
recordDecision(sessionId, mediaId, eventId, decision):
  transaction:
    if eventId already exists: return existing outcome
    require session.status == ACTIVE
    require current mediaId == mediaId
    require decision in [KEEP, CANDIDATE]
    enforce favorite policy
    append decision_event(previous, decision)
    update session_item.decision
    update session.cursor and revision
  return committed state
```

```text
executeTrash(sessionId, explicitUserConfirmation):
  require explicitUserConfirmation
  require no active or unresolved operation
  require platform capability
  resolve candidate references again
  persist immutable operation snapshot as REQUESTED
  for each supported batch:
    request native system confirmation
    persist item results
    if cancelled or unknown: stop remaining batches
  reconcile where possible
  derive final state from item outcomes
```

### Gereksinim izlenebilirliği

| ID | Gereksinim | Gün | Kritik test |
|---|---|---|---|
| FR-01 | İzin | 5,7,8 | denied/limited/revoked |
| FR-02 | Liste ve filtre | 9–11,14 | stable order, no duplicates |
| FR-03 | Swipe | 15–16 | duplicate event, no native call |
| FR-04 | Undo | 17 | restore previous decision |
| FR-05 | Review | 18 | removed candidate excluded |
| FR-06 | Güvenli silme | 6,19–22 | cancel, partial, unknown, no retry |
| FR-07 | Resume | 12–14,23 | force stop, stale asset |
| FR-08 | Favoriler | 18,25 | supported/unknown |
| FR-09 | Sonuç | 24 | unknown bytes, partial |
| FR-10 | Erişilebilirlik | 15,25 | labels, text scaling, TR/EN |
| NFR-01 | Offline ve gizlilik | 27 | no photo upload, no sensitive logs |
| NFR-02 | Performans | 11,28 | paging, memory, frame timings |
| NFR-03 | Yayın | 29–30 | signed build, policy, regression |


## İşlem kuralları

Karar, event ve cursor tek transaction. EventId benzersiz; aynı ID farklı payload ile gelirse conflict. Undo geçmişi silmez, telafi olayı ekler. Native işlem DB transaction dışında yürür; REQUESTED kayıt çağrıdan önce commit edilir. Sonuç yoksa UNKNOWN; izin kaybı veya görünmezlik tek başına silme kanıtı değildir. Migration sırasında kullanıcı DB dosyasını silme. İndeksler: session_item(session_id,ordinal), decision_event(session_id,sequence), trash_operation(state), media_ref(captured_at). Şema sürümü ve migration fixture her değişiklikte güncellenir. Yerel kayıtlar OS yedekleme politikasına göre hariç tutulmalı; SQLite varsayılan olarak şifreli değildir.
