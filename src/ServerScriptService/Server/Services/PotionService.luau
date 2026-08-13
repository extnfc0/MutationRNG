--!strict
-- PotionService: potion envanterine idempotent grant (MRNG-085, 19_0_7_SCHEMA_V3_SPEC.md).
-- Server-only, plain module — kendi RemoteEvent'i yok (DailyService gibi başka bir servis
-- tarafından doğrudan require edilir, LuckMath emsali; init()/start() GEREKMEZ, Main.server.luau
-- init/start listesine EKLENMEZ).
--
-- Idempotency deseni MonetizationService.grantOnce'ın BİREBİR aynısı (check-before / enqueue
-- içinde check-inside / check-after fallback) — ama data.receipts[purchaseId] yerine
-- data.potionGrantLog[grantKey] hedeflenir (Types.luau: receipts'ten TAMAMEN AYRI namespace,
-- ProcessReceipt bu alana ASLA dokunmaz). Grant edilen şey de MonetizationService.applyGrant
-- gibi ayrı bir fonksiyona ÇIKARILMADI — burada tek işlem (inventory sayaç artışı) yeterince
-- basit ve hata veremez (D3: aşırı soyutlama yasak), bu yüzden MonetizationService'teki
-- GRANT_ERROR dalı burada YOK.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PotionConfig = require(ReplicatedStorage.Shared.PotionConfig)
local DataService = require(script.Parent.DataService)

local PotionService = {}

-- quantity POZİTİF TAMSAYI olmalı (ADR-005 emsali: float/negatif/sıfır YASAK). math.floor
-- kontrolü float'ı da elediği için == kontrolü yeterli (NaN da bu karşılaştırmada false döner,
-- bilinçli ek koruma gerekmez). Üst sınır (luau-reviewer bulgusu, MRNG-085): math.huge de
-- n==math.floor(n)'i geçer, üst sınır olmadan DataStore'a serileştirilemeyen bir sayı
-- potionInventory'e yazılabilirdi (bugün ulaşılamaz — tek çağıranlar sabit 1 kullanır — ama
-- fonksiyonun kendi sözleşmesi "gelecekteki hiçbir çağıran envanteri bozamaz" diyor).
local MAX_GRANT_QUANTITY = 1000
local function isPositiveInteger(n: number): boolean
	return n > 0 and n <= MAX_GRANT_QUANTITY and n == math.floor(n)
end

-- Server-internal API — RemoteEvent handler'ından DOĞRUDAN çağrılmaz (bu yüzden Validators.luau
-- şeması GEREKMEZ), yalnız DailyService gibi başka server servisleri çağırır. grantKey kaynağa
-- göre değişen bir string'dir (ör. "daily:{utcDay}") — aynı grantKey ile art arda çağrılırsa
-- envanter YALNIZ İLK çağrıda artar.
function PotionService.grant(player: Player, potionType: string, quantity: number, grantKey: string): (boolean, string)
	if not PotionConfig.isValidPotionType(potionType) then
		return false, "INVALID_POTION_TYPE"
	end
	if typeof(quantity) ~= "number" or not isPositiveInteger(quantity) then
		return false, "INVALID_QUANTITY"
	end

	if DataService.isReadOnly(player) or not DataService.hasResolvedSession(player) then
		return false, "NOT_READY"
	end

	local preCheck = DataService.getData(player)
	if preCheck == nil then
		return false, "NOT_READY"
	end
	if preCheck.potionGrantLog[grantKey] ~= nil then
		return true, "ALREADY_GRANTED"
	end

	local grantApplied = false
	DataService.enqueue(player, function()
		local data = DataService.getData(player)
		if data == nil then
			return
		end
		-- Kuyruk içinde İKİNCİ kez kontrol (D3: aynı grantKey için eşzamanlı iki grant() çağrısı
		-- olsa bile — potionGrantLog kaydı queue'ya girene kadar yarış penceresi burada kapanır).
		if data.potionGrantLog[grantKey] ~= nil then
			return
		end
		data.potionInventory[potionType] = (data.potionInventory[potionType] or 0) + quantity
		data.potionGrantLog[grantKey] = { grantedAt = os.time() }
		grantApplied = true
	end)

	if not grantApplied then
		-- enqueue reddedildi (oturum read-only'ye düştü) VEYA kuyruk içi ikinci kontrol zaten
		-- kayıtlı buldu (nadir yarış) — ikinci durumda GERÇEKTE granted'dır, postCheck ile ayırt edilir.
		local postCheck = DataService.getData(player)
		if postCheck ~= nil and postCheck.potionGrantLog[grantKey] ~= nil then
			return true, "ALREADY_GRANTED"
		end
		return false, "NOT_READY"
	end

	return true, "GRANTED"
end

return PotionService
