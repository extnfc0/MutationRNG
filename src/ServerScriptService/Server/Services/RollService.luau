--!strict
-- RollService: roll akışı orkestrasyonu (D2 Services). Server-only. Roll sonucu KALICI
-- envantere InventoryService üzerinden yazılır (MRNG-023 — 0.1'deki oturum-içi envanter
-- tamamen kaldırıldı, tek envanter katmanı kalıcı profildir). TTL'li aktif-roll kilidi +
-- cooldown + rate limit ile istek-frekansı istismar yüzeyi kapatılır (D6: client RNG
-- girdisi göndermez).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local PityConfig = require(ReplicatedStorage.Shared.PityConfig)
local ZoneConfig = require(ReplicatedStorage.Shared.ZoneConfig)
local Validators = require(script.Parent.Parent.Validators)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local RNGEngine = require(script.Parent.Parent.RNGEngine)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local ProfileSync = require(script.Parent.ProfileSync)
local SocialService = require(script.Parent.SocialService)
local AnalyticsService = require(script.Parent.AnalyticsService)
local FTUEService = require(script.Parent.FTUEService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local ZoneService = require(script.Parent.ZoneService)
local DailyService = require(script.Parent.DailyService)
local ZoneProgressionService = require(script.Parent.ZoneProgressionService)

local RollService = {}

-- Yalnız GEÇİCİ/oturum-bazlı roll akışı state'i (cooldown/TTL kilidi). Envanter BURADA
-- TUTULMAZ — kalıcı veri her zaman DataService.getData(player).inventory üzerinden okunur.
type Session = {
	activeRollUntil: number, -- os.clock() TTL; bu zamandan önce yeni roll REDDEDİLİR
	lastRollAt: number,
	rollsSinceEpic: number, -- MRNG-035 rare_pull analytics event'i için (D10; pity DEĞİL, 0.5 kapsamı)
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

-- MRNG-082: açılmış (kalıcı) zone SAYISI — LuckMath zone-luck teriminin girdisi. Fiziksel
-- konumdan BAĞIMSIZ (unlockedZones haritasındaki true değerlerinin sayımı, "default" bu haritada
-- hiç görünmez). Luck seviyesi gibi kalıcı, hak edilmiş bir stattır.
local function countUnlockedZones(data: Types.PlayerProfileData): number
	local count = 0
	for _, unlocked in data.unlockedZones do
		if unlocked then
			count += 1
		end
	end
	return count
end

local function getOrCreateSession(player: Player): Session
	local session = sessions[player]
	if session == nil then
		session = { activeRollUntil = 0, lastRollAt = 0, rollsSinceEpic = 0 }
		sessions[player] = session
	end
	return session
end

-- Roll sonrası ortak akış: kalıcı envantere ekleme (MRNG-023), analytics (roll_performed +
-- audit log, MRNG-035) ve nadir katman duyurusu (MRNG-034) TEK yerde — handleRollRequest ve
-- debugForceRoll aynı sırayı izler, drift riski taşımaz. wasDiscovered çağıran tarafından
-- ÖNCEDEN (addMutation'dan önce, çünkü addMutation collectionDiscovered'ı hemen işaretler)
-- hesaplanır.
local function afterRoll(
	player: Player,
	mutation: Types.Mutation,
	luckLevel: number,
	wasDiscovered: boolean,
	rollId: string,
	zoneId: string,
	pityTriggered: boolean
)
	local session = getOrCreateSession(player)
	local tier = RarityConfig.ById[mutation.rarityId]
	local isRare = tier ~= nil and tier.announceGlobal

	-- MRNG-050: pity sayacı — nadir (EPIC+) geldiyse sıfırla, gelmediyse artır. Pity'nin
	-- BASKILAYARAK ürettiği bir sonuç da (pityTriggered=true) her zaman nadirdir, bu yüzden
	-- ayrı bir dal gerekmez — isRare kontrolü zaten sıfırlar.
	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		if isRare then
			freshData.pity.rollsSinceRare = 0
		else
			freshData.pity.rollsSinceRare += 1
		end
	end)

	-- MRNG-037: "first_roll" funnel adımı — bu roll ÖNCESİ envanter boş muydu (hayattaki ilk roll).
	local preRollData = DataService.getData(player)
	local wasInventoryEmpty = preRollData ~= nil and #preRollData.inventory == 0
	FTUEService.markFirstRoll(player, wasInventoryEmpty)

	-- MRNG-081: zone-unlock ilerlemesi HER roll'da sayılır (yeni bir "grinding currency" DEĞİL,
	-- MEVCUT roll event'i — pity sayacıyla AYNI enqueue disiplini, ayrı bir alan).
	ZoneProgressionService.recordRoll(player)

	InventoryService.addMutation(player, mutation.id)

	-- MRNG-042: koleksiyon skoru yalnız GERÇEKTEN yeni bir keşifte değişir — yinelenen roll'larda
	-- gereksiz DataStore yazımından kaçınılır (leaderboard skoru collectionDiscovered'a bağlı).
	if not wasDiscovered then
		LeaderboardService.syncScore(player)
	end

	-- MRNG-044: gunluk gorev ilerlemesi — her roll ROLL_ACTION'a, yalnız GERÇEK yeni keşif
	-- DISCOVER_ACTION'a sayılır (DailyService kendi objektifiyle eşleşmeyeni sessizce yok sayar).
	DailyService.recordProgress(player, "ROLL_ACTION")
	if not wasDiscovered then
		DailyService.recordProgress(player, "DISCOVER_ACTION")
	end

	AnalyticsService.logRollPerformed(player, mutation.rarityId, not wasDiscovered, zoneId, luckLevel, false, if isRare then mutation.id else nil)
	AnalyticsService.recordRollAudit({
		ts = os.time(),
		userId = player.UserId,
		rollId = rollId,
		mutationId = mutation.id,
		luckLevel = luckLevel,
		zone = zoneId,
		pityTriggered = pityTriggered, -- MRNG-050: artık GERÇEK değer (0.3'teki hep-false placeholder kaldırıldı)
	})

	if isRare then
		local rollsSinceEpic = session.rollsSinceEpic
		session.rollsSinceEpic = 0
		AnalyticsService.logRarePull(player, mutation.id, rollsSinceEpic)
		SocialService.announceRare(player, mutation.id, mutation.rarityId)
	else
		session.rollsSinceEpic += 1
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
		AnalyticsService.logRemoteAbuse(player, "RollRequest", "RATE_LIMITED")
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
		AnalyticsService.logInventoryFull(player, profileData.progression.storageLevel)
		rollResultEvent:FireClient(player, { success = false, reason = "INVENTORY_FULL", rollId = generateRollId() })
		return
	end

	session.activeRollUntil = now + Config.ACTIVE_ROLL_TTL_SECONDS
	session.lastRollAt = now

	-- MRNG-043: zone HER ZAMAN roll ANINDA sunucuda taze ölçülür (D6) — client'tan gelen/
	-- önbelleklenmiş bir konum/zone değeri asla kullanılmaz.
	local zoneId = ZoneService.getPlayerZone(player)
	-- MRNG-082: zone-luck terimi girdisi (açılmış kalıcı zone sayısı — fiziksel konumdan bağımsız).
	local zoneUnlockedCount = countUnlockedZones(profileData)
	-- MRNG-082: fiziksel giriş ASLA engellenmez (22_0_7_ZONE_SEQUENCE_SPEC.md §3), ama kilitli bir
	-- zonda dururken o zonun FAYDASI (buradaki tek fayda: pool filtresi — zone-özel mutasyonlar)
	-- verilmez. Kilitliyse motor'a "default" zoneId gider (pool filtresi devre dışı); analytics'e
	-- hâlâ GERÇEK fiziksel zoneId yazılır (aşağıda afterRoll).
	local effectiveZoneId = if ZoneProgressionService.isPlayerInLockedZone(player) then ZoneConfig.DEFAULT_ZONE_ID else zoneId
	if effectiveZoneId ~= zoneId then
		-- Geçici/ad-hoc QA yardımı (MRNG-087 gerçek UI sinyalini ekleyene kadar) — çevresine
		-- altyapı kurulmaz, AnalyticsService'e eklenmez.
		print(`[ZoneProgression] benefit blocked: {player.Name} in locked zone {zoneId}`)
	end
	-- MRNG-050: pity de AYNI şekilde roll ANINDA sunucuda taze okunur (D6) — client'a hiç
	-- gönderilmez/güvenilmez.
	local pityActive = profileData.pity.rollsSinceRare >= PityConfig.THRESHOLD

	local didRoll, mutationResult, pityTriggeredResult = pcall(function()
		return engine:roll(profileData.progression.luckLevel, effectiveZoneId, pityActive, zoneUnlockedCount)
	end)

	session.activeRollUntil = 0 -- roll senkron tamamlandı; kilidi hemen serbest bırak

	if not didRoll then
		AnalyticsService.logErrorBoundary(player, "RollService", "ROLL_INTERNAL_ERROR")
		rollResultEvent:FireClient(player, { success = false, reason = "INTERNAL_ERROR", rollId = generateRollId() })
		return
	end

	local mutation = mutationResult :: Types.Mutation
	local pityTriggered = pityTriggeredResult :: boolean
	local wasDiscovered = InventoryService.hasDiscovered(player, mutation.id)
	local rollId = generateRollId()
	afterRoll(player, mutation, profileData.progression.luckLevel, wasDiscovered, rollId, zoneId, pityTriggered)

	rollResultEvent:FireClient(player, {
		success = true,
		mutationId = mutation.id,
		rarityId = mutation.rarityId,
		rollId = rollId,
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

-- Yalnızca DevTools (ServerStorage/DevTools) tarafından çağrılır. Rate limit/cooldown/TTL
-- production kontrolleri BİLEREK atlanır (QA amaçlı); bu fonksiyon client'a hiçbir şekilde
-- remote ile açılmaz, yalnız server-side require ile erişilir. MRNG-054 güvenlik regresyonu
-- bulgusu: bu koruma eskiden yalnız YORUMDA belgeliydi, fonksiyonun KENDİSİ IsStudio()
-- denetlemiyordu — burada gerçek koda taşındı (DataService/MonetizationService ile aynı desen).
function RollService.debugForceRoll(player: Player): Types.Mutation
	if not RunService:IsStudio() then
		error("RollService.debugForceRoll: yalnızca Studio içinde kullanılabilir")
	end
	local profileData = DataService.getData(player)
	local luckLevel = if profileData then profileData.progression.luckLevel else 0
	local zoneId = ZoneService.getPlayerZone(player)
	-- MRNG-082: production yolu (handleRollRequest) ile AYNI gating — Studio dev yolu sessizce
	-- ayrışmasın (zone-luck sayımı + kilitli-zone fayda bloğu + debug print birebir aynı).
	local zoneUnlockedCount = if profileData then countUnlockedZones(profileData) else 0
	local effectiveZoneId = if ZoneProgressionService.isPlayerInLockedZone(player) then ZoneConfig.DEFAULT_ZONE_ID else zoneId
	if effectiveZoneId ~= zoneId then
		print(`[ZoneProgression] benefit blocked: {player.Name} in locked zone {zoneId}`)
	end
	local pityActive = if profileData then profileData.pity.rollsSinceRare >= PityConfig.THRESHOLD else false
	local mutation, pityTriggered = engine:roll(luckLevel, effectiveZoneId, pityActive, zoneUnlockedCount)
	local wasDiscovered = InventoryService.hasDiscovered(player, mutation.id)
	local rollId = generateRollId()
	afterRoll(player, mutation, luckLevel, wasDiscovered, rollId, zoneId, pityTriggered)
	rollResultEvent:FireClient(player, {
		success = true,
		mutationId = mutation.id,
		rarityId = mutation.rarityId,
		rollId = rollId,
	})
	ProfileSync.fire(player)
	return mutation
end

return RollService
