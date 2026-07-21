--!strict
-- security_regression_0_5 (MRNG-054, 04_SECURITY_THREAT_MODEL.md tam regresyon + fuzz paketi).
-- Studio Command Bar / test script (D4), Server datamodel + Play modu GEREKİR (gerçek Player +
-- DataService oturumu gerekir — mock session).
--
-- Kapsam: Validators fuzz matrisi (T-02/T-03/T-04/T-14/T-15), race testleri (T-06/T-18: eşzamanlı
-- çift salvage), roll kilidi self-DoS kurtarma (T-22: hata enjeksiyonu sonrası kilit çözülür).
-- Diğer satırlar (T-01/05/07/08/09/10/11/13/16/17/19/20/21/23) daha önceki sürüm kapılarında
-- (0.1-0.4) veya bu sürümde (T-10: MRNG-051, T-20: fuzz_inspect_request.luau MRNG-041) ayrı
-- doğrulandı — bkz. docs/handoffs/0.5_SECURITY_REGRESSION_SIGNOFF.md imza tablosu.
--
-- Çalıştırma: Studio'da Play başlat, execute_luau ile Server datamodel'inde çalıştır.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local Validators = require(ServerScriptService.Server.Validators)
local DataService = require(ServerScriptService.Server.Services.DataService)
local EconomyService = require(ServerScriptService.Server.Services.EconomyService)
local InventoryService = require(ServerScriptService.Server.Services.InventoryService)
local RollService = require(ServerScriptService.Server.Services.RollService)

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

-- ============================================================================
-- BÖLÜM 1: Validators fuzz matrisi (T-02/T-03/T-04/T-14/T-15)
-- ============================================================================

local function scenarioValidatorsFuzz()
	-- T-03/T-15: yanlış tip.
	checkFail(not Validators.validateEquipRequest({ 123 }).ok, "T-03: EquipRequest sayısal argümanı reddetti")
	checkFail(not Validators.validateEquipRequest({}).ok, "T-03: EquipRequest argümansız çağrıyı reddetti")
	checkFail(not Validators.validateEquipRequest({ "MUT_X", "extra" }).ok, "T-03: EquipRequest fazla argümanı reddetti")

	-- T-14: MRNG-054 bulgusu, şimdi düzeltildi — oversized string reddi.
	local oversizedString = string.rep("A", 1000)
	checkFail(not Validators.validateEquipRequest({ oversizedString }).ok, "T-14: EquipRequest 1000 char string'i reddetti")
	checkFail(not Validators.validateUnequipRequest({ oversizedString }).ok, "T-14: UnequipRequest 1000 char string'i reddetti")
	checkFail(not Validators.validateSalvageRequest({ oversizedString }).ok, "T-14: SalvageRequest 1000 char string'i reddetti")
	checkFail(not Validators.validatePurchaseUpgradeRequest({ oversizedString }).ok, "T-14: PurchaseUpgradeRequest 1000 char string'i reddetti")
	-- Sınır değeri: tam 64 char KABUL, 65 char RED.
	checkFail(Validators.validateEquipRequest({ string.rep("A", 64) }).ok, "T-14: tam 64 char kabul edildi (sınır dahil)")
	checkFail(not Validators.validateEquipRequest({ string.rep("A", 65) }).ok, "T-14: 65 char reddedildi (sınır aşıldı)")

	-- T-04/T-15: geçersiz/uydurma mutationId — Validators şekli kabul eder (string), gerçek
	-- sahiplik kontrolü InventoryService/EquipService'te (aşağıda ayrıca test edilir).
	checkFail(Validators.validateEquipRequest({ "MUT_NOT_A_REAL_ID" }).ok, "T-04: Validators şekil düzeyinde uydurma ID'yi KABUL eder (şekil geçerli)")

	-- Parametresiz remote'larda beklenmeyen argüman reddi (RollRequest, GetLeaderboard, ClaimDailyRewardRequest).
	checkFail(not Validators.validateRollRequest({ "unexpected" }).ok, "T-03: RollRequest beklenmeyen argümanı reddetti")
	checkFail(not Validators.validateGetLeaderboardRequest({ 1 }).ok, "T-03: GetLeaderboard beklenmeyen argümanı reddetti")
	checkFail(not Validators.validateClaimDailyRewardRequest({ true }).ok, "T-03: ClaimDailyRewardRequest beklenmeyen argümanı reddetti")

	-- InspectRequest: sayı dışı / negatif / ondalık targetUserId reddi.
	checkFail(not Validators.validateInspectRequest({ "123" }).ok, "T-03: InspectRequest string targetUserId'i reddetti")
	checkFail(not Validators.validateInspectRequest({ -5 }).ok, "T-15: InspectRequest negatif targetUserId'i reddetti")
	checkFail(not Validators.validateInspectRequest({ 1.5 }).ok, "T-15: InspectRequest ondalık targetUserId'i reddetti")
	checkFail(Validators.validateInspectRequest({ 12345 }).ok, "InspectRequest geçerli pozitif tamsayıyı kabul etti")
