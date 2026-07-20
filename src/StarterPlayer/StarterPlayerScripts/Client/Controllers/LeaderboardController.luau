--!strict
-- LeaderboardController: Top-N koleksiyon liderlik tablosunu periyodik çeker + placeholder
-- panelde gösterir (MRNG-042). Client-only, D6: yalnız GetLeaderboard'u ÇAĞIRIR — sıralama/
-- puan hesaplaması sunucuda (LeaderboardService). UI placeholder (ADR-009).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LeaderboardController = {}

local REFRESH_INTERVAL_SECONDS = 20

local function buildPanel(playerGui: PlayerGui): { frame: Frame, listFrame: ScrollingFrame }
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "LeaderboardPanelGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local frame = Instance.new("Frame")
	frame.Name = "LeaderboardPanel"
	frame.Size = UDim2.new(0, 220, 0, 260)
	frame.Position = UDim2.new(1, -236, 0, 16)
	frame.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
	frame.BackgroundTransparency = 0.1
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

	local header = Instance.new("TextLabel")
	header.Name = "Header"
	header.LayoutOrder = 1
	header.Size = UDim2.new(1, 0, 0, 20)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.SourceSansBold
	header.TextSize = 16
	header.TextColor3 = Color3.new(1, 1, 1)
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = "Koleksiyon Liderlik Tablosu"
	header.Parent = frame

	local listFrame = Instance.new("ScrollingFrame")
	listFrame.Name = "RowList"
	listFrame.LayoutOrder = 2
	listFrame.Size = UDim2.new(1, 0, 1, -24)
	listFrame.BackgroundTransparency = 1
	listFrame.ScrollBarThickness = 4
	listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listFrame.Parent = frame

	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = listFrame

	return { frame = frame, listFrame = listFrame }
end

local function renderRows(listFrame: ScrollingFrame, rows: { any })
	for _, child in listFrame:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	if #rows == 0 then
		local label = Instance.new("TextLabel")
		label.Name = "EmptyRow"
		label.Size = UDim2.new(1, 0, 0, 20)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.SourceSans
		label.TextSize = 14
		label.TextColor3 = Color3.fromRGB(160, 160, 160)
		label.Text = "Henüz sıralama yok."
		label.Parent = listFrame
		return
	end
	for order, row in rows do
		local label = Instance.new("TextLabel")
		label.Name = `Row{order}`
		label.LayoutOrder = order
		label.Size = UDim2.new(1, 0, 0, 20)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.SourceSans
		label.TextSize = 14
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = Color3.new(1, 1, 1)
		local titleSuffix = if row.title ~= nil then ` ({row.title})` else ""
		label.Text = `{order}. {row.displayName}{titleSuffix} — {row.score}`
		label.Parent = listFrame
	end
end

function LeaderboardController.init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local getLeaderboardFunction = remotes:WaitForChild("GetLeaderboard") :: RemoteFunction

	local panel = buildPanel(playerGui)

	local function refresh()
		local ok, rows = pcall(function()
			return getLeaderboardFunction:InvokeServer()
		end)
		if ok and type(rows) == "table" then
			renderRows(panel.listFrame, rows)
		end
	end

	refresh()
	task.spawn(function()
		while true do
			task.wait(REFRESH_INTERVAL_SECONDS)
			refresh()
		end
	end)
end

return LeaderboardController
