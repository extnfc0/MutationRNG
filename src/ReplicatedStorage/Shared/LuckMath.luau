--!strict
-- Luck'ın nadirlik ağırlıklarına etkisi (MRNG-032, D8). SALT hesaplama; RNG seçimi YAPMAZ.
-- RNGEngine (seçim, server) VE RNGShared (gösterim, client+server) AYNI önbellekli tablodan
-- beslenir — "gösterilen odds = gerçek odds" ilkesi (ADR-005) Luck etkisi altında da korunur.
-- Formül: her katmanın tierWeight'i, katmanın rank'ına (1=COMMON hiç etkilenmez, rank arttıkça
-- etki artar) ve luckLevel'e göre ölçeklenir. Sonuç POZİTİF TAMSAYIYA yuvarlanır (ADR-005).
-- Sonuçlar luckLevel başına ÖNBELLEKLENİR — aynı seviye için tekrar hesaplanmaz (D8).

local RarityConfig = require(script.Parent.RarityConfig)
local EconomyConfig = require(script.Parent.EconomyConfig)
local Types = require(script.Parent.Types)

local LuckMath = {}

export type LuckAdjustedTiers = {
	weightById: { [Types.RarityId]: number },
	orderedWeights: { { id: Types.RarityId, tierWeight: number } }, -- RarityConfig.Tiers sırasıyla birebir
	totalWeight: number,
}

local cache: { [number]: LuckAdjustedTiers } = {}

local function computeForLevel(luckLevel: number): LuckAdjustedTiers
	local weightById: { [Types.RarityId]: number } = {}
	local orderedWeights: { { id: Types.RarityId, tierWeight: number } } = {}
	local total = 0
	for _, tier in RarityConfig.Tiers do
		local rankBonus = (tier.rank - 1) * EconomyConfig.LUCK_BONUS_PER_LEVEL * luckLevel
		local adjusted = math.max(1, math.floor(tier.tierWeight * (1 + rankBonus) + 0.5))
		weightById[tier.id] = adjusted
		table.insert(orderedWeights, { id = tier.id, tierWeight = adjusted })
		total += adjusted
	end
	return { weightById = table.freeze(weightById), orderedWeights = table.freeze(orderedWeights), totalWeight = total }
end

-- luckLevel negatif olamaz (ProgressionService seviyeleri hep >=0 garanti eder); 0 = etkisiz taban
-- (RarityConfig.Tiers ile birebir aynı sonucu üretir).
function LuckMath.getAdjustedTiers(luckLevel: number): LuckAdjustedTiers
	assert(luckLevel >= 0, "LuckMath: luckLevel negatif olamaz")
	local cached = cache[luckLevel]
	if cached == nil then
		cached = computeForLevel(luckLevel)
		cache[luckLevel] = cached
	end
	return cached
end

return LuckMath
