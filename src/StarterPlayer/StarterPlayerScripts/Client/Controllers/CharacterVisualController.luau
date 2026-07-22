--!strict
-- CharacterVisualController: equip görsellerinin diğer oyunculara uygulanması (MRNG-040 iskelet,
-- MRNG-063R2 slot-özgü silüet dili + rarity escalation). Client-only. Sunucu equip state'ini
-- Player Attribute (EquippedStateJson) üzerinden yayınlar (bkz. ProfileSync.syncEquipVisualAttribute)
-- — bu controller HER oyuncu (kendisi dahil) için attribute + Character (re)spawn olaylarını
-- dinleyip görselleri kurar. Late-join: Attribute'lar Instance replikasyonunun parçası olduğundan
-- yeni katılan client, o an geçerli değeri otomatik alır — ayrı bir "reapply" isteği gerekmez.
-- Temizlik: görseller Character'ın ÇOCUĞU olarak parent'lanır; Character/Player yok
-- edildiğinde Roblox motoru tarafından otomatik temizlenir (sızıntı riski yok).
-- LOD: iki-eşikli histerezis (EquipVisualConfig.LOD_*) — sınırda ani açılma/kapanma önlenir.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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

local function resolveBodyPart(character: Model, anchor: EquipVisualConfig.SlotAnchor): BasePart?
	local part = character:FindFirstChild(anchor.r15Part) or character:FindFirstChild(anchor.r6Part)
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

-- Ortak parça fabrikası: her aile-özgü builder bunun üzerine inşa eder (D2: tek instance-
-- oluşturma noktası, aileler yalnız CFrame/boyut/isim matematiği sağlar).
local function newPiece(
	character: Model,
	bodyPart: BasePart,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	material: Enum.Material,
	transparency: number,
	color: Color3,
	cframe: CFrame
)
	local part = Instance.new("Part")
	part.Name = VISUAL_TAG_PREFIX .. name
	part.Shape = shape
	part.Size = size
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Material = material
	part.Transparency = transparency
	part.Color = color
	part.CFrame = cframe
	part.Parent = character

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = bodyPart
	weld.Part1 = part
	weld.Parent = part

	-- MRNG-068: equip anı görsel geri bildirimi - kısık/restrained bir "materyalleşme" tweeni
	-- (küçükten tam boyuta, saydamdan hedef saydamlığa). Bounce/elastic YOK (kullanıcı talimatı:
	-- "childish simulator-style animation" yasak) - yalnız Quad-Out, tek yönlü, ~0.22s.
	local targetSize = part.Size
	local targetTransparency = part.Transparency
	part.Size = targetSize * 0.05
	part.Transparency = 1
	TweenService:Create(
		part,
		TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = targetSize, Transparency = targetTransparency }
	):Play()
end

local function newFacet(character: Model, bodyPart: BasePart, name: string, size: Vector3, transparency: number, color: Color3, cframe: CFrame)
	newPiece(character, bodyPart, name, Enum.PartType.Wedge, size, EquipVisualConfig.SHELL_MATERIAL, transparency, color, cframe)
end

local function newSeam(character: Model, bodyPart: BasePart, name: string, color: Color3, cframe: CFrame)
	newPiece(character, bodyPart, name, Enum.PartType.Block, EquipVisualConfig.SEAM_SIZE, EquipVisualConfig.SEAM_MATERIAL, 0, color, cframe)
end

local function newCore(character: Model, bodyPart: BasePart, name: string, size: Vector3, color: Color3, cframe: CFrame)
	newPiece(character, bodyPart, name, Enum.PartType.Ball, size, EquipVisualConfig.CORE_MATERIAL, 0, color, cframe)
end

-- Head: tepede taç-parçaları halkası (facetCount kadar, dışa/yukarı eğik) + alın çekirdeği.
local function buildHead(character: Model, bodyPart: BasePart, color: Color3, esc: EquipVisualConfig.RarityEscalation, base: { facetSize: Vector3, coreSize: Vector3 })
	local slot = "Head"
	for i = 1, esc.facetCount do
		local angle = (i - 1) * (2 * math.pi / esc.facetCount)
		local cframe = bodyPart.CFrame * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -0.3) * CFrame.Angles(math.rad(-32), 0, 0)
		newFacet(character, bodyPart, slot .. "_Facet" .. i, base.facetSize, esc.shellTransparency, color, cframe)
	end
	for i = 1, esc.seamCount do
		local angle = (i - 1) * (2 * math.pi / math.max(esc.seamCount, 1)) + math.rad(25)
		local cframe = bodyPart.CFrame * CFrame.new(0, 0.48, 0) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -0.28)
		newSeam(character, bodyPart, slot .. "_Seam" .. i, color, cframe)
	end
	local coreCFrame = bodyPart.CFrame * CFrame.new(0, 0.05, -0.52)
	newCore(character, bodyPart, slot .. "_Core", base.coreSize * esc.coreSizeScale, color, coreCFrame)
