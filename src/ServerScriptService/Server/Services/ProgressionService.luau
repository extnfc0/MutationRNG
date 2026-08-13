--!strict
-- ProgressionService: Luck/RollSpeed/Storage upgrade hatları (MRNG-031). Server-only.
-- Maliyet eğrisi EconomyConfig.UPGRADES'ten okunur (ADR-011: hardcode yok). Satın alma
-- DataService.enqueue üzerinden atomik yapılır (D3) — tüm doğrulama (tavan, yetersiz bakiye)
-- enqueue ÖNCESİ senkron yapılır, RollService/EquipService/EconomyService ile aynı "yield yok,
-- tek thread'de sıralı işlenir" varsayımı (çift satın alma/çift harcama exploit yüzeyi kapanır).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)
local Validators = require(script.Parent.Parent.Validators)
local DataService = require(script.Parent.DataService)
local ProfileSync = require(script.Parent.ProfileSync)
local AnalyticsService = require(script.Parent.AnalyticsService)

local ProgressionService = {}

local purchaseUpgradeRequestEvent: RemoteEvent
local purchaseUpgradeResultEvent: RemoteEvent

local LEVEL_FIELD_BY_UPGRADE: { [string]: string } = {
	Luck = "luckLevel",
	RollSpeed = "rollSpeedLevel",
	Storage = "storageLevel",
	-- MRNG-084: 3 yeni upgrade hattı — level alanları MRNG-080 schema v3 ile ZATEN mevcut
	-- (progression.shardGainLevel/potionDurationLevel/potionStrengthLevel).
	ShardGain = "shardGainLevel",
	PotionDuration = "potionDurationLevel",
	PotionStrength = "potionStrengthLevel",
}

-- cost(level) = floor(baseCost * growth^level), level = mevcut seviye (0-indexed) — EconomyConfig'te belgelenen formül.
local function costForLevel(curve: EconomyConfig.UpgradeCurve, level: number): number
	return math.floor(curve.baseCost * curve.growth ^ level)
end

-- Ortak çekirdek: hem remote handler hem DevTools/test yolları bunu kullanır (tek doğrulama
-- kaynağı — iki ayrı yerde kopyalanmış kontrol mantığı DRIFT riski taşır).
local function performPurchase(player: Player, upgradeId: string): (boolean, string, number?, number?)
	local curve = EconomyConfig.UPGRADES[upgradeId]
	local levelField = LEVEL_FIELD_BY_UPGRADE[upgradeId]
	if curve == nil or levelField == nil then
		return false, "INVALID_UPGRADE", nil, nil
	end

	if DataService.isReadOnly(player) then
		return false, "PROFILE_READ_ONLY", nil, nil
	end

	local data = DataService.getData(player)
	if data == nil then
		return false, "PROFILE_READ_ONLY", nil, nil
	end

	local currentLevel = (data.progression :: any)[levelField] :: number
	if currentLevel >= curve.maxLevel then
		return false, "MAX_LEVEL", nil, nil
	end

	local cost = costForLevel(curve, currentLevel)
	if data.shards < cost then
		return false, "INSUFFICIENT_SHARDS", cost, nil
	end

	local newLevel = currentLevel + 1
	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		freshData.shards -= cost
		;(freshData.progression :: any)[levelField] = newLevel
	end)

	AnalyticsService.logUpgradePurchased(player, upgradeId, newLevel, cost)
	return true, "OK", cost, newLevel
end

local function handlePurchaseUpgradeRequest(player: Player, ...: any)
	local args = { ... }
	local validation = Validators.validatePurchaseUpgradeRequest(args)
	if not validation.ok then
		purchaseUpgradeResultEvent:FireClient(player, { success = false, reason = validation.reason })
		return
	end
	local upgradeId = args[1] :: string

	local success, reason, cost, newLevel = performPurchase(player, upgradeId)
	if not success then
		purchaseUpgradeResultEvent:FireClient(player, { success = false, reason = reason, upgradeId = upgradeId, cost = cost })
		return
	end

	purchaseUpgradeResultEvent:FireClient(player, {
		success = true,
		upgradeId = upgradeId,
		cost = cost,
		newLevel = newLevel,
	})
	ProfileSync.fire(player)
end

function ProgressionService.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	purchaseUpgradeRequestEvent = remotes:WaitForChild("PurchaseUpgradeRequest") :: RemoteEvent
	purchaseUpgradeResultEvent = remotes:WaitForChild("PurchaseUpgradeResult") :: RemoteEvent

	purchaseUpgradeRequestEvent.OnServerEvent:Connect(handlePurchaseUpgradeRequest)
end

function ProgressionService.start()
	-- Ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

-- Yalnızca DevTools tarafından çağrılır — tavan/yetersiz bakiye red testleri için remote'suz
-- doğrudan çağrı yolu (MRNG-031 acceptance). MRNG-054 güvenlik regresyonu bulgusu: bu koruma
-- eskiden yalnız YORUMDA belgeliydi, fonksiyonun KENDİSİ IsStudio() denetlemiyordu (DataService/
-- MonetizationService'teki debug fonksiyonlarıyla TUTARSIZDI) — burada gerçek koda taşındı.
function ProgressionService.debugPurchase(player: Player, upgradeId: string): (boolean, string, number?, number?)
	if not RunService:IsStudio() then
		error("ProgressionService.debugPurchase: yalnızca Studio içinde kullanılabilir")
	end
	local success, reason, cost, newLevel = performPurchase(player, upgradeId)
	if success then
		ProfileSync.fire(player)
	end
	return success, reason, cost, newLevel
end

return ProgressionService
