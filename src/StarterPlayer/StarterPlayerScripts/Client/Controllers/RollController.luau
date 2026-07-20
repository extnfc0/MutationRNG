--!strict
-- RollController: roll isteği gönderimi + reveal state (D2). Client yalnızca NİYET gönderir;
-- RNG/bakiye/envanter kararları server'dadır (RollService). Bu modül yalnız UI binding yapar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local UIController = require(script.Parent.UIController)

type Handles = UIController.Handles

local RollController = {}

local FAILURE_TEXT: { [string]: string } = {
	RATE_LIMITED = "Çok hızlı roll yapıyorsun, biraz bekle.",
	ROLL_IN_PROGRESS = "Bir roll zaten işleniyor.",
	COOLDOWN = "Roll bekleme süresi (cooldown) devam ediyor.",
	INVENTORY_FULL = "Oturum envanteri dolu.",
	INTERNAL_ERROR = "Beklenmeyen bir hata oluştu.",
	NOT_IN_ZONE = "Roll yapmak için ışıklı bölgeye gir.",
}
local FAILURE_COLOR = Color3.fromRGB(240, 90, 90)

function RollController.init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local rollRequestEvent = remotes:WaitForChild("RollRequest") :: RemoteEvent
	local rollResultEvent = remotes:WaitForChild("RollResult") :: RemoteEvent
	local stateSyncEvent = remotes:WaitForChild("StateSync") :: RemoteEvent

	local handles: Handles = UIController.build(playerGui)

	handles.rollButton.MouseButton1Click:Connect(function()
		rollRequestEvent:FireServer()
	end)

	rollResultEvent.OnClientEvent:Connect(function(payload: any)
		if payload.success then
			local entry = MutationCatalog.ById[payload.mutationId]
			local tier = RarityConfig.ById[payload.rarityId]
			if entry ~= nil and tier ~= nil then
				UIController.setResultText(handles, `{entry.displayName} — {tier.displayName}!`, tier.color)
			end
		else
			local reason = tostring(payload.reason)
			UIController.setResultText(handles, FAILURE_TEXT[reason] or "Roll başarısız.", FAILURE_COLOR)
		end
	end)

	stateSyncEvent.OnClientEvent:Connect(function(payload: any)
		UIController.setInventory(handles, payload.inventory)
		UIController.setZoneState(handles, payload.hasEnteredZone == true)
	end)
end

return RollController
