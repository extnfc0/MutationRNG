--!strict
-- validate_catalog (MRNG-010). Studio Command Bar / test script (D4). MutationCatalog zaten
-- yükleme sırasında fail-fast doğrulama yapar (duplicate ID, rarity/slot, weight, hook ID);
-- bu araç EK olarak yükleme-sonrası denetimleri (taşma, katman toplamları) raporlar ve
-- insan-okur bir özet basar. Salt okuma; hiçbir veriyi değiştirmez.
--
-- Çalıştırma (Studio Command Bar, Edit datamodel):
--   local report = require(game.ReplicatedStorage.Shared.Parent) -- (örnek değil)
--   loadstring(readfile("tools/validate_catalog.luau"))() -- veya dosya içeriğini yapıştır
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
local report = table.concat(lines, "\n")
print(report)
return { pass = not failed, report = report }
