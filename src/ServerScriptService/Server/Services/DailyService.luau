--!strict
-- DailyService: günlük görev atama/ilerleme/ödül (MRNG-044). Server-only. UTC reset: Roblox
-- sunucu saati HER ZAMAN UTC'dir — os.time() // SECONDS_PER_UTC_DAY karşılaştırması yeterli,
-- ayrı bir zamanlanmış iş/cron gerekmez ("check-on-access" deseni — her erişimde tazelik kontrolü).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DailyConfig = require(ReplicatedStorage.Shared.DailyConfig)
local Validators = require(script.Parent.Parent.Validators)
local DataService = require(script.Parent.DataService)
local ProfileSync = require(script.Parent.ProfileSync)
local PotionService = require(script.Parent.PotionService)

local DailyService = {}

local claimRequestEvent: RemoteEvent
local claimResultEvent: RemoteEvent

local function getCurrentUtcDay(): number
	return math.floor(os.time() / DailyConfig.SECONDS_PER_UTC_DAY)
end

local function pickRandomObjectiveType(): DailyConfig.DailyObjectiveType
	local types = DailyConfig.ObjectiveTypes
	return types[math.random(1, #types)]
end

-- MRNG-085: claim anında objectiveType id'sine göre potion ödül tanımını TAZE okur (daily
-- struct'ına snapshot'lanmaz — rewardShards'ın aksine, objectiveType zaten stabil bir id
-- olduğundan burada tekrar snapshot almaya gerek yok, DailyConfig doğrudan kaynak kalır).
local function findObjectiveType(objectiveTypeId: string): DailyConfig.DailyObjectiveType?
	for _, objectiveType in DailyConfig.ObjectiveTypes do
		if objectiveType.id == objectiveTypeId then
			return objectiveType
		end
	end
	return nil
end

-- Oyuncunun bugünkü objektifi yoksa/dünküyse yeni atar. DataService.enqueue senkron işlendiğinden
-- (D3, yield yok), dönüş sonrası DataService.getData(player).daily GÜNCEL kabul edilir.
function DailyService.ensureAssigned(player: Player)
	local data = DataService.getData(player)
	if data == nil then
		return
	end
	local currentDay = getCurrentUtcDay()
	if data.daily.utcDay == currentDay then
		return -- zaten bugünkü objektif atanmış
	end
	local objectiveType = pickRandomObjectiveType()
	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		if freshData.daily.utcDay == currentDay then
			return -- aynı frame'de başka bir tetikleyici zaten atamış (idempotent kal)
		end
		freshData.daily = {
			objectiveType = objectiveType.id,
			progress = 0,
			target = objectiveType.target,
			rewardShards = objectiveType.rewardShards,
			rewardClaimed = false,
			utcDay = currentDay,
		}
	end)
end

-- RollService/EconomyService ilgili aksiyon SONRASI çağırır. actionType oyuncunun O ANKİ
-- objektifiyle eşleşmiyorsa sessizce yok sayılır (D6 tarzı: hata/uyarı yok — "alakasız" ilerleme
-- normal akıştır, örn. objektif SALVAGE_ACTION iken roll yapmak).
function DailyService.recordProgress(player: Player, actionType: string)
	DailyService.ensureAssigned(player)
	local data = DataService.getData(player)
	if data == nil then
		return
	end
	if data.daily.objectiveType ~= actionType or data.daily.rewardClaimed then
		return
	end
	if data.daily.progress >= data.daily.target then
		return
	end
	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		if freshData.daily.objectiveType ~= actionType or freshData.daily.rewardClaimed then
			return
		end
		freshData.daily.progress = math.min(freshData.daily.progress + 1, freshData.daily.target)
	end)
end

