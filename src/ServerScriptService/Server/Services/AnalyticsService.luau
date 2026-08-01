--!strict
-- AnalyticsService: Roblox yerleşik AnalyticsService üzerinden D10 event serisi (MRNG-035).
-- Server-only. Üçüncü taraf HTTP analytics YOK (D10 kararı) — yalnız Roblox'un kendi
-- game:GetService("AnalyticsService"):LogCustomEvent API'si kullanılır.
-- Roll audit log: AYRI, sınırlı (son 5000 kayıt) ring buffer — rollId bazlı granülerlikte
-- exploit-sonrası oyuncu-başına ekonomi düzeltmesi (rollback) için (D8/D9 kararları). Roblox
-- Analytics dashboard'ına GİTMEZ; yalnız server belleğinde tutulur, Studio/test amaçlı okunur.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local AnalyticsServiceRoblox = game:GetService("AnalyticsService")

local AnalyticsService = {}

local AUDIT_RING_SIZE = 5000
local REMOTE_ABUSE_SAMPLE_WINDOW_SECONDS = 60 -- D10 hacim önlemi: oyuncu başına dakikada ≤1

export type RollAuditEntry = {
	ts: number,
	userId: number,
	rollId: string,
	mutationId: string,
	luckLevel: number,
	zone: string,
	pityTriggered: boolean,
}

local auditRing: { RollAuditEntry } = {}
local auditWriteIndex = 1

type SessionStats = { joinedAt: number, rollCount: number, shardsDelta: number }
local sessionStats: { [Player]: SessionStats } = {}
local lastRemoteAbuseLogAt: { [number]: number } = {}

local function getOrCreateStats(player: Player): SessionStats
	local stats = sessionStats[player]
	if stats == nil then
		stats = { joinedAt = os.clock(), rollCount = 0, shardsDelta = 0 }
		sessionStats[player] = stats
	end
	return stats
end

-- Analytics çağrıları oyunun ana akışını ASLA kesmemeli (D10: gözlemlenebilirlik, gameplay
-- güvencesi değil) — her LogCustomEvent çağrısı pcall ile sarılır.
local function safeLog(eventName: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn(`AnalyticsService: {eventName} loglanamadı: {err}`)
	end
end

function AnalyticsService.logFtueStep(player: Player, step: string)
	safeLog("ftue_step", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "ftue_step", 0, { step = step })
	end)
end

-- mutationId yalnız nadir roll'larda (Epic+) eklenir (D10 hacim/kardinalite kontrolü).
function AnalyticsService.logRollPerformed(
	player: Player,
	rarityId: string,
	isNew: boolean,
	zone: string,
	luckLevel: number,
	pity: boolean,
	mutationId: string?
)
	getOrCreateStats(player).rollCount += 1
	safeLog("roll_performed", function()
		local customFields: { [string]: any } = { rarityId = rarityId, isNew = isNew, zone = zone, luckLevel = luckLevel, pity = pity }
		if mutationId ~= nil then
			customFields.mutationId = mutationId
		end
		AnalyticsServiceRoblox:LogCustomEvent(player, "roll_performed", 0, customFields)
	end)
end

function AnalyticsService.logRarePull(player: Player, mutationId: string, rollsSinceEpic: number)
	safeLog("rare_pull", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "rare_pull", 0, { mutationId = mutationId, rollsSinceEpic = rollsSinceEpic })
	end)
end

function AnalyticsService.logEquipChanged(player: Player, slot: string, rarityId: string)
	safeLog("equip_changed", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "equip_changed", 0, { slot = slot, rarityId = rarityId })
	end)
end

function AnalyticsService.logSalvage(player: Player, rarityId: string, shards: number)
	getOrCreateStats(player).shardsDelta += shards
	safeLog("salvage", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "salvage", shards, { rarityId = rarityId, shards = shards })
	end)
end

