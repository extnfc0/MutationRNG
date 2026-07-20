--!strict
-- Yalnızca Studio/test komutları (D3). Production'da PASİF: her fonksiyon RunService:IsStudio()
-- korumalı; canlı-benzeri modda (gerçek/yayın sunucu) çağrılırsa REDDEDİLİR (T-17).
-- Bu modül client'a remote ile ASLA açılmaz; yalnız server-side require (Studio komut çubuğu
-- veya başka bir server script) ile erişilir.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local RollService = require(ServerScriptService.Server.Services.RollService)

local DevTools = {}

local function assertStudio()
	if not RunService:IsStudio() then
		error("DevTools: yalnızca Studio içinde kullanılabilir (T-17 koruması)")
	end
end

-- QA amaçlı: rate limit/cooldown/TTL production kontrollerini atlayarak anlık roll üretir.
function DevTools.forceRoll(player: Player)
	assertStudio()
	return RollService.debugForceRoll(player)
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
