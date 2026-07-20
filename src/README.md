# src/ — Kod Source of Truth (ADR-001)

Bu klasördeki `.luau` dosyaları oyunun TEK gerçek kod kaynağıdır. Studio'daki script'ler
elle düzenlenmez; fark tespit edilirse önce `src/`e geri alınır.

## Yol Eşlemesi

`src/<StudioServisi>/<klasörler>/<Ad>[.server|.client].luau` → Studio'daki instance yolu.

| Dosya adı deseni | Studio instance sınıfı |
|---|---|
| `Ad.luau` | ModuleScript |
| `Ad.server.luau` | Script |
| `Ad.client.luau` | LocalScript |

Örnek: `src/ReplicatedStorage/Shared/Config.luau` → `ReplicatedStorage.Shared.Config` (ModuleScript).

Hedef hiyerarşi: `docs/planning/03_TECHNICAL_ARCHITECTURE_OPTIONS.md` §D2.

## Kurallar

- Her dosyada `--!strict`. `_G`/`shared` YASAK. `wait/spawn/delay` yerine `task.*`.
- Satır sonu LF (`.gitattributes` zorlar) — Studio round-trip bayt-eşitlik doğrulaması buna dayanır.
- Kodlama UTF-8 (BOM'suz).
- Deploy yalnızca `docs/DEPLOY.md` akışıyla yapılır; doğrulamasız deploy "tamamlandı" sayılmaz.

## Mevcut İçerik

- `ReplicatedStorage/Shared/DeployCheck.luau` — MRNG-002 deploy round-trip doğrulama modülü
  (gameplay kodu DEĞİLDİR; kalıcı olarak Studio'da tutulmaz, test sonrası silinir).

Gameplay kodu MRNG-003+ kullanıcı yetkisi verilmeden bu klasöre EKLENMEZ.
