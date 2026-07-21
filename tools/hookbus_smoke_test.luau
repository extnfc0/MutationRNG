--!strict
-- hookbus_smoke_test (MRNG-053, hook contract freeze — ZORUNLU 09_TEST_MASTER_PLAN §9 testi).
-- Studio Command Bar / test script (D4), Client datamodel + Play modu GEREKİR (HookBus client-
-- only'dir, StarterPlayerScripts altında).
--
-- Kapsam: HookRegistry.AllIds içindeki HER ID için (1) stub dinleyici HookBus.connect ile
-- bağlanır, (2) HookBus.fire ile tetiklenir, (3) stub'ın DOĞRU payload ile çağrıldığı doğrulanır,
-- (4) disconnect sonrası bir daha ÇAĞRILMADIĞI doğrulanır. Ayrıca geçersiz bir hook ID ile
-- fire/connect çağrısının hata fırlattığı (sessizce yutulmadığı) doğrulanır.
--
-- Çalıştırma: Studio'da Play başlat, execute_luau ile Client datamodel'inde dosya içeriğini
-- çalıştır. `report.pass` alanını kontrol et.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local HookRegistry = require(ReplicatedStorage.Shared.HookRegistry)
local player = Players.LocalPlayer
local HookBus = require(player.PlayerScripts.Client.HookBus)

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

-- SENARYO 1: HookRegistry.AllIds'teki HER ID gerçekten fire/connect ile çalışıyor mu.
local allIdsList: { string } = {}
for id in HookRegistry.AllIds do
	table.insert(allIdsList, id)
end
table.sort(allIdsList)
checkFail(#allIdsList > 0, "S1: HookRegistry.AllIds boş değil")

local receivedCount = 0
local lastPayload: any = nil
local disconnectFns: { () -> () } = {}

for _, id in allIdsList do
	local disconnect = HookBus.connect(id, function(payload)
		receivedCount += 1
		lastPayload = payload
	end)
	table.insert(disconnectFns, disconnect)
end

for _, id in allIdsList do
	receivedCount = 0
	lastPayload = nil
	local stubPayload = { _testId = id }
	HookBus.fire(id, stubPayload)
	checkFail(receivedCount == 1, `S1: '{id}' fire edildiğinde stub dinleyici TAM 1 kez çağrıldı`)
	checkFail(lastPayload == stubPayload, `S1: '{id}' payload dinleyiciye DEĞİŞTİRİLMEDEN ulaştı`)
end

-- SENARYO 2: disconnect sonrası dinleyici ARTIK çağrılmıyor.
for _, disconnect in disconnectFns do
	disconnect()
end
receivedCount = 0
HookBus.fire(allIdsList[1], {})
checkFail(receivedCount == 0, "S2: disconnect sonrası dinleyici çağrılmadı")

-- SENARYO 3: geçersiz hook ID ile fire/connect HATA FIRLATIR (sessizce yutulmaz, D7).
local fireOk = pcall(function()
	HookBus.fire("NOT_A_REAL_HOOK_ID", {})
end)
checkFail(not fireOk, "S3: geçersiz ID ile fire() hata fırlattı")

local connectOk = pcall(function()
	HookBus.connect("NOT_A_REAL_HOOK_ID", function() end)
end)
checkFail(not connectOk, "S3: geçersiz ID ile connect() hata fırlattı")

-- SENARYO 4: dinleyicisi olmayan geçerli bir ID'yi fire etmek HATA VERMEZ (sessizce no-op).
local noListenerOk = pcall(function()
	HookBus.fire(allIdsList[1], {})
end)
checkFail(noListenerOk, "S4: dinleyicisiz geçerli ID fire edilince hata fırlatmadı (no-op)")

-- SENARYO 5: katalogdaki her mutasyonun reveal/equip hook ID'leri sözlükte kayıtlı (validate_catalog
-- ile aynı denetim, bağımsız ikinci kanıt).
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
for _, entry in MutationCatalog.Entries do
	checkFail(HookRegistry.isValidHookId(entry.hooks.reveal), `S5: {entry.id} reveal hook sözlükte kayıtlı`)
	for _, hookId in entry.hooks.equip do
		checkFail(HookRegistry.isValidHookId(hookId), `S5: {entry.id} equip hook '{hookId}' sözlükte kayıtlı`)
	end
end

for _, line in lines do
	print(line)
end
print(if not failed then "HOOKBUS SMOKE TEST: PASS" else "HOOKBUS SMOKE TEST: FAIL")
print(`Toplam hook ID sayısı: {#allIdsList}, CONTRACT_VERSION={HookBus.CONTRACT_VERSION}`)

return { pass = not failed, totalHookIds = #allIdsList }
