--!strict
-- rng_simulation (MRNG-010, 0.1 DoD). Studio Command Bar / test script (D8). 10^6 çekiliş;
-- gözlenen frekans ile RNGShared'ın gösterdiği (=gerçek) olasılıkları karşılaştırır.
-- Tolerans (D8): |gözlenen-beklenen|/beklenen < %2 katman rank'ı EPIC'in ALTINDA (Common/
-- Uncommon/Rare); rank EPIC ve üstü (ultra-nadir) için Poisson tabanlı geniş aralık —
-- sabit örnek sayısına göre DEĞİL, rarity rank'ına göre belirlenir (Epic/Legendary düşük
-- mutlak sayımda bile istatistiksel gürültüye tabidir, %2 sabit eşiği yanlış pozitif üretir).
-- Deterministik seed (tekrar üretilebilir rapor).
-- Bu dosya doğrudan game.ServerScriptService.* ve game.ReplicatedStorage.* modüllerini
-- require eder; yalnız Studio (Edit/Server datamodel, tam DataModel erişimi) içinde çalıştırılır.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RNGShared = require(ReplicatedStorage.Shared.RNGShared)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local RNGEngine = require(ServerScriptService.Server.RNGEngine)

local SAMPLE_SIZE = 1_000_000
local SEED = 20260720 -- sabit: tekrar üretilebilir rapor
local ULTRA_RARE_MIN_RANK = 4 -- EPIC ve üstü (RarityConfig rank alanı; FULLFORM_MIN_RANK ile aynı eşik)

local engine = RNGEngine.new(SEED)

local tierCounts: { [string]: number } = {}
local mutationCounts: { [string]: number } = {}
for _, tier in RarityConfig.Tiers do
	tierCounts[tier.id] = 0
end
for _, entry in MutationCatalog.Entries do
	mutationCounts[entry.id] = 0
end

for _ = 1, SAMPLE_SIZE do
	local mutation = engine:roll()
	tierCounts[mutation.rarityId] += 1
	mutationCounts[mutation.id] += 1
end

local lines: { string } = {}
local function log(line: string)
	table.insert(lines, line)
end

local failed = false

-- rank'a göre tolerans: Epic altı sabit %2; Epic+ Poisson tabanlı (düşük N'de gerçekçi bant).
local function toleranceFor(rank: number, expectedCount: number): number
	if rank < ULTRA_RARE_MIN_RANK then
		return 0.02
	end
	return 5 / math.sqrt(math.max(expectedCount, 1))
end

log("== rng_simulation raporu ==")
log(`örnek boyutu={SAMPLE_SIZE} seed={SEED}`)
log("-- Katman dağılımı --")
for _, tier in RarityConfig.Tiers do
	local observed = tierCounts[tier.id] / SAMPLE_SIZE
	local expected = RNGShared.getTierProbability(tier.id)
	local relError = math.abs(observed - expected) / expected
	local expectedCount = expected * SAMPLE_SIZE
	local tolerance = toleranceFor(tier.rank, expectedCount)
	local pass = relError < tolerance
	if not pass then
		failed = true
	end
	log(
		`{tier.id}: gözlenen={string.format("%.5f", observed)} beklenen={string.format("%.5f", expected)} `
			.. `relHata={string.format("%.4f", relError)} tolerans={string.format("%.4f", tolerance)} {if pass then "PASS" else "FAIL"}`
	)
end

log("-- Mutation dağılımı (özet: min/max relatif hata) --")
local worstRelError = 0
local worstId = ""
for _, entry in MutationCatalog.Entries do
	local observed = mutationCounts[entry.id] / SAMPLE_SIZE
	local expected = RNGShared.getMutationProbability(entry.id)
	local relError = math.abs(observed - expected) / expected
	local expectedCount = expected * SAMPLE_SIZE
	local rank = RarityConfig.ById[entry.rarityId].rank
	local tolerance = toleranceFor(rank, expectedCount)
	if relError >= worstRelError then
		worstRelError = relError
		worstId = entry.id
	end
	if relError >= tolerance then
		failed = true
		log(`[FAIL] {entry.id}: relHata={string.format("%.4f", relError)} tolerans={string.format("%.4f", tolerance)}`)
	end
end
log(`En yüksek relatif hata: {worstId} ({string.format("%.4f", worstRelError)})`)

log(if failed then "SONUÇ: FAIL" else "SONUÇ: PASS")
local report = table.concat(lines, "\n")
print(report)
return { pass = not failed, report = report }
