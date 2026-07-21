--!strict
-- InspectController: MRNG_InspectClickDetector tıklamalarını InspectRequest'e bağlar + placeholder
-- sonuç panelini gösterir (MRNG-041). Client-only, D6: yalnız NİYET gönderir (targetUserId),
-- karar/veri sunucudadır (InspectService, T-20 whitelist). UI placeholder (ADR-009).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)

local InspectController = {}

local PANEL_AUTO_HIDE_SECONDS = 6

local INSPECT_FAILURE_TEXT: { [string]: string } = {
	RATE_LIMITED = "Çok hızlı inceleme yapıyorsun, biraz bekle.",
	TOO_MANY_TARGETS = "Kısa sürede çok fazla farklı oyuncu inceledin, biraz bekle.",
	TARGET_NOT_FOUND = "Bu oyuncu artık sunucuda değil.",
	TARGET_DATA_UNAVAILABLE = "Bu oyuncunun verisi şu anda kullanılamıyor.",
}

type Panel = {
	frame: Frame,
	nameLabel: TextLabel,
	collectionLabel: TextLabel,
	equipFrame: ScrollingFrame,
}

local function buildPanel(playerGui: PlayerGui): Panel
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "InspectPanelGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local frame = Instance.new("Frame")
	frame.Name = "InspectPanel"
	frame.Size = UDim2.new(0, 260, 0, 220)
	frame.Position = UDim2.new(1, -276, 0.5, -110)
	frame.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
	frame.BackgroundTransparency = 0.1
	frame.Visible = false
	frame.Parent = screenGui

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = frame

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.Parent = frame

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.LayoutOrder = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 24)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.SourceSansBold
	nameLabel.TextSize = 18
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Text = ""
	nameLabel.Parent = frame

	local collectionLabel = Instance.new("TextLabel")
	collectionLabel.Name = "CollectionLabel"
	collectionLabel.LayoutOrder = 2
	collectionLabel.Size = UDim2.new(1, 0, 0, 18)
	collectionLabel.BackgroundTransparency = 1
	collectionLabel.Font = Enum.Font.SourceSans
	collectionLabel.TextSize = 14
	collectionLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
	collectionLabel.TextXAlignment = Enum.TextXAlignment.Left
	collectionLabel.Text = ""
	collectionLabel.Parent = frame

	local equipFrame = Instance.new("ScrollingFrame")
	equipFrame.Name = "EquipList"
	equipFrame.LayoutOrder = 3
	equipFrame.Size = UDim2.new(1, 0, 0, 140)
	equipFrame.BackgroundTransparency = 1
	equipFrame.ScrollBarThickness = 4
	equipFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	equipFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	equipFrame.Parent = frame

	local equipLayout = Instance.new("UIListLayout")
	equipLayout.SortOrder = Enum.SortOrder.LayoutOrder
	equipLayout.Parent = equipFrame

	return {
		frame = frame,
		nameLabel = nameLabel,
		collectionLabel = collectionLabel,
		equipFrame = equipFrame,
	}
end

local hidePanelToken = 0

local function showResult(panel: Panel, payload: any)
	panel.frame.Visible = true
	hidePanelToken += 1
	local myToken = hidePanelToken

	for _, child in panel.equipFrame:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	if not payload.success then
		panel.nameLabel.Text = "İnceleme başarısız"
		panel.nameLabel.TextColor3 = Color3.fromRGB(240, 90, 90)
		panel.collectionLabel.Text = INSPECT_FAILURE_TEXT[tostring(payload.reason)] or "Bilinmeyen hata."
	else
		panel.nameLabel.Text = tostring(payload.displayName)
		panel.nameLabel.TextColor3 = Color3.new(1, 1, 1)
		panel.collectionLabel.Text = `Koleksiyon: {payload.collectionCount} keşfedildi`

		local order = 0
		for _, entry in payload.equipped do
			order += 1
			local tier = RarityConfig.ById[entry.rarityId]
			local label = Instance.new("TextLabel")
			label.Name = `Row{order}`
			label.LayoutOrder = order
			label.Size = UDim2.new(1, 0, 0, 20)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.SourceSans
			label.TextSize = 14
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextColor3 = if tier then tier.color else Color3.new(1, 1, 1)
			label.Text = `{entry.slot}: {entry.displayName}`
			label.Parent = panel.equipFrame
		end
		if order == 0 then
			local label = Instance.new("TextLabel")
			label.Name = "EmptyRow"
			label.Size = UDim2.new(1, 0, 0, 20)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.SourceSans
			label.TextSize = 14
			label.TextColor3 = Color3.fromRGB(160, 160, 160)
			label.Text = "Hiçbir şey equip edilmemiş."
			label.Parent = panel.equipFrame
		end
	end

	task.delay(PANEL_AUTO_HIDE_SECONDS, function()
		if hidePanelToken == myToken then
			panel.frame.Visible = false
		end
	end)
end

function InspectController.init()
	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local inspectRequestFunction = remotes:WaitForChild("InspectRequest") :: RemoteFunction

	local panel = buildPanel(playerGui)

	local function requestInspect(targetPlayer: Player)
		local ok, result = pcall(function()
			return inspectRequestFunction:InvokeServer(targetPlayer.UserId)
		end)
		if not ok then
			return
		end
		showResult(panel, result)
	end

	-- ClickDetector.MouseClick istemci tarafında YALNIZ tıklayan oyuncunun kendi client'ında
	-- ateşler (Roblox motor davranışı) — ekstra "kim tıkladı" kontrolüne gerek yok.
	-- MRNG-055 memory leak regresyonu bulgusu: çift-bağlanma koruması eskiden MODÜL SEVİYESİNDE
	-- bir Lua tablosuydu (connectedDetectors) — her respawn (herhangi bir izlenen oyuncunun)
	-- tabloya SİLİNMEYEN bir kayıt ekliyordu (eski, yok edilmiş ClickDetector'a referans kalıcı
	-- olarak tutuluyordu — oturum boyunca sınırsız büyüme). Düzeltme: işaret artık DETECTOR'ÜN
	-- KENDİSİNDE bir Attribute — Instance yok edildiğinde işaret de onunla birlikte gider,
	-- ayrı bir tablo/temizlik gerekmez.
	local function connectDetector(character: Model, targetPlayer: Player)
		local rootPart = character:WaitForChild("HumanoidRootPart", 5)
		if rootPart == nil then
			return
		end
		local detector = rootPart:WaitForChild("MRNG_InspectClickDetector", 5)
		if detector == nil or not detector:IsA("ClickDetector") then
			return
		end
		if detector:GetAttribute("MRNG_ClientConnected") == true then
			return
		end
		detector:SetAttribute("MRNG_ClientConnected", true)
		detector.MouseClick:Connect(function()
			requestInspect(targetPlayer)
		end)
	end

	local function trackOtherPlayer(otherPlayer: Player)
		if otherPlayer == localPlayer then
			return -- kendi kendini inceleme yok
		end
		otherPlayer.CharacterAdded:Connect(function(character)
			connectDetector(character, otherPlayer)
		end)
		if otherPlayer.Character ~= nil then
			task.spawn(connectDetector, otherPlayer.Character, otherPlayer)
		end
	end

	Players.PlayerAdded:Connect(trackOtherPlayer)
	for _, otherPlayer in Players:GetPlayers() do
		trackOtherPlayer(otherPlayer)
	end
end

return InspectController
