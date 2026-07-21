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

	local frame = Instance.new("Frame")
	frame.Name = "PityPanel"
	frame.Size = UDim2.new(0, 240, 0, 34)
	-- DailyPanel (1,-256, 1,-200) ile MRNG-045 mobil zıplama butonu çakışmasını kalıtır;
	-- bu panel DailyPanel'in HEMEN ÜSTÜNE (y=-238) konumlanır, ikisi de örtüşmez.
	frame.Position = UDim2.new(1, -256, 1, -238)
	frame.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
	frame.BackgroundTransparency = 0.1
	frame.Parent = screenGui

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = frame

	local label = Instance.new("TextLabel")
	label.Name = "PityLabel"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.SourceSans
	label.TextSize = 14
	label.TextColor3 = Color3.fromRGB(200, 200, 200)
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
