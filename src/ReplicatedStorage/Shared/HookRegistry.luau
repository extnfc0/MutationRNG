--!strict
-- Hook-ID kelime hazinesi (MRNG-013, taslak — D4 NOT). Bu bir API sözleşmesi DEĞİLDİR;
-- yalnızca geçerli hook-ID string'lerinin listesidir. Gerçek event imzaları/davranışı
-- (HookBus runtime contract) 0.5 sonunda dondurulur (MRNG-053). Salt veri; davranış içermez.
-- validate_catalog (MRNG-010) katalogdaki her hook ID'sinin burada var olduğunu denetler.

local HookRegistry = {}

-- Reveal anındaki VFX/audio kancaları — 0.6'da gerçek VFX/ses bağlanır (ADR-009).
local revealHooks: { string } = {
	"VFX_REVEAL_COMMON",
	"VFX_REVEAL_UNCOMMON",
	"VFX_REVEAL_RARE",
	"VFX_REVEAL_EPIC",
	"VFX_REVEAL_LEGENDARY",
}

-- Equip anındaki genel kancalar (slot bazlı değil; mutation-bazlı özel kanca ileride eklenebilir).
local equipHooks: { string } = {
	"VFX_EQUIP_DEFAULT",
	"AUDIO_EQUIP_DEFAULT",
}

-- Hızlı lookup için birleşik set.
local allIds: { [string]: boolean } = {}
for _, id in revealHooks do
	allIds[id] = true
end
for _, id in equipHooks do
	allIds[id] = true
end

HookRegistry.RevealHooks = table.freeze(revealHooks)
HookRegistry.EquipHooks = table.freeze(equipHooks)
HookRegistry.AllIds = table.freeze(allIds)

function HookRegistry.isValidHookId(id: string): boolean
	return allIds[id] == true
end

table.freeze(HookRegistry)

return HookRegistry
