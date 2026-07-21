--!strict
-- migration_fixture_test (MRNG-050/051, kullanıcı kuralı 2 — ZORUNLU 5 senaryo). Studio Command
-- Bar / test script (D4), Server veya Edit datamodel (ServerScriptService.Server.Services
-- erişimi gerekir; Client datamodel'de ÇALIŞMAZ).
--
-- Kapsam: Migrations.migrate() gerçek v1->v2 (pity+receipts) adımını şu 5 zorunlu senaryoda
-- doğrular: (1) gerçekçi v1 fixture -> v2, (2) eksik/bozuk opsiyonel alanlar, (3) zaten v2 olan
-- profil (no-op), (4) migration'ın ikinci kez çalıştırılması (idempotency), (5) mevcut inventory/
-- shards/progression/collection/daily verisinin AYNEN korunması.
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

-- SENARYO 1: Gerçekçi v1 fixture -> v2.
local function scenario1()
	local data = realisticV1Fixture()
	local migrated = Migrations.migrate(data)
	checkFail(migrated.schemaVersion == 2, "S1: schemaVersion 2'ye yükseldi")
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
		checkFail(migrated.schemaVersion == 2, "S2: schemaVersion 2'ye yükseldi")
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

-- SENARYO 3: Zaten v2 olan profil -> migrate() NO-OP (hiçbir alan değişmemeli).
local function scenario3()
	local alreadyV2 = Migrations.getDefaultProfile()
	alreadyV2.shards = 999
	alreadyV2.pity = { rollsSinceRare = 12 }
	alreadyV2.receipts = { PURCHASE_ABC = { grantedAt = 1700000500 } }
	local snapshot = table.clone(alreadyV2)
	local migrated = Migrations.migrate(alreadyV2)
	checkFail(migrated.schemaVersion == 2, "S3: zaten v2 profil v2'de kaldı")
	checkFail(deepEqual(migrated, snapshot), "S3: zaten v2 profilde HİÇBİR alan değişmedi (no-op)")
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
		checkFail(secondPass.schemaVersion == 2, "S4: ikinci çağrı sonrası schemaVersion hâlâ 2")
		checkFail(deepEqual(secondPass, firstSnapshot), "S4: ikinci çağrı sonrası veri BİRİNCİ çağrıyla birebir aynı")
	end
end

-- SENARYO 5: Mevcut inventory/shards/progression/collection/daily verisi migration SONRASI
-- AYNEN korunur (varsayılana EZİLMEZ) — senaryo 1'in fixture'ı üzerinden alan-alan doğrulama.
local function scenario5()
	local original = realisticV1Fixture()
	local migrated = Migrations.migrate(realisticV1Fixture())
	checkFail(deepEqual(migrated.inventory, original.inventory), "S5: inventory korundu")
	checkFail(migrated.shards == original.shards, "S5: shards korundu")
	checkFail(deepEqual(migrated.progression, original.progression), "S5: progression korundu")
	checkFail(deepEqual(migrated.collectionDiscovered, original.collectionDiscovered), "S5: collectionDiscovered korundu")
	checkFail(deepEqual(migrated.daily, original.daily), "S5: daily korundu")
	checkFail(deepEqual(migrated.equipped, original.equipped), "S5: equipped korundu")
end

scenario1()
scenario2()
scenario3()
scenario4()
scenario5()

local report = { pass = not failed, lines = lines }
for _, line in lines do
	print(line)
end
print(if report.pass then "MIGRATION FIXTURE TEST: PASS" else "MIGRATION FIXTURE TEST: FAIL")

return report
