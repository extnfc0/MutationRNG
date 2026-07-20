--!strict
-- RollService: roll akışı orkestrasyonu (D2 Services). Server-only. Roll sonucu KALICI
-- envantere InventoryService üzerinden yazılır (MRNG-023 — 0.1'deki oturum-içi envanter
-- tamamen kaldırıldı, tek envanter katmanı kalıcı profildir). TTL'li aktif-roll kilidi +
-- cooldown + rate limit ile istek-frekansı istismar yüzeyi kapatılır (D6: client RNG
-- girdisi göndermez).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local Validators = require(script.Parent.Parent.Validators)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local RNGEngine = require(script.Parent.Parent.RNGEngine)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local ProfileSync = require(script.Parent.ProfileSync)
local SocialService = require(script.Parent.SocialService)

local RollService = {}

-- Yalnız GEÇİCİ/oturum-bazlı roll akışı state'i (cooldown/TTL kilidi). Envanter BURADA
-- TUTULMAZ — kalıcı veri her zaman DataService.getData(player).inventory üzerinden okunur.
type Session = {
	activeRollUntil: number, -- os.clock() TTL; bu zamandan önce yeni roll REDDEDİLİR
	lastRollAt: number,
}

local sessions: { [Player]: Session } = {}
local rateLimiter = RateLimiter.new(Config.ROLL_REQUESTS_PER_WINDOW, Config.RATE_LIMIT_WINDOW_SECONDS)
local engine = RNGEngine.new() -- üretim: seed yok (varsayılan entropi, D8)

local remotesFolder: Folder
local rollRequestEvent: RemoteEvent
local rollResultEvent: RemoteEvent

local nextRollId = 0
local function generateRollId(): string
	nextRollId += 1
	return `ROLL_{os.time()}_{nextRollId}`
end

local function getOrCreateSession(player: Player): Session
	local session = sessions[player]
	if session == nil then
		session = { activeRollUntil = 0, lastRollAt = 0 }
		sessions[player] = session
	end
	return session
end

-- MRNG-034: RarityConfig.announceGlobal=true olan katmanlar (EPIC/LEGENDARY) sunucu geneline
-- duyurulur (SocialService kendi 1/sn throttle + coalescing'ini uygular).
local function announceIfRare(player: Player, mutation: Types.Mutation)
	local tier = RarityConfig.ById[mutation.rarityId]
	if tier ~= nil and tier.announceGlobal then
		SocialService.announceRare(player, mutation.id, mutation.rarityId)
	end
end

local function handleRollRequest(player: Player, ...: any)
	local args = { ... }
	local validation = Validators.validateRollRequest(args)
	if not validation.ok then
		rollResultEvent:FireClient(player, { success = false, reason = validation.reason, rollId = generateRollId() })
		return
	end

	if not rateLimiter:tryConsume(player.UserId, "RollRequest") then
		rollResultEvent:FireClient(player, { success = false, reason = "RATE_LIMITED", rollId = generateRollId() })
		return
	end

	if DataService.isReadOnly(player) then
		-- D7: read-only profile yeni kalıcı veri kazanamaz; roll baştan reddedilir (RNG
		-- sonucu üretilip sonra "kaydedilemedi" denmez — tutarsız/hayalet sonuç önlenir).
		rollResultEvent:FireClient(player, { success = false, reason = "PROFILE_READ_ONLY", rollId = generateRollId() })
		return
	end

	local profileData = DataService.getData(player)
	if profileData == nil then
		rollResultEvent:FireClient(player, { success = false, reason = "PROFILE_READ_ONLY", rollId = generateRollId() })
		return
	end

	local session = getOrCreateSession(player)
	local now = os.clock()

	if now < session.activeRollUntil then
		rollResultEvent:FireClient(player, { success = false, reason = "ROLL_IN_PROGRESS", rollId = generateRollId() })
		return
	end
	if now - session.lastRollAt < Config.ROLL_COOLDOWN_SECONDS then
		rollResultEvent:FireClient(player, { success = false, reason = "COOLDOWN", rollId = generateRollId() })
		return
	end
	if #profileData.inventory >= Config.SESSION_INVENTORY_LIMIT then
		rollResultEvent:FireClient(player, { success = false, reason = "INVENTORY_FULL", rollId = generateRollId() })
		return
	end

	session.activeRollUntil = now + Config.ACTIVE_ROLL_TTL_SECONDS
	session.lastRollAt = now

	local didRoll, result = pcall(function()
		return engine:roll(profileData.progression.luckLevel)
	end)

	session.activeRollUntil = 0 -- roll senkron tamamlandı; kilidi hemen serbest bırak

	if not didRoll then
		rollResultEvent:FireClient(player, { success = false, reason = "INTERNAL_ERROR", rollId = generateRollId() })
		return
	end

	local mutation = result :: Types.Mutation
	InventoryService.addMutation(player, mutation.id)
	announceIfRare(player, mutation)

	rollResultEvent:FireClient(player, {
		success = true,
		mutationId = mutation.id,
		rarityId = mutation.rarityId,
		rollId = generateRollId(),
	})
	ProfileSync.fire(player)
end

function RollService.init()
	remotesFolder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	rollRequestEvent = remotesFolder:WaitForChild("RollRequest") :: RemoteEvent
	rollResultEvent = remotesFolder:WaitForChild("RollResult") :: RemoteEvent

	rollRequestEvent.OnServerEvent:Connect(handleRollRequest)

	Players.PlayerAdded:Connect(function(player: Player)
		getOrCreateSession(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil
		rateLimiter:clearPlayer(player.UserId)
	end)

	for _, player in Players:GetPlayers() do
		getOrCreateSession(player)
	end
end

function RollService.start()
	-- 0.1'de ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

-- Yalnızca DevTools (ServerStorage/DevTools, RunService:IsStudio() korumalı) tarafından
-- çağrılır. Rate limit/cooldown/TTL production kontrolleri BİLEREK atlanır (QA amaçlı);
-- bu fonksiyon client'a hiçbir şekilde remote ile açılmaz, yalnız server-side require ile erişilir.
function RollService.debugForceRoll(player: Player): Types.Mutation
	local profileData = DataService.getData(player)
	local luckLevel = if profileData then profileData.progression.luckLevel else 0
	local mutation = engine:roll(luckLevel)
	InventoryService.addMutation(player, mutation.id)
	announceIfRare(player, mutation)
	rollResultEvent:FireClient(player, {
		success = true,
		mutationId = mutation.id,
		rarityId = mutation.rarityId,
		rollId = generateRollId(),
	})
	ProfileSync.fire(player)
	return mutation
end

return RollService
