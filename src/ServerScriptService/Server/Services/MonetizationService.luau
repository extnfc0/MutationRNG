--!strict
-- MonetizationService: ProcessReceipt idempotency + ürün tablosu altyapısı (MRNG-051, ADR-011,
-- T-10). Server-only. GERÇEK Developer Product/GamePass OLUŞTURULMADI (ADR-011 korunan kural,
-- MonetizationConfig'te tüm productId alanları nil) — bu servis yalnız altyapı: gerçek
-- MarketplaceService.ProcessReceipt callback'i bağlanır (boş eşleşen ürün tablosuyla zararsızdır,
-- hiçbir gerçek satın alma bir kayıtla eşleşemez), idempotency çekirdeği (grantOnce) ayrı,
-- MarketplaceService'ten TAMAMEN bağımsız test edilebilir bir fonksiyon olarak dışarı açılır.
--
-- T-10 kontratı (04_SECURITY_THREAT_MODEL.md): receipts[purchaseId] idempotency; grant→kaydet→
-- PurchaseGranted sırası (kayıt profile'a YAZILMADAN PurchaseGranted DÖNÜLMEZ); profil hazır
-- değilse/kayıt başarısızsa NotProcessedYet (Roblox otomatik tekrar dener).

local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonetizationConfig = require(ReplicatedStorage.Shared.MonetizationConfig)
local Types = require(ReplicatedStorage.Shared.Types)
local DataService = require(script.Parent.DataService)
local AnalyticsService = require(script.Parent.AnalyticsService)

type PlayerProfileData = Types.PlayerProfileData
type ProductEntry = MonetizationConfig.ProductEntry

local MonetizationService = {}

-- Eski receipt kayıtlarını buda (MRNG-051 kural 5). grantOnce içinden, YENİ receipt kaydından
-- ÖNCE çağrılır — ayrı zamanlanmış görev YOK (D3: aşırı soyutlama yasak); her satın alma anı
-- doğal bir budama fırsatıdır, satın alma sıklığı düşükken de profil sınırsız BÜYÜMEZ çünkü
-- büyüme zaten satın alma sıklığıyla orantılıdır.
local function pruneOldReceipts(data: PlayerProfileData)
	local cutoff = os.time() - MonetizationConfig.RECEIPT_RETENTION_SECONDS
	for purchaseId, record in data.receipts do
		if record.grantedAt < cutoff then
			data.receipts[purchaseId] = nil
		end
	end
end

-- SHARDS DIŞINDAKİ grantType'lar (kalıcı gamepass bonusları) BİLEREK uygulanmıyor — ADR-011'in
-- çok-kaynaklı Luck stack contract'ı (Base/Progression/Permanent Gamepass/Temporary Boost/
-- Premium Pass/Event Luck sırası) ayrı bir tasarım kararı gerektirir, MRNG-051 kapsamı DEĞİLDİR.
-- Sessizce yok saymak yerine AÇIKÇA hata verir — ödeyen bir oyuncunun grant'ı asla sessizce
-- kaybolmaz (D7 disiplini); bu durum NotProcessedYet'e düşer, receipt KAYDEDİLMEZ, Roblox tekrar
-- dener (gelecekte bu grantType implemente edildiğinde otomatik çözülür).
local function applyGrant(data: PlayerProfileData, entry: ProductEntry)
	if entry.grantType == "SHARDS" then
		local amount = entry.amount
		assert(amount ~= nil, `MonetizationService: SHARDS grantType'ında amount eksik ({entry.internalId})`)
		data.shards += amount
		return
	end
	error(`MonetizationService: grantType '{entry.grantType}' henüz implemente edilmedi (ADR-011 Luck stack contract'ı bekleniyor) — {entry.internalId}`)
end

