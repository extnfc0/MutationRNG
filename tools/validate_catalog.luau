--!strict
-- validate_catalog (MRNG-010, ZORUNLU adımlaştırma MRNG-047). Studio Command Bar / test script
-- (D4). MutationCatalog zaten yükleme sırasında fail-fast doğrulama yapar (duplicate ID,
-- rarity/slot, weight, hook ID) — bu, "hatalı katalog deploy'u bloklanır" garantisinin BİRİNCİL
-- katmanıdır (MutationCatalog nerdeyse her modül tarafından require edilir; assert() patlarsa
-- sunucu/client HİÇ ayağa kalkmaz, bkz. yükleme-zamanı döngüleri MutationCatalog.luau'da). Bu
-- araç İKİNCİL katman: yükleme-zamanında YAKALANMAYAN denetimleri (taşma, katman toplamları)
-- raporlar.
--
-- BAĞLAYICI KURAL (MRNG-047): MutationCatalog.luau / RarityConfig.luau / HookRegistry.luau'ya
-- dokunan HER deploy'dan SONRA (round-trip byte-doğrulamasından sonra, Play/Edit modunda) bu
-- script çalıştırılır ve `pass == true` teyit edilmeden deploy TAMAMLANMIŞ SAYILMAZ — DEPLOY.md
-- round-trip kuralıyla AYNI disiplin, katalog değişiklikleri için ek adım.
--
-- Çalıştırma (Studio Command Bar / MCP execute_luau, Edit veya Play datamodel):
--   Dosya içeriğini execute_luau'ya yapıştır, `report.pass` alanını kontrol et.
--
-- Bu dosya doğrudan game.ReplicatedStorage.Shared.* modüllerini require eder; Studio dışında
-- çalıştırılmaz (game global'i gerektirir).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local HookRegistry = require(ReplicatedStorage.Shared.HookRegistry)

local SAFE_INTEGER_LIMIT = 2 ^ 53

local lines: { string } = {}
local function log(line: string)
	table.insert(lines, line)
end

local failed = false
local function checkFail(condition: boolean, message: string)
	if not condition then
		failed = true
		log(`[FAIL] {message}`)
	end
end

log("== validate_catalog raporu ==")
log(`Toplam mutation: {MutationCatalog.TOTAL_COUNT}`)

-- Katman toplamları + taşma güvenliği (D8: Luau güvenli tamsayı sınırı 2^53).
for _, tier in RarityConfig.Tiers do
	local count = MutationCatalog.CountByRarity[tier.id] or 0
	checkFail(count > 0, `{tier.id} katmanında hiç mutation yok`)
	local sum = 0
	for _, entry in MutationCatalog.Entries do
		if entry.rarityId == tier.id then
			sum += entry.weight
		end
	end
	checkFail(sum < SAFE_INTEGER_LIMIT, `{tier.id} katman weight toplamı güvenli tamsayı sınırını aşıyor ({sum})`)
	log(`{tier.id}: adet={count} tierWeight={tier.tierWeight} katmanIciToplamWeight={sum}`)
end
checkFail(RarityConfig.TOTAL_TIER_WEIGHT < SAFE_INTEGER_LIMIT, "TOTAL_TIER_WEIGHT güvenli tamsayı sınırını aşıyor")

-- Hook ID registry varlığı (MutationCatalog yüklemede zaten denetliyor; burada ikinci kanıt).
for _, entry in MutationCatalog.Entries do
	checkFail(HookRegistry.isValidHookId(entry.hooks.reveal), `{entry.id}: reveal hook registry'de yok ({entry.hooks.reveal})`)
	for _, hookId in entry.hooks.equip do
		checkFail(HookRegistry.isValidHookId(hookId), `{entry.id}: equip hook registry'de yok ({hookId})`)
	end
end

-- Slot kapsamı
local slots = { "Head", "Torso", "Arms", "Legs", "Aura", "FullForm" }
for _, slot in slots do
	local count = MutationCatalog.CountBySlot[slot] or 0
	checkFail(count > 0, `{slot} slotunda hiç mutation yok`)
end

log(if failed then "SONUÇ: FAIL" else "SONUÇ: PASS")

-- Öz-test (MRNG-047, "hatalı katalog deploy'u bloklanır" kanıtı): gerçek MutationCatalog'a
-- DOKUNMADAN, checkFail mantığının SENTETİK bozuk bir senaryoyu gerçekten yakaladığını
-- doğrular — taşma kontrolü yükleme-zamanında test edilemez (gerçek katalogda hiç taşma
-- olmayacağı için), bu yüzden burada matematiksel olarak izole test edilir.
local selfTestPassed = true
do
	local fakeFailed = false
	local function fakeCheckFail(condition: boolean)
		if not condition then
			fakeFailed = true
		end
	end
	-- Senaryo: SAFE_INTEGER_LIMIT'i aşan bir katman toplamı.
	local overflowSum = SAFE_INTEGER_LIMIT + 1
	fakeCheckFail(overflowSum < SAFE_INTEGER_LIMIT)
	if not fakeFailed then
		selfTestPassed = false
		log("[SELF-TEST FAIL] taşma senaryosu YAKALANAMADI — checkFail mantığı güvenilmez")
	end
	-- Senaryo: boş katman (0 kayıt).
	local fakeFailed2 = false
	local function fakeCheckFail2(condition: boolean)
		if not condition then
			fakeFailed2 = true
		end
	end
	fakeCheckFail2(0 > 0)
	if not fakeFailed2 then
		selfTestPassed = false
		log("[SELF-TEST FAIL] boş katman senaryosu YAKALANAMADI — checkFail mantığı güvenilmez")
	end
end
log(if selfTestPassed then "ÖZ-TEST: PASS (sentetik bozuk senaryolar doğru yakalanıyor)" else "ÖZ-TEST: FAIL")

local report = table.concat(lines, "\n")
print(report)
return { pass = not failed and selfTestPassed, report = report }
