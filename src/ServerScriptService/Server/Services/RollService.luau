--!strict
-- RollService: roll akışı orkestrasyonu (D2 Services). Server-only. Oturum-içi envanter
-- (0.1'de kalıcılık YOK — DataService 0.2'de gelir). TTL'li aktif-roll kilidi + cooldown +
-- rate limit ile istek-frekansı istismar yüzeyi kapatılır (D6: client RNG girdisi göndermez).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Validators = require(script.Parent.Parent.Validators)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local RNGEngine = require(script.Parent.Parent.RNGEngine)

local RollService = {}

type Session = {
	inventory: { string }, -- MUT_* id listesi, roll sırasına göre
	activeRollUntil: number, -- os.clock() TTL; bu zamandan önce yeni roll REDDEDİLİR
	lastRollAt: number,
	hasEnteredZone: boolean, -- FTUE: RollZone'a bir kez dokunulmadan roll KABUL EDİLMEZ (T-anti-AFK-only kimlik ilkesi)
}

local sessions: { [Player]: Session } = {}
local rateLimiter = RateLimiter.new(Config.ROLL_REQUESTS_PER_WINDOW, Config.RATE_LIMIT_WINDOW_SECONDS)
local engine = RNGEngine.new() -- üretim: seed yok (varsayılan entropi, D8)

local remotesFolder: Folder
local rollRequestEvent: RemoteEvent
local rollResultEvent: RemoteEvent
local stateSyncEvent: RemoteEvent

local nextRollId = 0
local function generateRollId(): string
	nextRollId += 1
	return `ROLL_{os.time()}_{nextRollId}`
end

local function getOrCreateSession(player: Player): Session
	local session = sessions[player]
	if session == nil then
		session = { inventory = {}, activeRollUntil = 0, lastRollAt = 0, hasEnteredZone = false }
		sessions[player] = session
	end
	return session
end

local function fireStateSync(player: Player)
	local session = sessions[player]
	if session == nil then
		return
	end
	stateSyncEvent:FireClient(player, {
		inventory = table.clone(session.inventory),
		hasEnteredZone = session.hasEnteredZone,
	})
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

	local session = getOrCreateSession(player)

	if not session.hasEnteredZone then
		rollResultEvent:FireClient(player, { success = false, reason = "NOT_IN_ZONE", rollId = generateRollId() })
		return
	end

	local now = os.clock()

	if now < session.activeRollUntil then
		rollResultEvent:FireClient(player, { success = false, reason = "ROLL_IN_PROGRESS", rollId = generateRollId() })
		return
	end
	if now - session.lastRollAt < Config.ROLL_COOLDOWN_SECONDS then
		rollResultEvent:FireClient(player, { success = false, reason = "COOLDOWN", rollId = generateRollId() })
		return
	end
	if #session.inventory >= Config.SESSION_INVENTORY_LIMIT then
		rollResultEvent:FireClient(player, { success = false, reason = "INVENTORY_FULL", rollId = generateRollId() })
		return
	end

	session.activeRollUntil = now + Config.ACTIVE_ROLL_TTL_SECONDS
	session.lastRollAt = now

	local didRoll, result = pcall(function()
		return engine:roll()
	end)

	session.activeRollUntil = 0 -- roll senkron tamamlandı; kilidi hemen serbest bırak

	if not didRoll then
		rollResultEvent:FireClient(player, { success = false, reason = "INTERNAL_ERROR", rollId = generateRollId() })
		return
	end

	local mutation = result :: Types.Mutation
	table.insert(session.inventory, mutation.id)

	rollResultEvent:FireClient(player, {
		success = true,
		mutationId = mutation.id,
		rarityId = mutation.rarityId,
		rollId = generateRollId(),
	})
	fireStateSync(player)
end

function RollService.init()
	remotesFolder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	rollRequestEvent = remotesFolder:WaitForChild("RollRequest") :: RemoteEvent
	rollResultEvent = remotesFolder:WaitForChild("RollResult") :: RemoteEvent
	stateSyncEvent = remotesFolder:WaitForChild("StateSync") :: RemoteEvent

	rollRequestEvent.OnServerEvent:Connect(handleRollRequest)

	-- FTUE: RollZone'a dokunma, roll yeteneğini açar (oyun salt AFK auto-roll ekranı DEĞİLDİR,
	-- CLAUDE.md kimlik ilkesi). Server-side doğrulanır; client bayrağı yalnız bilgilendirme amaçlıdır.
	local map = Workspace:WaitForChild("Map")
	local rollZone = map:WaitForChild("RollZone") :: BasePart
	rollZone.Touched:Connect(function(hit: BasePart)
		local character = hit.Parent
		if character == nil then
			return
		end
		local touchingPlayer = Players:GetPlayerFromCharacter(character)
		if touchingPlayer == nil then
			return
		end
		local session = getOrCreateSession(touchingPlayer)
		if not session.hasEnteredZone then
			session.hasEnteredZone = true
			fireStateSync(touchingPlayer)
		end
	end)

	Players.PlayerAdded:Connect(function(player: Player)
		getOrCreateSession(player)
		fireStateSync(player)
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
	assert(rollResultEvent ~= nil, "RollService: init() henüz çağrılmadı (RollService.debugForceRoll çok erken çağrıldı)")
	local session = getOrCreateSession(player)
	local mutation = engine:roll()
	table.insert(session.inventory, mutation.id)
	rollResultEvent:FireClient(player, {
		success = true,
		mutationId = mutation.id,
		rarityId = mutation.rarityId,
		rollId = generateRollId(),
	})
	fireStateSync(player)
	return mutation
end

return RollService
