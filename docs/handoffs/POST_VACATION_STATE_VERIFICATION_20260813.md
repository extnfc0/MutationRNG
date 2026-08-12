# Tatil-Sonrası Repo State Doğrulama Turu (2026-08-13)

Kapsam: yalnız doğrulama. Hiçbir kod/planlama/build dosyası değiştirilmedi, hiçbir commit atılmadı.

## 1. `git status --short --branch`

```
## main...origin/main [ahead 8]
 M CLAUDE.md
?? docs/handoffs/0.7_FazB_STATE_VERIFICATION_20260801.md
```

- Yerel `main`, `origin/main`'in **8 commit ilerisinde** — hiçbiri push edilmemiş.
- `CLAUDE.md`'de **commit edilmemiş yerel değişiklik** var: "Otomasyon modu" bölümü eklenmiş (onay kapıları dışında MRNG task'larının arka arkaya otomatik ilerlemesini tarif ediyor). Tatilden önce yazılıp commit edilmemiş gibi görünüyor.
- `docs/handoffs/0.7_FazB_STATE_VERIFICATION_20260801.md` untracked — 2026-08-01 tarihli önceki bir doğrulama turu, hiç commit edilmemiş.

## 2. `git log --oneline --decorate -20`

En güncel uç:
```
8d6b369 (HEAD -> main) BL-01 cozuldu: Rotunda/EmberGrove-kemer/HorizonBackdrop faceted/cut-crystal dile cevrildi
4d2c14d state: record MRNG-083 commit hash in CURRENT_STATE.json
84965f8 MRNG-083: Ember Grove threshold gate + future-zone marker (dev-copy world/lighting)
432dbba state: record MRNG-082 commit hash in CURRENT_STATE.json
7c13efd MRNG-082: zone-luck RNG term, single pipeline, unlockedZones-gated
...
b143177 (origin/main, origin/HEAD) 0.7 Faz B onaylandi (sartli): MRNG-075-079 kararlarina kullanici sartlari islendi
```

`origin/main` hâlâ `b143177`'de duruyor — yerelde MRNG-080/081/082/083 + BL-01 fix dahil 8 commit var ki bunlar remote'a hiç gitmemiş.

## 3. `docs/state/CURRENT_STATE.json`

- **`lastVerifiedCommit`: `"84965f8"`** (MRNG-083) — ama HEAD artık `8d6b369` (BL-01 düzeltmesi, aynı gün 2026-08-02 12:45). State dosyası bu son commit'i **yansıtmıyor**: `completedInCurrentVersion` listesinde BL-01'den bahis yok, `nextAction`/`notes` güncellenmemiş.
- **`requiredApprovals`**: 0.7 Faz B paketi *şartlı* onaylı. Şartlardan biri hâlâ açık: **MRNG-079'un PotionActivate rate-limit (5/10→2/10) + idempotency şartı** — ZoneUnlockClaim tarafı (MRNG-081) karşılandı, ama **PotionActivate tarafı hâlâ MRNG-086 kapsamında, implemente edilmedi**. Ayrıca 0.8+0.9 kapsamı için ayrı kullanıcı kararı gerekiyor.
- **`blockers`**: "0.7 Faz B için YOK" ama not düşülmüş — **NotebookLM erişimi hâlâ auth-süresi-dolmuş durumda**, `notebookLastSyncedAt: "2026-07-21"`. 0.8/0.9 kapsamı ve QA özeti gönderimi için gerekecek.
- **`nextAction`**: MRNG-083 kullanıcının "MRNG-084'e geçmiyorum" talimatıyla durduruldu. `builds/Place1_0.7_dev.rbxl` kullanıcı incelemesi/onayı bekliyor; onaylanırsa canonical `Place1.rbxl`'e yansıtma **ayrı bir adım** (risk kapısı gereği).

## 4. `builds/Place1_0.7_dev.rbxl` vs canonical `Place1.rbxl` — hash karşılaştırma

**ÖNEMLİ TUTARSIZLIK BULUNDU:**

| Dosya | mtime | Şu anki SHA256 | CURRENT_STATE.json'da kayıtlı hash |
|---|---|---|---|
| `builds/Place1_0.7_dev.rbxl` | 2026-08-02 14:32 | `3f93edb1...672033b6` | `cf9e40d9...4d14d7c1` (MRNG-083 checkpoint) |
| `Place1.rbxl` (canonical, repo kökü) | 2026-08-02 14:32 | `987201ef...77847555829bd` | `6905fe40...b6d3f52bc9` ("değişmedi" olarak kayıtlı) |

