--!strict
-- EconomyService: Shards ekonomisi (MRNG-030). Server-only. Salvage = envanterden bir MUT_*
-- örneği düşer, rarity'ye göre Shards kazandırır. Tüm mutasyonlar DataService.enqueue üzerinden
-- yapılır (D3 profil-başına seri kuyruk) — bu servis DataStore/ProfileStore'a doğrudan ERİŞMEZ.
-- T-06/T-11: tüm doğrulama (sahiplik, equipped-son-kopya koruması) enqueue ÖNCESİ, senkron
-- olarak yapılır — RollService/EquipService ile aynı "yield yok, tek thread'de sıralı işlenir"
-- varsayımı (çift salvage / çift harcama exploit yüzeyi bu şekilde kapanır).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)
local Types = require(ReplicatedStorage.Shared.Types)
local Validators = require(script.Parent.Parent.Validators)
local DataService = require(script.Parent.DataService)
local ProfileSync = require(script.Parent.ProfileSync)
local AnalyticsService = require(script.Parent.AnalyticsService)
local DailyService = require(script.Parent.DailyService)

local EconomyService = {}

local salvageRequestEvent: RemoteEvent
local salvageResultEvent: RemoteEvent

local function countCopies(inventory: { string }, mutationId: string): number
	local count = 0
	for _, id in inventory do
		if id == mutationId then
			count += 1
		end
	end
	return count
end

local function removeOneCopy(inventory: { string }, mutationId: string): boolean
	for index, id in inventory do
		if id == mutationId then
			table.remove(inventory, index)
			return true
		end
	end
	return false
end

local function isEquippedAnywhere(equipped: { [string]: string }, mutationId: string): boolean
	for _, id in equipped do
		if id == mutationId then
			return true
		end
	end
	return false
end

-- Ortak çekirdek: hem remote handler hem DevTools/test yolları bunu kullanır (tek doğrulama
-- kaynağı — iki ayrı yerde kopyalanmış kontrol mantığı DRIFT riski taşır).
local function performSalvage(player: Player, mutationId: string): (boolean, string, number?)
	local entry = MutationCatalog.ById[mutationId]
	if entry == nil then
		return false, "INVALID_MUTATION", nil
	end

	if DataService.isReadOnly(player) then
		return false, "PROFILE_READ_ONLY", nil
	end

	local data = DataService.getData(player)
	if data == nil then
		return false, "PROFILE_READ_ONLY", nil
	end

	local ownedCount = countCopies(data.inventory, mutationId)
	if ownedCount <= 0 then
		return false, "NOT_OWNED", nil
	end

	if ownedCount <= 1 and isEquippedAnywhere(data.equipped, mutationId) then
		-- Son kopya kuşanılmışsa reddedilir: equipped => owned garantisi (D6) korunur.
		return false, "EQUIPPED_LAST_COPY", nil
	end

	local shardsGained = EconomyConfig.SALVAGE_VALUE_BY_RARITY[entry.rarityId]
	assert(shardsGained ~= nil, `EconomyService: rarity için salvage değeri tanımsız ({entry.rarityId})`)

	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		if not removeOneCopy(freshData.inventory, mutationId) then
			return
		end
		freshData.shards += shardsGained
	end)

	AnalyticsService.logSalvage(player, entry.rarityId, shardsGained)
	DailyService.recordProgress(player, "SALVAGE_ACTION")
	return true, "OK", shardsGained
end

local function handleSalvageRequest(player: Player, ...: any)
	local args = { ... }
	local validation = Validators.validateSalvageRequest(args)
	if not validation.ok then
		salvageResultEvent:FireClient(player, { success = false, reason = validation.reason })
		return
	end
	local mutationId = args[1] :: string

	local success, reason, shardsGained = performSalvage(player, mutationId)
	if not success then
		salvageResultEvent:FireClient(player, { success = false, reason = reason })
		return
	end

	salvageResultEvent:FireClient(player, {
		success = true,
		mutationId = mutationId,
		shardsGained = shardsGained,
	})
	ProfileSync.fire(player)
end

function EconomyService.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	salvageRequestEvent = remotes:WaitForChild("SalvageRequest") :: RemoteEvent
	salvageResultEvent = remotes:WaitForChild("SalvageResult") :: RemoteEvent

	salvageRequestEvent.OnServerEvent:Connect(handleSalvageRequest)
end

function EconomyService.start()
	-- Ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

-- Yalnızca DevTools tarafından çağrılır — çift-salvage race testi için remote'suz doğrudan
-- çağrı yolu (MRNG-030 acceptance: "Race testi (çift salvage) temiz"). MRNG-054 güvenlik
-- regresyonu bulgusu: bu koruma eskiden yalnız YORUMDA belgeliydi, fonksiyonun KENDİSİ
-- IsStudio() denetlemiyordu — burada gerçek koda taşındı (DataService/MonetizationService'teki
-- debug fonksiyonlarıyla aynı desen).
function EconomyService.debugSalvage(player: Player, mutationId: string): (boolean, string, number?)
	if not RunService:IsStudio() then
		error("EconomyService.debugSalvage: yalnızca Studio içinde kullanılabilir")
	end
	local success, reason, shardsGained = performSalvage(player, mutationId)
	if success then
		ProfileSync.fire(player)
	end
	return success, reason, shardsGained
end

return EconomyService
