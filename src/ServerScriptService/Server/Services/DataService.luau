--!strict
-- DataService: ProfileStore tabanlı kalıcılık (MRNG-021, D7). Server-only.
-- Session locking, read-only mod, şema migration/karantina ve profil-başına seri kuyruk
-- (D3: DataService.enqueue) burada toplanır — diğer servisler profil verisini YALNIZ bu
-- kuyruk üzerinden değiştirir (equip↔salvage↔upgrade gibi cross-service yarışlar engellenir).
--
-- KRİTİK SINIR (CLAUDE.md / ADR-012): DataService.init() henüz Main.server.luau bootstrap'ına
-- BAĞLANMADI. init() çağrılıp Players.PlayerAdded tetiklendiği an gerçek
-- ProfileStore:StartSessionAsync (ve dolayısıyla gerçek DataStoreService) çağrılır — bu,
-- yalnızca oyun publish edildikten ve kullanıcı açık talimat verdikten sonra yapılır.
-- Publish öncesi doğrulama YALNIZ ProfileStore.Mock üzerinden (bkz. dosya sonu, IsStudio korumalı).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService.ThirdParty.ProfileStore)
local Migrations = require(script.Parent.Migrations)
local Types = require(ReplicatedStorage.Shared.Types)
local AnalyticsService = require(script.Parent.AnalyticsService)

type PlayerProfileData = Types.PlayerProfileData

local DataService = {}

-- Şema sürümleri Migrations.luau'da CURRENT_VERSION ile yönetilir; store adı schemaVersion
-- kırılımlarında DEĞİŞMEZ (yeniden adlandırma yalnızca telafisi imkansız bir kopma durumunda,
-- ayrı bir ADR ile yapılır).
local STORE_NAME = "PlayerProfiles"
local store = ProfileStore.New(STORE_NAME, Migrations.getDefaultProfile())

type Session = {
	profile: any, -- ProfileStore Profile nesnesi (kütüphane kendi Luau tipini export etmiyor)
	readOnly: boolean,
	queue: { () -> () },
	processing: boolean,
}

local sessions: { [Player]: Session } = {}

local function profileKeyFor(player: Player): string
	return `Player_{player.UserId}`
end

-- Profil-başına seri yürütme (D3): aynı oyuncunun state'ini değiştiren TÜM işlemler bu
-- kuyruktan geçer. Diğer servisler DataService.enqueue dışından profile.Data'ya yazamaz.
local function processQueue(session: Session)
	if session.processing then
		return
	end
	session.processing = true
	while #session.queue > 0 do
		local fn = table.remove(session.queue, 1)
		if fn then
			local ok, err = pcall(fn)
			if not ok then
				warn(`DataService: kuyruk işlemi hata verdi: {err}`)
			end
		end
	end
	session.processing = false
end

-- Profil state'ini değiştiren işlemleri sıraya sokar (D3 profil-başına seri yürütme kuralı).
function DataService.enqueue(player: Player, fn: () -> ())
	local session = sessions[player]
	if session == nil or session.readOnly then
		warn(`DataService: enqueue reddedildi ({player.Name}) — oturum yok veya read-only`)
		return
	end
	table.insert(session.queue, fn)
	processQueue(session)
end

