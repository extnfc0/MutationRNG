--!strict
-- CharacterVisualController: equip görsellerinin diğer oyunculara uygulanması (MRNG-040 iskelet,
-- MRNG-063 final shell+core sunumu). Client-only. Sunucu equip state'ini Player Attribute (EquippedStateJson)
-- üzerinden yayınlar (bkz. ProfileSync.syncEquipVisualAttribute) — bu controller HER oyuncu
-- (kendisi dahil) için attribute + Character (re)spawn olaylarını dinleyip placeholder
-- Part/Highlight kurar. Late-join: Attribute'lar Instance replikasyonunun parçası olduğundan
-- yeni katılan client, o an geçerli değeri otomatik alır — ayrı bir "reapply" isteği gerekmez.
-- Temizlik: görseller Character'ın ÇOCUĞU olarak parent'lanır; Character/Player yok
-- edildiğinde Roblox motoru tarafından otomatik temizlenir (sızıntı riski yok).
-- LOD: iki-eşikli histerezis (EquipVisualConfig.LOD_*) — sınırda ani açılma/kapanma önlenir.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local EquipVisualConfig = require(ReplicatedStorage.Shared.EquipVisualConfig)

local CharacterVisualController = {}

local VISUAL_TAG_PREFIX = "MRNG_EquipVisual_"
local FULLFORM_HIGHLIGHT_NAME = "MRNG_FullFormHighlight"
local LOD_TICK_SECONDS = 0.2

type TrackedPlayer = {
	visible: boolean, -- LOD histerezis durumu
}

local tracked: { [Player]: TrackedPlayer } = {}

local function resolveBodyPart(character: Model, def: EquipVisualConfig.SlotVisualDef): BasePart?
	local part = character:FindFirstChild(def.r15Part) or character:FindFirstChild(def.r6Part)
	if part ~= nil and part:IsA("BasePart") then
		return part
	end
	return nil
end

local function clearVisuals(character: Model)
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") and string.sub(child.Name, 1, #VISUAL_TAG_PREFIX) == VISUAL_TAG_PREFIX then
			child:Destroy()
		elseif child:IsA("Highlight") and child.Name == FULLFORM_HIGHLIGHT_NAME then
			child:Destroy()
		end
	end
end

-- MRNG-063: her equip görseli bir kabuk (facet-okunabilir, yarı-saydam Glass) + çekirdek
-- (küçük, Neon, rarity-renk, uzaktan okunabilirlik) ikilisidir — Specimen Ring/Facet Seam ile
-- aynı "küçük odaklı parlaklık + donuk gövde" dili (MRNG-060 §15/§16). İki parça aynı
-- VISUAL_TAG_PREFIX ile başlar (Shell/Core soneki) — clearVisuals/updateLod prefix-eşlemesi
-- değişiklik gerektirmeden ikisini de kapsar.
local function createSlotVisual(character: Model, slot: string, tierColor: Color3)
	local def = EquipVisualConfig.SLOT_VISUALS[slot]
	if def == nil then
		return -- FullForm burada işlenmez (ayrı highlight yolu, D4 bastırma kuralı)
	end
	local bodyPart = resolveBodyPart(character, def)
	if bodyPart == nil then
		return
	end

	local baseCFrame = bodyPart.CFrame * def.offset

	local shell = Instance.new("Part")
	shell.Name = VISUAL_TAG_PREFIX .. slot .. "_Shell"
	shell.Shape = def.shellShape
	shell.Size = def.shellSize
	shell.Anchored = false
	shell.CanCollide = false
	shell.CanQuery = false
	shell.CanTouch = false
	shell.Massless = true
	shell.Material = EquipVisualConfig.SHELL_MATERIAL
	shell.Transparency = EquipVisualConfig.SHELL_TRANSPARENCY
	shell.Color = tierColor
	shell.CFrame = baseCFrame
	shell.Parent = character

	local shellWeld = Instance.new("WeldConstraint")
	shellWeld.Part0 = bodyPart
	shellWeld.Part1 = shell
	shellWeld.Parent = shell

	local core = Instance.new("Part")
	core.Name = VISUAL_TAG_PREFIX .. slot .. "_Core"
	core.Shape = Enum.PartType.Ball
	core.Size = def.coreSize
	core.Anchored = false
	core.CanCollide = false
	core.CanQuery = false
	core.CanTouch = false
	core.Massless = true
	core.Material = EquipVisualConfig.CORE_MATERIAL
	core.Color = tierColor
	core.CFrame = baseCFrame
	core.Parent = character

	local coreWeld = Instance.new("WeldConstraint")
	coreWeld.Part0 = bodyPart
	coreWeld.Part1 = core
	coreWeld.Parent = core
end

