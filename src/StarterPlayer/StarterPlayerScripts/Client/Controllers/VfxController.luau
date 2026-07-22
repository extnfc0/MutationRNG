--!strict
-- VfxController: MRNG-069 VFX Pass. Client-only, salt HookBus dinleyicisi — dünya geometrisini
-- KALICI değiştirmez (yalnız geçici Color/Transparency tween + kısa ömürlü PointLight, her zaman
-- orijinal duruma DÖNER). "Specimen Ring: sunum cihazı, KALICI parlama DEĞİL" (bu oturumun daha
-- önceki bağlayıcı kullanıcı netleştirmesi) kuralı korunur.
--
-- Kancalar HookBus/HookRegistry'de ZATEN dondurulmuş, buradaki tek iş MEVCUT fire noktalarına
-- (RollController.luau) dinleyici eklemek — hiçbir yeni hook ID'si icat edilmedi.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local HookBus = require(script.Parent.Parent.HookBus)

local VfxController = {}

local VISUAL_TAG_PREFIX = "MRNG_EquipVisual_"

-- Ring segmentlerinin ORİJİNAL rengi (SpecimenRingSeg0 inspect ile doğrulandı, MRNG-062).
local RING_IDLE_COLOR = Color3.fromRGB(72, 72, 82)

local function findRingSegments(): { BasePart }
	local map = Workspace:FindFirstChild("Map")
	local zone = map and map:FindFirstChild("DefaultZone")
	local station = zone and zone:FindFirstChild("RollStation")
	if station == nil then
		return {}
	end
	local segs: { BasePart } = {}
	for _, child in station:GetChildren() do
		if child:IsA("BasePart") and string.sub(child.Name, 1, #"SpecimenRingSeg") == "SpecimenRingSeg" then
			table.insert(segs, child)
		end
	end
	return segs
end

local function stationPlate(): BasePart?
	local map = Workspace:FindFirstChild("Map")
	local zone = map and map:FindFirstChild("DefaultZone")
	local station = zone and zone:FindFirstChild("RollStation")
	local plate = station and station:FindFirstChild("PlinthDisplayPlate")
	if plate ~= nil and plate:IsA("BasePart") then
		return plate
	end
	return nil
end

-- Kısa ömürlü ışık patlaması: parla-sön, sahneye KALICI eklenti bırakmaz. Attachment gerçek bir
-- BasePart'a (Terrain'e DEĞİL - tutarlı davranış için) yerel offset ile bağlanır.
local function burstLight(parentPart: BasePart, localOffset: Vector3, color: Color3, intensity: number, duration: number)
	local attachment = Instance.new("Attachment")
	attachment.Position = localOffset
	attachment.Parent = parentPart

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 10 * intensity
	light.Brightness = 0
	light.Parent = attachment

	local tweenIn = TweenService:Create(light, TweenInfo.new(duration * 0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Brightness = 3 * intensity })
	local tweenOut = TweenService:Create(light, TweenInfo.new(duration * 0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Brightness = 0 })
	tweenIn:Play()
	tweenIn.Completed:Connect(function()
		tweenOut:Play()
	end)
	tweenOut.Completed:Connect(function()
		attachment:Destroy()
	end)
	task.delay(duration + 0.5, function()
		if attachment.Parent ~= nil then
			attachment:Destroy()
		end
	end)
end

-- Ring segmentlerini kısa süreliğine rarity rengine boyar, sonra ORİJİNAL renge döner
-- ("sunum cihazı, kalıcı parlama değil").
local function pulseRing(color: Color3, duration: number)
	local segs = findRingSegments()
	if #segs == 0 then
		return
	end
	for _, seg in segs do
		local tweenIn = TweenService:Create(seg, TweenInfo.new(duration * 0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Color = color })
		tweenIn:Play()
		tweenIn.Completed:Connect(function()
			local tweenOut = TweenService:Create(seg, TweenInfo.new(duration * 0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Color = RING_IDLE_COLOR })
			tweenOut:Play()
		end)
	end
	local plate = stationPlate()
	if plate ~= nil then
		burstLight(plate, Vector3.new(0, 1, 0), color, 1.4, duration)
	end
end

-- Bir oyuncunun equip edilmiş parçalarını (Core/Seam) kısaca "nefes alır gibi" parlatır —
-- yeni ürün eklenmez, MEVCUT parçaların Transparency'si geçici olarak düşürülür.
local function pulseCharacterPieces(character: Model, slotFilter: string?, intensity: number)
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") and string.sub(child.Name, 1, #VISUAL_TAG_PREFIX) == VISUAL_TAG_PREFIX then
			local matchesSlot = slotFilter == nil or string.find(child.Name, VISUAL_TAG_PREFIX .. slotFilter, 1, true) == 1
			if matchesSlot then
				local baseTransparency = child.Transparency
				local peakTransparency = math.max(0, baseTransparency - 0.35 * intensity)
				local tweenIn = TweenService:Create(child, TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Transparency = peakTransparency })
				tweenIn:Play()
				tweenIn.Completed:Connect(function()
					TweenService:Create(child, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Transparency = baseTransparency }):Play()
				end)
			end
		end
	end
end

function VfxController.init()
	local localPlayer = Players.LocalPlayer

	for rarityId, tier in RarityConfig.ById do
		HookBus.connect(`VFX_REVEAL_{rarityId}`, function()
			-- Reveal anında henüz equip edilmemiş olabilir (roll != equip) — bu yüzden dünya
			-- nesnesine değil, oyuncunun KENDİ ekranındaki kısa bir ışık patlamasına bağlanır
			-- (roll'un HUD butonundan mı istasyondan mı geldiğine bağlı olmadan her yerde çalışır).
			local character = localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root ~= nil then
				local duration = 0.35 + 0.15 * tier.rank
				burstLight(root :: BasePart, Vector3.new(0, 2, 0), tier.color, 0.5 + 0.25 * tier.rank, duration)
			end
			if character ~= nil then
				pulseCharacterPieces(character :: Model, nil, 0.4 + 0.15 * tier.rank)
			end
		end)
	end

	HookBus.connect("VFX_EQUIP_DEFAULT", function(payload: any)
		local character = localPlayer.Character
		if character == nil or payload.slot == nil then
			return
		end
		local entry = payload.mutationId and MutationCatalog.ById[payload.mutationId]
		local rank = if entry then RarityConfig.ById[entry.rarityId].rank else 1
		pulseCharacterPieces(character :: Model, payload.slot, 0.5 + 0.1 * rank)
	end)

	-- CAMERA_RARITY_FOCUS ile AYNI ana bağlı (yalnız Epic/Legendary global duyuru anı) — dünyanın
	-- paylaşılan Specimen Ring'i, "sosyal çıktı anı"nın fiziksel karşılığı olarak burada aktive olur.
	HookBus.connect("VFX_RARITY_ANNOUNCE_GLOBAL", function(payload: any)
		local tier = payload.kind == "single" and payload.rarityId and RarityConfig.ById[payload.rarityId]
		local color = if tier then tier.color else RarityConfig.ById.EPIC.color
		local duration = if tier then 0.5 + 0.2 * tier.rank else 1.1
		pulseRing(color, duration)
	end)
end

return VfxController