-- Salt-okuma erişimi. read-only oturumlarda nil döner (D7: profil ASLA boş veriyle ezilmez;
-- okuma da güvenli varsayılan tarafında kalır — çağıran taraf nil'i "veri yok" olarak ele alır).
function DataService.getData(player: Player): PlayerProfileData?
	local session = sessions[player]
	if session == nil or session.readOnly or session.profile == nil then
		return nil
	end
	return session.profile.Data :: PlayerProfileData
end

function DataService.isReadOnly(player: Player): boolean
	local session = sessions[player]
	return session == nil or session.readOnly
end

-- Oyuncu için bir session KAYDI oluştu mu (aktif VEYA read-only, farketmez). "Henüz hiç kayıt
-- yok" (StartSessionAsync hâlâ yield ediyor) durumunu "read-only kesinleşti" durumundan ayırt
-- etmek için — ProfileSync gibi bekleyen çağıranlar isReadOnly() yerine BUNU pollar (aksi halde
-- session==nil anında isReadOnly() yanlışlıkla true döner ve erken/boş sonuca düşülür).
function DataService.hasResolvedSession(player: Player): boolean
	return sessions[player] ~= nil
end

-- Yalnızca Studio/test amaçlı: değişiklikleri hemen DataStore'a yazdırır (normalde
-- ProfileStore periyodik/otomatik kaydeder + shutdown'da kaydeder — bkz. AUTO_SAVE_PERIOD).
-- Rejoin/kill-server testleri için elle Save tetiklemek gerekir.
function DataService._debugForceSave(player: Player)
	if not RunService:IsStudio() then
		error("DataService._debugForceSave: yalnızca Studio içinde kullanılabilir")
	end
	local session = sessions[player]
	if session == nil or session.readOnly or session.profile == nil then
		warn("DataService._debugForceSave: oturum yok veya read-only, kaydedilmedi")
		return
	end
	session.profile:Save()
end

local function markReadOnly(player: Player, profile: any, reason: string)
	sessions[player] = { profile = profile, readOnly = true, queue = {}, processing = false }
	warn(`DataService: {player.Name} READ-ONLY moda alındı — {reason}`)
	AnalyticsService.logDataLoadResult(player, false, 0, true)
end

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(profileKeyFor(player), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		-- D7: profil başlatılamadı (oturum kilidi/timeout/DataStore erişimi yok). Profil
		-- ASLA boş veriyle ezilmez; oyuncu READ-ONLY moda alınır (yazma/harcama reddedilir).
		markReadOnly(player, nil, "profil başlatılamadı (session lock/timeout)")
		return
	end

	if player.Parent ~= Players then
		-- Oyuncu StartSessionAsync yield ederken ayrıldı; oturumu hemen kapat.
		profile:EndSession()
		return
	end

	profile:Reconcile() -- eksik alanları template'ten doldurur (ileri alan eklemeleri otomatik)

	local schemaVersion = profile.Data.schemaVersion
	if type(schemaVersion) ~= "number" then
		schemaVersion = 0
	end

	if schemaVersion > Migrations.CURRENT_VERSION then
		-- Karantina (D7): bu profil GELECEKTEKİ bir şema sürümünde (bu sunucu eski/rollback
		-- edilmiş). Migration ÇALIŞTIRILMAZ, veri EZİLMEZ; salt-okuma + uyarı.
		markReadOnly(player, profile, `şema karantinası (v{schemaVersion} > v{Migrations.CURRENT_VERSION})`)
		return
	end

	if schemaVersion < Migrations.CURRENT_VERSION then
		profile.Data = Migrations.migrate(profile.Data)
	end

	if not profile:IsActive() then
		markReadOnly(player, profile, "profil aktif değil (IsActive false)")
		return
	end

	local session: Session = { profile = profile, readOnly = false, queue = {}, processing = false }
	sessions[player] = session
	AnalyticsService.logDataLoadResult(player, true, 0, false)

	profile.OnSessionEnd:Connect(function()
		session.readOnly = true
		sessions[player] = nil
		if player.Parent == Players then
			player:Kick("Profiliniz başka bir sunucuda açıldı. Lütfen tekrar katılın.")
		end
	end)
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	sessions[player] = nil
	if session ~= nil and session.profile ~= nil and not session.readOnly then
		session.profile:EndSession()
	end
end

function DataService.init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

function DataService.start()
	-- 0.2'de ek başlatma adımı yok; tüm bağlantılar init() sırasında kurulur.
end

-- MRNG-030+: gerçek DataStore'da açık bir teknik risk var (bkz.
-- docs/handoffs/0.2_REAL_DATASTORE_TESTS_COMPLETION.md Test 6 — Studio'da StartSessionAsync
-- bazen çözülmüyor/session-lock takılıyor). Bu fonksiyon PRODUCTION akışını (enqueue/getData/
-- isReadOnly, InventoryService/EconomyService/EquipService dahil TÜM servisler) gerçek bir
-- Player için AYNEN çalıştırır — yalnız depolama backend'i store.Mock'tur, gerçek DataStore'a
-- HİÇ dokunmaz. Ekonomi/progression servislerini uçtan uca test etmek için kullanılır.
function DataService._debugStartMockSession(player: Player)
	if not RunService:IsStudio() then
		error("DataService._debugStartMockSession: yalnızca Studio içinde kullanılabilir")
	end
	local profile = store.Mock:StartSessionAsync(profileKeyFor(player), {})
	if profile == nil then
		warn("DataService._debugStartMockSession: Mock StartSessionAsync nil döndü")
		return
	end
	profile:Reconcile()
	local schemaVersion = profile.Data.schemaVersion
	if type(schemaVersion) ~= "number" then
		schemaVersion = 0
	end
	if schemaVersion < Migrations.CURRENT_VERSION then
		profile.Data = Migrations.migrate(profile.Data)
	end
	sessions[player] = { profile = profile, readOnly = false, queue = {}, processing = false }
end

-- ============================================================================
-- YALNIZCA STUDIO + YALNIZCA MOCK (ProfileStore.Mock — kütüphanenin kendi belgelenmiş
-- test özelliği: "Reflection of ProfileStore methods... queries a mock DataStore with
-- no relation to the real DataStore"). Gerçek store'a HİÇBİR ŞEKİLDE dokunmaz.
-- Production akışıyla (onPlayerAdded) İLİŞKİLİ DEĞİLDİR; yalnız load/migrate/reconcile/
-- read-only mantığını gerçek kütüphane API'siyle doğrulamak için.
-- ============================================================================
function DataService._debugMockSessionTest(profileKey: string): (boolean, string)
	if not RunService:IsStudio() then
		error("DataService._debugMockSessionTest: yalnızca Studio içinde kullanılabilir")
	end
	local mockProfile = store.Mock:StartSessionAsync(profileKey, {})
	if mockProfile == nil then
		return false, "Mock:StartSessionAsync nil döndü"
	end
	mockProfile:Reconcile()
	local schemaVersion = mockProfile.Data.schemaVersion
	if type(schemaVersion) ~= "number" then
		schemaVersion = 0
	end
	if schemaVersion < Migrations.CURRENT_VERSION then
		mockProfile.Data = Migrations.migrate(mockProfile.Data)
	end
	local isActive = mockProfile:IsActive()
	local dataOk = type(mockProfile.Data.inventory) == "table" and mockProfile.Data.schemaVersion == Migrations.CURRENT_VERSION
	mockProfile:EndSession()
	return (isActive and dataOk), `isActive={tostring(isActive)} schemaVersion={tostring(mockProfile.Data.schemaVersion)} createdAt={tostring(mockProfile.Data.createdAt)}`
end

return DataService