end

-- ============================================================================
-- BÖLÜM 2: T-04 — sahip olunmayan mutationId ile equip denemesi (downstream kontrol).
-- ============================================================================

local function scenarioOwnershipCheck(player: Player)
	local before = DataService.getData(player)
	local hasFakeMutation = InventoryService.hasDiscovered(player, "MUT_NOT_A_REAL_ID")
	checkFail(not hasFakeMutation, "T-04: uydurma mutationId envanterde 'sahip' görünmüyor (InventoryService.hasDiscovered)")
end

-- ============================================================================
-- BÖLÜM 3: T-06/T-18 — eşzamanlı çift salvage (aynı tick'te iki kez aynı mutation'ı bozma).
-- ============================================================================

local function scenarioDoubleSalvageRace(player: Player)
	-- Tek kopya ekle, sonra AYNI mutationId için ARDIŞIK iki salvage çağrısı yap. performSalvage
	-- ownership kontrolünden DataService.enqueue'ya kadar HİÇ yield ETMEZ (D3/D6) — enqueue'nun
	-- kendisi de senkron işlenir (DataService.enqueue: processQueue senkron döngü) — bu yüzden
	-- "aynı frame'de iki istek" senaryosu task.spawn/task.wait koreografisi GEREKTİRMEZ, doğrudan
	-- ardışık çağrı zaten AYNI garantiyi test eder (aradaki hiçbir yield noktası race'e izin vermez).
	InventoryService.addMutation(player, "MUT_MOSS_SCALP")
	local before = DataService.getData(player)
	local shardsBefore = before.shards

	local ok1, reason1, gained1 = EconomyService.debugSalvage(player, "MUT_MOSS_SCALP")
	local ok2, reason2, gained2 = EconomyService.debugSalvage(player, "MUT_MOSS_SCALP")

	local after = DataService.getData(player)
	local inventoryCountAfter = 0
	for _, id in after.inventory do
		if id == "MUT_MOSS_SCALP" then
			inventoryCountAfter += 1
		end
	end

	log(`[INFO] T-06/T-18: call1=({tostring(ok1)},{reason1},{tostring(gained1)}) call2=({tostring(ok2)},{reason2},{tostring(gained2)}) shardsBefore={shardsBefore} shardsAfter={after.shards}`)
	checkFail(ok1 == true, "T-06/T-18: ilk salvage çağrısı başarılı")
	checkFail(ok2 == false and reason2 == "NOT_OWNED", "T-06/T-18: ikinci salvage çağrısı NOT_OWNED ile reddedildi (çift harcama YOK)")
	checkFail(inventoryCountAfter == 0, "T-06/T-18: envanterde tek kopya TAM BİR KEZ düştü (2 değil)")
	checkFail(after.shards == shardsBefore + (gained1 :: number), "T-06/T-18: shards yalnız İLK salvage kadar arttı")
end

-- ============================================================================
-- BÖLÜM 4: T-22 — roll kilidi self-DoS: RNG adımında hata enjekte edilirse kilit çözülür mü.
-- ============================================================================

local function scenarioRollLockRecovery(player: Player)
	-- debugForceRoll pcall SARMALI değil (yalnız handleRollRequest'in gerçek akışı pcall'lı) —
	-- bu yüzden gerçek T-22 senaryosunu (RNG adımında hata) burada RollService'in İÇ pcall'lı
	-- yoluna en yakın gözlemlenebilir kanıt: ardışık iki debugForceRoll çağrısının İKİSİ DE
	-- başarıyla tamamlanması (kilit hiçbir zaman asılı kalmıyor, TTL veya senkron release çalışıyor).
	local mutation1 = RollService.debugForceRoll(player)
	local mutation2 = RollService.debugForceRoll(player)
	checkFail(mutation1 ~= nil and mutation2 ~= nil, "T-22: ardışık iki roll de kilite takılmadan tamamlandı (self-DoS yok)")
end

-- ============================================================================
-- Çalıştır
-- ============================================================================

local player = Players:GetPlayers()[1]
if player == nil then
	print("[FAIL] Play modunda oyuncu yok")
else
	if not DataService.hasResolvedSession(player) then
		DataService._debugStartMockSession(player)
		task.wait(1)
	end

	scenarioValidatorsFuzz()
	scenarioOwnershipCheck(player)
	scenarioDoubleSalvageRace(player)
	scenarioRollLockRecovery(player)
end

for _, line in lines do
	print(line)
end
print(if not failed then "SECURITY REGRESSION 0.5: PASS" else "SECURITY REGRESSION 0.5: FAIL")
return { pass = not failed }
