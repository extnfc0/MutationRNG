--!strict
-- LeaderboardService: koleksiyon puanına göre Top-N liderlik tablosu (MRNG-042). Server-only.
-- OrderedDataStore kullanır — ProfileStore'un KAPSAMI DIŞINDA (session-locking gerektirmez,
-- yalnız skor yazar/okur). "Servis hatasında sessiz degrade" (plan DoD): TÜM DataStore
-- çağrıları pcall'lı; hata durumunda leaderboard boş/son-bilinen durumda kalır, gameplay
-- ASLA kesilmez.
-- KRİTİK SINIR (CLAUDE.md güvenlik istisnası): bu servis GERÇEK OrderedDataStore'a yalnız
-- canlı oyunda (gerçek oyuncu aksiyonuyla) yazar. Geliştirme/test sırasında gerçek backend'e
-- DOKUNULMAZ — _debugUseMockStore() (yalnız Studio) bellek-içi sahte store'a geçer; bu,
-- DataService._debugStartMockSession ile AYNI disiplinin OrderedDataStore karşılığıdır.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local TitleConfig = require(ReplicatedStorage.Shared.TitleConfig)
local Validators = require(script.Parent.Parent.Validators)
local DataService = require(script.Parent.DataService)

local LeaderboardService = {}

local getLeaderboardFunction: RemoteFunction

local STORE_NAME = "CollectionLeaderboard_v1"
local TOP_N_DEFAULT = 20

export type LeaderboardEntry = { userId: number, score: number }

export type ScoreStore = {
	updateScoreAsync: (self: ScoreStore, userId: number, score: number) -> boolean,
	getTopAsync: (self: ScoreStore, count: number) -> { LeaderboardEntry },
}

-- 0.5x güvenlik regresyonu bulgusu: DataStore/OrderedDataStore tamamen KULLANILAMAZ durumdaysa
-- (örn. yayınlanmamış/detached bir place, PlaceId=0 — "You must publish this place to the web
-- to access DataStore") LeaderboardService okuma/yazma için boş/başarısız sonuç döner, ASLA
-- hata fırlatmaz veya uyarı spam'i yapmaz (60 sn'de bir tek uyarı). Bu, gerçek Studio/test mock
-- store'undan (_debugUseMockStore, yalnız IsStudio()) TAMAMEN AYRIDIR — mock hiçbir zaman
-- gerçek backend davranışını TAKLİT ETMEZ, yalnız dürüstçe "devre dışı" olduğunu bildirir.
local WARN_INTERVAL_SECONDS = 60
local function newDisabledScoreStore(reason: string): ScoreStore
	local store = {} :: ScoreStore
	local lastWarnAt = -math.huge

	local function warnRateLimited()
		local now = os.clock()
		if now - lastWarnAt >= WARN_INTERVAL_SECONDS then
			lastWarnAt = now
			warn(`LeaderboardService: OrderedDataStore kullanılamıyor ({reason}) — leaderboard devre dışı modda (okuma boş, yazma yok sayılır)`)
		end
	end

	function store:updateScoreAsync(_userId: number, _score: number): boolean
		warnRateLimited()
		return false
	end

	function store:getTopAsync(_count: number): { LeaderboardEntry }
		warnRateLimited()
		return {}
	end

	return store
end

-- Gerçek backend: DataStoreService:GetOrderedDataStore. Tüm çağrılar pcall'lı (sessiz degrade).
-- GetOrderedDataStore'un KENDİSİ de pcall'lı — PlaceId=0 (yayınlanmamış/detached place) gibi
-- durumlarda bu çağrı SENKRON hata fırlatır; sarmalanmazsa modül yükleme anında (activeStore =
-- newRealScoreStore() üst seviyede çalışır) tüm require zinciri (ProfileSync -> Main.server)
-- çöker — 0.5x bulgusu, gerçek sunucu başlatmasını ASLA engellememesi gerekir.
local function newRealScoreStore(): ScoreStore
	local ok, orderedOrErr = pcall(function()
		return DataStoreService:GetOrderedDataStore(STORE_NAME)
	end)
	if not ok then
		return newDisabledScoreStore(tostring(orderedOrErr))
	end
	local ordered = orderedOrErr :: OrderedDataStore
	local store = {} :: ScoreStore

	function store:updateScoreAsync(userId: number, score: number): boolean
		local ok = pcall(function()
			ordered:SetAsync(tostring(userId), score)
		end)
		return ok
	end

	function store:getTopAsync(count: number): { LeaderboardEntry }
		local ok, pages = pcall(function()
			return ordered:GetSortedAsync(false, count)
		end)
		if not ok then
			return {}
		end
		local okPage, page = pcall(function()
			return (pages :: any):GetCurrentPage()
		end)
		if not okPage then
			return {}
		end
		local results: { LeaderboardEntry } = {}
		for _, entry in page :: { any } do
			local userId = tonumber(entry.key)
			if userId ~= nil then
				table.insert(results, { userId = userId, score = entry.value })
			end
		end
		return results
	end

	return store
end

