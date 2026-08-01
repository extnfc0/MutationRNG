--!strict
-- RollController: roll isteği gönderimi + reveal state + equip/unequip binding (D2).
-- Client yalnızca NİYET gönderir; RNG/envanter/equip kararları server'dadır (RollService/
-- EquipService). Bu modül yalnız UI binding yapar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local UIController = require(script.Parent.UIController)
local HookBus = require(script.Parent.Parent.HookBus)

type Handles = UIController.Handles

local RollController = {}

-- MRNG-082: açılmış kalıcı zone sayısı — odds gösterimi (UIController.setOdds -> RNGShared ->
-- LuckMath) server roll math'iyle AYNI zone-luck terimini uygulasın diye payload'daki
-- unlockedZones haritasından türetilir ("default" bu haritada hiç görünmez).
local function countUnlockedZones(unlockedZones: { [string]: boolean }): number
	local count = 0
	for _, unlocked in unlockedZones do
		if unlocked then
			count += 1
		end
	end
	return count
end

local ROLL_FAILURE_TEXT: { [string]: string } = {
	RATE_LIMITED = "Çok hızlı roll yapıyorsun, biraz bekle.",
	ROLL_IN_PROGRESS = "Bir roll zaten işleniyor.",
	COOLDOWN = "Roll bekleme süresi (cooldown) devam ediyor.",
	INVENTORY_FULL = "Envanter dolu.",
	INTERNAL_ERROR = "Beklenmeyen bir hata oluştu.",
	PROFILE_READ_ONLY = "Profil salt-okunur modda (veri yüklenemedi).",
}
local EQUIP_FAILURE_TEXT: { [string]: string } = {
	INVALID_MUTATION = "Geçersiz mutation.",
	NOT_OWNED = "Bu mutasyona sahip değilsin.",
	INCOMPATIBLE = "Bu mutasyon, equip edilmiş başka biriyle çakışıyor.",
	PROFILE_READ_ONLY = "Profil salt-okunur modda (veri yüklenemedi).",
	INVALID_SLOT = "Geçersiz slot.",
	SLOT_EMPTY = "Bu slot zaten boş.",
}
local SALVAGE_FAILURE_TEXT: { [string]: string } = {
	INVALID_MUTATION = "Geçersiz mutation.",
	NOT_OWNED = "Bu mutasyona sahip değilsin.",
	EQUIPPED_LAST_COPY = "Kuşandığın son kopyayı bozamazsın.",
	PROFILE_READ_ONLY = "Profil salt-okunur modda (veri yüklenemedi).",
}
local UPGRADE_FAILURE_TEXT: { [string]: string } = {
	INVALID_UPGRADE = "Geçersiz upgrade.",
	MAX_LEVEL = "Bu upgrade zaten maksimum seviyede.",
	INSUFFICIENT_SHARDS = "Yetersiz Shards.",
	PROFILE_READ_ONLY = "Profil salt-okunur modda (veri yüklenemedi).",
}
local FAILURE_COLOR = Color3.fromRGB(240, 90, 90)
local SUCCESS_COLOR = Color3.fromRGB(120, 220, 140)

