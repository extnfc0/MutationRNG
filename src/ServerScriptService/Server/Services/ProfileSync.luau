--!strict
-- ProfileSync: StateSync/GetProfileState remote'larını yöneten ortak yardımcı (MRNG-023/024,
-- düzeltme: rejoin sonrası ilk state kaybı). Server-only. RollService VE EquipService ikisi
-- de `fire` kullanır — D3 "2'den az tüketicisi olan katman kurulmaz" eşiğini bilerek aşar.
-- DataService'in kendisi network'ten habersiz kalır (D2 sorumluluk ayrımı); bu modül
-- DataService ile Remotes arasındaki tek köprüdür.
--
-- KÖK NEDEN NOTU: RemoteEvent tabanlı "sunucu PlayerAdded'da otomatik StateSync push eder"
-- yaklaşımı race condition'a açıktı — sunucu, client'ın StateSync.OnClientEvent'e henüz
-- bağlanmadığı bir anda gönderirse olay KAYBOLUR (RemoteEvent buffer'lamaz). Bu yüzden ilk
-- state artık client'ın kendi hazır olduğunda ÇEKTİĞİ bir RemoteFunction (GetProfileState)
-- ile senkronize edilir; StateSync yalnızca SONRAKİ (roll/equip sonrası) güncellemeler içindir.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local DataService = require(script.Parent.DataService)
local FTUEService = require(script.Parent.FTUEService)
local LeaderboardService = require(script.Parent.LeaderboardService)
-- MRNG-082: ZoneService'in ProfileSync'e GERİ bağımlılığı YOK (yalnız fiziksel tespit), bu yüzden
-- buradan doğrudan require GÜVENLİ — cyclic require riski yaratmaz (ZoneProgressionService'in
-- aksine, o ProfileSync.fire çağırdığı için burada require EDİLMEZ).
local ZoneService = require(script.Parent.ZoneService)
local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)
local ZoneConfig = require(ReplicatedStorage.Shared.ZoneConfig)
local Types = require(ReplicatedStorage.Shared.Types)

local ProfileSync = {}

export type SyncPayload = {
	inventory: { string },
	equipped: { [string]: string },
	-- MRNG-030/031/033/044: ekonomi/progression/collection/daily state'i de aynı senkron
	-- kanaldan gider (ayrı remote açmak D3 "2'den az tüketicisi olan katman kurulmaz"
	-- eşiğini gereksiz aşardı).
	shards: number,
	progression: { luckLevel: number, rollSpeedLevel: number, storageLevel: number },
	collectionDiscovered: { [string]: boolean },
	daily: {
		objectiveType: string,
		progress: number,
		target: number,
		rewardShards: number,
		rewardClaimed: boolean,
		utcDay: number,
	},
	-- MRNG-050: pity UI açıklaması için (client "X/50" ilerleme gösterir). receipts BİLEREK
	-- BURADA YOK — server-internal, T-20 whitelist ilkesiyle aynı: istemciye gitmesi için hiçbir
	-- gerekçe yok (bkz. InspectService'in de asla shards/receipts döndürmemesi).
	pity: { rollsSinceRare: number },
	-- MRNG-081: T-24 (04_SECURITY_THREAT_MODEL.md) — yalnız KENDİ oyuncunun zone-kilit durumu.
	-- unlockedZones ham profil alanının BİREBİR kopyası (server-authoritative, client asla
	-- kendi kilidini açamaz — yalnız ZoneUnlockClaimRequest ile OKUNUR/tetiklenir).
	-- zoneProgress: 22_0_7_ZONE_SEQUENCE_SPEC.md §6a bağlayıcı şartı — "sessiz fayda-bloklaması
	-- YOK", client HER ZAMAN kendi eşik ilerlemesini ("37/100") görebilmeli.
	unlockedZones: { [string]: boolean },
	zoneProgress: { [string]: { current: number, target: number } },
	-- MRNG-082: oyuncunun KENDİ o anki fiziksel zonu (server-ölçümlü, ZoneService.getPlayerZone).
	-- Payload'daki diğer her şeyle AYNI güven modeli — yeni bir saldırı yüzeyi DEĞİL, yalnız
	-- ileride HUD için bilgilendirici (client bunu kendi konumunu göstermek için okuyabilir).
	currentZoneId: string,
	-- MRNG-085: oyuncunun sahip olduğu, henüz aktifleştirilmemiş potion adetleri. Client'ın
	-- potion envanterini öğrendiği TEK kanal (unlockedZones ile aynı desen — ham profil alanının
	-- birebir kopyası, server-authoritative).
	potionInventory: { [string]: number },
}

local stateSyncEvent: RemoteEvent
local getProfileStateFunction: RemoteFunction

-- MRNG-081: ZoneProgressionService'i BURADA require ETMEZ (Service -> ProfileSync yönü zaten
-- tersine var — RollService/ProgressionService desenindeki gibi ZoneProgressionService de
-- ProfileSync.fire çağırır; çift-yönlü require Luau'da CYCLIC ERROR verir). progression/daily/
-- pity alanlarının BURADA da doğrudan data'dan kopyalandığı (ilgili servise delege edilmediği)
-- MEVCUT desenle TUTARLI — ZONE_UNLOCK salt-veri (EconomyConfig) + lifetimeRollCount ham alan,
-- karar/dallanma İÇERMEZ.
local function buildZoneProgress(data: Types.PlayerProfileData): { [string]: { current: number, target: number } }
	local result: { [string]: { current: number, target: number } } = {}
	for zoneId, def in EconomyConfig.ZONE_UNLOCK do
		result[zoneId] = { current = data.lifetimeRollCount, target = def.thresholdRolls }
	end
	return result
end

local function buildPayload(player: Player): SyncPayload?
	local data = DataService.getData(player)
	if data == nil then
		return nil
	end
	return {
		inventory = table.clone(data.inventory),
		equipped = table.clone(data.equipped),
		shards = data.shards,
		progression = table.clone(data.progression),
		collectionDiscovered = table.clone(data.collectionDiscovered),
		daily = table.clone(data.daily),
		pity = table.clone(data.pity),
		unlockedZones = table.clone(data.unlockedZones),
		zoneProgress = buildZoneProgress(data),
		currentZoneId = ZoneService.getPlayerZone(player),
		potionInventory = table.clone(data.potionInventory),
	}
end

-- MRNG-040: equipped state'i, sahibi DIŞINDAKİ tüm client'ların görebileceği bir kanala
-- yazar. RemoteEvent DEĞİL — Player Attribute kullanılır: (a) yeni katılan client'lar mevcut
-- değeri otomatik alır (late-join "bedava" çözülür, ayrı reapply mantığı gerekmez), (b) yalnız
-- SUNUCU yazar; bir client kendi attribute'unu sahte değiştirse bile bu yalnız kendi yerel
-- görünümünü etkiler, başka dürüst client'ı YANILTMAZ (D6: equip verisi zaten yalnız
-- DataService.getData üzerinden server-authoritative okunur, attribute salt SUNUM kanalıdır).
local function syncEquipVisualAttribute(player: Player, equipped: { [string]: string })
	local ok, encoded = pcall(HttpService.JSONEncode, HttpService, equipped)
	if not ok then
		warn(`ProfileSync: equip attribute encode hatası ({player.Name}): {encoded}`)
		return
	end
	player:SetAttribute("EquippedStateJson", encoded)