end

-- Torso: merkez göğüs plakası + simetrik kaburga-facet'leri (rank arttıkça yanlara genişler).
-- Offset, UpperTorso'nun GERÇEK yarı-derinliğine (~0.5 stud) göre hesaplanır - plaka yüzeyin
-- ÜZERİNDE oturur, içine gömülü kalmaz (bkz. MRNG-063R2 kullanıcı düzeltmesi: "appears to
-- intersect or protrude awkwardly").
local TORSO_SURFACE_OFFSET = 0.56
local function buildTorso(character: Model, bodyPart: BasePart, color: Color3, esc: EquipVisualConfig.RarityEscalation, base: { facetSize: Vector3, coreSize: Vector3 })
	local slot = "Torso"
	for i = 1, esc.facetCount do
		local xOffset, tilt = 0, 0
		if i > 1 then
			local pairIndex = math.floor((i - 2) / 2)
			local sideSign = if i % 2 == 0 then 1 else -1
			xOffset = sideSign * (0.30 + 0.16 * pairIndex)
			tilt = sideSign * math.rad(18)
		end
		local cframe = bodyPart.CFrame * CFrame.new(xOffset, 0.05, -TORSO_SURFACE_OFFSET) * CFrame.Angles(math.rad(8), tilt, 0)
		newFacet(character, bodyPart, slot .. "_Facet" .. i, base.facetSize, esc.shellTransparency, color, cframe)
	end
	for i = 1, esc.seamCount do
		local yOffset = 0.18 - (i - 1) * 0.2
		local cframe = bodyPart.CFrame * CFrame.new(0, yOffset, -TORSO_SURFACE_OFFSET - 0.03)
		newSeam(character, bodyPart, slot .. "_Seam" .. i, color, cframe)
	end
	local coreCFrame = bodyPart.CFrame * CFrame.new(0, 0.05, -TORSO_SURFACE_OFFSET - 0.08)
	newCore(character, bodyPart, slot .. "_Core", base.coreSize * esc.coreSizeScale, color, coreCFrame)
end

-- Uzuv-eki parçalarının hangi yöne (yerel +X mi -X mi) "gövdeden dışa" baktığını AMPİRİK olarak
-- hesaplar - rig'in yerel eksen kuralına körü körüne güvenmek (sabit +X varsayımı) MRNG-063R2
-- kullanıcı bulgusuna yol açmıştı ("appears to intersect or protrude awkwardly", blade gövdeye
-- bakan tarafta kalıp neredeyse tamamen gizleniyordu). Gövde merkezinden uzva olan gerçek vektör,
-- uzvun KENDİ yerel eksenine izdüşürülür; işareti (+1/-1) her zaman DIŞARI baktırır.
local function outwardLocalSign(character: Model, bodyPart: BasePart): number
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if torso == nil then
		return 1
	end
	local worldDiff = bodyPart.Position - torso.Position
	local localDiff = bodyPart.CFrame:VectorToObjectSpace(worldDiff)
	if math.abs(localDiff.X) < 0.05 then
		return 1
	end
	return if localDiff.X >= 0 then 1 else -1
end

-- Arms: alt-kolun dış yüzeyini izleyen tek ana bıçak + rank arttıkça dirsek-tarafında kümelenen
-- ikincil dikenler. Gövdeye DEĞİL, uzva bağlıdır (RightLowerArm) - torsoya gömülmez. Offset,
-- kolun GERÇEK yarı-genişliğine (~0.5 stud) göre VE ampirik dışa-yön işaretiyle - blade uzvun
-- YÜZEYİNDEN çıkar, içine gömülmez, gövdeye bakan gizli tarafta kalmaz.
local ARMS_SURFACE_OFFSET = 0.56
local function buildArms(character: Model, bodyPart: BasePart, color: Color3, esc: EquipVisualConfig.RarityEscalation, base: { facetSize: Vector3, coreSize: Vector3 })
	local slot = "Arms"
	local sign = outwardLocalSign(character, bodyPart)
	local mainSize = Vector3.new(base.facetSize.X, base.facetSize.Y + 0.07 * esc.facetCount, base.facetSize.Z)
	local mainCFrame = bodyPart.CFrame * CFrame.new(sign * ARMS_SURFACE_OFFSET, -0.05, 0.04) * CFrame.Angles(0, 0, sign * math.rad(8))
	newFacet(character, bodyPart, slot .. "_Blade", mainSize, esc.shellTransparency, color, mainCFrame)

	for i = 1, esc.facetCount - 1 do
		local yOffset = 0.12 + (i - 1) * 0.12
		local cframe = bodyPart.CFrame * CFrame.new(sign * (ARMS_SURFACE_OFFSET - 0.06), yOffset, 0.02) * CFrame.Angles(0, 0, sign * math.rad(20 * i))
		newFacet(character, bodyPart, slot .. "_Spike" .. i, base.facetSize * 0.6, esc.shellTransparency, color, cframe)
	end
	for i = 1, esc.seamCount do
		local cframe = bodyPart.CFrame * CFrame.new(sign * (ARMS_SURFACE_OFFSET + 0.03), -0.05 - (i - 1) * 0.14, 0.04)
		newSeam(character, bodyPart, slot .. "_Seam" .. i, color, cframe)
	end
	local coreCFrame = bodyPart.CFrame * CFrame.new(sign * ARMS_SURFACE_OFFSET, -0.05 - mainSize.Y * 0.42, 0.04)
	newCore(character, bodyPart, slot .. "_Core", base.coreSize * esc.coreSizeScale, color, coreCFrame)
end

-- Legs: alt-bacağın dış yüzeyini izleyen zırh/kristal - Arms ile aynı desen (ampirik dışa-yön
-- dahil), baldıra bağlı. Offset, bacağın GERÇEK yarı-genişliğine (~0.49 stud) göre.
local LEGS_SURFACE_OFFSET = 0.55
local function buildLegs(character: Model, bodyPart: BasePart, color: Color3, esc: EquipVisualConfig.RarityEscalation, base: { facetSize: Vector3, coreSize: Vector3 })
	local slot = "Legs"
	local sign = outwardLocalSign(character, bodyPart)
	local mainSize = Vector3.new(base.facetSize.X, base.facetSize.Y + 0.07 * esc.facetCount, base.facetSize.Z)
	local mainCFrame = bodyPart.CFrame * CFrame.new(sign * LEGS_SURFACE_OFFSET, -0.02, 0.05) * CFrame.Angles(0, 0, sign * math.rad(6))
	newFacet(character, bodyPart, slot .. "_Greave", mainSize, esc.shellTransparency, color, mainCFrame)

	for i = 1, esc.facetCount - 1 do
		local yOffset = 0.10 + (i - 1) * 0.11
		local cframe = bodyPart.CFrame * CFrame.new(sign * (LEGS_SURFACE_OFFSET - 0.05), yOffset, 0.03) * CFrame.Angles(0, 0, sign * math.rad(15 * i))
		newFacet(character, bodyPart, slot .. "_Spike" .. i, base.facetSize * 0.6, esc.shellTransparency, color, cframe)
	end
	for i = 1, esc.seamCount do
		local cframe = bodyPart.CFrame * CFrame.new(sign * (LEGS_SURFACE_OFFSET + 0.03), -0.02 - (i - 1) * 0.13, 0.05)
		newSeam(character, bodyPart, slot .. "_Seam" .. i, color, cframe)
	end
	local coreCFrame = bodyPart.CFrame * CFrame.new(sign * LEGS_SURFACE_OFFSET, -0.02 - mainSize.Y * 0.42, 0.05)
	newCore(character, bodyPart, slot .. "_Core", base.coreSize * esc.coreSizeScale, color, coreCFrame)
end

-- Aura: kısıtlı yörünge parçaları halkası (kameraya/diğer oyunculara ENGEL OLMAYAN küçük,
-- seyrek parçalar - eski büyük katı küre YERİNE). Yarıçap rank'la hafifçe büyür (§ aura extent).
local function buildAura(character: Model, bodyPart: BasePart, color: Color3, esc: EquipVisualConfig.RarityEscalation, rank: number, base: { facetSize: Vector3, coreSize: Vector3 })
	local slot = "Aura"
	local fragmentCount = esc.facetCount + EquipVisualConfig.AURA_EXTRA_FRAGMENTS
	local radius = EquipVisualConfig.AURA_BASE_RADIUS + EquipVisualConfig.AURA_RADIUS_PER_RANK * rank
	for i = 1, fragmentCount do
		local angle = (i - 1) * (2 * math.pi / fragmentCount)
		local cframe = bodyPart.CFrame * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius) * CFrame.Angles(0, math.rad(90), math.rad(20))
		newFacet(character, bodyPart, slot .. "_Fragment" .. i, base.facetSize, esc.shellTransparency, color, cframe)
	end
	for i = 1, esc.seamCount do
		local angle = (i - 1) * (2 * math.pi / math.max(esc.seamCount, 1)) + math.rad(45)
		local cframe = bodyPart.CFrame * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.32, -radius * 0.88)
		newSeam(character, bodyPart, slot .. "_Seam" .. i, color, cframe)
	end
	-- küçük göğüs çekirdeği: "kaynak" göstergesi, RESTRAINED (kullanıcı talimatı) - büyük değil.
	local coreCFrame = bodyPart.CFrame * CFrame.new(0, 0, -0.3)
	newCore(character, bodyPart, slot .. "_Core", base.coreSize * esc.coreSizeScale * 0.75, color, coreCFrame)
