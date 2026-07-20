--!strict
-- EquipService: equip/unequip state yönetimi (MRNG-024). Server-only.
-- ADR-002: equip HİÇBİR gameplay etkisi vermez — yalnızca kozmetik/sosyal gösterim state'i.
-- ADR-009: 0.1-0.5'te görsel UYGULAMA YOK; yalnız server-side equipped state tutulur (0.6'da
-- CharacterVisualController/EquipService görsel uygulamayı devralır).
-- D4 FullForm semantiği: FullForm equip edildiğinde diğer 5 slot equipped haritasında
-- KORUNUR (silinmez) — yalnız render/aktif SAYILMAZ. 0.1-0.5'te render olmadığından bu
-- kuralın şu anki tek karşılığı "hiçbir veri silinmez"dir; görsel bastırma 0.6 işidir.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local Types = require(ReplicatedStorage.Shared.Types)
local Validators = require(script.Parent.Parent.Validators)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local ProfileSync = require(script.Parent.ProfileSync)
local AnalyticsService = require(script.Parent.AnalyticsService)
local FTUEService = require(script.Parent.FTUEService)

local EquipService = {}

local VALID_SLOTS: { [string]: boolean } = {
	Head = true,
	Torso = true,
	Arms = true,
	Legs = true,
	Aura = true,
	FullForm = true,
}

local equipRequestEvent: RemoteEvent
local unequipRequestEvent: RemoteEvent
local equipResultEvent: RemoteEvent

-- Şu an equipped olan mutation'lardan herhangi biri, verilen listede mi (incompatibleWith
-- kontrolü). Bulursa çakışan ID'yi döner, yoksa nil.
local function findEquippedConflict(equipped: { [string]: string }, incompatibleWith: { string }): string?
	for _, otherId in incompatibleWith do
		for _, equippedId in equipped do
			if equippedId == otherId then
				return otherId
			end
		end
	end
	return nil
end

local function handleEquipRequest(player: Player, ...: any)
	local args = { ... }
	local validation = Validators.validateEquipRequest(args)
	if not validation.ok then
		equipResultEvent:FireClient(player, { success = false, reason = validation.reason })
		return
	end
	local mutationId = args[1] :: string

	local entry = MutationCatalog.ById[mutationId]
	if entry == nil then
		equipResultEvent:FireClient(player, { success = false, reason = "INVALID_MUTATION" })
		return
	end

	if not InventoryService.hasMutation(player, mutationId) then
		-- D6: sahip olunmayan ID equip edilemez (istek sessizce değil, açık reddedilir).
		equipResultEvent:FireClient(player, { success = false, reason = "NOT_OWNED" })
		return
	end

	if DataService.isReadOnly(player) then
		equipResultEvent:FireClient(player, { success = false, reason = "PROFILE_READ_ONLY" })
		return
	end

	local data = DataService.getData(player)
	if data == nil then
		equipResultEvent:FireClient(player, { success = false, reason = "PROFILE_READ_ONLY" })
		return
	end

	local conflict = findEquippedConflict(data.equipped, entry.incompatibleWith)
	if conflict ~= nil then
		equipResultEvent:FireClient(player, { success = false, reason = "INCOMPATIBLE", conflictMutationId = conflict })
		return
	end

	-- MRNG-037: "first_equip" funnel adımı — bu equip ÖNCESİ equipped tablosu boş muydu
	-- (hayattaki ilk equip).
	local wasEquippedEmpty = next(data.equipped) == nil
	FTUEService.markFirstEquip(player, wasEquippedEmpty)

	-- Slot exclusivity: ayni slotta yalniz 1 mutation (yeni deger eskisinin UZERINE yazar).
	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		freshData.equipped[entry.slot] = mutationId
	end)

	AnalyticsService.logEquipChanged(player, entry.slot, entry.rarityId)
	equipResultEvent:FireClient(player, { success = true, mutationId = mutationId, slot = entry.slot })
	ProfileSync.fire(player)
end

local function handleUnequipRequest(player: Player, ...: any)
	local args = { ... }
	local validation = Validators.validateUnequipRequest(args)
	if not validation.ok then
		equipResultEvent:FireClient(player, { success = false, reason = validation.reason })
		return
	end
	local slot = args[1] :: string

	if not VALID_SLOTS[slot] then
		equipResultEvent:FireClient(player, { success = false, reason = "INVALID_SLOT" })
		return
	end

	if DataService.isReadOnly(player) then
		equipResultEvent:FireClient(player, { success = false, reason = "PROFILE_READ_ONLY" })
		return
	end

	local data = DataService.getData(player)
	if data == nil then
		equipResultEvent:FireClient(player, { success = false, reason = "PROFILE_READ_ONLY" })
		return
	end

	if data.equipped[slot] == nil then
		equipResultEvent:FireClient(player, { success = false, reason = "SLOT_EMPTY" })
		return
	end

	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		freshData.equipped[slot] = nil
	end)

	equipResultEvent:FireClient(player, { success = true, slot = slot })
	ProfileSync.fire(player)
end

function EquipService.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	equipRequestEvent = remotes:WaitForChild("EquipRequest") :: RemoteEvent
	unequipRequestEvent = remotes:WaitForChild("UnequipRequest") :: RemoteEvent
	equipResultEvent = remotes:WaitForChild("EquipResult") :: RemoteEvent

	equipRequestEvent.OnServerEvent:Connect(handleEquipRequest)
	unequipRequestEvent.OnServerEvent:Connect(handleUnequipRequest)
end

function EquipService.start()
	-- Ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

return EquipService
