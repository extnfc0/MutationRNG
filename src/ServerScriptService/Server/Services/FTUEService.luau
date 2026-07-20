--!strict
-- FTUEService: ilk oyuncu deneyimi (First-Time User Experience) funnel takibi (MRNG-037).
-- Server-only. Funnel adımları (D10 ftue_step event'i): spawn -> first_roll_zone -> first_roll
-- -> first_equip. Yalnız YENİ oyuncular (katılımda envanteri boş olanlar) için tetiklenir —
-- veteran oyuncular her session'da yeniden "spawn" ile huniyi kirletmez (inventory boş
-- olmadığı sürece bu servis sessiz kalır). 0.3'te fiziksel zone sistemi yok (0.4+); "roll
-- zone'a giriş" en yakın karşılığı olarak client'ın ilk state çekmesi (UI hazır, roll
-- butonu görünür) kullanılır — bkz. ProfileSync.

local Players = game:GetService("Players")

local DataService = require(script.Parent.DataService)
local AnalyticsService = require(script.Parent.AnalyticsService)

local FTUEService = {}

-- Session-local: bu oyuncu için funnel adımı zaten loglandı mı (tekrar loglanmasın, D10 "tek olay").
local spawnLogged: { [Player]: boolean } = {}
local rollZoneLogged: { [Player]: boolean } = {}

local function isNewPlayer(player: Player): boolean
	local data = DataService.getData(player)
	return data ~= nil and #data.inventory == 0
end

local function tryLogSpawn(player: Player)
	if spawnLogged[player] then
		return
	end
	if not isNewPlayer(player) then
		return
	end
	spawnLogged[player] = true
	AnalyticsService.logFtueStep(player, "spawn")
end

local function waitForSessionThenLogSpawn(player: Player)
	task.spawn(function()
		for _ = 1, 200 do
			if DataService.hasResolvedSession(player) then
				break
			end
			task.wait(0.1)
		end
		tryLogSpawn(player)
	end)
end

-- ProfileSync.GetProfileState ilk kez çözüldüğünde ("UI hazır, roll butonunu görüyor")
-- çağrılır.
function FTUEService.markRollZoneEntered(player: Player)
	if rollZoneLogged[player] then
		return
	end
	if not isNewPlayer(player) then
		return
	end
	rollZoneLogged[player] = true
	AnalyticsService.logFtueStep(player, "first_roll_zone")
end

-- RollService, roll ÖNCESİ envanter boşsa (bu oyuncunun hayattaki ilk roll'u) çağırır.
function FTUEService.markFirstRoll(player: Player, wasInventoryEmptyBeforeRoll: boolean)
	if wasInventoryEmptyBeforeRoll then
		AnalyticsService.logFtueStep(player, "first_roll")
	end
end

-- EquipService, equip ÖNCESİ equipped tablosu boşsa (bu oyuncunun hayattaki ilk equip'i) çağırır.
function FTUEService.markFirstEquip(player: Player, wasEquippedEmptyBeforeEquip: boolean)
	if wasEquippedEmptyBeforeEquip then
		AnalyticsService.logFtueStep(player, "first_equip")
	end
end

function FTUEService.init()
	Players.PlayerAdded:Connect(waitForSessionThenLogSpawn)

	Players.PlayerRemoving:Connect(function(player: Player)
		spawnLogged[player] = nil
		rollZoneLogged[player] = nil
	end)

	for _, player in Players:GetPlayers() do
		waitForSessionThenLogSpawn(player)
	end
end

function FTUEService.start()
	-- Ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

return FTUEService
