--!strict
-- Hook-ID kelime hazinesi — DONDURULDU (MRNG-053, 0.5 sonu, kullanıcı kuralı 9). Bu bir API
-- SÖZLEŞMESİDİR: burada listelenen ID'ler + kategorileri artık yalnız yeni bir ADR ile
-- değiştirilebilir (CLAUDE.md R-11). Gerçek event imzaları/payload şekilleri ve versiyonlama
-- `docs/contracts/HOOK_CONTRACT.md`'de belgelenir; çalışma zamanı fire/connect mekanizması
-- `StarterPlayerScripts/Client/HookBus.luau`'dadır (bu dosya yalnız GEÇERLİ ID listesi — salt
-- veri, davranış içermez). validate_catalog (MRNG-010/047) katalogdaki her hook ID'sinin burada
-- var olduğunu denetler.
--
-- Kategoriler (kullanıcı kuralı 9 — UI/VFX/SFX/animation/zone/rarity/roll-result/equip/input):
-- gerçek VFX/SFX/animasyon/kamera ÜRETİMİ 0.6'dadır (ADR-009, GÖRSEL AGENT KİLİDİ) — burada
-- yalnız İSİM SÖZLEŞMESİ dondurulur, 0.5'te üretim YAPILMAZ.

local HookRegistry = {}

HookRegistry.CONTRACT_VERSION = 1

-- roll-result / equip anındaki VFX kancaları (nadirliğe göre; equip genel).
local vfxHooks: { string } = {
	"VFX_REVEAL_COMMON",
	"VFX_REVEAL_UNCOMMON",
	"VFX_REVEAL_RARE",
	"VFX_REVEAL_EPIC",
	"VFX_REVEAL_LEGENDARY",
	"VFX_EQUIP_DEFAULT",
	"VFX_RARITY_ANNOUNCE_GLOBAL",
}

-- SFX (ses) kancaları — equip + sunucu-geneli nadir duyuru anı.
local audioHooks: { string } = {
	"AUDIO_EQUIP_DEFAULT",
	"AUDIO_RARITY_ANNOUNCE_GLOBAL",
}

-- Animasyon kancaları — roll sonucu reveal + equip anı (karakter/rig animasyonu, 0.6).
local animHooks: { string } = {
	"ANIM_ROLL_REVEAL",
	"ANIM_EQUIP",
}

-- Kamera kancaları — nadir roll'un "sosyal çıktı anı" vurgusu (CLAUDE.md proje kimliği).
local cameraHooks: { string } = {
	"CAMERA_RARITY_FOCUS",
}

-- Zone geçiş kancaları (ZoneService server-authoritative zone tespiti; sunum tarafı 0.6'da
-- client'a zone-değişim bildirimi eklendiğinde bağlanır — bkz. HOOK_CONTRACT.md açık not).
local zoneHooks: { string } = {
	"ZONE_ENTER_TRANSITION",
	"ZONE_EXIT_TRANSITION",
}

-- UI durum kancaları (FTUE rehberliği aç/kapa gibi salt-UI olaylar; VFX/SFX değil).
local uiHooks: { string } = {
	"UI_FTUE_HIGHLIGHT_ON",
	"UI_FTUE_HIGHLIGHT_OFF",
}

-- Input/cihaz kancaları (InputController/GamepadController tespit anları — 0.6'nın cihaza özgü
-- sunum ayarlamaları, örn. konsol HUD büyütme, için).
local inputHooks: { string } = {
	"INPUT_DEVICE_TOUCH_DETECTED",
	"INPUT_GAMEPAD_CONNECTED",
}

-- Geriye dönük isimler (0.3'ten beri MutationCatalog.hooks alanı bu iki alt kümeyi kullanır —
-- bkz. Types.MutationHooks: reveal tekil ID, equip liste).
HookRegistry.RevealHooks = table.freeze({
	"VFX_REVEAL_COMMON",
	"VFX_REVEAL_UNCOMMON",
	"VFX_REVEAL_RARE",
	"VFX_REVEAL_EPIC",
	"VFX_REVEAL_LEGENDARY",
})
HookRegistry.EquipHooks = table.freeze({ "VFX_EQUIP_DEFAULT", "AUDIO_EQUIP_DEFAULT" })

HookRegistry.VfxHooks = table.freeze(vfxHooks)
HookRegistry.AudioHooks = table.freeze(audioHooks)
HookRegistry.AnimHooks = table.freeze(animHooks)
HookRegistry.CameraHooks = table.freeze(cameraHooks)
HookRegistry.ZoneHooks = table.freeze(zoneHooks)
HookRegistry.UiHooks = table.freeze(uiHooks)
HookRegistry.InputHooks = table.freeze(inputHooks)

-- Hızlı lookup için birleşik set — TÜM kategoriler.
local allIds: { [string]: boolean } = {}
for _, list in { vfxHooks, audioHooks, animHooks, cameraHooks, zoneHooks, uiHooks, inputHooks } do
	for _, id in list do
		allIds[id] = true
	end
end

HookRegistry.AllIds = table.freeze(allIds)

function HookRegistry.isValidHookId(id: string): boolean
	return allIds[id] == true
end

table.freeze(HookRegistry)

return HookRegistry