local function handleClaimRequest(player: Player, ...: any)
	local args = { ... }
	local validation = Validators.validateClaimDailyRewardRequest(args)
	if not validation.ok then
		claimResultEvent:FireClient(player, { success = false, reason = validation.reason })
		return
	end

	DailyService.ensureAssigned(player)

	if DataService.isReadOnly(player) then
		claimResultEvent:FireClient(player, { success = false, reason = "PROFILE_READ_ONLY" })
		return
	end
	local data = DataService.getData(player)
	if data == nil then
		claimResultEvent:FireClient(player, { success = false, reason = "PROFILE_READ_ONLY" })
		return
	end
	if data.daily.rewardClaimed then
		claimResultEvent:FireClient(player, { success = false, reason = "ALREADY_CLAIMED" })
		return
	end
	if data.daily.progress < data.daily.target then
		claimResultEvent:FireClient(player, { success = false, reason = "NOT_COMPLETE" })
		return
	end

	local rewardShards = data.daily.rewardShards
	local objectiveTypeId = data.daily.objectiveType
	local utcDay = data.daily.utcDay
	DataService.enqueue(player, function()
		local freshData = DataService.getData(player)
		if freshData == nil then
			return
		end
		if freshData.daily.rewardClaimed or freshData.daily.progress < freshData.daily.target then
			return
		end
		freshData.daily.rewardClaimed = true
		freshData.shards += freshData.daily.rewardShards
	end)

	-- MRNG-085: shard ödülünden AYRI grant çağrısı — PotionService kendi idempotency kaydını
	-- (potionGrantLog) kullanır, grantKey formatı Types.luau'daki potionGrantLog yorumunda
	-- mandatlanmış "daily:{utcDay}" biçimidir. Bilinmeyen/eşleşmeyen objectiveType (olmamalı,
	-- ama savunmacı) durumunda potion grant sessizce atlanır — shard ödülü zaten kazanılmıştır.
	local rewardPotionType = ""
	local rewardPotionQuantity = 0
	local objectiveType = findObjectiveType(objectiveTypeId)
	if objectiveType ~= nil then
		rewardPotionType = objectiveType.rewardPotionType
		rewardPotionQuantity = objectiveType.rewardPotionQuantity
		PotionService.grant(player, rewardPotionType, rewardPotionQuantity, "daily:" .. tostring(utcDay))
	end

	claimResultEvent:FireClient(player, {
		success = true,
		rewardShards = rewardShards,
		rewardPotionType = rewardPotionType,
		rewardPotionQuantity = rewardPotionQuantity,
	})
	ProfileSync.fire(player)
end

-- Katılımda (session çözülünce) o günün objektifi henüz atanmamışsa/dünküyse atanır ve
-- StateSync ile ANINDA client'a itilir — aksi halde oyuncu ilk aksiyonuna kadar (roll/salvage)
-- dünkü/boş objektifi görürdü. ProfileSync.fire yalnız GERÇEK bir atama olduğunda çağrılır
-- (idempotent no-op'ta gereksiz StateSync trafiği yapılmaz).
local function ensureAssignedOnJoin(player: Player)
	task.spawn(function()
		for _ = 1, 200 do
			if DataService.hasResolvedSession(player) then
				break
			end
			task.wait(0.1)
		end
		local data = DataService.getData(player)
		if data == nil then
			return
		end
		local wasAlreadyCurrent = data.daily.utcDay == getCurrentUtcDay()
		DailyService.ensureAssigned(player)
		if not wasAlreadyCurrent then
			ProfileSync.fire(player)
		end
	end)
end

function DailyService.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	claimRequestEvent = remotes:WaitForChild("ClaimDailyRewardRequest") :: RemoteEvent
	claimResultEvent = remotes:WaitForChild("ClaimDailyRewardResult") :: RemoteEvent

	claimRequestEvent.OnServerEvent:Connect(handleClaimRequest)

	Players.PlayerAdded:Connect(ensureAssignedOnJoin)
	for _, player in Players:GetPlayers() do
		ensureAssignedOnJoin(player)
	end
end

function DailyService.start()
end

return DailyService
