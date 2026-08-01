--!strict
-- ZoneProgressionService: zone-kilit yetki katmanı (MRNG-081). Server-only, D6 server-authority —
-- unlockedZones/lifetimeRollCount SADECE bu servis üzerinden okunur/yazılır (equip/salvage'ın
-- DataService.enqueue seri-kuyruk desenini izler). ZoneService'in fiziksel tespitinden AYRI bir
-- katman (17_0_7_MASTER_PLAN.md sorumluluk tablosu): ZoneService "neredesin" sorusuna, bu servis
-- "buranın faydasına YETKİN var mı" sorusuna cevap verir. Fiziksel giriş KISITLANMAZ
-- (22_0_7_ZONE_SEQUENCE_SPEC.md §3 Seçenek b — kullanıcı kararı 2026-08-01); yalnız fayda
-- (zone-luck, MRNG-082'de) yetki kontrolüne bağlanacak. Bu dosya o bağlamayı YAPMAZ, yalnız
-- ZoneProgressionService.isPlayerInLockedZone ile MRNG-082'nin okuyacağı sinyali hazırlar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ZoneConfig = require(ReplicatedStorage.Shared.ZoneConfig)
local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)
local Validators = require(script.Parent.Parent.Validators)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local DataService = require(script.Parent.DataService)
local ProfileSync = require(script.Parent.ProfileSync)
local ZoneService = require(script.Parent.ZoneService)
local AnalyticsService = require(script.Parent.AnalyticsService)

local ZoneProgressionService = {}

-- Rate limit — FİNALİZE (20_0_7_SECURITY_AND_REMOTE_SPEC.md §2, kullanıcı kararı 2026-08-01):
-- nadir bir eylem, spam'in tek gerçek riski gereksiz sunucu yükü (exploit riski YOK, zaten-açık
-- zone idempotent no-op döner).
local ZONE_UNLOCK_CLAIM_REQUESTS_PER_WINDOW = 3
local ZONE_UNLOCK_CLAIM_WINDOW_SECONDS = 10

local rateLimiter = RateLimiter.new(ZONE_UNLOCK_CLAIM_REQUESTS_PER_WINDOW, ZONE_UNLOCK_CLAIM_WINDOW_SECONDS)

local remotesFolder: Folder
local zoneUnlockClaimRequestEvent: RemoteEvent
local zoneUnlockClaimResultEvent: RemoteEvent

-- "default" (Ana Kavşak) unlockedZones tablosunda hiç görünmez — her zaman erişilebilir
-- (Types.luau MRNG-081 yorumu, 19_0_7_SCHEMA_V3_SPEC.md §2).
function ZoneProgressionService.isUnlocked(player: Player, zoneId: string): boolean
	if zoneId == ZoneConfig.DEFAULT_ZONE_ID then
		return true
	end
	local data = DataService.getData(player)
	if data == nil then
		return false
	end
	return data.unlockedZones[zoneId] == true
end

-- İki bağımsız sinyali (fiziksel konum + kalıcı yetki) BİRLEŞTİRİR — ZoneService'in kendisi
-- DEĞİŞMEDİ (yalnız fiziksel tespit, master plan sorumluluk tablosu). MRNG-082 (zone-luck RNG)
-- bu fonksiyonu okuyarak "girilse bile fayda YOK" kuralını (22_0_7_ZONE_SEQUENCE_SPEC.md §3)
-- uygulayacak; MRNG-081 kapsamında burada yalnız sinyal HAZIRLANIR, RNG'ye BAĞLANMAZ.
function ZoneProgressionService.isPlayerInLockedZone(player: Player): boolean
	local currentZoneId = ZoneService.getPlayerZone(player)
	if currentZoneId == ZoneConfig.DEFAULT_ZONE_ID then
		return false
	end
	return not ZoneProgressionService.isUnlocked(player, currentZoneId)
end

-- current/target ilerleme — §6a'nın bağlayıcı "sessiz fayda-bloklaması YOK" şartı için
-- client'a okunabilir kılınır (ProfileSync ile GetProfileState/StateSync payload'ına eklenir).
-- zoneId EconomyConfig.ZONE_UNLOCK'ta tanımlı değilse nil döner (çağıran taraf atlar).
function ZoneProgressionService.getProgress(player: Player, zoneId: string): { current: number, target: number }?
	local unlockDef = EconomyConfig.ZONE_UNLOCK[zoneId]
	if unlockDef == nil then
		return nil
	end
	local data = DataService.getData(player)
	local current = if data ~= nil then data.lifetimeRollCount else 0
	return { current = current, target = unlockDef.thresholdRolls }
end