function RollController.init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local rollRequestEvent = remotes:WaitForChild("RollRequest") :: RemoteEvent
	local rollResultEvent = remotes:WaitForChild("RollResult") :: RemoteEvent
	local stateSyncEvent = remotes:WaitForChild("StateSync") :: RemoteEvent
	local equipRequestEvent = remotes:WaitForChild("EquipRequest") :: RemoteEvent
	local unequipRequestEvent = remotes:WaitForChild("UnequipRequest") :: RemoteEvent
	local equipResultEvent = remotes:WaitForChild("EquipResult") :: RemoteEvent
	local salvageRequestEvent = remotes:WaitForChild("SalvageRequest") :: RemoteEvent
	local salvageResultEvent = remotes:WaitForChild("SalvageResult") :: RemoteEvent
	local purchaseUpgradeRequestEvent = remotes:WaitForChild("PurchaseUpgradeRequest") :: RemoteEvent
	local purchaseUpgradeResultEvent = remotes:WaitForChild("PurchaseUpgradeResult") :: RemoteEvent
	local announceRareEvent = remotes:WaitForChild("AnnounceRare") :: RemoteEvent
	local getProfileStateFunction = remotes:WaitForChild("GetProfileState") :: RemoteFunction

	-- Sunucudan gelen son equipped durumu (slot -> mutationId); tıklama kararını (equip mi
	-- unequip mi gönderilecek) belirlemek için client-lokal olarak yansıtılır (yalnız cila —
	-- karar her zaman sunucuda yeniden doğrulanır, D6).
	local currentEquipped: { [string]: string } = {}

	local handles: Handles = UIController.build(playerGui, function(mutationId: string)
		local equippedSlot: string? = nil
		for slot, id in currentEquipped do
			if id == mutationId then
				equippedSlot = slot
			end
		end
		if equippedSlot ~= nil then
			unequipRequestEvent:FireServer(equippedSlot)
		else
			equipRequestEvent:FireServer(mutationId)
		end
	end, function(mutationId: string)
		salvageRequestEvent:FireServer(mutationId)
	end, function(upgradeId: string)
		purchaseUpgradeRequestEvent:FireServer(upgradeId)
	end)

	handles.rollButton.MouseButton1Click:Connect(function()
		rollRequestEvent:FireServer()
	end)

	-- MRNG-066: roll istasyonu üzerinden KASITLI roll girişi (0.7 proposal §5) — HUD butonuyla
	-- eşdeğer, AYNI mevcut RollRequest sözleşmesini kullanır (yeni remote/Validator şeması YOK,
	-- yalnız client-side ikinci bir tetikleyici). Dünya nesnesi bulunamazsa (henüz inşa
	-- edilmemiş/isim değişmiş) sessizce atlanır — HUD butonu birincil yol olarak çalışmaya devam eder.
	task.spawn(function()
		local map = Workspace:WaitForChild("Map", 10)
		local defaultZone = map and map:WaitForChild("DefaultZone", 10)
		local rollStation = defaultZone and defaultZone:WaitForChild("RollStation", 10)
		local displayPlate = rollStation and rollStation:WaitForChild("PlinthDisplayPlate", 10)
		if displayPlate == nil or not displayPlate:IsA("BasePart") then
			return
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "RollStationPrompt"
		prompt.ActionText = "Roll"
		prompt.ObjectText = "Numune İstasyonu"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = displayPlate
		prompt.Triggered:Connect(function(triggeringPlayer: Player)
			if triggeringPlayer == player then
				rollRequestEvent:FireServer()
			end
		end)
	end)

	rollResultEvent.OnClientEvent:Connect(function(payload: any)
		if payload.success then
			-- MRNG-037: ilk başarılı roll'da FTUE rehberliğini (glow+ok) kapat.
			UIController.setFtueHighlight(handles, false)
			HookBus.fire("UI_FTUE_HIGHLIGHT_OFF", {})
			local entry = MutationCatalog.ById[payload.mutationId]
			local tier = RarityConfig.ById[payload.rarityId]
			if entry ~= nil and tier ~= nil then
				-- MRNG-066: roll SONUCU artık kalıcı panel metni değil, KASITLI eylemden sonra
				-- görünen ayrı bir reveal overlay'de gösterilir (§5 roll-entry UX).
				UIController.showReveal(handles, entry.displayName, `{tier.displayName}!`, tier.color, tier.rank)
				-- MRNG-053: 0.6 sunum kancaları (hook contract freeze) — 0.5'te dinleyicisi yok,
				-- yalnız tetikleme noktası dondurulur.
				HookBus.fire(`VFX_REVEAL_{payload.rarityId}`, { mutationId = payload.mutationId, rarityId = payload.rarityId })
				HookBus.fire("ANIM_ROLL_REVEAL", { mutationId = payload.mutationId, rarityId = payload.rarityId })
			end
		else
			local reason = tostring(payload.reason)
			UIController.setResultText(handles, ROLL_FAILURE_TEXT[reason] or "Roll başarısız.", FAILURE_COLOR)
		end
	end)

	equipResultEvent.OnClientEvent:Connect(function(payload: any)
		if payload.success then
			if payload.mutationId ~= nil then
				local entry = MutationCatalog.ById[payload.mutationId]
				UIController.setResultText(handles, `Equip edildi: {if entry then entry.displayName else payload.mutationId}`, SUCCESS_COLOR)
				-- MRNG-053: hook contract freeze — bkz. reveal hook yorumu.
				HookBus.fire("VFX_EQUIP_DEFAULT", { mutationId = payload.mutationId, slot = payload.slot })
				HookBus.fire("AUDIO_EQUIP_DEFAULT", { mutationId = payload.mutationId, slot = payload.slot })
				HookBus.fire("ANIM_EQUIP", { mutationId = payload.mutationId, slot = payload.slot })
			else
				UIController.setResultText(handles, `Unequip edildi ({payload.slot})`, SUCCESS_COLOR)
			end
		else
			local reason = tostring(payload.reason)
			UIController.setResultText(handles, EQUIP_FAILURE_TEXT[reason] or "Equip işlemi başarısız.", FAILURE_COLOR)
		end
	end)

	salvageResultEvent.OnClientEvent:Connect(function(payload: any)
		if payload.success then
			local entry = MutationCatalog.ById[payload.mutationId]
			local name = if entry then entry.displayName else payload.mutationId
			UIController.setResultText(handles, `Salvage: {name} -> +{payload.shardsGained} Shards`, SUCCESS_COLOR)
		else
			local reason = tostring(payload.reason)
			UIController.setResultText(handles, SALVAGE_FAILURE_TEXT[reason] or "Salvage başarısız.", FAILURE_COLOR)
		end
	end)

	purchaseUpgradeResultEvent.OnClientEvent:Connect(function(payload: any)
		if payload.success then
			UIController.setResultText(handles, `{payload.upgradeId} Lv.{payload.newLevel} satın alındı (-{payload.cost} Shards)`, SUCCESS_COLOR)
		else
			local reason = tostring(payload.reason)
			UIController.setResultText(handles, UPGRADE_FAILURE_TEXT[reason] or "Upgrade satın alma başarısız.", FAILURE_COLOR)
		end
	end)

	-- MRNG-034: sunucu geneli nadir roll duyurusu. SocialService throttle+coalescing uyguladığı
	-- için payload ya "single" (tek roll) ya "batch" (aynı pencerede biriken birden fazla roll).
	announceRareEvent.OnClientEvent:Connect(function(payload: any)
		if payload.kind == "single" then
			local entry = MutationCatalog.ById[payload.mutationId]
			local tier = RarityConfig.ById[payload.rarityId]
			local mutationName = if entry then entry.displayName else payload.mutationId
			local tierName = if tier then tier.displayName else payload.rarityId
			UIController.showAnnouncement(handles, `✨ {payload.playerName} — {mutationName} ({tierName})!`)
		else
			UIController.showAnnouncement(handles, `✨ {payload.count} nadir mutasyon art arda düştü!`)
		end
		-- MRNG-053: hook contract freeze — sunucu-geneli nadir duyuru anı ("sosyal çıktı anı",
		-- CLAUDE.md proje kimliği) 0.6'da kamera/VFX/SFX ile vurgulanacak.
		HookBus.fire("VFX_RARITY_ANNOUNCE_GLOBAL", payload)
		HookBus.fire("AUDIO_RARITY_ANNOUNCE_GLOBAL", payload)
		HookBus.fire("CAMERA_RARITY_FOCUS", payload)
	end)

	stateSyncEvent.OnClientEvent:Connect(function(payload: any)
		currentEquipped = payload.equipped
		UIController.setInventory(handles, payload.inventory, payload.equipped)
		UIController.setShards(handles, payload.shards)
		UIController.setProgression(handles, payload.progression)
		UIController.setOdds(handles, payload.progression.luckLevel, countUnlockedZones(payload.unlockedZones))
		UIController.setCollection(handles, payload.collectionDiscovered)
	end)

	-- İlk durum: StateSync'e (push) güvenmek yerine SENKRON çekilir — sunucu, oyuncu için
	-- ilk state'i client bu dinleyiciye bağlanmadan ÖNCE gönderirse RemoteEvent'in kaybolma
	-- riski vardı (rejoin sonrası envanterin "roll'a basana kadar" görünmemesi bulgusu, bu
	-- düzeltmenin nedenidir). RemoteFunction çağrısı kayıp riski taşımaz.
	task.spawn(function()
		local initialState = getProfileStateFunction:InvokeServer()
		if initialState ~= nil then
			currentEquipped = initialState.equipped
			UIController.setInventory(handles, initialState.inventory, initialState.equipped)
			UIController.setShards(handles, initialState.shards)
			UIController.setProgression(handles, initialState.progression)
			UIController.setOdds(handles, initialState.progression.luckLevel, countUnlockedZones(initialState.unlockedZones))
			UIController.setCollection(handles, initialState.collectionDiscovered)
			-- MRNG-037: envanteri boş olan (hiç roll yapmamış) yeni oyunculara FTUE rehberliği göster.
			if #initialState.inventory == 0 then
				UIController.setFtueHighlight(handles, true)
				HookBus.fire("UI_FTUE_HIGHLIGHT_ON", {})
			end
		end
	end)
end

return RollController
