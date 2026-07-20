--!strict
-- Placeholder UI (MRNG-009, 0.1). Kodla üretilen ScreenGui: Roll butonu, sonuç metni,
-- odds listesi, envanter listesi. FİNAL görsel değildir (ADR-009; 0.6'da polish edilir).
-- Yalnızca yerel cila/state binding; oyun mantığı içermez (D2: UIController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local RNGShared = require(ReplicatedStorage.Shared.RNGShared)
local Types = require(ReplicatedStorage.Shared.Types)

local UIController = {}

export type Handles = {
	rollButton: TextButton,
	resultLabel: TextLabel,
	inventoryFrame: ScrollingFrame,
}

local function makeListRow(parent: Instance, layoutOrder: number, text: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = `Row{layoutOrder}`
	label.LayoutOrder = layoutOrder
	label.Size = UDim2.new(1, 0, 0, 24)
	label.BackgroundTransparency = 1
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.SourceSans
	label.TextSize = 16
	label.Text = text
	label.Parent = parent
	return label
end

function UIController.build(playerGui: PlayerGui): Handles
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "MutationRollUI"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local main = Instance.new("Frame")
	main.Name = "Main"
	main.Size = UDim2.new(0, 340, 0, 460)
	main.Position = UDim2.new(0, 16, 0.5, -230)
	main.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
	main.BackgroundTransparency = 0.1
	main.Parent = screenGui

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = main

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.Parent = main

	local rollButton = Instance.new("TextButton")
	rollButton.Name = "RollButton"
	rollButton.LayoutOrder = 1
	rollButton.Size = UDim2.new(1, 0, 0, 44)
	rollButton.Text = "Roll"
	rollButton.Font = Enum.Font.SourceSansBold
	rollButton.TextSize = 22
	rollButton.BackgroundColor3 = Color3.fromRGB(90, 90, 90) -- RollZone'a girilene dek pasif (FTUE)
	rollButton.Active = false
	rollButton.AutoButtonColor = false
	rollButton.TextColor3 = Color3.new(1, 1, 1)
	rollButton.Parent = main

	local resultLabel = Instance.new("TextLabel")
	resultLabel.Name = "ResultLabel"
	resultLabel.LayoutOrder = 2
	resultLabel.Size = UDim2.new(1, 0, 0, 32)
	resultLabel.BackgroundTransparency = 1
	resultLabel.Font = Enum.Font.SourceSansBold
	resultLabel.TextSize = 18
	resultLabel.TextColor3 = Color3.new(1, 1, 1)
	resultLabel.Text = "Roll yapmak için ışıklı bölgeye gir."
	resultLabel.Parent = main

	local oddsHeader = Instance.new("TextLabel")
	oddsHeader.Name = "OddsHeader"
	oddsHeader.LayoutOrder = 3
	oddsHeader.Size = UDim2.new(1, 0, 0, 20)
	oddsHeader.BackgroundTransparency = 1
	oddsHeader.Font = Enum.Font.SourceSansBold
	oddsHeader.TextSize = 14
	oddsHeader.TextColor3 = Color3.fromRGB(200, 200, 200)
	oddsHeader.TextXAlignment = Enum.TextXAlignment.Left
	oddsHeader.Text = "Odds (gösterilen = gerçek)"
	oddsHeader.Parent = main

	local oddsFrame = Instance.new("ScrollingFrame")
	oddsFrame.Name = "OddsList"
	oddsFrame.LayoutOrder = 4
	oddsFrame.Size = UDim2.new(1, 0, 0, 140)
	oddsFrame.BackgroundTransparency = 1
	oddsFrame.ScrollBarThickness = 4
	oddsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	oddsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	oddsFrame.Parent = main

	local oddsLayout = Instance.new("UIListLayout")
	oddsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	oddsLayout.Parent = oddsFrame

	-- Gösterilen odds = gerçek odds (ADR-005): RNGShared, seçimle aynı ağırlık verisinden türetilir.
	local order = 0
	for _, row in RNGShared.getAllOdds() do
		order += 1
		local tier = RarityConfig.ById[row.rarityId]
		makeListRow(oddsFrame, order, `{row.displayName} ({row.rarityId}) — {RNGShared.formatOneInN(row.probability)}`, tier.color)
	end

	local inventoryHeader = Instance.new("TextLabel")
	inventoryHeader.Name = "InventoryHeader"
	inventoryHeader.LayoutOrder = 5
	inventoryHeader.Size = UDim2.new(1, 0, 0, 20)
	inventoryHeader.BackgroundTransparency = 1
	inventoryHeader.Font = Enum.Font.SourceSansBold
	inventoryHeader.TextSize = 14
	inventoryHeader.TextColor3 = Color3.fromRGB(200, 200, 200)
	inventoryHeader.TextXAlignment = Enum.TextXAlignment.Left
	inventoryHeader.Text = "Envanter (oturum-içi, kalıcı değil)"
	inventoryHeader.Parent = main

	local inventoryFrame = Instance.new("ScrollingFrame")
	inventoryFrame.Name = "InventoryList"
	inventoryFrame.LayoutOrder = 6
	inventoryFrame.Size = UDim2.new(1, 0, 0, 140)
	inventoryFrame.BackgroundTransparency = 1
	inventoryFrame.ScrollBarThickness = 4
	inventoryFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	inventoryFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	inventoryFrame.Parent = main

	local inventoryLayout = Instance.new("UIListLayout")
	inventoryLayout.SortOrder = Enum.SortOrder.LayoutOrder
	inventoryLayout.Parent = inventoryFrame

	return {
		rollButton = rollButton,
		resultLabel = resultLabel,
		inventoryFrame = inventoryFrame,
	}
end

function UIController.setResultText(handles: Handles, text: string, color: Color3)
	handles.resultLabel.Text = text
	handles.resultLabel.TextColor3 = color
end

-- FTUE: RollZone'a girilmeden roll butonu pasif görünür (oyun salt AFK auto-roll ekranı DEĞİLDİR).
function UIController.setZoneState(handles: Handles, hasEnteredZone: boolean)
	handles.rollButton.Active = hasEnteredZone
	handles.rollButton.AutoButtonColor = hasEnteredZone
	handles.rollButton.BackgroundColor3 = if hasEnteredZone
		then Color3.fromRGB(66, 133, 244)
		else Color3.fromRGB(90, 90, 90)
	if not hasEnteredZone then
		handles.resultLabel.Text = "Roll yapmak için ışıklı bölgeye gir."
		handles.resultLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
	end
end

function UIController.setInventory(handles: Handles, mutationIds: { string })
	for _, child in handles.inventoryFrame:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local order = 0
	for _, mutationId in mutationIds do
		order += 1
		local entry = MutationCatalog.ById[mutationId]
		if entry ~= nil then
			local tier = RarityConfig.ById[entry.rarityId]
			makeListRow(handles.inventoryFrame, order, `{order}. {entry.displayName} ({entry.rarityId})`, tier.color)
		end
	end
end

return UIController
