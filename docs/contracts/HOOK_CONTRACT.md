# Hook Contract — DONDURULDU (MRNG-053, 2026-07-21)

Statü: **DONDU**. Bu belge + `src/ReplicatedStorage/Shared/HookRegistry.luau` + `src/StarterPlayer/StarterPlayerScripts/Client/HookBus.luau` birlikte 0.6'nın kullanacağı sunum kancası (VFX/SFX/animasyon/kamera/UI/input) sözleşmesini oluşturur. Bu üçlüde bir değişiklik (ID ekleme/kaldırma/yeniden adlandırma, payload şekli değişikliği) **yalnızca yeni bir ADR ile** yapılabilir (CLAUDE.md R-11, kullanıcı kuralı 9).

Kapsam dışı: gerçek VFX/SFX/animasyon/kamera **üretimi**. Bu 0.6'nın işidir (ADR-009, GÖRSEL AGENT KİLİDİ). 0.5'te yalnız isim sözleşmesi + çalışan bus mekanizması + (var olan tetikleme noktalarında) additif `HookBus.fire()` çağrıları vardır — production'da şu an **hiçbir gerçek dinleyici yok**.

## Mekanizma

- `HookRegistry.luau` (ReplicatedStorage/Shared): geçerli hook ID kelime hazinesi + kategori listeleri. Salt veri.
- `HookBus.luau` (StarterPlayerScripts/Client): çalışma zamanı pub/sub. `HookBus.connect(hookId, callback): () -> ()` (disconnect döner), `HookBus.fire(hookId, payload)`. Geçersiz ID ile çağrı **hata fırlatır** (sessizce yutulmaz — D7).
- `HookBus.CONTRACT_VERSION` = `HookRegistry.CONTRACT_VERSION` = **1**.
- 0.6 kullanımı: `local disconnect = HookBus.connect("VFX_REVEAL_EPIC", function(payload) ... end)`.

## Hook Sözlüğü

### VFX (`VfxHooks`)

