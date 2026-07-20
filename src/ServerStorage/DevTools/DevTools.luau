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
local DataService = require(ServerScriptService.Server.Services.DataService)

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

function DevTools.listPlayers(): { string }
	assertStudio()
	local names: { string } = {}
	for _, plr in Players:GetPlayers() do
		table.insert(names, plr.Name)
	end
	return names
end

return DevTools
