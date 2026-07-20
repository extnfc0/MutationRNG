--!strict
-- economy_sim (MRNG-036, 0.3 DoD). Studio Command Bar / MCP test script (D9). 1 saatlik
-- (3600sn) ortalama oyuncu oturumunu simüle eder: roll -> duplicate salvage (D9 AutoShards
-- varsayımı — canlı 0.3 UI'da manuel/sağ-tık ama ekonomik model bunu varsayar, bkz.
-- EconomyService) -> karşılanabilir en ucuz upgrade'i satın al (greedy/ekonomik-optimal oyuncu).
-- ÜST SINIR senaryosu: roll oranı Config.ROLL_COOLDOWN_SECONDS'a bağlı maksimum sürdürülebilir
-- hız — ortalama oturum bundan daha gevşektir (güvenli/muhafazakâr taraf).
-- Deterministik seed (tekrar üretilebilir rapor). Hedef bant D9/EconomyConfig'te kod değişikliği
-- gerektirmeden kalibre edilir (yalnız EconomyConfig.luau'daki sayılar).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)
local RNGEngine = require(ServerScriptService.Server.RNGEngine)

local SESSION_SECONDS = 3600
local SEED = 20260721 -- sabit: tekrar üretilebilir rapor

local UPGRADE_IDS = { "Luck", "RollSpeed", "Storage" }

local function costForLevel(curve: EconomyConfig.UpgradeCurve, level: number): number
	return math.floor(curve.baseCost * curve.growth ^ level)
end

local engine = RNGEngine.new(SEED)

local shards = 0
local totalEarned = 0
local totalSpent = 0
local rollsPerformed = 0
local ownedInventory: { [string]: number } = {} -- mutationId -> sahip olunan kopya sayısı
local levels: { [string]: number } = { Luck = 0, RollSpeed = 0, Storage = 0 }
local purchases: { [string]: number } = { Luck = 0, RollSpeed = 0, Storage = 0 }

local rollsPerSession = math.floor(SESSION_SECONDS / Config.ROLL_COOLDOWN_SECONDS)

for _ = 1, rollsPerSession do
	rollsPerformed += 1
	local mutation = engine:roll(levels.Luck)
	local ownedCount = ownedInventory[mutation.id] or 0
	if ownedCount >= 1 then
		-- Duplicate: D9 AutoShards varsayımı ile hemen salvage edilir (envanter şişmez).
		local value = EconomyConfig.SALVAGE_VALUE_BY_RARITY[mutation.rarityId]
		shards += value
		totalEarned += value
	else
		ownedInventory[mutation.id] = 1
	end

	-- Greedy: her rollden sonra, karşılanabilecek en ucuz upgrade'i satın al (mevcutsa).
	local bestUpgrade: string? = nil
	local bestCost = math.huge
	for _, upgradeId in UPGRADE_IDS do
		local curve = EconomyConfig.UPGRADES[upgradeId]
		local level = levels[upgradeId]
		if level < curve.maxLevel then
			local cost = costForLevel(curve, level)
			if cost <= shards and cost < bestCost then
				bestUpgrade = upgradeId
				bestCost = cost
			end
		end
	end
	if bestUpgrade ~= nil then
		shards -= bestCost
		totalSpent += bestCost
		levels[bestUpgrade] += 1
		purchases[bestUpgrade] += 1
	end
end

local netFlow = totalEarned - totalSpent
local netFlowRatio = if totalEarned > 0 then netFlow / totalEarned else 0

local lines: { string } = {}
local function log(line: string)
	table.insert(lines, line)
end

log("== economy_sim raporu (1 saatlik oturum) ==")
log(`rollsPerformed={rollsPerformed} seed={SEED}`)
log(`totalEarned={totalEarned} totalSpent={totalSpent} netFlow={netFlow} netFlowRatio={string.format("%.3f", netFlowRatio)}`)
log(`finalShards={shards}`)
for _, upgradeId in UPGRADE_IDS do
	log(`{upgradeId}: Lv.{levels[upgradeId]} ({purchases[upgradeId]} satın alma)`)
end

local failed = false
local function check(name: string, ok: boolean, detail: string)
	if not ok then
		failed = true
	end
	log(`[{if ok then "PASS" else "FAIL"}] {name}: {detail}`)
end

-- Hedef bant (0.3 kalibrasyon heuristiği; EconomyConfig.luau yorumunda belirtildiği gibi kod
-- değişikliği gerektirmeden yalnız o dosyadaki sayılarla ayarlanabilir):
check("bakiye_negatif_degil", shards >= 0, `finalShards={shards}`)

local totalPurchases = purchases.Luck + purchases.RollSpeed + purchases.Storage
check("en_az_bir_satin_alma", totalPurchases >= 1, `toplam={totalPurchases}`)

-- Luck, RNG'yi doğrudan güçlendiren "prestij" hattı (bkz. EconomyConfig.luau yorumu) — bilerek
-- ÇOK OTURUMLU bir hedef olarak kalibre edilir; bu üst-sınır (cooldown-bound) senaryoda bile
-- maxLevel'a ulaşmamalı. RollSpeed/Storage küçük QoL hatları olduğundan aynı senaryoda
-- maxlanmaları kabul edilebilir (progression derinliği yalnız Luck üzerinden ölçülür).
check(
	"luck_prestij_hatti_trivialize_olmadi",
	levels.Luck < EconomyConfig.UPGRADES.Luck.maxLevel,
	`Luck Lv.{levels.Luck}/{EconomyConfig.UPGRADES.Luck.maxLevel}`
)

check(
	"net_akis_hedef_bantta",
	netFlowRatio >= -0.05 and netFlowRatio <= 0.60,
	`netFlowRatio={string.format("%.3f", netFlowRatio)} (bant: [-0.05, 0.60])`
)

log(if failed then "SONUÇ: FAIL" else "SONUÇ: PASS")
local report = table.concat(lines, "\n")
print(report)
return { pass = not failed, report = report, netFlowRatio = netFlowRatio, levels = levels, finalShards = shards }
