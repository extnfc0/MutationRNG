--!strict
-- fuzz_inspect_request (MRNG-041, T-20 04_SECURITY_THREAT_MODEL.md). Studio Command Bar / MCP
-- test script. RunService ile hangi aşamanın bu context'te anlamlı olduğu otomatik seçilir —
-- Validators yalnız SERVER'da erişilir (ServerScriptService), RemoteFunction:InvokeServer
-- yalnız CLIENT'ta vardır. Tam kapsam için: önce SERVER context'te (Aşama 1: payload şekli),
-- sonra CLIENT context'te (Aşama 2: yanıt alan denetimi + rate/hedef-çeşitliliği) çalıştırın.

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
	-- Aşama 1: Validators fuzz matrisi (payload ŞEKLİ, saf fonksiyon — Play gerektirmez).
	local ServerScriptService = game:GetService("ServerScriptService")
	local Validators = require(ServerScriptService.Server.Validators)

	local malformedPayloads: { { any } } = {
		{},
		{ "not_a_number" },
		{ 1, 2 },
		{ -5 },
		{ 0 },
		{ 1.5 },
		{ true },
		{ math.huge },
		{ -math.huge },
		{ 0 / 0 }, -- NaN
	}
	for i, payload in malformedPayloads do
		local result = Validators.validateInspectRequest(payload)
		check(`malformed payload #{i} reddedildi`, result.ok == false)
	end

	local validResult = Validators.validateInspectRequest({ 123456789 })
	check("geçerli payload (pozitif tamsayı) kabul edildi", validResult.ok == true)

	table.insert(
		results,
		"NOT: Aşama 2 (yanıt alan denetimi + rate/hedef-çeşitliliği) için bu script CLIENT datamodelinde tekrar çalıştırılmalı."
	)
else
	-- Aşama 2: gerçek remote üzerinden yanıt alan denetimi + rate/hedef-çeşitliliği limitleri —
	-- "Fuzz: yanıt alan denetimi" kabulü (04_SECURITY_THREAT_MODEL.md T-20).
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local inspectRequestFunction = remotes:WaitForChild("InspectRequest") :: RemoteFunction
	local localPlayer = Players.LocalPlayer

	local ok, response = pcall(function()
		return inspectRequestFunction:InvokeServer(localPlayer.UserId)
	end)
	check("InspectRequest çağrısı hatasız tamamlandı", ok)

	if ok and type(response) == "table" then
		local FORBIDDEN_KEYS = { "shards", "progression", "inventory", "collectionDiscovered", "receipts", "luckLevel" }
		local hasForbidden = false
		for _, key in FORBIDDEN_KEYS do
			if response[key] ~= nil then
				hasForbidden = true
				table.insert(results, `FAIL - yasaklı alan sızdırıldı: {key}`)
			end
		end
		check("yanıt hiçbir YASAKLI alan içermiyor", not hasForbidden)

		local ALLOWED_KEYS = { success = true, reason = true, displayName = true, equipped = true, collectionCount = true, title = true }
		local hasUnknown = false
		for key in response do
			if not ALLOWED_KEYS[key] then
				hasUnknown = true
				table.insert(results, `FAIL - beklenmeyen/bilinmeyen alan: {key}`)
			end
		end
		check("yanıt yalnız bilinen WHITELIST alanlarını içeriyor", not hasUnknown)
	end

	-- Hedef çeşitliliği: aynı pencerede farklı sahte UserId'lerle limit aşılana kadar dene.
	-- Gerçek oyuncu olmayan ID'ler TARGET_NOT_FOUND döner ama önce diversity sayacına girer
	-- (checkTargetDiversity, target var/yok kontrolünden ÖNCE çalışır) — sınır testi için geçerli.
	local rejectedByDiversity = false
	for fakeId = 900000001, 900000010 do
		local diversityOk, diversityResponse = pcall(function()
			return inspectRequestFunction:InvokeServer(fakeId)
		end)
		if diversityOk and type(diversityResponse) == "table" and diversityResponse.reason == "TOO_MANY_TARGETS" then
			rejectedByDiversity = true
			break
		end
	end
	check("hedef-çeşitliliği limiti fazla farklı hedefte devreye giriyor", rejectedByDiversity)
end

table.insert(results, 1, `SONUÇ: {if failCount == 0 then "PASS" else `FAIL ({failCount} hata)`}`)
return results