function AnalyticsService.logUpgradePurchased(player: Player, upgradeId: string, newLevel: number, shardsSpent: number)
	getOrCreateStats(player).shardsDelta -= shardsSpent
	safeLog("upgrade_purchased", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "upgrade_purchased", shardsSpent, { upgradeId = upgradeId, newLevel = newLevel, shardsSpent = shardsSpent })
	end)
end

-- MRNG-081: zone kalıcı olarak açıldığında (ZoneUnlockClaimRequest üzerinden) TEK sefer loglanır
-- (zaten-açık idempotent no-op yolu bunu ÇAĞIRMAZ — logUpgradePurchased ile aynı desen).
function AnalyticsService.logZoneUnlocked(player: Player, zoneId: string, rollCountAtUnlock: number)
	safeLog("zone_unlocked", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "zone_unlocked", 0, { zoneId = zoneId, rollCountAtUnlock = rollCountAtUnlock })
	end)
end

function AnalyticsService.logInventoryFull(player: Player, storageLevel: number)
	safeLog("inventory_full", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "inventory_full", 0, { storageLevel = storageLevel })
	end)
end

-- Yalnızca PlayerRemoving'de, AnalyticsService.init() tarafından tetiklenir (D10: "tek event").
function AnalyticsService.logSessionSummary(player: Player, lengthSec: number, rolls: number, shardsNet: number)
	safeLog("session_summary", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "session_summary", 0, { lengthSec = lengthSec, rolls = rolls, shardsNet = shardsNet })
	end)
end

function AnalyticsService.logDataLoadResult(player: Player, ok: boolean, retries: number, readOnly: boolean)
	safeLog("data_load_result", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "data_load_result", 0, { ok = ok, retries = retries, readOnly = readOnly })
	end)
end

-- Hacim önlemi (D10): oyuncu başına dakikada en fazla 1 remote_abuse event'i (örnekleme).
function AnalyticsService.logRemoteAbuse(player: Player, remoteName: string, reason: string)
	local now = os.clock()
	local last = lastRemoteAbuseLogAt[player.UserId]
	if last ~= nil and now - last < REMOTE_ABUSE_SAMPLE_WINDOW_SECONDS then
		return
	end
	lastRemoteAbuseLogAt[player.UserId] = now
	safeLog("remote_abuse", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "remote_abuse", 0, { remoteName = remoteName, reason = reason })
	end)
end

function AnalyticsService.logErrorBoundary(player: Player, system: string, code: string)
	safeLog("error_boundary", function()
		AnalyticsServiceRoblox:LogCustomEvent(player, "error_boundary", 0, { system = system, code = code })
	end)
end

-- Roll audit log (D8/D9): rollId bazlı granülerlik, exploit-sonrası ekonomi rollback'i için.
-- Roblox Analytics dashboard'ına GİTMEZ; sabit boyutlu ring buffer (bellek büyümesi önlenir).
function AnalyticsService.recordRollAudit(entry: RollAuditEntry)
	auditRing[auditWriteIndex] = entry
	auditWriteIndex = (auditWriteIndex % AUDIT_RING_SIZE) + 1
end

function AnalyticsService.init()
	Players.PlayerRemoving:Connect(function(player: Player)
		local stats = sessionStats[player]
		if stats ~= nil then
			local lengthSec = os.clock() - stats.joinedAt
			AnalyticsService.logSessionSummary(player, lengthSec, stats.rollCount, stats.shardsDelta)
			sessionStats[player] = nil
		end
		lastRemoteAbuseLogAt[player.UserId] = nil
	end)
end

function AnalyticsService.start()
	-- Ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

-- Yalnızca Studio/test amaçlı: audit ring buffer'ın mevcut içeriğini döner (MRNG-035
-- doğrulaması + gelecekteki rollback tooling için).
function AnalyticsService._debugGetAuditRing(): { RollAuditEntry }
	if not RunService:IsStudio() then
		error("AnalyticsService._debugGetAuditRing: yalnızca Studio içinde kullanılabilir")
	end
	local snapshot = {}
	for _, entry in auditRing do
		if entry ~= nil then
			table.insert(snapshot, entry)
		end
	end
	return snapshot
end

return AnalyticsService
