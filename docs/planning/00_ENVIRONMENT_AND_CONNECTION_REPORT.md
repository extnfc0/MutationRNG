# 00 — Ortam ve Bağlantı Doğrulama Raporu

Tarih: 2026-07-20
Durum: TAMAMLANDI — tüm doğrulamalar gerçek sorgularla yapıldı, hiçbir object oluşturulmadı/değiştirilmedi.

## 1. Proje Klasörü

| Öğe | Değer |
|---|---|
| Tam yol | `D:\MutationRNG` |
| İçerik | `Place1.rbxl` (60.046 bayt), `Place1.rbxl.lock` (Studio açık göstergesi), `.claude/` |
| `docs/` | Bu planlama çalışmasından önce YOKTU — bu çalışmayla oluşturuldu |
| `CLAUDE.md` | YOKTU — Aşama L'de oluşturuldu |
| `.gitignore` | YOK |
| Script Sync / Rojo / benzeri source-of-truth aracı | Tespit edilmedi (repo yok, `default.project.json` yok, `src/` yok) |

## 2. Git Durumu

- `git status` → `fatal: not a git repository`. **Git deposu yok.**
- Branch, uncommitted değişiklik, remote: uygulanamaz.
- Etki: Rollback ve sürüm takibi şu anda imkânsız. Karar: kullanıcı onayından sonra repo oluşturulacak (bkz. `10_DECISION_LOG.md` ADR-001). Place dosyasının binary olması nedeniyle kod git'te metin olarak tutulacak.

## 3. Roblox Studio ve MCP Bağlantısı

Doğrulama yöntemi: yalnızca "connected" metnine güvenilmedi; `list_roblox_studios`, `get_studio_state` ve read-only bir `execute_luau` sorgusu çalıştırıldı.

| Kontrol | Sonuç |
|---|---|
| Açık Studio instance sayısı | 1 (`Place1.rbxl`, id: `2da51dbf-880b-4ace-aaa1-9afa7d02f47c`) |
| Aktif instance | Tek instance olduğundan çakışma riski yok |
| Studio modu | Edit (Client/Server DataModel'leri kapalı — play modu değil) |
| `execute_luau` read-only sorgu | BAŞARILI (DataModel tam tarandı) |
| PlaceId / GameId | **0 / 0 — place hiç yayınlanmamış** |

### MCP hataları (gizlenmedi)

1. `Lighting.Technology` okuması `lacking capability RobloxScript` hatası verdi. Etki: yok — planlama için kritik değil; Lighting teknolojisi 0.6'da Studio arayüzünden doğrulanacak.
2. `StarterPlayer.CharacterRigType` bu bağlamdan okunamadı (`not a valid member` — plugin güvenlik kısıtı). Etki: düşük — yeni Baseplate şablonunun varsayılanı R15'tir; 0.1'de solo playtest ile doğrulanacak (açık görev: MRNG-004).
3. `HttpService.HttpEnabled` sorgusu `false` döndürdü. Yeni place için beklenen varsayılan. Not: Bu proje planında HttpService'e bağımlı zorunlu sistem YOK (ClaudeBlox'un GameStateBridge zorunluluğu bu projeye taşınmadı).

## 4. Place İçeriği Özeti (ayrıntı: `01_CURRENT_PROJECT_AUDIT.md`)

- Workspace: `Camera`, `Baseplate`, `Terrain`, `SpawnLocation` — standart Baseplate şablonu.
- Script sayısı: **0**. Remote/Bindable sayısı: **0**. Oyun içi CollectionService tag'i: **0** (bulunan 4 tag Studio iç arayüz artefaktı).
- Lighting: şablon varsayılanları (Sky, SunRays, Atmosphere, Bloom, DepthOfField; ClockTime 14.5, Brightness 3).
- `Workspace.StreamingEnabled = true` (şablon varsayılanı — 0.4'te bilinçli karara bağlanacak).
- Toplam descendant: 1645 (büyük kısmı Terrain/şablon iç yapısı).

**Sonuç: Place boş şablondur; mevcut bir projeden türetilmemiştir. Korunması gereken mevcut sistem yoktur.**

## 5. Agent Dosyaları

`.claude/agents/technical/` (6 dosya) ve `.claude/agents/visual/` (7 dosya) mevcut. Ayrıntılı denetim: `AGENT_AUDIT.md`.
