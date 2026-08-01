--!strict
-- RNGEngine: server-only seçim algoritması (ADR-005, 03 §D8). Saf modül (Instance bağımlılığı
-- dışında; yalnız require ile Shared verisine bağlıdır — Studio dışında da akıl yürütülebilir, D3).
-- RNGShared (gösterim) ile AYNI katman/weight kaynağından beslenir; formül aynı aile.
-- Modifier zinciri SABİT SIRA: base -> zone pool filtresi -> event modifier -> luck -> pity override.
-- 0.1'de yalnız BASE uygulanır; sonraki sürüm sistemleri bu sırayı bozmadan seam'lere eklenir.
-- MRNG-082: "zone-luck" terimi tier AĞIRLIKLARINI ([base]+[luck] içinde, LuckMath'te) etkiler ve
-- zone POOL filtresinden (aşağıdaki filterListForZone, tier İÇİ havuzu daraltır) TAMAMEN AYRIDIR —
-- ikisi karıştırılmamalı: zone-luck açılmış zone SAYISINA bağlıdır (kalıcı stat), pool filtresi
-- oyuncunun o anki fiziksel zoneId'sine bağlıdır.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local Types = require(ReplicatedStorage.Shared.Types)
local LuckMath = require(ReplicatedStorage.Shared.LuckMath)
local ZoneConfig = require(ReplicatedStorage.Shared.ZoneConfig)
local PityConfig = require(ReplicatedStorage.Shared.PityConfig)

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
-- luckLevel (MRNG-032): LuckMath'in önbellekli ağırlık tablosundan okunur (D8) — luckLevel=0
-- iken RarityConfig.Tiers ile birebir aynı sonucu üretir.
function RNGEngine.selectTier(self: RNGEngineInstance, luckLevel: number?, zoneUnlockedCount: number?): Types.RarityId
	local adjusted = LuckMath.getAdjustedTiers(luckLevel or 0, zoneUnlockedCount or 0)
	local roll = self.random:NextInteger(1, adjusted.totalWeight)
	local cumulative = 0
	for _, tier in adjusted.orderedWeights do
		cumulative += tier.tierWeight
		if roll <= cumulative then
			return tier.id
		end
	end
	error("RNGEngine: katman seçimi başarısız (kümülatif toplam tutarsız)")
end

-- MRNG-043: zoneId varsa ve o zonun kısıtlı bir havuzu varsa, YALNIZ bu tier+zone kesişimindeki
-- kayıtları döner. Kesişim BOŞSA nil döner (çağıran taraf global pool'a düşer — plan edge case:
-- "zone'da hiç enabled mutation kalmazsa -> fallback: global pool").
local function filterListForZone(list: { Mutation }, zoneId: string?): ({ Mutation }?, number?)
	if zoneId == nil then
		return nil, nil
	end
	local zone = ZoneConfig.Zones[zoneId]
	if zone == nil or zone.enabledMutationIds == nil then
		return nil, nil
	end
	local filtered: { Mutation } = {}
	local filteredSum = 0
	for _, entry in list do
		if zone.enabledMutationIds[entry.id] then
			table.insert(filtered, entry)
			filteredSum += entry.weight
		end
	end
	if #filtered == 0 then
		return nil, nil
	end
	return filtered, filteredSum
end

-- Katman içi seçim: mutation weight'leriyle orantılı (uniform DEĞİL — D8). zoneId verilirse ve
-- o zonun bu katmanda en az bir kaydı varsa YALNIZ o kayıtlardan seçilir; yoksa (boş kesişim)
-- global pool'a (tüm katman) sessizce düşülür — asla hata/crash değil.
function RNGEngine.selectMutationInTier(self: RNGEngineInstance, rarityId: Types.RarityId, zoneId: string?): Mutation
	local list = entriesByRarity[rarityId]
	local sum = tierWeightSumByRarity[rarityId]
	assert(list ~= nil and sum ~= nil and #list > 0, `RNGEngine: katmanda kayıt yok ({rarityId})`)

	local filteredList, filteredSum = filterListForZone(list, zoneId)
	if filteredList ~= nil and filteredSum ~= nil then
		list = filteredList
		sum = filteredSum
	end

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

-- Tam roll: SABİT modifier sırası. luckLevel MRNG-032'den itibaren [base]+[luck] birleşik
-- uygulanır (selectTier içinde, LuckMath önbellekli tablosu üzerinden). MRNG-043: zoneId
-- verilirse [zone pool filtresi] selectMutationInTier içinde uygulanır — tier OLASILIKLARINI
-- DEĞİŞTİRMEZ (yalnız tier İÇİNDEKİ mutasyon havuzunu daraltır), bu yüzden gösterilen tier
-- odds'ı (RNGShared) zone'dan bağımsız doğru kalır (ADR-005). MRNG-050: pityActive true ise
-- [pity override] normal [base]+[luck] tier seçimini TAMAMEN BASKILAR — selectTier hiç
-- çağrılmaz, tier doğrudan PityConfig.GUARANTEED_RARITY_ID'ye sabitlenir; zone filtresi ve
-- katman-içi seçim NORMAL şekilde bu sabit tier üzerinde devam eder (boş-havuz→global-pool
-- fallback dahil, MRNG-043 ile aynı davranış — pity'nin zone ile özel bir etkileşimi YOK).
-- İkinci dönüş değeri (pityTriggered) çağıran tarafın (RollService) audit/analytics'e
-- gerçek pity durumunu yazması için — 0.3'teki hep-false placeholder'ın yerini alır.
-- MRNG-082: zoneUnlockedCount (5. opsiyonel param) [luck] terimine EKLENİR (selectTier ->
-- LuckMath) — açılmış kalıcı zone SAYISIDIR, oyuncunun fiziksel konumundan BAĞIMSIZDIR. zoneId
-- (3. param) hâlâ YALNIZ pool filtresini besler; ikisi ayrı kavram (bkz. dosya başı notu).
function RNGEngine.roll(self: RNGEngineInstance, luckLevel: number?, zoneId: string?, pityActive: boolean?, zoneUnlockedCount: number?): (Mutation, boolean)
	local rarityId: Types.RarityId
	local pityTriggered = false
	if pityActive then
		rarityId = PityConfig.GUARANTEED_RARITY_ID :: Types.RarityId
		pityTriggered = true
	else
		-- [base] + [luck] (+ [zone-luck] terimi, açılmış zone sayısına göre — MRNG-082)
		rarityId = self:selectTier(luckLevel, zoneUnlockedCount)
	end
	-- [zone pool filtresi] -- MRNG-043
	-- [event modifier]     -- 0.3+ (event sistemi); henüz no-op
	local mutation = self:selectMutationInTier(rarityId, zoneId)
	return mutation, pityTriggered
end

table.freeze(RNGEngine)

return RNGEngine