| ID | Tetiklenme anı | Payload | Üretim durumu |
|---|---|---|---|
| `VFX_REVEAL_COMMON` / `_UNCOMMON` / `_RARE` / `_EPIC` / `_LEGENDARY` | Roll sonucu başarıyla göründüğünde (rarity'ye göre) | `{ mutationId: string, rarityId: string }` | Bağlı — `RollController.luau` (rollResultEvent handler) |
| `VFX_EQUIP_DEFAULT` | Equip başarılı olduğunda | `{ mutationId: string, slot: string? }` | Bağlı — `RollController.luau` (equipResultEvent handler) |
| `VFX_RARITY_ANNOUNCE_GLOBAL` | Sunucu geneli nadir roll duyurusu (AnnounceRare) | `{ kind: "single"\|"batch", mutationId: string?, rarityId: string?, playerName: string?, count: number? }` (ham `AnnounceRare` payload'ı) | Bağlı — `RollController.luau` (announceRareEvent handler) |

> **Çoklu-dinleyici / çapraz-alan not (MRNG-070):** `HookBus.connect` her hook ID için bir dinleyici LİSTESİ tutar (fan-out, her çağrı `pcall` ile izole) — mekanizma tasarım gereği aynı ID'ye birden fazla dinleyicinin bağlanmasına İZİN VERİR ve kategori sınırı ZORLAMAZ. Bu sayede `AudioController.luau`, ayrı bir `AUDIO_REVEAL_*` ID'si İCAT ETMEDEN, reveal sesi için `VFX_REVEAL_*` kancalarına ikinci bir (çapraz-alan) dinleyici olarak bağlanır — aynı `{mutationId, rarityId}` payload'ını tüketir. Bu, yeni ID eklemez/kaldırmaz/yeniden adlandırmaz, `CONTRACT_VERSION` değişmez; yalnız var olan bir fire noktasının birden fazla sunum tüketicisi tarafından paylaşılabildiğini belgeler.

### SFX (`AudioHooks`)

| ID | Tetiklenme anı | Payload | Üretim durumu |
|---|---|---|---|
| `AUDIO_EQUIP_DEFAULT` | Equip başarılı olduğunda | `{ mutationId: string, slot: string? }` | Bağlı |
| `AUDIO_RARITY_ANNOUNCE_GLOBAL` | Sunucu geneli nadir roll duyurusu | Ham `AnnounceRare` payload'ı | Bağlı |

### Animasyon (`AnimHooks`)

| ID | Tetiklenme anı | Payload | Üretim durumu |
|---|---|---|---|
| `ANIM_ROLL_REVEAL` | Roll sonucu başarıyla göründüğünde | `{ mutationId: string, rarityId: string }` | Bağlı |
| `ANIM_EQUIP` | Equip başarılı olduğunda | `{ mutationId: string, slot: string? }` | Bağlı |

### Kamera (`CameraHooks`)

| ID | Tetiklenme anı | Payload | Üretim durumu |
|---|---|---|---|
| `CAMERA_RARITY_FOCUS` | Sunucu geneli nadir roll duyurusu ("sosyal çıktı anı", CLAUDE.md proje kimliği) | Ham `AnnounceRare` payload'ı | Bağlı |

### Zone (`ZoneHooks`)

| ID | Tetiklenme anı | Payload | Üretim durumu |
|---|---|---|---|
| `ZONE_ENTER_TRANSITION` | Oyuncu bir zone'a girdiğinde | `{ zoneId: string }` | **BAĞLI DEĞİL** — açık not aşağıda |
| `ZONE_EXIT_TRANSITION` | Oyuncu bir zone'dan çıktığında | `{ zoneId: string }` | **BAĞLI DEĞİL** — açık not aşağıda |

> **Açık not:** `ZoneService` (server-authoritative, MRNG-043) şu an zone değişimini client'a AYRI bir bildirimle iletmiyor (yalnız roll anında sunucu içi kullanılıyor). Bu iki hook ID sözleşmeye DONDURULDU, ancak gerçek tetikleme için client'a bir zone-değişim bildirim mekanizması (yeni RemoteEvent veya client-side pozisyon tahmini) EKLENMESİ gerekir — bu, MRNG-053 kapsamının parçası değildir (kullanıcı kuralı: "yeni kapsam veya gameplay özelliği ekleme"). 0.6 bu hook'lara ihtiyaç duyduğunda, önce bu bildirim mekanizmasının eklenmesi ayrı bir teknik görev olarak açılmalıdır.

### UI (`UiHooks`)

| ID | Tetiklenme anı | Payload | Üretim durumu |
|---|---|---|---|
| `UI_FTUE_HIGHLIGHT_ON` | FTUE roll-butonu rehberliği açıldığında (yeni oyuncu, boş envanter) | `{}` | Bağlı — `RollController.luau` |
| `UI_FTUE_HIGHLIGHT_OFF` | FTUE rehberliği kapatıldığında (ilk başarılı roll) | `{}` | Bağlı |

### Input (`InputHooks`)

| ID | Tetiklenme anı | Payload | Üretim durumu |
|---|---|---|---|
| `INPUT_DEVICE_TOUCH_DETECTED` | Client init'te, cihaz dokunmatik-birincil ise (bir kez) | `{ isTouch: true }` | Bağlı — `InputController.luau` |
| `INPUT_GAMEPAD_CONNECTED` | İlk gamepad bağlantısında (bir kez, sonraki yeniden-bağlanışlarda tekrar ateşlenmez) | `{}` | Bağlı — `GamepadController.luau` |

## Katalog Doğrulaması

`MutationCatalog.luau`'daki her mutasyonun `hooks.reveal` (tekil ID) ve `hooks.equip` (ID listesi) alanları `HookRegistry.isValidHookId()` ile denetlenir — hem yükleme anında (MutationCatalog kendi `assert`'leri) hem de `tools/validate_catalog.luau`'nun ikincil katmanında (MRNG-047 zorunlu adım). Şu an katalog yalnız `RevealHooks` (VFX_REVEAL_*) ve `EquipHooks` (VFX_EQUIP_DEFAULT, AUDIO_EQUIP_DEFAULT) alt kümelerini kullanıyor — bu geriye dönük uyumluluk `HookRegistry.RevealHooks`/`EquipHooks` alanlarıyla korunur.

## Smoke Test

`tools/hookbus_smoke_test.luau` (Client datamodel, Play modu gerekir): `HookRegistry.AllIds`'teki HER ID için bir stub dinleyici `HookBus.connect` ile bağlanır, sonra her ID `HookBus.fire()` ile tetiklenir ve stub'ın çağrıldığı doğrulanır. Ayrıca geçersiz bir ID ile `fire`/`connect` çağrısının hata fırlattığı doğrulanır. `report.pass` alanı kontrol edilir.

## Versiyonlama Kuralı

- Yeni bir hook ID EKLEMEK (mevcutları bozmadan) → additive, `CONTRACT_VERSION` ARTIRILMAZ, yalnız bu tablo güncellenir.
- Mevcut bir ID'yi KALDIRMAK/yeniden ADLANDIRMAK/payload şeklini DEĞİŞTİRMEK → yapısal değişiklik, `CONTRACT_VERSION` artırılır + ADR yazılır + bu belge güncellenir.
