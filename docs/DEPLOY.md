# Build / Deploy Akışı (MRNG-002, ADR-001)

## Araç Kararı

**Deploy aracı: Roblox Studio MCP proxy'si (`Roblox_Studio` sunucusu)** — Claude Code,
`src/` içeriğini MCP araçlarıyla (`execute_luau`, `script_read`, `multi_edit`) Studio'daki
karşılık gelen instance'lara yazar. Rojo KULLANILMIYOR; geçiş kapısı 0.3 başında yeniden
değerlendirilir (kriter: script sayısı > 40 veya tekrarlayan deploy hatası — ADR-001).

## Source of Truth

- **Kod:** git'teki `src/` (`.luau`, LF, UTF-8). Studio'daki script'ler elle DÜZENLENMEZ.
  Studio'da fark tespit edilirse önce `src/`e geri alınır, sonra yeniden deploy edilir.
- **World objeleri — DOĞRULANMIŞ MODEL (0.5x sync fix, 2026-07-21):**
  - **Yayınlanmış (published) bir place için CANLI/KANONİK durum SUNUCUDADIR** (Roblox bulutu,
    PlaceId ile tanımlanır) — Studio'da bu place'i açan HERHANGİ bir oturum, açılış anında o
    canlı durumun bir KOPYASINI yükler.
    - **Bu oturumlarda "Save to File" / Ctrl+S KULLANILAMAZ** (buluta bağlı place, yerel dosyaya
      yazma seçeneği Studio arayüzünde YOK) — bu daha önce "davranış değişti" olarak
      belgelenmişti; artık DOĞRULANDI: kısıtlama Ctrl+S'in "yanlış yere yazması" değil, o
      seçeneğin TAMAMEN MEVCUT OLMAMASIDIR.
    - **Doğru dışa aktarma yolu: `File → Download a Copy`** — bu, o ANKİ canlı buluttaki
      durumun DOĞRU, GÜNCEL bir yerel `.rbxl` anlık görüntüsünü üretir (deneysel olarak
      kanıtlandı: canlı oturumda konan bir test-attribute, Download a Copy ile üretilen
      dosyada, tamamen YENİ bir Studio sürecinde soğuk açılışta bile korunuyor).
  - **Repository'deki `Place1.rbxl` (git dışı) DETACHED bir anlık görüntüdür** — buluttaki canlı
    durumla OTOMATİK senkron DEĞİLDİR. Yalnızca "Download a Copy" ile üretilip elle
    `Place1.rbxl` üzerine kopyalandığında günceldir. Studio'nun kendi save/publish
    davranışı bu dosyayı KENDİLİĞİNDEN güncellemez.
  - **Dosya-destekli (file-backed) bir oturum** — yani `Place1.rbxl` (veya türetilmiş bir
    kopyası) doğrudan dosyadan açılmışsa — bu oturumda `Save` / `Save As` NORMAL ÇALIŞIR
    (buluta bağlı DEĞİLDİR, `game.PlaceId == 0`).
  - **Bir repository anlık görüntüsü ASLA "Studio kaydedildi" veya "publish edildi" gerekçesiyle
    güncel SAYILMAZ.** Güncellik yalnız şu dörtlüyle KANITLANIR: dosya boyutu + SHA256 hash +
    değişiklik zaman damgası + soğuk yeniden açılış doğrulaması (tamamen yeni bir Studio
    sürecinde, dosyadan doğrudan açılarak).
  - Yedek: `tools\backup-place.ps1` → `builds/` — **yalnızca zaten dışa aktarılmış (Download a
    Copy ile üretilmiş) bir yerel `Place1.rbxl` anlık görüntüsünü yedekler; buluttaki canlı
    place'i kendisi İNDİRMEZ/senkronlamaz** (aşağıdaki "Bilinen Kısıtlar"a bakın).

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
| Dosya | `D:\MutationRNG\Place1.rbxl` | Publish sonrası yerel dosya senkron sorunu için aşağıdaki "Bilinen Kısıtlar"a bakın |
| DataModel adı | `MUTATION RNG` (deneyim adı) | Publish sonrası değişti (önceden `Place1.rbxl`) |
| PlaceId | `133182605380088` | Publish edildi (2026-07-20, MRNG-021 gerçek DataStore testi öncesi); private/unlisted, geliştirme amaçlı (ADR-012, S-1) |
| GameId | `10537415330` | Publish ile birlikte doğrulandı |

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
- `execute_luau` (Server datamodel) İZOLE bir komut-çalıştırma bağlamıdır — GERÇEK, çalışan
  `Main.server.luau` betiğiyle AYNI Luau modül önbelleğini PAYLAŞMAZ. Bir servisin `.init()`'ini
  `execute_luau` ile elle çağırmak yalnız O KOMUT BAĞLAMI içinde geçerlidir; gerçek oyunun
  KENDİ başlatmasının çalışıp çalışmadığını KANITLAMAZ. **Bu yüzden "Main.server otomatik
  çalışıyor mu" gibi sorular yalnız (a) `print()` checkpoint'leriyle GERÇEK script'i izleyerek
  veya (b) gerçek bir CLIENT'tan RemoteEvent/RemoteFunction ateşleyip sunucunun GERÇEK
  yanıtını okuyarak doğrulanabilir — asla doğrudan `execute_luau` içinden `require(...)` edip
  fonksiyon çağırarak DEĞİL** (0.5x sync fix sırasında ampirik olarak doğrulandı: `debugForceRoll`
  doğrudan çağrısı yanlışlıkla "RollService.init() hiç çalışmadı" izlenimi verdi, oysa gerçek
  `RollRequest` remote'u ateşlemek anında doğru yanıt döndü — kök neden modül önbelleği izolasyonuydu).
- **DOĞRULANDI (2026-07-21, 0.5x sync fix) — Publish sonrası "Save to File" TAMAMEN
  KULLANILAMAZ, yalnız "Download a Copy" çalışır:** Yayınlanmış (cloud-backed) bir place
  Studio'da açıldığında `File → Save to File` seçeneği arayüzden KALDIRILIR (devre dışı değil,
  YOK) — bu önceki "Ctrl+S davranışı değişti" gözlemini netleştirir: sorun Ctrl+S'in yanlış
  hedefe yazması değil, o komutun hiç mevcut olmamasıdır. **Doğrulanmış çözüm:**
  `File → Download a Copy` ile üretilen yerel `.rbxl` dosyası GERÇEKTEN GÜNCEL bir anlık
  görüntüdür (test: canlı oturumda konan bir Workspace Attribute, Download a Copy dosyasında,
  tamamen yeni bir Studio sürecinde soğuk açılışta doğrulandı — hem VAR olduğunda hem
  TEMİZLENDİĞİNDE). Bu artık `tools/backup-place.ps1`'in TEK GEÇERLİ girdi kaynağıdır —
  script'in kendisi Download a Copy'yi YAPAMAZ (bu adım her zaman elle, Studio arayüzünden
  yapılır), yalnız zaten-indirilmiş bir dosyayı `builds/`e güvenli şekilde yedekler.
- `Place1.rbxl` zaten `.gitignore`'dadır (kod source-of-truth hep `src/` kalır) — bu senkron
  sorunu git iş akışını ETKİLEMEZ, yalnız world-rollback/final-build yeteneğini etkiler.
- Doğrulama kaydı: `docs/handoffs/0.5x_PLACE_SYNC_VERIFICATION.md`.