end

local FAMILY_BUILDERS: { [string]: (Model, BasePart, Color3, EquipVisualConfig.RarityEscalation, number, { facetSize: Vector3, coreSize: Vector3 }) -> () } = {
	Head = function(character, bodyPart, color, esc, _rank, base)
		buildHead(character, bodyPart, color, esc, base)
	end,
	Torso = function(character, bodyPart, color, esc, _rank, base)
		buildTorso(character, bodyPart, color, esc, base)
	end,
	Arms = function(character, bodyPart, color, esc, _rank, base)
		buildArms(character, bodyPart, color, esc, base)
	end,
	Legs = function(character, bodyPart, color, esc, _rank, base)
		buildLegs(character, bodyPart, color, esc, base)
	end,
	Aura = function(character, bodyPart, color, esc, rank, base)
		buildAura(character, bodyPart, color, esc, rank, base)
	end,
}

local function createSlotVisual(character: Model, slot: string, color: Color3, rank: number)
	local anchor = EquipVisualConfig.SLOT_ANCHORS[slot]
	if anchor == nil then
		return
	end
	local bodyPart = resolveBodyPart(character, anchor)
	if bodyPart == nil then
		return
	end
	local builder = FAMILY_BUILDERS[anchor.family]
	if builder == nil then
		return
	end
	local esc = EquipVisualConfig.RARITY_ESCALATION[rank] or EquipVisualConfig.RARITY_ESCALATION[1]
	local base = EquipVisualConfig.FAMILY_BASE[anchor.family]
	builder(character, bodyPart, color, esc, rank, base)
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
local function createFullFormExtras(character: Model, color: Color3)
	local scale = EquipVisualConfig.FULLFORM_EXTRA_SCALE
	local baseSize = Vector3.new(0.22, 0.5, 0.16) * scale
	local specs = {
		{ part = "LeftUpperArm", cframe = CFrame.new(-0.2, 0.15, 0) * CFrame.Angles(0, 0, math.rad(28)) },
		{ part = "RightUpperArm", cframe = CFrame.new(0.2, 0.15, 0) * CFrame.Angles(0, 0, math.rad(-28)) },
		{ part = "UpperTorso", cframe = CFrame.new(0, 0.3, 0.28) * CFrame.Angles(math.rad(24), 0, 0) },
		{ part = "UpperTorso", cframe = CFrame.new(0.14, 0.08, 0.26) * CFrame.Angles(math.rad(18), math.rad(24), 0) },
		{ part = "Head", cframe = CFrame.new(0, 0.4, 0.02) * CFrame.Angles(math.rad(-24), 0, 0) },
	}
	for i, spec in ipairs(specs) do
		local bodyPart = character:FindFirstChild(spec.part)
		if bodyPart ~= nil and bodyPart:IsA("BasePart") then
			local cframe = bodyPart.CFrame * spec.cframe
			newFacet(character, bodyPart, "FullForm_Extra" .. i, baseSize, 0.15, color, cframe)
		end
	end
end

local function applyVisuals(character: Model, equipped: { [string]: string })
	clearVisuals(character)
	local fullFormId = equipped.FullForm
	if fullFormId ~= nil then
		local entry = MutationCatalog.ById[fullFormId]
		if entry ~= nil then
			local rarity = RarityConfig.ById[entry.rarityId]
			createFullFormHighlight(character, rarity.color)
			createFullFormExtras(character, rarity.color)
		end
		return
	end
	for slot, mutationId in equipped do
		local entry = MutationCatalog.ById[mutationId]
		if entry ~= nil then
			local rarity = RarityConfig.ById[entry.rarityId]
			createSlotVisual(character, slot, rarity.color, rarity.rank)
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