end

-- Roll/equip/unequip SONRASI anlık güncelleme için (client zaten dinliyor — kayıp riski yok,
-- çünkü bu noktada RollController.init() çoktan tamamlanmış olur).
function ProfileSync.fire(player: Player)
	local payload = buildPayload(player)
	if payload == nil then
		return
	end
	stateSyncEvent:FireClient(player, payload)
	syncEquipVisualAttribute(player, payload.equipped)
end

function ProfileSync.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	stateSyncEvent = remotes:WaitForChild("StateSync") :: RemoteEvent
	getProfileStateFunction = remotes:WaitForChild("GetProfileState") :: RemoteFunction

	-- Client kendi init()'inde bunu çağırır (senkron); DataService:StartSessionAsync yield
	-- edebileceğinden bir session KAYDI oluşana (aktif veya read-only, hasResolvedSession)
	-- kadar beklenir — DataService.isReadOnly() BURADA KULLANILMAZ: session henüz hiç
	-- oluşmamışken (sessions[player]==nil) isReadOnly() yanlışlıkla true döner ve polling
	-- erken/boş sonuçla çıkardı (gerçek bulgu: rejoin sonrası envanterin ilk anda boş
	-- görünmesi). Üst sınır ~20sn güvenlik payı (normalde çok daha hızlı biter).
	getProfileStateFunction.OnServerInvoke = function(player: Player): SyncPayload
		for _ = 1, 200 do
			if DataService.hasResolvedSession(player) then
				break
			end
			task.wait(0.1)
		end
		-- MRNG-037: client ilk state'i çekti — "roll zone'a giriş" (UI hazır, roll butonu
		-- görünür) funnel adımının 0.3'teki en yakın karşılığı.
		FTUEService.markRollZoneEntered(player)
		local payload = buildPayload(player)
		if payload ~= nil then
			-- MRNG-040: ilk state çekilişinde equip görsel attribute'u da senkronlanır — önceki
			-- oturumdan kalan equip'ler (bu oturumda hiç equip/unequip çağrısı olmasa bile)
			-- diğer client'lara doğru yansır.
			syncEquipVisualAttribute(player, payload.equipped)
			-- MRNG-042: önceki oturumdan kalan koleksiyon skoru da (bu oturumda hiç yeni keşif
			-- olmasa bile) leaderboard'a senkronlanır — aksi halde skor yalnız YENİ keşiflerde
			-- güncellenir ve rejoin eden oyuncu eski skorla "kaybolmuş" görünebilirdi.
			LeaderboardService.syncScore(player)
			return payload
		end
		syncEquipVisualAttribute(player, {})
		return {
			inventory = {},
			equipped = {},
			shards = 0,
			progression = { luckLevel = 0, rollSpeedLevel = 0, storageLevel = 0 },
			collectionDiscovered = {},
			daily = { objectiveType = "", progress = 0, target = 0, rewardShards = 0, rewardClaimed = false, utcDay = 0 },
			pity = { rollsSinceRare = 0 },
			unlockedZones = {},
			zoneProgress = {},
			currentZoneId = ZoneConfig.DEFAULT_ZONE_ID,
			potionInventory = {},
		}
	end
end

return ProfileSync
