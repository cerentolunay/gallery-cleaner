# Test stratejisi

Unit: domain kararları, idempotency, favori, undo, state transition. Widget: permission, swipe, review, accessibility. Integration: gerçek DB, migration, resume ve fake native gateway. Gerçek cihaz: Android/iOS izin, sistem iptal/onay, çöp kutusu, process death, partial ve unknown. Yalnız sentetik fixture fotoğrafları kullan.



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


## Kalite kapısı

`flutter analyze`, `flutter test`, format kontrolü ve ilgili integration test. CI başarısı native cihaz testinin yerine geçmez. 50k galeri performans hedefini profile build ile ölç; cihaz, OS, frame süreleri, peak memory, başlangıç ve uzun oturum kaydı. Sıfır izinsiz silme zorunlu. Test kanıtı: issue, commit, komut, ortam, PASS/FAIL/NOT RUN/BLOCKED, beklenen/gerçek sonuç, log (hassas veri yok).
