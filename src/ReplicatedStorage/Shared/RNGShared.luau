--!strict
-- SALT odds hesaplama/gösterim matematiği (ADR-005 / 03 §D8). Seçim YAPMAZ.
-- Gösterilen odds = gerçek odds: bu modül ve RNGEngine (server-only, aynı katman/weight
-- verisinden) AYNI formülü kullanır. Client ve server bu dosyayı require eder.
-- P(tier) = tierWeight / TOTAL_TIER_WEIGHT ; P(m) = P(tier) * weight(m) / Σ weight(katman üyeleri).

local RarityConfig = require(script.Parent.RarityConfig)
local MutationCatalog = require(script.Parent.MutationCatalog)
local Types = require(script.Parent.Types)

local RNGShared = {}

-- Katman içi toplam weight (bir kez hesaplanır; katalog frozen olduğundan değişmez).
local tierWeightSum: { [Types.RarityId]: number } = {}
for _, entry in MutationCatalog.Entries do
	tierWeightSum[entry.rarityId] = (tierWeightSum[entry.rarityId] or 0) + entry.weight
end
table.freeze(tierWeightSum)

function RNGShared.getTierProbability(rarityId: Types.RarityId): number
	local tier = RarityConfig.ById[rarityId]
	assert(tier ~= nil, `RNGShared: geçersiz rarityId ({rarityId})`)
	return tier.tierWeight / RarityConfig.TOTAL_TIER_WEIGHT
end

function RNGShared.getMutationProbability(mutationId: string): number
	local entry = MutationCatalog.ById[mutationId]
	assert(entry ~= nil, `RNGShared: geçersiz mutationId ({mutationId})`)
	local sumInTier = tierWeightSum[entry.rarityId]
	assert(sumInTier ~= nil and sumInTier > 0, `RNGShared: katman toplam weight'i yok ({entry.rarityId})`)
	return RNGShared.getTierProbability(entry.rarityId) * (entry.weight / sumInTier)
end

export type OddsRow = {
	mutationId: string,
	displayName: string,
	rarityId: Types.RarityId,
	probability: number,
}

-- UI'nin odds ekranında göstereceği tam liste; seçimle AYNI ağırlık verisinden türetilir.
function RNGShared.getAllOdds(): { OddsRow }
	local rows: { OddsRow } = {}
	for _, entry in MutationCatalog.Entries do
		table.insert(rows, {
			mutationId = entry.id,
			displayName = entry.displayName,
			rarityId = entry.rarityId,
			probability = RNGShared.getMutationProbability(entry.id),
		})
	end
	table.sort(rows, function(a, b)
		if a.probability == b.probability then
			return a.mutationId < b.mutationId
		end
		return a.probability < b.probability
	end)
	return rows
end

-- 1/N gösterimi (ör. "1 in 833"). Sıfır olasılık teorik olarak oluşamaz (weight>0 garantili).
function RNGShared.formatOneInN(probability: number): string
	assert(probability > 0, "RNGShared: sıfır/negatif olasılık formatlanamaz")
	return `1 in {math.floor(1 / probability + 0.5)}`
end

return RNGShared