local function createFullFormHighlight(character: Model, tierColor: Color3)
	local highlight = Instance.new("Highlight")
	highlight.Name = FULLFORM_HIGHLIGHT_NAME
	highlight.FillColor = tierColor
	highlight.OutlineColor = tierColor
	highlight.FillTransparency = EquipVisualConfig.FULLFORM_FILL_TRANSPARENCY
	highlight.OutlineTransparency = EquipVisualConfig.FULLFORM_OUTLINE_TRANSPARENCY
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = character
end

-- equipped: slot -> mutationId. D4: FullForm equipliyse DİĞER SLOTLAR RENDER EDİLMEZ (data'da
-- korunur, yalnız sunum bastırılır) — EquipService/MutationCatalog'daki mevcut kural burada
-- görsel tarafta uygulanır.
local function applyVisuals(character: Model, equipped: { [string]: string })
	clearVisuals(character)
	local fullFormId = equipped.FullForm
	if fullFormId ~= nil then
		local entry = MutationCatalog.ById[fullFormId]
		if entry ~= nil then
			createFullFormHighlight(character, RarityConfig.ById[entry.rarityId].color)
		end
		return
	end
	for slot, mutationId in equipped do
		local entry = MutationCatalog.ById[mutationId]
		if entry ~= nil then
			createSlotVisual(character, slot, RarityConfig.ById[entry.rarityId].color)
		end
	end
end

local function readEquippedAttribute(player: Player): { [string]: string }
	local raw = player:GetAttribute("EquippedStateJson")
	if type(raw) ~= "string" then
		return {}
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or type(decoded) ~= "table" then
		return {}
	end
	return decoded :: { [string]: string }
end

local function refreshPlayer(player: Player)
	local character = player.Character
	if character == nil then
		return
	end
	applyVisuals(character, readEquippedAttribute(player))
	-- Yeni oluşturulan parçalar her zaman görünür (Transparency=0) başlar; LOD durumu buna
	-- göre sıfırlanır — aksi halde eski "uzakta gizli" durumu yanlışlıkla korunurdu.
	local state = tracked[player]
	if state ~= nil then
		state.visible = true
	end
end

local function trackPlayer(player: Player)
	tracked[player] = { visible = true }

	player.AttributeChanged:Connect(function(attributeName: string)
		if attributeName == "EquippedStateJson" then
			refreshPlayer(player)
		end
	end)

	-- Sıra önemli: CharacterAdded bağlantısı, mevcut Character kontrolünden ÖNCE kurulur —
	-- aksi halde iki kontrol arasında spawn olan bir karakter kaçırılabilir.
	player.CharacterAdded:Connect(function()
		refreshPlayer(player)
	end)

	if player.Character ~= nil then
		refreshPlayer(player)
	end
end

local function untrackPlayer(player: Player)
	tracked[player] = nil
end

-- MRNG-040 LOD: histerezis ile sınırda titreme önlenir (yakınken tam görünür, LOD_HIDDEN_STUDS
-- ötesinde gizlenir; ORTA bantta önceki durum korunur — DoD 05 perf bütçesi hazırlığı).
local function updateLod()
	local localPlayer = Players.LocalPlayer
	local localCharacter = localPlayer.Character
	local rootPart = localCharacter and localCharacter:FindFirstChild("HumanoidRootPart")
	if rootPart == nil then
		return
	end

	for player, state in tracked do
		if player == localPlayer then
			continue
		end
		local character = player.Character
		local otherRoot = character and character:FindFirstChild("HumanoidRootPart")
		if character == nil or otherRoot == nil then
			continue
		end
		local distance = ((otherRoot :: BasePart).Position - (rootPart :: BasePart).Position).Magnitude
		local shouldHide = state.visible and distance > EquipVisualConfig.LOD_HIDDEN_STUDS
		local shouldShow = not state.visible and distance < EquipVisualConfig.LOD_FULL_DETAIL_STUDS
		if not shouldHide and not shouldShow then
			continue
		end
		-- shouldHide/shouldShow karşılıklı dışlayıcıdır (biri state.visible=true, diğeri
		-- state.visible=false gerektirir) — bu noktada tam olarak biri true.
		state.visible = shouldShow
		local targetTransparency = if state.visible then 0 else 1
		for _, child in (character :: Model):GetChildren() do
			if child:IsA("BasePart") and string.sub(child.Name, 1, #VISUAL_TAG_PREFIX) == VISUAL_TAG_PREFIX then
				child.Transparency = targetTransparency
			elseif child:IsA("Highlight") and child.Name == FULLFORM_HIGHLIGHT_NAME then
				child.Enabled = state.visible
			end
		end
	end
end

function CharacterVisualController.init()
	Players.PlayerAdded:Connect(trackPlayer)
	Players.PlayerRemoving:Connect(untrackPlayer)
	for _, player in Players:GetPlayers() do
		trackPlayer(player)
	end

	local lodAccumulator = 0
	RunService.Heartbeat:Connect(function(dt: number)
		lodAccumulator += dt
		if lodAccumulator < LOD_TICK_SECONDS then
			return
		end
		lodAccumulator = 0
		updateLod()
	end)
end

return CharacterVisualController