-- Test-only bellek-içi sahte store (yalnız Studio, gerçek backend'e HİÇ dokunmaz).
local function newMockScoreStore(): ScoreStore
	local scores: { [number]: number } = {}
	local store = {} :: ScoreStore

	function store:updateScoreAsync(userId: number, score: number): boolean
		scores[userId] = score
		return true
	end

	function store:getTopAsync(count: number): { LeaderboardEntry }
		local entries: { LeaderboardEntry } = {}
		for userId, score in scores do
			table.insert(entries, { userId = userId, score = score })
		end
		table.sort(entries, function(a, b)
			return a.score > b.score
		end)
		local top: { LeaderboardEntry } = {}
		for i = 1, math.min(count, #entries) do
			table.insert(top, entries[i])
		end
		return top
	end

	return store
end

local activeStore: ScoreStore = newRealScoreStore()

-- MRNG-042: puan = keşfedilen her mutasyonun rarity rank'i toplamı (nadir keşif daha değerli;
-- raw collectionDiscovered SAYISI'ndan farklı — bkz. InspectService.collectionCount, titles v1
-- oradaki ham sayıyı kullanır, leaderboard burada AĞIRLIKLI puanı kullanır — plan ayrımı).
-- ADR-002 ile tutarlı: salt kozmetik/sosyal gösterge, gameplay etkisi YOK.
local function computeCollectionScore(collectionDiscovered: { [string]: boolean }): number
	local score = 0
	for mutationId in collectionDiscovered do
		local entry = MutationCatalog.ById[mutationId]
		if entry ~= nil then
			local tier = RarityConfig.ById[entry.rarityId]
			if tier ~= nil then
				score += tier.rank
			end
		end
	end
	return score
end

-- Oyuncunun güncel skorunu store'a yazar (sessiz degrade — hata gameplay'i ASLA etkilemez;
-- task.spawn ile çağıran taraf DataStore gecikmesini beklemez).
function LeaderboardService.syncScore(player: Player)
	local data = DataService.getData(player)
	if data == nil then
		return
	end
	local score = computeCollectionScore(data.collectionDiscovered)
	task.spawn(function()
		activeStore:updateScoreAsync(player.UserId, score)
	end)
end

-- Top-N liderlik tablosunu döner (hata -> boş dizi, sessiz degrade).
function LeaderboardService.getTopN(count: number?): { LeaderboardEntry }
	return activeStore:getTopAsync(count or TOP_N_DEFAULT)
end

export type LeaderboardRow = { displayName: string, score: number, title: string? }

-- userId -> displayName çözümü: önce online oyuncu (ücretsiz), yoksa GetNameFromUserIdAsync
-- (dış çağrı — pcall'lı, hata/timeout'ta "Player_<id>" yedeği; sessiz degrade ilkesi burada da).
local function resolveDisplayName(userId: number): string
	local onlinePlayer = Players:GetPlayerByUserId(userId)
	if onlinePlayer ~= nil then
		return onlinePlayer.DisplayName
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and type(name) == "string" then
		return name
	end
	return `Player_{userId}`
end

-- Unvan yalnız ONLINE hedefler için hesaplanır: TitleConfig ham collectionDiscovered SAYISINI
-- bekler (bkz. TitleConfig.luau), leaderboard skoru ise AĞIRLIKLI puan — ikisi farklı ölçek,
-- karıştırılamaz (yanlış unvan gösterme riski). Offline hedefler için ham sayı bilinmediğinden
-- (yalnız ağırlıklı skor OrderedDataStore'da) unvan alanı nil bırakılır.
local function resolveTitle(userId: number): string?
	local onlinePlayer = Players:GetPlayerByUserId(userId)
	if onlinePlayer == nil then
		return nil
	end
	local data = DataService.getData(onlinePlayer)
	if data == nil then
		return nil
	end
	local collectionCount = 0
	for _ in data.collectionDiscovered do
		collectionCount += 1
	end
	return TitleConfig.getTitleForCount(collectionCount).displayName
end

local function handleGetLeaderboard(_player: Player, ...: any): { LeaderboardRow }
	local args = { ... }
	local validation = Validators.validateGetLeaderboardRequest(args)
	if not validation.ok then
		return {}
	end
	local entries = LeaderboardService.getTopN(TOP_N_DEFAULT)
	local rows: { LeaderboardRow } = {}
	for _, entry in entries do
		table.insert(rows, {
			displayName = resolveDisplayName(entry.userId),
			score = entry.score,
			title = resolveTitle(entry.userId),
		})
	end
	return rows
end

function LeaderboardService.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	getLeaderboardFunction = remotes:WaitForChild("GetLeaderboard") :: RemoteFunction
	getLeaderboardFunction.OnServerInvoke = handleGetLeaderboard
end

function LeaderboardService.start()
end

-- Yalnızca Studio/test amaçlı: gerçek OrderedDataStore yerine bellek-içi sahte store'a geçer.
-- DataService._debugStartMockSession ile AYNI disiplin — gerçek backend'e hiç dokunulmaz.
function LeaderboardService._debugUseMockStore()
	if not RunService:IsStudio() then
		error("LeaderboardService._debugUseMockStore: yalnızca Studio içinde kullanılabilir")
	end
	activeStore = newMockScoreStore()
end

return LeaderboardService
