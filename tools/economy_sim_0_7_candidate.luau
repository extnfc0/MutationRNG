--!strict
-- MRNG-077 candidate calibration tool. PLANNING ONLY — does not touch EconomyConfig.luau,
-- LuckMath.luau, RNGEngine.luau, or any production code. Mirrors the candidate effectiveBonus
-- formula proposed in docs/planning/18_0_7_ECONOMY_REVIEW_SPEC.md §9-13 using REAL
-- RarityConfig/EconomyConfig/Config values (read-only requires) so results stay grounded in
-- the actual game's numbers. Run via Studio Command Bar / MCP execute_luau (Server) — no
-- DataStore writes, no Instance mutation. Reuses the tools/economy_sim.luau (MRNG-036) D9
-- pattern (deterministic, cooldown-bound upper-bound scenario) rather than inventing a new
-- simulation methodology.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)

-- Candidate constants (docs/planning/18_0_7_ECONOMY_REVIEW_SPEC.md §9) — NOT written to
-- EconomyConfig.luau in this task; MRNG-080+ implementation decides final home for these.
local ZONE_CAP = 0.12
local ZONE_K = 1.2
local POTION_BASE = 0.04
local POTION_CAP = 0.10
local POTION_K = 0.35
local TOTAL_HARD_CAP = 0.55
local SHARD_GAIN_UPGRADE_MAX_BONUS = 0.30
local SHARD_GAIN_POTION_BONUS = 0.15
local SHARD_GAIN_HARD_CAP = 0.45

local function dimReturn(cap: number, k: number, x: number): number
	return cap * (1 - 1 / (1 + k * x))
end

local function zoneBonusTerm(unlockedZoneCount: number): number
	return dimReturn(ZONE_CAP, ZONE_K, unlockedZoneCount)
end

local function potionBonusTerm(potionActive: boolean, potionStrengthLevel: number): number
	if not potionActive then
		return 0
	end
	return POTION_BASE + dimReturn(POTION_CAP - POTION_BASE, POTION_K, potionStrengthLevel)
end

-- Candidate combined-tier-weight function (mirrors LuckMath.computeForLevel shape, but is a
-- STANDALONE planning copy — MRNG-082 decides the real shared-module home for this logic).
local function adjustedTiersCandidate(
	luckLevel: number,
	unlockedZoneCount: number,
	potionActive: boolean,
	potionStrengthLevel: number
): { weightById: { [string]: number }, totalWeight: number }
	local luckTerm = EconomyConfig.LUCK_BONUS_PER_LEVEL * luckLevel
	local combined = math.min(
		TOTAL_HARD_CAP,
		luckTerm + zoneBonusTerm(unlockedZoneCount) + potionBonusTerm(potionActive, potionStrengthLevel)
	)
	local weightById: { [string]: number } = {}
	local total = 0
	for _, tier in RarityConfig.Tiers do
		local rankBonus = (tier.rank - 1) * combined
		local adjusted = math.max(1, math.floor(tier.tierWeight * (1 + rankBonus) + 0.5))
		weightById[tier.id] = adjusted
		total += adjusted
	end
	return { weightById = weightById, totalWeight = total }
end

local lines: { string } = {}
local function log(line: string)
	table.insert(lines, line)
end

local function reportProbabilities(label: string, luckLevel: number, zones: number, potionActive: boolean, potionLevel: number)
	local adjusted = adjustedTiersCandidate(luckLevel, zones, potionActive, potionLevel)
	log(`-- {label} --`)
	for _, tier in RarityConfig.Tiers do
		local p = adjusted.weightById[tier.id] / adjusted.totalWeight
		log(`  {tier.id}: {string.format("%.4f%%", p * 100)} (1 in {math.floor(1 / p + 0.5)})`)
	end
end

log("== MRNG-077 candidate calibration (planning tool, no production writes) ==")
reportProbabilities("regression-zero (luck=0,zone=0,potion=off)", 0, 0, false, 0)
reportProbabilities("current 0.6 max-luck baseline (luck=20,zone=0,potion=off)", 20, 0, false, 0)
reportProbabilities("worst-case (luck=20,zone=1,potion=max,strength=10)", 20, 1, true, 10)

-- Shard Gain combined-bonus check (additive, not multiplicative — proposal binding rule).
local shardCombined = math.min(SHARD_GAIN_HARD_CAP, SHARD_GAIN_UPGRADE_MAX_BONUS + SHARD_GAIN_POTION_BONUS)
log(`Shard Gain worst-case combined bonus: +{string.format("%.1f%%", shardCombined * 100)} (cap={SHARD_GAIN_HARD_CAP})`)

-- Session projection (cooldown-bound, steady-state duplicate/salvage assumption — same D9
-- upper-bound discipline as tools/economy_sim.luau).
local function expectedShardsPerRoll(luckLevel: number, zones: number, potionActive: boolean, potionLevel: number, shardGainLevel: number): number
	local adjusted = adjustedTiersCandidate(luckLevel, zones, potionActive, potionLevel)
	local expected = 0
	for _, tier in RarityConfig.Tiers do
		local p = adjusted.weightById[tier.id] / adjusted.totalWeight
		expected += p * EconomyConfig.SALVAGE_VALUE_BY_RARITY[tier.id]
	end
	local shardGainBonus = math.min(SHARD_GAIN_HARD_CAP, SHARD_GAIN_UPGRADE_MAX_BONUS * (shardGainLevel / 15))
	return expected * (1 + shardGainBonus)
end

for _, hours in { 1, 2, 14 } do
	local rolls = math.floor((hours * 3600) / Config.ROLL_COOLDOWN_SECONDS)
	local newPlayer = expectedShardsPerRoll(0, 0, false, 0, 0) * rolls
	local worstCase = expectedShardsPerRoll(20, 1, true, 10, 15) * rolls
	log(`{hours}h session: rolls={rolls} newPlayer={math.floor(newPlayer)} worstCase={math.floor(worstCase)} ratio={string.format("%.2f", worstCase / newPlayer)}x`)
end

local report = table.concat(lines, "\n")
print(report)
return { report = report }
