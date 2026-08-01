--!strict
-- migration_fixture_test (MRNG-050/051/080, kullanıcı kuralı 2 — ZORUNLU senaryolar). Studio
-- Command Bar / test script (D4), Server veya Edit datamodel (ServerScriptService.Server.Services
-- erişimi gerekir; Client datamodel'de ÇALIŞMAZ).
--
-- Kapsam (v1->v2): Migrations.migrate() gerçek v1->v2 (pity+receipts) adımını şu 5 zorunlu
-- senaryoda doğrular: (1) gerçekçi v1 fixture -> v2, (2) eksik/bozuk opsiyonel alanlar, (3) zaten
-- v2 olan profil (no-op), (4) migration'ın ikinci kez çalıştırılması (idempotency), (5) mevcut
-- inventory/shards/progression/collection/daily verisinin AYNEN korunması.
--
-- Kapsam (v2->v3, MRNG-080, 19_0_7_SCHEMA_V3_SPEC.md §5): yukarıdakiyle AYNI 5 senaryo deseni
-- v2->v3 adımı için tekrarlanır (senaryo 6-10) + spec §5 madde 7'nin ZORUNLU kıldığı
-- downgrade->upgrade roll-forward senaryosu (senaryo 11): rollback sırasında schemaVersion 3->2
-- yazılırken 4 yeni alanın (unlockedZones/potionInventory/activePotions/potionGrantLog) SİLİNMEDİĞİ
-- ŞARTI altında, tekrar migrate() çağrıldığında bu alanların downgrade ÖNCESİYLE birebir
-- korunduğunu doğrular.
--
-- Çalıştırma: Dosya içeriğini execute_luau'ya yapıştır, `report.pass` alanını kontrol et.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Migrations = require(ServerScriptService.Server.Services.Migrations)

local lines: { string } = {}
local function log(line: string)
	table.insert(lines, line)
end

local failed = false
local function checkFail(condition: boolean, message: string)
	if not condition then
		failed = true
		log(`[FAIL] {message}`)
	else
		log(`[OK] {message}`)
	end
end

local function deepEqual(a: any, b: any): boolean
	if type(a) ~= type(b) then
		return false
	end
	if type(a) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- Gerçekçi, POPÜLE bir v1 fixture (yeni oyuncu default'u DEĞİL — dolu envanter/shards/
-- progression/collection/daily ile, senaryo 1 ve 5'in temeli).
local function realisticV1Fixture(): any
	return {
		schemaVersion = 1,
		inventory = { "MUT_EMBER_CLAW", "MUT_FROST_HORN", "MUT_EMBER_CLAW" },
		createdAt = 1700000000,
		equipped = { Head = "MUT_FROST_HORN" },
		shards = 4250,
		progression = { luckLevel = 3, rollSpeedLevel = 1, storageLevel = 2 },
		collectionDiscovered = { MUT_EMBER_CLAW = true, MUT_FROST_HORN = true },
		daily = {
			objectiveType = "ROLL_ACTION",
			progress = 7,
			target = 10,
			rewardShards = 50,
			rewardClaimed = false,
			utcDay = 19700,
		},
	}
end

-- SENARYO 1: Gerçekçi v1 fixture -> CURRENT_VERSION (migrate() zinciri v1'den ne kadar ileride
-- olursa olsun HER ZAMAN CURRENT_VERSION'a kadar taşır — hardcoded "2" yerine dinamik karşılaştırma,
-- MRNG-080 ile CURRENT_VERSION 3'e çıktığında bu senaryonun kırılmaması için).
local function scenario1()
	local data = realisticV1Fixture()
	local migrated = Migrations.migrate(data)
	checkFail(migrated.schemaVersion == Migrations.CURRENT_VERSION, "S1: schemaVersion CURRENT_VERSION'a yükseldi")
	checkFail(migrated.pity ~= nil and migrated.pity.rollsSinceRare == 0, "S1: pity varsayılan olarak eklendi (rollsSinceRare=0)")
	checkFail(migrated.receipts ~= nil and next(migrated.receipts) == nil, "S1: receipts boş tablo olarak eklendi")
end

-- SENARYO 2: Eksik/bozuk opsiyonel alanlar (progression, daily, collectionDiscovered nil;
-- inventory nil) — migrate crash ETMEMELİ, hepsi güvenli varsayılana düşmeli.
local function scenario2()
	local data = {
		schemaVersion = 1,
		inventory = nil,
		createdAt = 1700000000,
		equipped = nil,
		shards = nil,
		progression = nil,
		collectionDiscovered = nil,
		daily = nil,
	}
	local ok, migrated = pcall(Migrations.migrate, data)
	checkFail(ok, "S2: eksik/bozuk alanlarla migrate() hata FIRLATMADI")
	if ok then
		checkFail(migrated.schemaVersion == Migrations.CURRENT_VERSION, "S2: schemaVersion CURRENT_VERSION'a yükseldi")
		checkFail(type(migrated.inventory) == "table", "S2: inventory güvenli varsayılana düştü ({})")
		checkFail(type(migrated.equipped) == "table", "S2: equipped güvenli varsayılana düştü ({})")
		checkFail(migrated.shards == 0, "S2: shards güvenli varsayılana düştü (0)")
		checkFail(type(migrated.progression) == "table" and migrated.progression.luckLevel == 0, "S2: progression güvenli varsayılana düştü")
		checkFail(type(migrated.collectionDiscovered) == "table", "S2: collectionDiscovered güvenli varsayılana düştü ({})")
		checkFail(type(migrated.daily) == "table" and migrated.daily.objectiveType == "", "S2: daily güvenli varsayılana düştü")
		checkFail(type(migrated.pity) == "table" and migrated.pity.rollsSinceRare == 0, "S2: pity güvenli varsayılana düştü")
		checkFail(type(migrated.receipts) == "table", "S2: receipts güvenli varsayılana düştü ({})")
	end
end

-- SENARYO 3: Zaten CURRENT_VERSION olan profil -> migrate() NO-OP (hiçbir alan değişmemeli).
-- getDefaultProfile() HER ZAMAN CURRENT_VERSION döner (hardcoded versiyon numarası YOK) — bu
-- senaryo CURRENT_VERSION ileride tekrar artsa bile otomatik uyum sağlar.
local function scenario3()
	local alreadyCurrent = Migrations.getDefaultProfile()
	alreadyCurrent.shards = 999
	alreadyCurrent.pity = { rollsSinceRare = 12 }
	alreadyCurrent.receipts = { PURCHASE_ABC = { grantedAt = 1700000500 } }
	local snapshot = table.clone(alreadyCurrent)
	local migrated = Migrations.migrate(alreadyCurrent)
	checkFail(migrated.schemaVersion == Migrations.CURRENT_VERSION, "S3: zaten CURRENT_VERSION olan profil aynı sürümde kaldı")
	checkFail(deepEqual(migrated, snapshot), "S3: zaten CURRENT_VERSION olan profilde HİÇBİR alan değişmedi (no-op)")
end

-- SENARYO 4: Migration'ın İKİNCİ kez çalıştırılması (v1 fixture -> migrate -> migrate tekrar)
-- ikinci çağrı sonrası veri BİRİNCİ çağrı sonucuyla AYNI kalmalı (idempotent).
local function scenario4()
	local data = realisticV1Fixture()
	local firstPass = Migrations.migrate(data)
	local firstSnapshot = table.clone(firstPass)
	firstSnapshot.progression = table.clone(firstPass.progression)
	firstSnapshot.pity = table.clone(firstPass.pity)
	local ok, secondPass = pcall(Migrations.migrate, firstPass)
	checkFail(ok, "S4: ikinci migrate() çağrısı hata FIRLATMADI")
	if ok then
		checkFail(secondPass.schemaVersion == Migrations.CURRENT_VERSION, "S4: ikinci çağrı sonrası schemaVersion hâlâ CURRENT_VERSION")
		checkFail(deepEqual(secondPass, firstSnapshot), "S4: ikinci çağrı sonrası veri BİRİNCİ çağrıyla birebir aynı")
	end
end

-- SENARYO 5: Mevcut inventory/shards/progression(orijinal 3 track)/collection/daily verisi
-- migration SONRASI AYNEN korunur (varsayılana EZİLMEZ) — senaryo 1'in fixture'ı üzerinden
-- alan-alan doğrulama. progression tam deepEqual DEĞİL: v1->CURRENT_VERSION tam zincirde
-- progression'a MRNG-080'in 3 yeni track'i eklenir (beklenen davranış, bkz. senaryo 6) — bu
-- yüzden yalnız orijinal 3 alan (luckLevel/rollSpeedLevel/storageLevel) tek tek doğrulanır.
local function scenario5()
	local original = realisticV1Fixture()
	local migrated = Migrations.migrate(realisticV1Fixture())
	checkFail(deepEqual(migrated.inventory, original.inventory), "S5: inventory korundu")
	checkFail(migrated.shards == original.shards, "S5: shards korundu")
	checkFail(migrated.progression.luckLevel == original.progression.luckLevel, "S5: progression.luckLevel korundu")
	checkFail(migrated.progression.rollSpeedLevel == original.progression.rollSpeedLevel, "S5: progression.rollSpeedLevel korundu")
	checkFail(migrated.progression.storageLevel == original.progression.storageLevel, "S5: progression.storageLevel korundu")
	checkFail(deepEqual(migrated.collectionDiscovered, original.collectionDiscovered), "S5: collectionDiscovered korundu")
	checkFail(deepEqual(migrated.daily, original.daily), "S5: daily korundu")
	checkFail(deepEqual(migrated.equipped, original.equipped), "S5: equipped korundu")
end

-- MRNG-080: gerçekçi, POPÜLE bir v2 fixture (v3 alanları YOK — v2 profilinin ta kendisi,
-- senaryo 6 ve 10'un temeli).
local function realisticV2Fixture(): any
	return {
		schemaVersion = 2,
		inventory = { "MUT_EMBER_CLAW", "MUT_FROST_HORN" },
		createdAt = 1700000000,
		equipped = { Head = "MUT_FROST_HORN" },
		shards = 8100,
		progression = { luckLevel = 4, rollSpeedLevel = 2, storageLevel = 1 },
		collectionDiscovered = { MUT_EMBER_CLAW = true, MUT_FROST_HORN = true },
		daily = {
			objectiveType = "SALVAGE_ACTION",
			progress = 3,
			target = 5,
			rewardShards = 40,
			rewardClaimed = false,
			utcDay = 19750,
		},
		pity = { rollsSinceRare = 6 },
		receipts = { PURCHASE_XYZ = { grantedAt = 1700005000 } },
	}
end

-- SENARYO 6 (spec §5 madde 1): Gerçekçi v2 fixture -> v3.
local function scenario6()
	local data = realisticV2Fixture()
	local migrated = Migrations.migrate(data)
	checkFail(migrated.schemaVersion == 3, "S6: schemaVersion 3'e yükseldi")
	checkFail(type(migrated.unlockedZones) == "table" and next(migrated.unlockedZones) == nil, "S6: unlockedZones boş tablo olarak eklendi")
	checkFail(type(migrated.potionInventory) == "table" and next(migrated.potionInventory) == nil, "S6: potionInventory boş tablo olarak eklendi")
	checkFail(type(migrated.activePotions) == "table" and next(migrated.activePotions) == nil, "S6: activePotions boş tablo olarak eklendi")
	checkFail(type(migrated.potionGrantLog) == "table" and next(migrated.potionGrantLog) == nil, "S6: potionGrantLog boş tablo olarak eklendi")
	checkFail(migrated.progression.shardGainLevel == 0, "S6: progression.shardGainLevel varsayılan olarak eklendi (0)")
	checkFail(migrated.progression.potionDurationLevel == 0, "S6: progression.potionDurationLevel varsayılan olarak eklendi (0)")
	checkFail(migrated.progression.potionStrengthLevel == 0, "S6: progression.potionStrengthLevel varsayılan olarak eklendi (0)")
	checkFail(migrated.progression.luckLevel == 4, "S6: mevcut progression.luckLevel (v2) korundu")
end

-- SENARYO 7 (spec §5 madde 2): Zaten v3 olan profil -> migrate() NO-OP.
local function scenario7()
	local alreadyV3 = Migrations.getDefaultProfile()
	alreadyV3.shards = 777
	alreadyV3.unlockedZones = { ember_grove = true }
	alreadyV3.potionInventory = { POTION_LUCK = 3 }
	local snapshot = table.clone(alreadyV3)
	local migrated = Migrations.migrate(alreadyV3)
	checkFail(migrated.schemaVersion == 3, "S7: zaten v3 profil v3'te kaldı")
	checkFail(deepEqual(migrated, snapshot), "S7: zaten v3 profilde HİÇBİR alan değişmedi (no-op)")
end

-- SENARYO 8 (spec §5 madde 3): v2->v3 migration'ın İKİNCİ kez çalıştırılması (idempotency).
local function scenario8()
	local data = realisticV2Fixture()
	local firstPass = Migrations.migrate(data)
	local firstSnapshot = table.clone(firstPass)
	firstSnapshot.progression = table.clone(firstPass.progression)
	firstSnapshot.pity = table.clone(firstPass.pity)
	firstSnapshot.unlockedZones = table.clone(firstPass.unlockedZones)
	firstSnapshot.potionInventory = table.clone(firstPass.potionInventory)
	firstSnapshot.activePotions = table.clone(firstPass.activePotions)
	firstSnapshot.potionGrantLog = table.clone(firstPass.potionGrantLog)
	local ok, secondPass = pcall(Migrations.migrate, firstPass)
	checkFail(ok, "S8: ikinci migrate() çağrısı hata FIRLATMADI")
	if ok then
		checkFail(secondPass.schemaVersion == 3, "S8: ikinci çağrı sonrası schemaVersion hâlâ 3")
		checkFail(deepEqual(secondPass, firstSnapshot), "S8: ikinci çağrı sonrası veri BİRİNCİ çağrıyla birebir aynı")
	end
end

-- SENARYO 9 (spec §5 madde 4): Bozuk/eksik opsiyonel alanlar (v2 alanları VE yeni v3 alanları
-- nil) — migrate crash ETMEMELİ, hepsi güvenli varsayılana düşmeli.
local function scenario9()
	local data = {
		schemaVersion = 2,
		inventory = nil,
		createdAt = 1700000000,
		equipped = nil,
		shards = nil,
		progression = nil,
		collectionDiscovered = nil,
		daily = nil,
		pity = nil,
		receipts = nil,
		unlockedZones = nil,
		potionInventory = nil,
		activePotions = nil,
		potionGrantLog = nil,
	}
	local ok, migrated = pcall(Migrations.migrate, data)
	checkFail(ok, "S9: eksik/bozuk v2+v3 alanlarıyla migrate() hata FIRLATMADI")
	if ok then
		checkFail(migrated.schemaVersion == 3, "S9: schemaVersion 3'e yükseldi")
		checkFail(type(migrated.progression) == "table" and migrated.progression.shardGainLevel == 0, "S9: progression.shardGainLevel güvenli varsayılana düştü")
		checkFail(type(migrated.unlockedZones) == "table", "S9: unlockedZones güvenli varsayılana düştü ({})")
		checkFail(type(migrated.potionInventory) == "table", "S9: potionInventory güvenli varsayılana düştü ({})")
		checkFail(type(migrated.activePotions) == "table", "S9: activePotions güvenli varsayılana düştü ({})")
		checkFail(type(migrated.potionGrantLog) == "table", "S9: potionGrantLog güvenli varsayılana düştü ({})")
	end
end

-- SENARYO 10 (spec §5 madde 5): Mevcut v2 verisi migration SONRASI AYNEN korunur.
local function scenario10()
	local original = realisticV2Fixture()
	local migrated = Migrations.migrate(realisticV2Fixture())
	checkFail(deepEqual(migrated.inventory, original.inventory), "S10: inventory korundu")
	checkFail(migrated.shards == original.shards, "S10: shards korundu")
	checkFail(migrated.progression.luckLevel == original.progression.luckLevel, "S10: progression.luckLevel korundu")
	checkFail(migrated.progression.rollSpeedLevel == original.progression.rollSpeedLevel, "S10: progression.rollSpeedLevel korundu")
	checkFail(migrated.progression.storageLevel == original.progression.storageLevel, "S10: progression.storageLevel korundu")
	checkFail(deepEqual(migrated.collectionDiscovered, original.collectionDiscovered), "S10: collectionDiscovered korundu")
	checkFail(deepEqual(migrated.daily, original.daily), "S10: daily korundu")
	checkFail(deepEqual(migrated.pity, original.pity), "S10: pity korundu")
	checkFail(deepEqual(migrated.receipts, original.receipts), "S10: receipts korundu")
	checkFail(migrated.createdAt == original.createdAt, "S10: createdAt korundu")
	checkFail(deepEqual(migrated.equipped, original.equipped), "S10: equipped korundu")
end

-- SENARYO 11 (MRNG-078 kullanıcı ŞARTI, 19_0_7_SCHEMA_V3_SPEC.md §5 madde 7 — İSTENEN senaryo):
-- dolu bir v3 profili, rollback prosedürü (spec §5.6a) ile downgrade edilir (schemaVersion 3->2,
-- 4 yeni alan SİLİNMEZ — script'in "downgrade quarantine bypass" davranışı burada SİMÜLE
-- edilir, gerçek bypass script'i MRNG-080 kapsamı DIŞINDA) -> AYNI profile migrate() TEKRAR
-- uygulanır (roll-forward, schemaVersion 2->3) -> unlockedZones/potionInventory/activePotions
-- içeriği downgrade ÖNCESİYLE BİREBİR aynı kalmalı (veri kaybı YOK, çoğaltma YOK).
local function scenario11()
	local v3Profile = Migrations.getDefaultProfile()
	v3Profile.unlockedZones = { ember_grove = true, frost_peak = true }
	v3Profile.potionInventory = { POTION_LUCK = 2, POTION_SHARDGAIN = 1 }
	v3Profile.activePotions = { ["POTION_ROLLSPEED:1"] = { expiresAt = 1700100000, potionType = "POTION_ROLLSPEED" } }
	v3Profile.potionGrantLog = { ["daily:19750"] = { grantedAt = 1700050000 } }
	v3Profile.progression.shardGainLevel = 2

	local preDowngradeUnlockedZones = table.clone(v3Profile.unlockedZones)
	local preDowngradePotionInventory = table.clone(v3Profile.potionInventory)
	local preDowngradeActivePotions = table.clone(v3Profile.activePotions)
	local preDowngradePotionGrantLog = table.clone(v3Profile.potionGrantLog)

	-- Downgrade-bypass SİMÜLASYONU (spec §5.6a BAĞLAYICI ŞART: yalnız schemaVersion değişir,
	-- 4 yeni alan SİLİNMEZ).
	v3Profile.schemaVersion = 2

	local ok, rolledForward = pcall(Migrations.migrate, v3Profile)
	checkFail(ok, "S11: roll-forward migrate() hata FIRLATMADI")
	if ok then
		checkFail(rolledForward.schemaVersion == 3, "S11: roll-forward sonrası schemaVersion 3'e döndü")
		checkFail(deepEqual(rolledForward.unlockedZones, preDowngradeUnlockedZones), "S11: unlockedZones downgrade ÖNCESİYLE birebir korundu")
		checkFail(deepEqual(rolledForward.potionInventory, preDowngradePotionInventory), "S11: potionInventory downgrade ÖNCESİYLE birebir korundu")
		checkFail(deepEqual(rolledForward.activePotions, preDowngradeActivePotions), "S11: activePotions downgrade ÖNCESİYLE birebir korundu")
		checkFail(deepEqual(rolledForward.potionGrantLog, preDowngradePotionGrantLog), "S11: potionGrantLog downgrade ÖNCESİYLE birebir korundu")
		checkFail(rolledForward.progression.shardGainLevel == 2, "S11: progression.shardGainLevel downgrade ÖNCESİYLE korundu")
	end
end

scenario1()
scenario2()
scenario3()
scenario4()
scenario5()
scenario6()
scenario7()
scenario8()
scenario9()
scenario10()
scenario11()

local report = { pass = not failed, lines = lines }
for _, line in lines do
	print(line)
end
print(if report.pass then "MIGRATION FIXTURE TEST: PASS" else "MIGRATION FIXTURE TEST: FAIL")

return report