Yani **her iki dosyanın da güncel hash'i, CURRENT_STATE.json'da kayıtlı olanla eşleşmiyor** — ikisi de aynı mtime'a (14:32) sahip. En olası açıklama: BL-01 düzeltmesi (commit `8d6b369`, 12:45, world-builder ile Rotunda/EmberGrove-kemer/HorizonBackdrop) MRNG-083 checkpoint'inden SONRA, aynı dev-copy Studio oturumunda yapıldı ve dev-copy dosyasını güncelledi — bu beklenen. **Ama canonical `Place1.rbxl`'in de aynı anda değişmiş olması beklenmiyordu**: MRNG-083 notu canonical'ın "DOKUNULMADAN kaldığı" (hash sabit `6905fe40...`) iddiasındaydı, ve nextAction hâlâ "dev-copy kullanıcı onayı bekliyor, canonical'a yansıtma ayrı adım" diyor.

**Bu, repo'nun fiili durumuyla CURRENT_STATE.json arasında doğrulanmamış bir fark.** İki olasılık var: (a) canonical bir şekilde promote edildi ama state dosyası hiç güncellenmedi, (b) canonical bağımsız bir nedenle değişti (ör. Studio otomatik-kaydı — 0.6 kapanışında daha önce bir kez yaşanmış bir failure mode, bkz. state notu #40). **Stüdyo içeriği MCP ile okunmadan hangisi olduğu kesinleşemez** (bkz. madde 6).

## 5. Son commit — `agents:` satırı ve tarih

```
8d6b3696f41cc12f2c92606a07c1536f1b4a288f | 2026-08-02 12:45:57 +0300
BL-01 cozuldu: Rotunda/EmberGrove-kemer/HorizonBackdrop faceted/cut-crystal dile cevrildi
...
agents: world-builder
```

ADR-018 formatına uygun.

## 6. Roblox Studio MCP read-only bağlantı

**DOĞRULANAMADI.** Bu oturumda `Roblox_Studio` MCP sunucusu "bağlanıyor" olarak işaretliydi ama araçları hiç ortaya çıkmadı (`ToolSearch` ile birkaç sorguda sıfır sonuç). `builds/` altında `.lock` dosyası da yok — açık bir Studio oturumu şu an muhtemelen yok. Madde 4'teki hash tutarsızlığını çözmek için Studio bağlantısı (veya kullanıcının Studio'yu manuel açması) gerekecek.

## 7. `docs/planning/0.9_FINAL_REVISION_BACKLOG.md`

- **Kayıtlı (açık) madde: YOK** — "şu an açık madde yok".
- **Kapanmış maddeler: yalnız BL-01** (Rotunda/EmberGrove-kemer/HorizonBackdrop faceted dili) — 2026-08-02'de kaydedildiği gün içinde 0.9'a ertelenmeden çözüldü (gerekçe: henüz hiçbir canonical build'e yansımamış taze iş). Bu, madde 5'teki son commit ile birebir aynı iş.
- Görsel/koridor ile ilgili başka bekleyen not yok.

---

## Özet

**Son tamamlanan MRNG task:** MRNG-083 (Ember Grove threshold gate + future-zone marker), ardından aynı gün kapsam-dar bir BL-01 görsel düzeltmesi (backlog'a hiç girmeden çözüldü). Kullanıcının **"MRNG-084'e geçmiyorum"** talimatı gereği ilerleme durduruldu — **MRNG-084/085/086/087 hiçbiri başlamadı**, açık kullanıcı talimatı bekliyor.

**MRNG-083'ün canonical'a yansıtılıp yansıtılmadığı: BELİRSİZ.** State dosyası "hayır, dev-copy'de, kullanıcı onayı bekliyor" diyor, ama madde 4'teki hash tutarsızlığı bunu doğrulamayı engelliyor — canonical `Place1.rbxl` kayıtlı hash'inden farklı ve dev-copy ile aynı mtime'a sahip. **Bu netleşmeden dev-copy'nin canonical'a yansıtıldığı VEYA yansıtılmadığı iddia edilemez.**

**Bekleyen onay/kararlar:**
1. `builds/Place1_0.7_dev.rbxl` kullanıcı incelemesi (MRNG-083 içeriği) — ve madde 4'ün netleştirilmesi.
2. MRNG-079 şartının PotionActivate ayağı (MRNG-086 kapsamı, henüz yok).
3. 0.8 + 0.9 kapsamı — ayrı kullanıcı kararı, NotebookLM auth hâlâ süresi dolmuş.
4. Commit edilmemiş yerel `CLAUDE.md` değişikliği (Otomasyon modu bölümü) — commit edilsin mi?
5. 8 push edilmemiş yerel commit — remote'a push edilsin mi?

**Repo ile CURRENT_STATE.json arasındaki çelişkiler:**
- `lastVerifiedCommit` bir commit geride (`84965f8`, HEAD `8d6b369`).
- Canonical `Place1.rbxl` hash'i kayıtlı "değişmedi" hash'iyle eşleşmiyor (madde 4 — en önemli bulgu, Studio ile doğrulanmalı).
