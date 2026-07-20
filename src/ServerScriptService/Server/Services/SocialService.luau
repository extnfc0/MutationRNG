--!strict
-- SocialService: sunucu geneli nadir roll duyurusu (MRNG-034). Server-only. RarityConfig'te
-- announceGlobal=true olan katmanlar (EPIC/LEGENDARY) her roll'da tüm client'lara duyurulur.
-- 1/sn THROTTLE + COALESCING: ayrı ayrı hızlı gelen duyurular tek pencerede biriktirilir ve
-- TEK mesaj olarak gönderilir (flood/spam koruması — art arda rare roll'lar sunucuyu/client'ları
-- mesaj yağmuruna boğmaz). İlk olay her zaman ANINDA gönderilir (pencere boşsa bekleme yok);
-- sonraki olaylar pencere kapanana kadar biriktirilir.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SocialService = {}

local ANNOUNCE_WINDOW_SECONDS = 1

local announceRareEvent: RemoteEvent

type PendingEvent = { playerName: string, mutationId: string, rarityId: string }

local pending: { PendingEvent } = {}
local lastFlushAt = 0
local flushScheduled = false

local function flush()
	flushScheduled = false
	if #pending == 0 then
		return
	end
	local batch = pending
	pending = {}
	lastFlushAt = os.clock()

	if #batch == 1 then
		local event = batch[1]
		announceRareEvent:FireAllClients({
			kind = "single",
			playerName = event.playerName,
			mutationId = event.mutationId,
			rarityId = event.rarityId,
		})
	else
		announceRareEvent:FireAllClients({
			kind = "batch",
			count = #batch,
			events = batch,
		})
	end
end

local function scheduleFlush(delaySeconds: number)
	if flushScheduled then
		return
	end
	flushScheduled = true
	task.delay(delaySeconds, flush)
end

-- RollService, rarity.announceGlobal=true olan HER roll için bunu çağırır (server-authoritative
-- rarity zaten server'da hesaplanmıştır — client'tan hiçbir girdi alınmaz, D6).
function SocialService.announceRare(player: Player, mutationId: string, rarityId: string)
	table.insert(pending, { playerName = player.Name, mutationId = mutationId, rarityId = rarityId })
	local now = os.clock()
	local elapsed = now - lastFlushAt
	if elapsed >= ANNOUNCE_WINDOW_SECONDS then
		flush()
	else
		scheduleFlush(ANNOUNCE_WINDOW_SECONDS - elapsed)
	end
end

function SocialService.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	announceRareEvent = remotes:WaitForChild("AnnounceRare") :: RemoteEvent
end

function SocialService.start()
	-- Ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

-- Yalnızca Studio/test amaçlı: flood testi için (MRNG-034 acceptance: "Flood testi (3
-- eşzamanlı)") pending kuyruğun mevcut uzunluğunu döner.
function SocialService._debugPendingCount(): number
	if not RunService:IsStudio() then
		error("SocialService._debugPendingCount: yalnızca Studio içinde kullanılabilir")
	end
	return #pending
end

return SocialService
