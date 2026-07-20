--!strict
-- InventoryService: kalıcı mutation envanteri (MRNG-023). Server-only.
-- Tüm değişiklikler DataService.enqueue üzerinden yapılır (D3 profil-başına seri kuyruk
-- kuralı) — bu servis DataStore/ProfileStore'a doğrudan ERİŞMEZ, yalnız DataService üzerinden.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local DataService = require(script.Parent.DataService)

local InventoryService = {}

-- Envantere mutation ekler (roll sonucu). Katalogda olmayan ID assert ile reddedilir —
-- çağıran taraf (RollService) zaten yalnız RNGEngine'den gelen geçerli ID gönderir; bu
-- savunma katmanıdır (anlamsız/uydurma ID'nin sessizce kalıcı hale gelmesini engeller).
-- MRNG-033: aynı işlemde collectionDiscovered işaretlenir — collection, salvage ile envanterden
-- düşse bile KÜÇÜLMEZ (keşif kalıcı; bkz. Types.PlayerProfileData.collectionDiscovered).
function InventoryService.addMutation(player: Player, mutationId: string)
	assert(MutationCatalog.ById[mutationId] ~= nil, `InventoryService: geçersiz mutationId ({mutationId})`)
	DataService.enqueue(player, function()
		local data = DataService.getData(player)
		if data == nil then
			return
		end
		table.insert(data.inventory, mutationId)
		data.collectionDiscovered[mutationId] = true
	end)
end

-- Oyuncunun bu mutasyona sahip olup olmadığını kontrol eder (equip-öncesi sahiplik doğrulaması).
-- Read-only/oturumsuz durumda güvenli varsayılan: false (D7 — yazma/harcama reddedilir).
function InventoryService.hasMutation(player: Player, mutationId: string): boolean
	local data = DataService.getData(player)
	if data == nil then
		return false
	end
	for _, id in data.inventory do
		if id == mutationId then
			return true
		end
	end
	return false
end

-- MRNG-035: roll_performed analytics event'inin isNew alanı için — mutation daha önce hiç
-- keşfedilmiş mi (inventory'den BAĞIMSIZ, collectionDiscovered küçülmez).
function InventoryService.hasDiscovered(player: Player, mutationId: string): boolean
	local data = DataService.getData(player)
	if data == nil then
		return false
	end
	return data.collectionDiscovered[mutationId] == true
end

return InventoryService