-- EconomyConfig.ZONE_UNLOCK'taki TÜM zone'lar için ilerleme özeti — ProfileSync.buildPayload
-- bunu kullanır (0.7 kapsamında yalnız ember_grove, gelecek zone'lar EKONOMY_CONFIG'e eklenince
-- otomatik dahil olur).
function ZoneProgressionService.getAllProgress(player: Player): { [string]: { current: number, target: number } }
	local result: { [string]: { current: number, target: number } } = {}
	for zoneId in EconomyConfig.ZONE_UNLOCK do
		local progress = ZoneProgressionService.getProgress(player, zoneId)
		if progress ~= nil then
			result[zoneId] = progress
		end
	end
	return result
end

-- RollService her BAŞARILI roll sonrası çağırır (afterRoll). Kalıcı sayaç — ADR-011/master-plan
-- kabul kriteri: yeni bir "grinding currency" İCAT EDİLMEDİ, MEVCUT roll event'i sayılıyor.
function ZoneProgressionService.recordRoll(player: Player)
	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		freshData.lifetimeRollCount += 1
	end)
end

-- ZoneUnlockClaimRequest çekirdeği — remote handler bunu kullanır (ProgressionService.
-- performPurchase ile AYNI "tek doğrulama kaynağı" deseni).
local function performClaim(player: Player, zoneId: string): (boolean, string)
	local unlockDef = EconomyConfig.ZONE_UNLOCK[zoneId]
	if unlockDef == nil or ZoneConfig.Zones[zoneId] == nil then
		return false, "INVALID_ZONE"
	end

	if DataService.isReadOnly(player) then
		return false, "PROFILE_READ_ONLY"
	end

	local data = DataService.getData(player)
	if data == nil then
		return false, "PROFILE_READ_ONLY"
	end

	-- İdempotency ŞARTI (20_0_7_SECURITY_AND_REMOTE_SPEC.md §2, kullanıcı kararı 2026-08-01):
	-- zaten-açık zone'a tekrar claim ZARARSIZ no-op döner — ikinci bir yan etki/bildirim
	-- TETİKLENMEZ (AnalyticsService.logZoneUnlocked BURADA ÇAĞRILMAZ).
	if data.unlockedZones[zoneId] == true then
		return true, "ALREADY_UNLOCKED"
	end

	if data.lifetimeRollCount < unlockDef.thresholdRolls then
		return false, "THRESHOLD_NOT_MET"
	end

	local rollCountAtUnlock = data.lifetimeRollCount
	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		-- Kalıcılık: bir kez true olan ASLA false'a dönmez (kabul kriteri) — bu yazım tek yönlü.
		freshData.unlockedZones[zoneId] = true
	end)

	AnalyticsService.logZoneUnlocked(player, zoneId, rollCountAtUnlock)
	return true, "UNLOCKED"
end

local function handleZoneUnlockClaimRequest(player: Player, ...: any)
	local args = { ... }
	local validation = Validators.validateZoneUnlockClaimRequest(args)
	if not validation.ok then
		zoneUnlockClaimResultEvent:FireClient(player, { success = false, reason = validation.reason })
		return
	end
	local zoneId = args[1] :: string

	if not rateLimiter:tryConsume(player.UserId, "ZoneUnlockClaimRequest") then
		AnalyticsService.logRemoteAbuse(player, "ZoneUnlockClaimRequest", "RATE_LIMITED")
		zoneUnlockClaimResultEvent:FireClient(player, { success = false, reason = "RATE_LIMITED", zoneId = zoneId })
		return
	end

	local success, reason = performClaim(player, zoneId)
	zoneUnlockClaimResultEvent:FireClient(player, { success = success, reason = reason, zoneId = zoneId })
	if success and reason == "UNLOCKED" then
		ProfileSync.fire(player)
	end
end

function ZoneProgressionService.init()
	remotesFolder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	zoneUnlockClaimRequestEvent = remotesFolder:WaitForChild("ZoneUnlockClaimRequest") :: RemoteEvent
	zoneUnlockClaimResultEvent = remotesFolder:WaitForChild("ZoneUnlockClaimResult") :: RemoteEvent

	zoneUnlockClaimRequestEvent.OnServerEvent:Connect(handleZoneUnlockClaimRequest)

	Players.PlayerRemoving:Connect(function(player: Player)
		rateLimiter:clearPlayer(player.UserId)
	end)
end

function ZoneProgressionService.start()
	-- Ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

-- Yalnızca DevTools/test amaçlı — rate limit/idempotency production kontrolleri BİLEREK
-- ATLANMAZ (performClaim zaten idempotent; bu yalnız remote'suz doğrudan çağrı yolu), RollService/
-- ProgressionService debug fonksiyonlarıyla AYNI IsStudio() koruması.
function ZoneProgressionService.debugClaim(player: Player, zoneId: string): (boolean, string)
	if not RunService:IsStudio() then
		error("ZoneProgressionService.debugClaim: yalnızca Studio içinde kullanılabilir")
	end
	local success, reason = performClaim(player, zoneId)
	if success and reason == "UNLOCKED" then
		ProfileSync.fire(player)
	end
	return success, reason
end

return ZoneProgressionService
