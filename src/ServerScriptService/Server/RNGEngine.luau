--!strict
-- RNGEngine: server-only seçim algoritması (ADR-005, 03 §D8). Saf modül (Instance bağımlılığı
-- dışında; yalnız require ile Shared verisine bağlıdır — Studio dışında da akıl yürütülebilir, D3).
-- RNGShared (gösterim) ile AYNI katman/weight kaynağından beslenir; formül aynı aile.
-- Modifier zinciri SABİT SIRA: base -> zone pool filtresi -> event modifier -> luck -> pity override.
-- 0.1'de yalnız BASE uygulanır; sonraki sürüm sistemleri bu sırayı bozmadan seam'lere eklenir.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local Types = require(ReplicatedStorage.Shared.Types)

type Mutation = Types.Mutation

-- Katman bazlı gruplama (bir kez; katalog frozen olduğundan sabit).
local entriesByRarity: { [Types.RarityId]: { Mutation } } = {}
local tierWeightSumByRarity: { [Types.RarityId]: number } = {}
for _, entry in MutationCatalog.Entries do
	local list = entriesByRarity[entry.rarityId]
	if list == nil then
		list = {}
		entriesByRarity[entry.rarityId] = list
	end
	table.insert(list, entry)
	tierWeightSumByRarity[entry.rarityId] = (tierWeightSumByRarity[entry.rarityId] or 0) + entry.weight
end
for _, list in entriesByRarity do
	table.freeze(list)
end
table.freeze(entriesByRarity)
table.freeze(tierWeightSumByRarity)

local RNGEngine = {}
RNGEngine.__index = RNGEngine

type Self = { random: Random }
export type RNGEngineInstance = typeof(setmetatable({} :: Self, RNGEngine))

-- Üretimde seed KULLANILMAZ (varsayılan entropi, oyuncu-başına RNG durumu YOK — tahmin yüzeyi
-- küçültülür). Yalnız test/simülasyon RNGEngine.new(seed) ile deterministik çağrılır.
function RNGEngine.new(seed: number?): RNGEngineInstance
	local random = if seed ~= nil then Random.new(seed) else Random.new()
	local self: Self = { random = random }
	return setmetatable(self, RNGEngine)
end

-- Katman seçimi: kümülatif tamsayı aralığından (taşma güvenliği: TOTAL_TIER_WEIGHT=10000 << 2^53).
function RNGEngine.selectTier(self: RNGEngineInstance): Types.RarityId
	local roll = self.random:NextInteger(1, RarityConfig.TOTAL_TIER_WEIGHT)
	local cumulative = 0
	for _, tier in RarityConfig.Tiers do
		cumulative += tier.tierWeight
		if roll <= cumulative then
			return tier.id
		end
	end
	error("RNGEngine: katman seçimi başarısız (kümülatif toplam tutarsız)")
end

-- Katman içi seçim: mutation weight'leriyle orantılı (uniform DEĞİL — D8).
function RNGEngine.selectMutationInTier(self: RNGEngineInstance, rarityId: Types.RarityId): Mutation
	local list = entriesByRarity[rarityId]
	local sum = tierWeightSumByRarity[rarityId]
	assert(list ~= nil and sum ~= nil and #list > 0, `RNGEngine: katmanda kayıt yok ({rarityId})`)
	local roll = self.random:NextInteger(1, sum)
	local cumulative = 0
	for _, entry in list do
		cumulative += entry.weight
		if roll <= cumulative then
			return entry
		end
	end
	error(`RNGEngine: katman içi seçim başarısız ({rarityId})`)
end

-- Tam roll: SABİT modifier sırası. 0.1'de yalnız [base] aktif; diğerleri no-op seam.
function RNGEngine.roll(self: RNGEngineInstance): Mutation
	-- [base]
	local rarityId = self:selectTier()
	-- [zone pool filtresi] -- 0.4+ (zone içerik pipeline); 0.1'de no-op
	-- [event modifier]     -- 0.3+ (event sistemi); 0.1'de no-op
	-- [luck]               -- 0.2+ (progression Luck); 0.1'de no-op
	-- [pity override]      -- 0.5+ (pity sistemi); 0.1'de no-op
	return self:selectMutationInTier(rarityId)
end

table.freeze(RNGEngine)

return RNGEngine
