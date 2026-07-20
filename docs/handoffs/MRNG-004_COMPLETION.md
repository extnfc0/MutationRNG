# MRNG-004 Completion Report (ADR-016 formatı)

Tarih: 2026-07-20 · Amaç: NotebookLM ingestion + audit. Write-only; sonraki task'larda zorunlu okunmaz.

## 1. Task ID
MRNG-004

## 2. Task adı
Rig doğrulama: solo Play'de R15 teyidi + respawn davranış notu (0.1, Epic E13).

## 3. Base commit
`48b4097f5b8617f1ff5ae7ef1eba6294dca81296` — implementasyon başında `git rev-parse HEAD` ile doğrulandı; packet base commit'i ile birebir eşleşti.

## 4. Final commit
Bu raporu içeren commit (`git log -1`; NotebookLM güncelleme metninde gerçek hash verilir).

## 5. Uygulanan kapsam
Studio'da solo Play oturumu; server DataModel'inde `Humanoid.RigType` kontrolü; Health=0 ile öldürme + otomatik respawn gözlemi; Play durdurulup Edit'e dönüş; bulguların `docs/planning/10_DECISION_LOG.md` ADR-003 altına "MRNG-004 Doğrulama Notu" olarak işlenmesi.

## 6. Kapsam dışı bırakılan maddeler
Kod değişikliği (Types/Config/RarityConfig dahil), Studio'ya kalıcı obje/script, publish, DataStore — hiçbirine dokunulmadı.

## 7. Oluşturulan dosyalar
Bu rapor (`docs/handoffs/MRNG-004_COMPLETION.md`).

## 8. Değiştirilen dosyalar
`docs/planning/10_DECISION_LOG.md` (yalnız ADR-003'e doğrulama notu), `docs/state/PROJECT_STATE.json` (task kapanışı).

## 9. Silinen dosyalar
Yok (repo ve Studio'da).

## 10. Gerçekleşen mimari kararlar
Yeni karar yok; V-1 varsayımı (rig=R15) kanıta dönüştü. 0.2 EquipService için çıkarım kaydedildi: respawn'da tamamen taze Character instance'ı geldiğinden equip reapply `CharacterAdded` + idempotent kurulmalı.

## 11. Contract değişiklikleri
Yok. ADR-003 contract'ı doğrulandı (ihlal/erken uyarı sinyali yok).

## 12. Çalıştırılan komutlar
`git rev-parse HEAD`, `git show HEAD:docs/state/PROJECT_STATE.json` (preflight-1), `git status`; PowerShell CloseMainWindow + Studio cold-reopen (preflight-2); NotebookLM `notebook_query` (packet); MCP: `set_active_studio`, `start_stop_play` (start/stop), `execute_luau` ×3 (rig tespiti; kill+respawn ölçümü; Edit modu temizlik kontrolü), `get_console_output`; `git add/commit/push`.

## 13. Preflight sonucu
PASS ×2 (kullanıcı talimatıyla): (1) stateBasedOnCommit semantiği doğru — HEAD'i temsil etmiyor, bağlayıcı kaynak `git rev-parse HEAD`; düzeltme gerekmedi. (2) Cold-reopen: Studio kapatılıp Place1.rbxl yeniden açıldı; Shared + 3 modül kalıcı, checksum'lar src ile birebir, require testi geçti (MRNG-003 raporuna EK olarak işlendi, commit 48b4097). Ayrıca: packet base commit = HEAD; working tree temiz; 10_DECISION_LOG.md mevcut; PROJECT_STATE ↔ repo uyumlu; Studio senkron.

## 14. Test sonuçları
PASS — rig: `player=ExTnfc rigType=Enum.HumanoidRigType.R15 health=100 charParts=16` (16 BasePart = R15 anatomisi; R6 değil). PASS — respawn: `newRig=R15 newHealth=100 newParts=16 oldChar!=newChar=true respawnDelaySec=3.45` (`CharacterAutoLoads=true`, `RespawnTime=3.0` varsayılan). PASS — güvenlik kontrolü: Play sırasında ve sonrasında konsolda 0 hata/uyarı.

## 15. Playtest sonuçları
PASS — plan "Solo Play → karakter tespiti → ölüm/respawn → çıkış" tamamen uygulandı; anomali yok. Play sonrası Edit modunda temizlik doğrulandı: Workspace=[Camera, Baseplate, Terrain, SpawnLocation] (orijinal), Shared child=3.

## 16. Build sonucu
Uygulanamaz (kod değişikliği yok; src↔Studio eşitliği MRNG-003 durumundan değişmedi).

## 17. Deploy sonucu
Uygulanamaz (deploy yapılmadı; yalnız runtime gözlem + docs).

## 18. Başarısız kontroller
Yok.

## 19. Bilinen bug'lar
Yok.

## 20. Açık riskler
R-04 (rig uyumluluk) için erken uyarı sinyali YOK; nihai kapanış 0.2 respawn/equip testlerinde (MRNG-025, 20 respawn + leak kontrolü). Solo Play tek oyuncu gözlemidir; çoklu-client respawn davranışı 0.2'de test edilir.

## 21. Ertelenen maddeler
Equip reapply idempotency implementasyonu ve 20-respawn leak testi (MRNG-025, 0.2).

## 22. Studio/repository senkronizasyon durumu
SENKRON: playtest kalıcı iz bırakmadı (Edit modunda Workspace orijinal, Shared=3 modül); place dosyası değişmedi (Play oturumu save gerektirmez); src↔Studio eşitliği MRNG-003'teki kanıtlı durumda.

## 23. Place publish durumu
Publish EDİLMEDİ (PlaceId=0).

## 24. DataStore yazma durumu
Hiçbir veri yazılmadı.

## 25. Kabul kriterlerinin PASS/FAIL durumu
- Playtest ortamında karakterin varsayılan R15 olduğu MCP ile teyit edildi: **PASS**
- Respawn akışının normal çalıştığı doğrulandı: **PASS** (~3.45 sn, taze instance, 0 hata)
- 10_DECISION_LOG.md ADR-003'e "MRNG-004 Doğrulama Notu" eklendi: **PASS**
- Studio'ya hiçbir kalıcı script/parça/yapı eklenmedi, çalışma ağacı temiz: **PASS**
- Backlog task-özel çıktısı "Not": **PASS**

## 26. PROJECT_STATE.json güncelleme özeti
lastCompletedTask=MRNG-004; nextPlannedTask=MRNG-005 (nextTaskAuthorized=false); stateBasedOnCommit=48b4097; rigVerified="R15" alanı eklendi; deploy/build/test alanları MRNG-003 durumunu koruyor.

## 27. NotebookLM'e aktarılacak kısa gerçek durum güncellemesi
"MRNG-004 tamamlandı (base 48b4097): solo Play'de rig R15 teyit edildi (RigType=R15, 16 BasePart), respawn temiz (~3.45 sn, CharacterAutoLoads=true/RespawnTime=3.0, taze instance, 0 konsol hatası, anomali yok). ADR-003'e doğrulama notu işlendi; V-1 varsayımı kapandı; R-04 erken sinyali yok. Studio'ya kalıcı hiçbir şey eklenmedi. Kabul kriterlerinin tamamı PASS. Sıradaki task: MRNG-005 (MutationCatalog; ön koşul MRNG-003 tamam) — kullanıcı yetkisi bekliyor."
