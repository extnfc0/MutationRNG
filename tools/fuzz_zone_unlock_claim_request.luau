--!strict
-- fuzz_zone_unlock_claim_request (MRNG-081, T-25 04_SECURITY_THREAT_MODEL.md,
-- 20_0_7_SECURITY_AND_REMOTE_SPEC.md §4 fuzz matrisi). Studio Command Bar / MCP test script.
-- fuzz_inspect_request.luau ile AYNI iki-aşamalı desen: Aşama 1 SERVER'da Validators payload
-- şekli (Play gerektirmez), Aşama 2 CLIENT'ta gerçek remote round-trip (rate-limit/geçersiz-zone/
-- eşik-altı red). "Zaten-açık" ve "eşiği karşılama" senaryoları GERÇEK ~100 roll gerektirdiği
-- için bu fuzz script'inin kapsamı DIŞINDA — Play-mode manuel doğrulama akışında ayrıca test edilir.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local results = {}
local failCount = 0

local function check(name: string, condition: boolean)
	table.insert(results, `{if condition then "PASS" else "FAIL"} - {name}`)
	if not condition then
		failCount += 1
	end
end

if RunService:IsServer() then
	-- Aşama 1: Validators fuzz matrisi (payload ŞEKLİ, saf fonksiyon).
	local ServerScriptService = game:GetService("ServerScriptService")
	local Validators = require(ServerScriptService.Server.Validators)

	local malformedPayloads: { { any } } = {
		{},
		{ 123 },
		{ 1, 2 },
		{ true },
		{ nil },
		{ string.rep("x", 65) }, -- MAX_STRING_ARG_LENGTH=64 sınırının üzerinde
		{ math.huge },
	}
	for i, payload in malformedPayloads do
		local result = Validators.validateZoneUnlockClaimRequest(payload)
		check(`malformed payload #{i} reddedildi`, result.ok == false)
	end

	local validShape = Validators.validateZoneUnlockClaimRequest({ "ember_grove" })
	check("geçerli şekilli payload (string zoneId) kabul edildi", validShape.ok == true)

	local validButLongEdge = Validators.validateZoneUnlockClaimRequest({ string.rep("x", 64) })
	check("tam 64 karakter sınırda kabul edildi", validButLongEdge.ok == true)

	table.insert(
		results,
		"NOT: Aşama 2 (gerçek remote round-trip — geçersiz zone/eşik-altı/rate-limit) için bu script CLIENT datamodelinde tekrar çalıştırılmalı."
	)
else
	-- Aşama 2: gerçek remote üzerinden round-trip — T-25 mitigation doğrulaması.
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local requestEvent = remotes:WaitForChild("ZoneUnlockClaimRequest") :: RemoteEvent
	local resultEvent = remotes:WaitForChild("ZoneUnlockClaimResult") :: RemoteEvent

	-- Fire edip SONRAKİ ZoneUnlockClaimResult event'ini timeout ile bekleyen yardımcı — RemoteEvent
	-- request/response korelasyonu zoneId ile yapılır (aynı frame'de başka bir çağrı yoksa yeterli).
	local function claimAndWait(zoneId: string, timeoutSeconds: number): { success: boolean, reason: string, zoneId: string? }?
		local response = nil
		local conn: RBXScriptConnection
		conn = resultEvent.OnClientEvent:Connect(function(payload)
			response = payload
		end)
		requestEvent:FireServer(zoneId)
		local waited = 0
		while response == nil and waited < timeoutSeconds do
			task.wait(0.1)
			waited += 0.1
		end
		conn:Disconnect()
		return response
	end

	local invalidZoneResponse = claimAndWait("nonexistent_zone_xyz", 5)
	check("var-olmayan zoneId çağrısı yanıt döndü", invalidZoneResponse ~= nil)
	if invalidZoneResponse ~= nil then
		check(
			"var-olmayan zoneId reddedildi (INVALID_ZONE)",
			invalidZoneResponse.success == false and invalidZoneResponse.reason == "INVALID_ZONE"
		)
	end

	local defaultZoneResponse = claimAndWait("default", 5)
	check("'default' zoneId çağrısı yanıt döndü", defaultZoneResponse ~= nil)
	if defaultZoneResponse ~= nil then
		-- "default" EconomyConfig.ZONE_UNLOCK'ta hiç YOK (her zaman erişilebilir, unlock kaydı
		-- gerektirmez) — bu yüzden INVALID_ZONE bekleniyor, "zaten açık" DEĞİL.
		check("'default' zoneId INVALID_ZONE ile reddedildi", defaultZoneResponse.success == false and defaultZoneResponse.reason == "INVALID_ZONE")
	end

	-- Eşik-altı: taze/az-rollü bir profilde ember_grove (100 roll eşiği) henüz karşılanmamış olmalı.
	local thresholdResponse = claimAndWait("ember_grove", 5)
	check("ember_grove çağrısı yanıt döndü", thresholdResponse ~= nil)
	if thresholdResponse ~= nil and thresholdResponse.reason ~= "ALREADY_UNLOCKED" then
		check(
			"eşik karşılanmamışken ember_grove reddedildi (THRESHOLD_NOT_MET)",
			thresholdResponse.success == false and thresholdResponse.reason == "THRESHOLD_NOT_MET"
		)
	else
		table.insert(results, "ATLANDI - ember_grove zaten açık (bu test oturumunda önceden 100+ roll yapılmış), THRESHOLD_NOT_MET senaryosu bu koşuda anlamlı değil")
	end

	-- Rate limit: ZONE_UNLOCK_CLAIM_REQUESTS_PER_WINDOW=3/10sn — art arda 5 çağrıdan en az biri
	-- RATE_LIMITED dönmeli (öncekiler INVALID_ZONE ile hızlıca tükenmiş olabilir, token bucket
	-- payload içeriğinden BAĞIMSIZ çalışır).
	local rateLimited = false
	for _ = 1, 5 do
		local response = claimAndWait("nonexistent_zone_xyz", 3)
		if response ~= nil and response.reason == "RATE_LIMITED" then
			rateLimited = true
			break
		end
	end
	check("art arda hızlı çağrılarda rate-limit devreye giriyor", rateLimited)
end

table.insert(results, 1, `SONUÇ: {if failCount == 0 then "PASS" else `FAIL ({failCount} hata)`}`)
return results
