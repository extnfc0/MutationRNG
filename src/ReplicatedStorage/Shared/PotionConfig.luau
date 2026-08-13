--!strict
-- PotionConfig: potion TİP KİMLİĞİ sözlüğü (MRNG-085, 19_0_7_SCHEMA_V3_SPEC.md). SALT kimlik
-- registry'si — HookRegistry.luau ile aynı desen (isim sözleşmesi, davranış içermez).
-- Kullanıcı kararı (2026-07-22): yalnız bu 3 potion tipi onaylı; başka id EKLENMEZ (Discovery
-- Potion vb. ertelendi, bu dosyanın kapsamı DIŞINDA). Süre/güç/ekonomi sabitleri BİLEREK burada
-- YOK — onlar MRNG-086 kapsamı (GEÇİCİ/onaysız ekonomi değerleri), bu dosya yalnız kimlik.

local PotionConfig = {}

PotionConfig.POTION_LUCK = "POTION_LUCK"
PotionConfig.POTION_ROLLSPEED = "POTION_ROLLSPEED"
PotionConfig.POTION_SHARDGAIN = "POTION_SHARDGAIN"

-- Hızlı lookup + isValidPotionType için birleşik set (HookRegistry.AllIds ile aynı desen).
local validIds: { [string]: boolean } = {
	[PotionConfig.POTION_LUCK] = true,
	[PotionConfig.POTION_ROLLSPEED] = true,
	[PotionConfig.POTION_SHARDGAIN] = true,
}

PotionConfig.ValidIds = table.freeze(validIds)

function PotionConfig.isValidPotionType(potionType: string): boolean
	return validIds[potionType] == true
end

table.freeze(PotionConfig)

return PotionConfig