-- Idempotency çekirdeği: MarketplaceService'ten BAĞIMSIZ, doğrudan test edilebilir (T-10 stub
-- testi). Aynı purchaseId ile art arda çağrılırsa grantFn YALNIZ İLK çağrıda çalışır; sonraki
-- çağrılar receipts tablosundaki kaydı görüp grantFn'i TEKRAR ÇALIŞTIRMADAN "ALREADY_GRANTED"
-- döner (T-10: çift receipt tek grant). D3: tüm profil mutasyonu DataService.enqueue üzerinden
-- (queue senkron işlendiğinden bu fonksiyon geri dönmeden tamamlanır — bkz. DataService.enqueue).
function MonetizationService.grantOnce(player: Player, purchaseId: string, entry: ProductEntry): (boolean, string)
	if DataService.isReadOnly(player) or not DataService.hasResolvedSession(player) then
		return false, "NOT_READY"
	end

	local preCheck = DataService.getData(player)
	if preCheck == nil then
		return false, "NOT_READY"
	end
	if preCheck.receipts[purchaseId] ~= nil then
		return true, "ALREADY_GRANTED"
	end

	local grantApplied = false
	local grantErr: string? = nil
	DataService.enqueue(player, function()
		local data = DataService.getData(player)
		if data == nil then
			return
		end
		-- Kuyruk içinde İKİNCİ kez kontrol (D3: aynı purchaseId için eşzamanlı iki ProcessReceipt
		-- çağrısı olsa bile — receipts kaydı queue'ya girene kadar yarış penceresi burada kapanır).
		if data.receipts[purchaseId] ~= nil then
			return
		end
		local ok, err = pcall(applyGrant, data, entry)
		if not ok then
			grantErr = tostring(err)
			return
		end
		pruneOldReceipts(data)
		data.receipts[purchaseId] = { grantedAt = os.time() }
		grantApplied = true
	end)

	if grantErr ~= nil then
		AnalyticsService.logErrorBoundary(player, "MonetizationService", "GRANT_APPLY_FAILED")
		return false, "GRANT_ERROR"
	end

	if not grantApplied then
		-- enqueue reddedildi (oturum read-only'ye düştü) VEYA kuyruk içi ikinci kontrol zaten
		-- kayıtlı buldu (nadir yarış) — ikinci durumda GERÇEKTE granted'dır, ama grantApplied
		-- burada false kalır; postCheck ile ayırt edilir.
		local postCheck = DataService.getData(player)
		if postCheck ~= nil and postCheck.receipts[purchaseId] ~= nil then
			return true, "ALREADY_GRANTED"
		end
		return false, "NOT_READY"
	end

	return true, "GRANTED"
end

-- Gerçek MarketplaceService callback'i. MonetizationConfig.Products içinde şu an TÜM
-- productId'ler nil olduğundan bu eşleşme PRATİKTE HİÇ TUTMAZ (ürün yok) — güvenli varsayılan:
-- bilinmeyen ProductId için NotProcessedYet (Roblox tekrar dener; sonsuz retry riski YOK çünkü
-- gerçekte bu productId'yle satın alma da yok).
function MonetizationService.ProcessReceipt(receiptInfo: any): Enum.ProductPurchaseDecision
	local player = game:GetService("Players"):GetPlayerByUserId(receiptInfo.PlayerId)
	if player == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local entry: ProductEntry? = nil
	for _, candidate in MonetizationConfig.Products do
		if candidate.productId == receiptInfo.ProductId then
			entry = candidate
			break
		end
	end
	if entry == nil then
		warn(`MonetizationService: bilinmeyen ProductId ({receiptInfo.ProductId}) — MonetizationConfig'te kayıtlı değil`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local granted, reason = MonetizationService.grantOnce(player, receiptInfo.PurchaseId, entry)
	if not granted then
		if reason == "GRANT_ERROR" then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.init()
	MarketplaceService.ProcessReceipt = MonetizationService.ProcessReceipt
end

function MonetizationService.start()
	-- Ek başlatma adımı yok; callback init()'te bağlanır.
end

-- Yalnızca Studio testleri için: grantOnce'ı gerçek MarketplaceService'e dokunmadan çağırır.
function MonetizationService._debugGrantOnce(player: Player, purchaseId: string, entry: ProductEntry): (boolean, string)
	if not RunService:IsStudio() then
		error("MonetizationService._debugGrantOnce: yalnızca Studio içinde kullanılabilir")
	end
	return MonetizationService.grantOnce(player, purchaseId, entry)
end

return MonetizationService
