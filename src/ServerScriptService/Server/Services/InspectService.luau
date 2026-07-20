--!strict
-- InspectService: başka oyuncuların PLACEHOLDER "inceleme" verisini WHITELIST yanıtla sunar
-- (MRNG-041). Server-only. T-20 (04_SECURITY_THREAT_MODEL.md): InspectRequest'in fazla veri
-- döndürmesi/sunucu taraması riski — yanıt yalnız gösterim alanlarını içerir (Shards/pity/
-- receipts ASLA dönmez), genel istek hızı RateLimiter ile, HEDEF ÇEŞİTLİLİĞİ ayrıca sınırlanır
-- (bir istemci kısa sürede çok sayıda FARKLI hedefi tarayamaz — enumeration/scraping önlemi).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local TitleConfig = require(ReplicatedStorage.Shared.TitleConfig)
local Validators = require(script.Parent.Parent.Validators)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local DataService = require(script.Parent.DataService)
local AnalyticsService = require(script.Parent.AnalyticsService)

local InspectService = {}

export type InspectedEquipEntry = {
	slot: string,
	mutationId: string,
	displayName: string,
	rarityId: string,
}

export type InspectResult = {
	success: boolean,
	reason: string?,
	displayName: string?,
	equipped: { InspectedEquipEntry }?,
	collectionCount: number?,
	title: string?, -- MRNG-042 titles v1: TitleConfig'ten türetilir, persist edilmez
}

local inspectRequestFunction: RemoteFunction
local requestRateLimiter = RateLimiter.new(Config.INSPECT_REQUESTS_PER_WINDOW, Config.INSPECT_RATE_LIMIT_WINDOW_SECONDS)

-- Hedef-çeşitliliği penceresi: requester -> bu pencerede görülen hedef UserId kümesi.
type DiversityWindow = { seenTargets: { [number]: boolean }, seenCount: number, windowStart: number }
local diversityWindows: { [number]: DiversityWindow } = {}

-- true dönerse istek KABUL edilir. Aynı hedef aynı pencerede tekrar sorulursa (zaten görülmüş)
-- limitten düşülmez — yalnız FARKLI hedef sayısı sınırlanır (T-20).
local function checkTargetDiversity(requesterUserId: number, targetUserId: number): boolean
	local now = os.clock()
	local window = diversityWindows[requesterUserId]
	if window == nil or now - window.windowStart > Config.INSPECT_TARGET_DIVERSITY_WINDOW_SECONDS then
		window = { seenTargets = {}, seenCount = 0, windowStart = now }
		diversityWindows[requesterUserId] = window
	end
	if window.seenTargets[targetUserId] then
		return true
	end
	if window.seenCount >= Config.INSPECT_TARGET_DIVERSITY_LIMIT then
		return false
	end
	window.seenTargets[targetUserId] = true
	window.seenCount += 1
	return true
end

local function buildInspectResult(target: Player): InspectResult
	local data = DataService.getData(target)
	if data == nil then
		-- Hedefin oturumu yok/read-only — T-20 whitelist ilkesi burada da geçerli: "veri yok"
		-- dışında hiçbir şey sızdırılmaz.
		return { success = false, reason = "TARGET_DATA_UNAVAILABLE" }
	end

	local equippedList: { InspectedEquipEntry } = {}
	for slot, mutationId in data.equipped do
		local entry = MutationCatalog.ById[mutationId]
		if entry ~= nil then
			table.insert(equippedList, {
				slot = slot,
				mutationId = mutationId,
				displayName = entry.displayName,
				rarityId = entry.rarityId,
			})
		end
	end

	local collectionCount = 0
	for _ in data.collectionDiscovered do
		collectionCount += 1
	end

	-- T-20: BİLEREK yalnız bu dört alan. shards/progression/inventory ham listesi/receipts ASLA
	-- döndürülmez — inspect salt kozmetik/sosyal gösterimdir (ADR-002).
	return {
		success = true,
		displayName = target.DisplayName,
		equipped = equippedList,
		collectionCount = collectionCount,
		title = TitleConfig.getTitleForCount(collectionCount).displayName,
	}
end

local function handleInspectRequest(player: Player, ...: any): InspectResult
	local args = { ... }
	local validation = Validators.validateInspectRequest(args)
	if not validation.ok then
		return { success = false, reason = validation.reason }
	end
	local targetUserId = args[1] :: number

	if not requestRateLimiter:tryConsume(player.UserId, "InspectRequest") then
		AnalyticsService.logRemoteAbuse(player, "InspectRequest", "RATE_LIMITED")
		return { success = false, reason = "RATE_LIMITED" }
	end

	if not checkTargetDiversity(player.UserId, targetUserId) then
		AnalyticsService.logRemoteAbuse(player, "InspectRequest", "TARGET_DIVERSITY_LIMIT")
		return { success = false, reason = "TOO_MANY_TARGETS" }
	end

	-- Edge case (plan): "inspect edilen oyuncu tam o anda çıkarsa" — GetPlayerByUserId senkron
	-- ve yield etmez; hedef zaten ayrılmışsa nil döner, zarif hata verilir (crash yok).
	local target = Players:GetPlayerByUserId(targetUserId)
	if target == nil then
		return { success = false, reason = "TARGET_NOT_FOUND" }
	end

	return buildInspectResult(target)
end

-- Fiziksel yakınlık tetikleyicisi (placeholder etkileşim, ADR-009): karakterin
-- HumanoidRootPart'ına ClickDetector eklenir; client kendi tıklamasını yerel olarak alır
-- (ClickDetector.MouseClick tıklayan client'ta da ateşler) ve InspectRequest'i kendisi çağırır
-- — bu servis yalnız etkileşim AFFORDANCE'ını kurar, karar/veri her zaman handleInspectRequest'te.
local function attachClickDetector(character: Model)
	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if rootPart == nil or not rootPart:IsA("BasePart") then
		return
	end
	if rootPart:FindFirstChild("MRNG_InspectClickDetector") ~= nil then
		return
	end
	local clickDetector = Instance.new("ClickDetector")
	clickDetector.Name = "MRNG_InspectClickDetector"
	clickDetector.MaxActivationDistance = Config.INSPECT_CLICK_MAX_ACTIVATION_DISTANCE
	clickDetector.Parent = rootPart
end

local function trackCharacterSpawns(player: Player)
	player.CharacterAdded:Connect(attachClickDetector)
	if player.Character ~= nil then
		attachClickDetector(player.Character)
	end
end

function InspectService.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	inspectRequestFunction = remotes:WaitForChild("InspectRequest") :: RemoteFunction
	inspectRequestFunction.OnServerInvoke = handleInspectRequest

	Players.PlayerAdded:Connect(trackCharacterSpawns)
	for _, player in Players:GetPlayers() do
		trackCharacterSpawns(player)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		diversityWindows[player.UserId] = nil
		requestRateLimiter:clearPlayer(player.UserId)
	end)
end

function InspectService.start()
	-- Ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

return InspectService
