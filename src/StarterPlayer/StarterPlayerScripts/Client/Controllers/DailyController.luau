--!strict
-- DailyController: günlük görev ilerlemesini gösterir + ClaimDailyReward tetikler (MRNG-044).
-- Client-only, D6: yalnız NİYET gönderir (parametresiz claim isteği), karar/ilerleme sunucuda
-- (DailyService). UI placeholder (ADR-009).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DailyConfig = require(ReplicatedStorage.Shared.DailyConfig)

local DailyController = {}

local CLAIM_FAILURE_TEXT: { [string]: string } = {
	ALREADY_CLAIMED = "Bugünkü ödül zaten alındı.",
	NOT_COMPLETE = "Görev henüz tamamlanmadı.",
	PROFILE_READ_ONLY = "Profil salt-okunur modda (veri yüklenemedi).",
}

local OBJECTIVE_DISPLAY_NAME: { [string]: string } = {}
for _, objectiveType in DailyConfig.ObjectiveTypes do
	OBJECTIVE_DISPLAY_NAME[objectiveType.id] = objectiveType.displayName
end

type Panel = {
	frame: Frame,
	objectiveLabel: TextLabel,
	statusLabel: TextLabel,
	claimButton: TextButton,
}

local function buildPanel(playerGui: PlayerGui): Panel
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "DailyPanelGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	-- MRNG-065R2: kompakt kart stiline çevrildi (PANEL_BG/ACCENT_STROKE, LeaderboardPanel ile
	-- TUTARLI), "büyük kalıcı duvar" yerine küçük/yarı-saydam bilgi kartı — RightHud sütunuyla
	-- görsel yarışmayı azaltmak için (kullanıcı talimatı).
	local PANEL_BG = Color3.fromRGB(34, 31, 28)
	local ACCENT_STROKE = Color3.fromRGB(210, 170, 100)

	local frame = Instance.new("Frame")
	frame.Name = "DailyPanel"
	frame.Size = UDim2.new(0, 210, 0, 130)
	-- MRNG-045: Roblox'un varsayılan mobil dokunmatik zıplama butonu sağ-alt köşede sabit
	-- bir alan kaplar — panel buraya çakışmaması için yeterli boşlukla (y=-212) konumlandırıldı
	-- (masaüstünde de zararsız, yalnız biraz daha yukarıda).
	frame.Position = UDim2.new(1, -226, 1, -212)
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
	header.Size = UDim2.new(1, 0, 0, 16)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.SourceSansBold
	header.TextSize = 13
	header.TextColor3 = Color3.fromRGB(230, 220, 205)
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = "📋 Günlük Görev"
	header.Parent = frame

	local objectiveLabel = Instance.new("TextLabel")
	objectiveLabel.Name = "ObjectiveLabel"
	objectiveLabel.LayoutOrder = 2
	objectiveLabel.Size = UDim2.new(1, 0, 0, 18)
	objectiveLabel.BackgroundTransparency = 1
	objectiveLabel.Font = Enum.Font.SourceSans
	objectiveLabel.TextSize = 14
	objectiveLabel.TextColor3 = Color3.new(1, 1, 1)
	objectiveLabel.TextXAlignment = Enum.TextXAlignment.Left
	objectiveLabel.TextWrapped = true
	objectiveLabel.Text = ""
	objectiveLabel.Parent = frame

	local claimButton = Instance.new("TextButton")
	claimButton.Name = "ClaimButton"
	claimButton.LayoutOrder = 3
	-- MRNG-045: >=44px dokunma hedefi.
	claimButton.Size = UDim2.new(1, 0, 0, 44)
	claimButton.Font = Enum.Font.SourceSansBold
	claimButton.TextSize = 16
	claimButton.BackgroundColor3 = Color3.fromRGB(80, 160, 80)
	claimButton.TextColor3 = Color3.new(1, 1, 1)
	claimButton.Text = "Ödülü Al"
	claimButton.Parent = frame

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "StatusLabel"
	statusLabel.LayoutOrder = 4
	statusLabel.Size = UDim2.new(1, 0, 0, 18)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Font = Enum.Font.SourceSans
	statusLabel.TextSize = 13
	statusLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.Text = ""
	statusLabel.Parent = frame

	return { frame = frame, objectiveLabel = objectiveLabel, statusLabel = statusLabel, claimButton = claimButton }
end

local function renderDaily(panel: Panel, daily: any)
	if daily == nil or daily.objectiveType == "" then
		panel.objectiveLabel.Text = "Yükleniyor..."
		panel.claimButton.Visible = false
		return
	end
	local displayName = OBJECTIVE_DISPLAY_NAME[daily.objectiveType] or daily.objectiveType
	panel.objectiveLabel.Text = `{displayName} ({daily.progress}/{daily.target})`

	if daily.rewardClaimed then
		panel.claimButton.Visible = false
		panel.statusLabel.Text = "Bugünkü ödül alındı."
	elseif daily.progress >= daily.target then
		panel.claimButton.Visible = true
		panel.statusLabel.Text = `Ödül: {daily.rewardShards} Shards`
	else
		panel.claimButton.Visible = false
		panel.statusLabel.Text = `Ödül: {daily.rewardShards} Shards`
	end
end

function DailyController.init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local claimRequestEvent = remotes:WaitForChild("ClaimDailyRewardRequest") :: RemoteEvent
	local claimResultEvent = remotes:WaitForChild("ClaimDailyRewardResult") :: RemoteEvent
	local stateSyncEvent = remotes:WaitForChild("StateSync") :: RemoteEvent
	local getProfileStateFunction = remotes:WaitForChild("GetProfileState") :: RemoteFunction

	local panel = buildPanel(playerGui)
	panel.claimButton.Visible = false

	panel.claimButton.MouseButton1Click:Connect(function()
		claimRequestEvent:FireServer()
	end)

	claimResultEvent.OnClientEvent:Connect(function(payload: any)
		if payload.success then
			panel.statusLabel.Text = `Ödül alındı: +{payload.rewardShards} Shards`
			panel.claimButton.Visible = false
		else
			panel.statusLabel.Text = CLAIM_FAILURE_TEXT[tostring(payload.reason)] or "Ödül alınamadı."
		end
	end)

	stateSyncEvent.OnClientEvent:Connect(function(payload: any)
		renderDaily(panel, payload.daily)
	end)

	task.spawn(function()
		local initialState = getProfileStateFunction:InvokeServer()
		if initialState ~= nil then
			renderDaily(panel, initialState.daily)
		end
	end)
end

return DailyController
