--!strict
-- Şema versiyonlama ve migration çerçevesi (MRNG-022, D7). Server-only, saf modül
-- (Instance bağımlılığı yok — Studio dışında da akıl yürütülebilir, D3).
-- Yeni ALAN eklemek ProfileStore:Reconcile() ile OTOMATİK doldurulur (template'e eklemek
-- yeterli); yapısal DEĞİŞİKLİK (alan yeniden adlandırma/tip dönüşümü) burada açık bir
-- migration adımı gerektirir. Kod değişikliği gerektiren sessiz veri dönüşümü YASAKTIR.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)

type PlayerProfileData = Types.PlayerProfileData

local Migrations = {}

Migrations.CURRENT_VERSION = 3

-- ProfileStore.New(...) şablonu: yeni oyuncular için varsayılan profil. daily.utcDay=0 BİLEREK
-- gerçek bir UTC gün sayısıyla ASLA eşleşmez (epoch günü her zaman >0) — bu, DailyService'in
-- "hiç atanmamış" durumunu "dünkü objektif" durumundan ayırt etmesine gerek bırakmadan, HER
-- profil (yeni veya migrate edilmiş) için ilk kontrolde gerçek bir objektif atanmasını garanti eder.
function Migrations.getDefaultProfile(): PlayerProfileData
	return {
		schemaVersion = Migrations.CURRENT_VERSION,
		inventory = {},
		createdAt = os.time(),
		equipped = {},
		shards = 0,
		progression = {
			luckLevel = 0,
			rollSpeedLevel = 0,
			storageLevel = 0,
			shardGainLevel = 0,
			potionDurationLevel = 0,
			potionStrengthLevel = 0,
		},
		collectionDiscovered = {},
		daily = { objectiveType = "", progress = 0, target = 0, rewardShards = 0, rewardClaimed = false, utcDay = 0 },
		pity = { rollsSinceRare = 0 },
		receipts = {},
		unlockedZones = {},
		potionInventory = {},
		activePotions = {},
		potionGrantLog = {},
		lifetimeRollCount = 0,
	}
end

-- fromVersion -> dönüştürücü fonksiyon. Her adım YALNIZ o sürümden bir sonrakine taşır; gelecek
-- şema sürümleri bu tabloya YENİ anahtar olarak eklenir, mevcut adımlar DEĞİŞTİRİLMEZ.
local steps: { [number]: (data: any) -> any } = {
	[0] = function(data: any): any
		data.schemaVersion = 1
		data.inventory = data.inventory or {}
		data.createdAt = data.createdAt or os.time()
		data.equipped = data.equipped or {}
		return data
	end,
	-- MRNG-050/051: v1→v2 GERÇEK yapısal migration — pity (MRNG-050) + receipts (MRNG-051) TEK
	-- adımda (plan bu ikisini "aynı sürümde" birlikte tanımlıyor; 06_VERSION_ROADMAP'in
	-- "v3→v4: pity, receipts" varsayımı, repo'nun fiili baseline'ı v1 olduğundan burada v1→v2
	-- olarak uygulanıyor — bkz. CLAUDE.md çelişki önceliği: repo gerçeği > plan varsayımı).
	-- BİLEREK additive-Reconcile kısayolu KULLANILMADI (kullanıcı talimatı, 2026-07-21): gerçek
	-- schemaVersion artışı + açık migration adımı. Savunmacı: v1'in TÜM alanları da burada
	-- garanti altına alınır (eksik/bozuk opsiyonel alan fixture senaryosu için, migration
	-- katmanı Reconcile'a güvenmeden kendi başına tutarlı olmalı).
	[1] = function(data: any): any
		data.schemaVersion = 2
		data.inventory = data.inventory or {}
		data.equipped = data.equipped or {}
		data.shards = data.shards or 0
		data.progression = data.progression or { luckLevel = 0, rollSpeedLevel = 0, storageLevel = 0 }
		data.collectionDiscovered = data.collectionDiscovered or {}
		data.daily = data.daily
			or { objectiveType = "", progress = 0, target = 0, rewardShards = 0, rewardClaimed = false, utcDay = 0 }
		data.pity = data.pity or { rollsSinceRare = 0 }
		data.receipts = data.receipts or {}
		return data
	end,
	-- MRNG-080: v2→v3 zone/potion sistemleri (19_0_7_SCHEMA_V3_SPEC.md). Yeni tablolar +
	-- progression'a flat-field seviye ekleme (Seçenek A, §3). Tek-yönlü; [0]/[1] sabit kalır.
	[2] = function(data: any): any
		data.schemaVersion = 3
		data.unlockedZones = data.unlockedZones or {}
		data.potionInventory = data.potionInventory or {}
		data.activePotions = data.activePotions or {}
		data.potionGrantLog = data.potionGrantLog or {}
		-- Seçenek A (onaylı, 19_0_7_SCHEMA_V3_SPEC.md §3): mevcut progression tablosuna flat-field ekleme
		data.progression = data.progression or {}
		data.progression.shardGainLevel = data.progression.shardGainLevel or 0
		data.progression.potionDurationLevel = data.progression.potionDurationLevel or 0
		data.progression.potionStrengthLevel = data.progression.potionStrengthLevel or 0
		return data
	end,
}

-- Ham/eski veriyi CURRENT_VERSION'a taşır (yalnız YUKARI doğru). Karantina kararı
-- (schemaVersion > CURRENT — gelecek sürüm verisi) burada DEĞİL, DataService'te verilir.
function Migrations.migrate(data: any): PlayerProfileData
	local version: number = if type(data.schemaVersion) == "number" then data.schemaVersion else 0
	while version < Migrations.CURRENT_VERSION do
		local step = steps[version]
		assert(step ~= nil, `Migrations: v{version} -> sonraki sürüm için migration adımı tanımlı değil`)
		data = step(data)
		version = data.schemaVersion :: number
	end
	return data :: PlayerProfileData
end

return Migrations
