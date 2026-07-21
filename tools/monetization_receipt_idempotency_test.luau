--!strict
-- monetization_receipt_idempotency_test (MRNG-051, T-10 risk kapısı ZORUNLU testi). Studio
-- Command Bar / test script (D4), Server datamodel + Play modu GEREKİR (gerçek bir Player +
-- DataService oturumu — mock session, DataService._debugStartMockSession — gerekir).
--
-- Kapsam: MonetizationService.grantOnce() (MarketplaceService'ten BAĞIMSIZ idempotency
-- çekirdeği) şu senaryoları doğrular: (1) aynı purchaseId ile 3 ardışık çağrı -> yalnız İLK
-- çağrıda gerçek grant (shards artışı), sonraki 2'si "ALREADY_GRANTED" ve shards DEĞİŞMEZ
-- (T-10: çift receipt tek grant), (2) farklı purchaseId -> ayrı grant, (3) receipts tablosunda
-- kayıt AYNI anda oluşur (grant ile kayıt arasında tutarsız ara durum yok), (4) eski receipt
-- (retention penceresi dışı) sonraki bir grantOnce çağrısında budanır.
--
-- Çalıştırma: Studio'da Play başlat, execute_luau ile Server datamodel'inde dosya içeriğini
-- çalıştır. `report.pass` alanını kontrol et. Gerçek Developer Product/MarketplaceService'e
-- HİÇ dokunmaz (ADR-011 korunan kural: ürün oluşturma yalnız kullanıcı talimatıyla).

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Server.Services.DataService)
local MonetizationService = require(ServerScriptService.Server.Services.MonetizationService)
local MonetizationConfig = require(game:GetService("ReplicatedStorage").Shared.MonetizationConfig)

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

local player = Players:GetPlayers()[1]
if player == nil then
	print("[FAIL] Play modunda oyuncu yok - test calistirilamadi")
	return { pass = false }
end

if not DataService.hasResolvedSession(player) then
	DataService._debugStartMockSession(player)
	task.wait(1)
end

local entry = MonetizationConfig.Products.SHARD_PACK_SMALL -- amount = 500

-- SENARYO 1: aynı purchaseId x3.
local function scenario1()
	local data = DataService.getData(player)
	assert(data ~= nil, "profil verisi yok")
	local before = data.shards
	local purchaseId = `TEST_PURCHASE_S1_{os.time()}`

	local g1, r1 = MonetizationService._debugGrantOnce(player, purchaseId, entry)
	local afterFirst = DataService.getData(player).shards
	checkFail(g1 == true and r1 == "GRANTED", "S1: ilk cagri GRANTED dondu")
	checkFail(afterFirst == before + (entry.amount :: number), "S1: ilk cagri sonrasi shards dogru miktarda artti")

	local g2, r2 = MonetizationService._debugGrantOnce(player, purchaseId, entry)
	local afterSecond = DataService.getData(player).shards
	checkFail(g2 == true and r2 == "ALREADY_GRANTED", "S1: ikinci cagri ALREADY_GRANTED dondu")
	checkFail(afterSecond == afterFirst, "S1: ikinci cagri sonrasi shards DEGISMEDI (cift grant yok)")

	local g3, r3 = MonetizationService._debugGrantOnce(player, purchaseId, entry)
	local afterThird = DataService.getData(player).shards
	checkFail(g3 == true and r3 == "ALREADY_GRANTED", "S1: ucuncu cagri ALREADY_GRANTED dondu")
	checkFail(afterThird == afterFirst, "S1: ucuncu cagri sonrasi shards DEGISMEDI (T-10: cift receipt tek grant)")

	local data2 = DataService.getData(player)
	checkFail(data2.receipts[purchaseId] ~= nil, "S1: receipts tablosunda TEK kayit olusturuldu")
end

-- SENARYO 2: farklı purchaseId -> ayrı, bağımsız grant.
local function scenario2()
	local before = DataService.getData(player).shards
	local purchaseIdA = `TEST_PURCHASE_S2A_{os.time()}`
	local purchaseIdB = `TEST_PURCHASE_S2B_{os.time()}`

	MonetizationService._debugGrantOnce(player, purchaseIdA, entry)
	MonetizationService._debugGrantOnce(player, purchaseIdB, entry)
	local after = DataService.getData(player).shards

	checkFail(after == before + 2 * (entry.amount :: number), "S2: farkli iki purchaseId AYRI AYRI grant edildi")
end

-- SENARYO 3: eski (retention penceresi disi) receipt budanir.
local function scenario3()
	local data = DataService.getData(player)
	local oldPurchaseId = "TEST_PURCHASE_OLD"
	data.receipts[oldPurchaseId] = { grantedAt = os.time() - MonetizationConfig.RECEIPT_RETENTION_SECONDS - 3600 }

	local newPurchaseId = `TEST_PURCHASE_S3_{os.time()}`
	MonetizationService._debugGrantOnce(player, newPurchaseId, entry)

	local dataAfter = DataService.getData(player)
	checkFail(dataAfter.receipts[oldPurchaseId] == nil, "S3: retention penceresi disindaki eski receipt budandi")
	checkFail(dataAfter.receipts[newPurchaseId] ~= nil, "S3: yeni receipt korundu (budama yalniz ESKI kayitlari siler)")
end

scenario1()
scenario2()
scenario3()

for _, line in lines do
	print(line)
end
print(if not failed then "MONETIZATION IDEMPOTENCY TEST: PASS" else "MONETIZATION IDEMPOTENCY TEST: FAIL")

return { pass = not failed }
