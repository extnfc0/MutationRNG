--!strict
-- ProfileSync: StateSync remote'unu tetikleyen ortak yardımcı (MRNG-023/024). Server-only.
-- RollService VE EquipService ikisi de kullanır — D3 "2'den az tüketicisi olan katman
-- kurulmaz" eşiğini bilerek aşar (ortak bir sync noktası olmadan iki serviste aynı kod
-- tekrarlanırdı). DataService'in kendisi network'ten habersiz kalır (D2 sorumluluk ayrımı);
-- bu modül DataService ile Remotes arasındaki tek köprüdür.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local DataService = require(script.Parent.DataService)

local ProfileSync = {}

local stateSyncEvent: RemoteEvent

-- Kalıcı profildeki (inventory + equipped) güncel durumu client'a gönderir. Profil hazır
-- değilse (read-only/yüklenmedi) sessizce hiçbir şey yapmaz — client varsayılan boş state'te kalır.
function ProfileSync.fire(player: Player)
	local data = DataService.getData(player)
	if data == nil then
		return
	end
	stateSyncEvent:FireClient(player, {
		inventory = table.clone(data.inventory),
		equipped = table.clone(data.equipped),
	})
end

function ProfileSync.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	stateSyncEvent = remotes:WaitForChild("StateSync") :: RemoteEvent

	-- DataService:StartSessionAsync yield edebilir (gerçek DataStore çağrısı); profil
	-- hazır olana (veya read-only'ye düşene) kadar kısa aralıklarla kontrol edip ilk
	-- StateSync'i gönderir. Üst sınır ~20sn (güvenlik payı; normalde çok daha hızlı biter).
	Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(function()
			for _ = 1, 200 do
				if not player:IsDescendantOf(Players) then
					return
				end
				if DataService.getData(player) ~= nil or DataService.isReadOnly(player) then
					break
				end
				task.wait(0.1)
			end
			ProfileSync.fire(player)
		end)
	end)
end

return ProfileSync
