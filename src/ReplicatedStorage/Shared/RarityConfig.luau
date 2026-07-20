--!strict
-- 5 katmanlı nadirlik tanımı (MRNG-003). SALT VERİ + saf erişim tabloları.
-- ADR-005: tierWeight POZİTİF TAMSAYI; katman seçimi kümülatif aralıktan yapılır.
-- Gösterilen odds = gerçek odds: RNGShared (gösterim) ve RNGEngine (seçim) AYNI tabloyu kullanır.
-- Toplam tierWeight = 10000 → taban olasılıklar: %60 / %28 / %9 / %2.5 / %0.5 (luck öncesi).

local Types = require(script.Parent.Types)

type RarityConfigEntry = Types.RarityConfigEntry

local tiers: { RarityConfigEntry } = {
	{
		id = "COMMON",
		displayName = "Common",
		rank = 1,
		tierWeight = 6000,
		color = Color3.fromRGB(178, 178, 178),
		announceGlobal = false,
	},
	{
		id = "UNCOMMON",
		displayName = "Uncommon",
		rank = 2,
		tierWeight = 2800,
		color = Color3.fromRGB(88, 195, 106),
		announceGlobal = false,
	},
	{
		id = "RARE",
		displayName = "Rare",
		rank = 3,
		tierWeight = 900,
		color = Color3.fromRGB(66, 133, 244),
		announceGlobal = false,
	},
	{
		id = "EPIC",
		displayName = "Epic",
		rank = 4,
		tierWeight = 250,
		color = Color3.fromRGB(170, 82, 222),
		announceGlobal = true,
	},
	{
		id = "LEGENDARY",
		displayName = "Legendary",
		rank = 5,
		tierWeight = 50,
		color = Color3.fromRGB(240, 165, 0),
		announceGlobal = true,
	},
}

-- Veri bütünlüğü koruması (ADR-005'in yapısal güvencesi; tam denetim MRNG-010 validate_catalog'da):
-- tierWeight pozitif tamsayı olmalı, rank'lar 1..n ardışık olmalı.
local totalTierWeight = 0
for index, tier in tiers do
	assert(tier.rank == index, `RarityConfig: rank sıralı değil ({tier.id})`)
	assert(tier.tierWeight > 0 and tier.tierWeight % 1 == 0, `RarityConfig: tierWeight pozitif tamsayı değil ({tier.id})`)
	totalTierWeight += tier.tierWeight
	table.freeze(tier) -- entry'ler salt okunur
end

local byId: { [Types.RarityId]: RarityConfigEntry } = {}
for _, tier in tiers do
	byId[tier.id] = tier
end

local RarityConfig = {
	-- rank artan sırada (1 = en yaygın)
	Tiers = table.freeze(tiers),
	ById = table.freeze(byId),
	TOTAL_TIER_WEIGHT = totalTierWeight, -- 10000; kümülatif toplam 2^53 sınırının çok altında (D8)
}

table.freeze(RarityConfig)

return RarityConfig
