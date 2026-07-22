--!strict
-- PityController: pity ilerlemesini gösterir (MRNG-050). Salt-gösterim, client hiçbir karar
-- vermez (D6) — sayaç sunucuda tutulur, burada yalnız StateSync/GetProfileState payload'ından
-- okunan `pity.rollsSinceRare` render edilir. UI placeholder (ADR-009).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PityConfig = require(ReplicatedStorage.Shared.PityConfig)

local PityController = {}

type Panel = {
	frame: Frame,
	label: TextLabel,
}

local function buildPanel(playerGui: PlayerGui): Panel
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "PityPanelGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	-- MRNG-072 BULGU+DÜZELTME: bu panelin eski konumu (y=-238) DailyPanel'in ESKİ 126px yüksekliğine
	-- göre elle hesaplanmıştı — MRNG-065R2'de DailyPanel 130px'e ve x=-226'ya taşınınca bu panel
	-- GERÇEK OYUNDA DailyPanel'in üstüne 8px BİNİYORDU (screen_capture ile doğrulandı). Artık
	-- DailyPanel'in GÜNCEL geometrisiyle hizalı + ayrı bir kompakt kart stiline çevrildi
	-- (LeaderboardPanel/DailyPanel ile TUTARLI PANEL_BG/ACCENT_STROKE, eski düz-koyu kutu YERİNE).
	local PANEL_BG = Color3.fromRGB(34, 31, 28)
	local ACCENT_STROKE = Color3.fromRGB(210, 170, 100)

	local frame = Instance.new("Frame")
	frame.Name = "PityPanel"
	frame.Size = UDim2.new(0, 210, 0, 30)
	frame.Position = UDim2.new(1, -226, 1, -248)
	frame.BackgroundColor3 = PANEL_BG
	frame.BackgroundTransparency = 0.3
	frame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = ACCENT_STROKE
	stroke.Thickness = 1
	stroke.Transparency = 0.5
	stroke.Parent = frame

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = frame

	local label = Instance.new("TextLabel")
	label.Name = "PityLabel"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.SourceSans
	label.TextSize = 13
	label.TextColor3 = Color3.fromRGB(210, 204, 195)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = ""
	label.Parent = frame

	return { frame = frame, label = label }
end

local function renderPity(panel: Panel, pity: any)
	if pity == nil or type(pity.rollsSinceRare) ~= "number" then
		panel.label.Text = "Pity: -/-"
		return
	end
	panel.label.Text = `Pity: {pity.rollsSinceRare}/{PityConfig.THRESHOLD}`
end

function PityController.init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateSyncEvent = remotes:WaitForChild("StateSync") :: RemoteEvent
	local getProfileStateFunction = remotes:WaitForChild("GetProfileState") :: RemoteFunction

	local panel = buildPanel(playerGui)

	stateSyncEvent.OnClientEvent:Connect(function(payload: any)
		renderPity(panel, payload.pity)
	end)

	task.spawn(function()
		local initialState = getProfileStateFunction:InvokeServer()
		if initialState ~= nil then
			renderPity(panel, initialState.pity)
		end
	end)
end

return PityController
