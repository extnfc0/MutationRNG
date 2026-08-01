--!strict
-- SALT odds hesaplama/gösterim matematiği (ADR-005 / 03 §D8). Seçim YAPMAZ.
-- Gösterilen odds = gerçek odds: bu modül ve RNGEngine (server-only) AYNI kaynaktan —
-- LuckMath'in önbellekli luck-ayarlı tablosundan — beslenir. Client ve server bu dosyayı require eder.
-- P(tier) = tierWeight(luck-ayarlı) / totalWeight(luck-ayarlı) ; P(m) = P(tier) * weight(m) / Σ weight(katman üyeleri).

local MutationCatalog = require(script.Parent.MutationCatalog)
local Types = require(script.Parent.Types)
local LuckMath = require(script.Parent.LuckMath)

local RNGShared = {}

-- Katman içi toplam weight (bir kez hesaplanır; katalog frozen olduğundan değişmez). Luck yalnız
-- KATMANLAR ARASI ağırlığı etkiler (LuckMath); katman İÇİ dağılım luck'tan bağımsızdır.
local tierWeightSum: { [Types.RarityId]: number } = {}
for _, entry in MutationCatalog.Entries do
	tierWeightSum[entry.rarityId] = (tierWeightSum[entry.rarityId] or 0) + entry.weight
end
table.freeze(tierWeightSum)

-- MRNG-082: zoneUnlockedCount (açılmış kalıcı zone sayısı) da luckLevel gibi opsiyonel-varsayılan-0
-- desenle LuckMath'e geçirilir — client-gösterilen odds ile server-seçim math'i AYNI çağrı şeklini
-- (LuckMath.getAdjustedTiers(luckLevel, zoneUnlockedCount)) kullanır, "gösterilen odds = gerçek
-- odds" ilkesi zone terimi altında da korunur (ADR-005).
function RNGShared.getTierProbability(rarityId: Types.RarityId, luckLevel: number?, zoneUnlockedCount: number?): number
	local adjusted = LuckMath.getAdjustedTiers(luckLevel or 0, zoneUnlockedCount or 0)
	local weight = adjusted.weightById[rarityId]
	assert(weight ~= nil, `RNGShared: geçersiz rarityId ({rarityId})`)
	return weight / adjusted.totalWeight
end

function RNGShared.getMutationProbability(mutationId: string, luckLevel: number?, zoneUnlockedCount: number?): number
	local entry = MutationCatalog.ById[mutationId]
	assert(entry ~= nil, `RNGShared: geçersiz mutationId ({mutationId})`)
	local sumInTier = tierWeightSum[entry.rarityId]
	assert(sumInTier ~= nil and sumInTier > 0, `RNGShared: katman toplam weight'i yok ({entry.rarityId})`)
	return RNGShared.getTierProbability(entry.rarityId, luckLevel, zoneUnlockedCount) * (entry.weight / sumInTier)
end

export type OddsRow = {
	mutationId: string,
	displayName: string,
	rarityId: Types.RarityId,
	probability: number,
}

-- UI'nin odds ekranında göstereceği tam liste; seçimle AYNI ağırlık verisinden türetilir.
function RNGShared.getAllOdds(luckLevel: number?, zoneUnlockedCount: number?): { OddsRow }
	local rows: { OddsRow } = {}
	for _, entry in MutationCatalog.Entries do
		table.insert(rows, {
			mutationId = entry.id,
			displayName = entry.displayName,
			rarityId = entry.rarityId,
			probability = RNGShared.getMutationProbability(entry.id, luckLevel, zoneUnlockedCount),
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
