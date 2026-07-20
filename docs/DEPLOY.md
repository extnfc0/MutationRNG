# Build / Deploy Akışı (MRNG-002, ADR-001)

## Araç Kararı

**Deploy aracı: Roblox Studio MCP proxy'si (`Roblox_Studio` sunucusu)** — Claude Code,
`src/` içeriğini MCP araçlarıyla (`execute_luau`, `script_read`, `multi_edit`) Studio'daki
karşılık gelen instance'lara yazar. Rojo KULLANILMIYOR; geçiş kapısı 0.3 başında yeniden
değerlendirilir (kriter: script sayısı > 40 veya tekrarlayan deploy hatası — ADR-001).

## Source of Truth

- **Kod:** git'teki `src/` (`.luau`, LF, UTF-8). Studio'daki script'ler elle DÜZENLENMEZ.
  Studio'da fark tespit edilirse önce `src/`e geri alınır, sonra yeniden deploy edilir.
- **World objeleri:** `Place1.rbxl` (git dışı). Yedek: `tools\backup-place.ps1` → `builds/`.

## Yol Eşlemesi

`src/README.md`'deki tablo geçerlidir: `src/<Servis>/.../Ad[.server|.client].luau` →
ModuleScript / Script / LocalScript.

## Deploy Prosedürü (Claude tarafından MCP ile yürütülür)

### 1. Ön kontroller (deploy güvenliği)

1. `get_studio_state` — tam olarak BİR Studio oturumu bağlı olmalı; place adı beklenen
   (`Place1` / publish sonrası kayıtlı PlaceId) olmalı. **Yanlış place koruması:** place
   kimliği uyuşmuyorsa deploy DURDURULUR.
2. `game.PlaceId` doğrulaması (`execute_luau`): beklenen değer aşağıdaki "Place Kimliği"
   bölümünde kayıtlıdır. Uyuşmazlık = dur + raporla.
3. Deploy edilecek dosyalar `git status` ile teyit edilir (hangi dosyalar değişti).

### 2. Yazım

- Var olan script: `script_read` ile mevcut içerik okunur (inspect-önce kuralı), sonra
  `multi_edit`/`execute_luau` ile `src/` içeriği yazılır.
- Yeni script: `execute_luau` ile doğru sınıfta (ModuleScript/Script/LocalScript) oluşturulur,
  `Source` = `src/` dosya içeriği (LF).
- Eksik klasör (Folder) instance'ları D2 hiyerarşisine göre oluşturulur.

### 3. Deploy sonrası doğrulama (zorunlu — bunsuz deploy "tamamlandı" sayılmaz)

1. Her deploy edilen script `script_read` ile GERİ okunur.
2. Okunan içerik, `src/` dosyasıyla **bayt düzeyinde** karşılaştırılır (CRLF→LF normalize;
   `tools\src-manifest.ps1` hash'leri kayıt için kullanılır).
3. Uyuşmazlık → en fazla 1 yeniden deneme; hâlâ uyuşmuyorsa DUR + rapor (deploy başarısız).
4. Sonuç (dosya listesi + hash + tarih) `docs/handoffs/CURRENT_HANDOFF.md`'ye işlenir.

### 4. Kayıt

- Task tamamıysa commit atılır (`docs/GIT_WORKFLOW.md`).
- MCP hataları gizlenmez: hangi araç, hangi hata, plana etkisi raporlanır (CLAUDE.md).

## Place Kimliği (yanlış-place koruması için kanonik kayıt)

| Alan | Değer | Not |
|---|---|---|
| Dosya | `D:\MutationRNG\Place1.rbxl` | |
| DataModel adı | `Place1.rbxl` | MRNG-002 doğrulamasında teyit edildi (2026-07-20) |
| PlaceId | `0` | Henüz publish edilmedi; S-1/ADR-012 publish'i sonrası burası güncellenecek |
| GameId | `0` | Publish sonrası güncellenecek |

## Rollback

- Kod: `git revert` → bu belgedeki akışla yeniden deploy.
- World: Studio kapalıyken `builds/` son kopyası geri alınır (`docs/GIT_WORKFLOW.md`).

## Generated Dosya Politikası

- `builds/` ve tüm üretilmiş çıktılar git DIŞI.
- `src/` yalnızca elle yazılmış kaynak içerir; Studio'dan `src/`e otomatik export YAPILMAZ
  (tek yön: `src/` → Studio; ters yön yalnız drift tespitinde manuel inceleme ile).
- Manifest çıktıları (`src-manifest.ps1 -OutFile`) geçicidir, commit edilmez.

## Bilinen Kısıtlar

- Deploy sırasında Studio AÇIK olmalıdır (MCP proxy gereksinimi); place yedeği alınırken
  Studio KAPALI olmalıdır (V-9). İkisi aynı anda yapılamaz.
- Studio'da açık dosya kaydedilmeden place'e yansımaz; deploy sonrası kalıcılık için
  kullanıcı Studio'da Save (Ctrl+S) yapmalıdır — MCP dosyaya kaydetme yapamaz.
