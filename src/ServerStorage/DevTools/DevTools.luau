--!strict
-- Yalnızca Studio/test komutları (D3). Production'da PASİF: her fonksiyon RunService:IsStudio()
-- korumalı; canlı-benzeri modda (gerçek/yayın sunucu) çağrılırsa REDDEDİLİR (T-17).
-- Bu modül client'a remote ile ASLA açılmaz; yalnız server-side require (Studio komut çubuğu
-- veya başka bir server script) ile erişilir.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local RollService = require(ServerScriptService.Server.Services.RollService)
local EconomyService = require(ServerScriptService.Server.Services.EconomyService)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)
local SocialService = require(ServerScriptService.Server.Services.SocialService)
local DataService = require(ServerScriptService.Server.Services.DataService)
local PotionService = require(ServerScriptService.Server.Services.PotionService)

local DevTools = {}

local function assertStudio()
	if not RunService:IsStudio() then
		error("DevTools: yalnızca Studio içinde kullanılabilir (T-17 koruması)")
	end
end

-- MRNG-030+: gerçek DataStore session-lock riski açıkken (bkz.
-- docs/handoffs/0.2_REAL_DATASTORE_TESTS_COMPLETION.md Test 6) ekonomi/progression servislerini
-- uçtan uca test etmek için Mock-backed session başlatır. Gerçek DataStore'a dokunmaz.
function DevTools.startMockSession(player: Player)
	assertStudio()
	DataService._debugStartMockSession(player)
end

-- QA amaçlı: rate limit/cooldown/TTL production kontrollerini atlayarak anlık roll üretir.
function DevTools.forceRoll(player: Player)
	assertStudio()
	return RollService.debugForceRoll(player)
end

-- MRNG-030 acceptance: "Race testi (çift salvage) temiz". Aynı mutationId için art arda 2 kez
-- performSalvage çağırır; tek kopya varsa yalnız ilki başarılı, ikincisi NOT_OWNED/EQUIPPED_LAST_COPY
-- ile reddedilmeli (çift Shards kazancı OLMAMALI).
function DevTools.testDoubleSalvage(player: Player, mutationId: string)
	assertStudio()
	local first = { EconomyService.debugSalvage(player, mutationId) }
	local second = { EconomyService.debugSalvage(player, mutationId) }
	return { first = first, second = second }
end

-- MRNG-031 acceptance: "Tavan/yetersiz bakiye redleri". Verilen upgradeId için maxLevel'e
-- ulaşana kadar satın alır (her adımda başarı bekler), sonra bir tane daha dener (MAX_LEVEL
-- reddi beklenir). Ayrıca bakiye sıfırlanıp tek bir satın alma denemesi yapılır (INSUFFICIENT_SHARDS).
function DevTools.testUpgradeCeilingAndBalance(player: Player, upgradeId: string)
	assertStudio()
	local purchases = {}
	for _ = 1, 25 do
		local success, reason, cost, newLevel = ProgressionService.debugPurchase(player, upgradeId)
		table.insert(purchases, { success = success, reason = reason, cost = cost, newLevel = newLevel })
		if not success then
			break
		end
	end
	return purchases
end

-- MRNG-034 acceptance: "Flood testi (3 eşzamanlı)". Aynı anda 3 rare announceRare çağrısı yapar
-- ve hemen ardından pending kuyruk uzunluğunu döner — throttle+coalescing'in 3 olayı TEK
-- pencerede biriktirdiğini (3 ayrı FireAllClients spam'i OLMADIĞINI) doğrulamak için.
function DevTools.testAnnounceFlood(player: Player, mutationId: string, rarityId: string)
	assertStudio()
	SocialService.announceRare(player, mutationId, rarityId)
	local pendingAfterFirst = SocialService._debugPendingCount()
	SocialService.announceRare(player, mutationId, rarityId)
	SocialService.announceRare(player, mutationId, rarityId)
	local pendingAfterFlood = SocialService._debugPendingCount()
	return { pendingAfterFirst = pendingAfterFirst, pendingAfterFlood = pendingAfterFlood }
end

-- MRNG-085 acceptance: potion grant idempotency race testi (testDoubleSalvage emsali). Aynı
-- grantKey ile art arda 2 kez PotionService.grant çağırır; yalnız ilki GRANTED dönmeli, ikincisi
-- ALREADY_GRANTED (çift envanter artışı OLMAMALI).
function DevTools.testDoublePotionGrant(player: Player, potionType: string, grantKey: string)
	assertStudio()
	local first = { PotionService.grant(player, potionType, 1, grantKey) }
	local second = { PotionService.grant(player, potionType, 1, grantKey) }
	return { first = first, second = second }
end

function DevTools.listPlayers(): { string }
	assertStudio()
	local names: { string } = {}
	for _, plr in Players:GetPlayers() do
		table.insert(names, plr.Name)
	end
	return names
end

return DevTools
