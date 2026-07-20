--!strict
-- ZoneService: fiziksel zone tespiti (MRNG-043). Server-only, D6 server-authority — zone HİÇBİR
-- ZAMAN client'tan alınmaz, yalnız oyuncunun sunucuda ölçülen pozisyonundan türetilir.
-- Placeholder geometri (ADR-009): "default" zonu MEVCUT harita/baseplate alanıdır (0.1'den beri
-- var — ayrı bir Part gerektirmez); "ember_grove" TEK yeni placeholder platform + tabela —
-- iki zonun ayırt edilebilir, gerçek dünya karşılığı budur ("2 zone placeholder geometrisi").
-- Zone dışına ADR-009 final görsel/asset girmez — düz renkli Part + BillboardGui isim etiketi.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ZoneConfig = require(ReplicatedStorage.Shared.ZoneConfig)

local ZoneService = {}

local ZONE_CHECK_INTERVAL_SECONDS = 0.5
local EMBER_GROVE_CENTER = Vector3.new(150, 0.5, 0)
local EMBER_GROVE_SIZE = Vector3.new(40, 1, 40) -- yalnız X/Z yarıçapı konum testinde kullanılır

local playerZone: { [Player]: string } = {}

-- Idempotent: zaten varsa yeniden oluşturmaz (init() birden fazla çağrılabilir senaryolara
-- karşı savunma — ClickDetector attach deseniyle aynı disiplin).
local function ensureEmberGroveGeometry()
	local map = Workspace:WaitForChild("Map")
	if map:FindFirstChild("EmberGroveZone") ~= nil then
		return
	end

	local platform = Instance.new("Part")
	platform.Name = "EmberGroveZone"
	platform.Size = EMBER_GROVE_SIZE
	platform.Position = EMBER_GROVE_CENTER
	platform.Anchored = true
	platform.CanCollide = true
	platform.Material = Enum.Material.Neon
	platform.Color = Color3.fromRGB(200, 90, 30)
	platform.Parent = map

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ZoneLabel"
	billboard.Size = UDim2.new(0, 200, 0, 40)
	billboard.StudsOffset = Vector3.new(0, 6, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = platform

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.SourceSansBold
	label.TextSize = 24
	label.TextColor3 = Color3.fromRGB(255, 200, 140)
	label.TextStrokeTransparency = 0.3
	label.Text = ZoneConfig.Zones.ember_grove.displayName
	label.Parent = billboard
end

-- Basit XZ-kutu içindelik testi (Y'ye duyarsız — zıplama/düşme sırasında zone kaybı olmasın).
local function isWithinEmberGrove(position: Vector3): boolean
	local dx = math.abs(position.X - EMBER_GROVE_CENTER.X)
	local dz = math.abs(position.Z - EMBER_GROVE_CENTER.Z)
	return dx <= EMBER_GROVE_SIZE.X / 2 and dz <= EMBER_GROVE_SIZE.Z / 2
end

local function updateZones()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if rootPart ~= nil then
			playerZone[player] = if isWithinEmberGrove((rootPart :: BasePart).Position)
				then "ember_grove"
				else ZoneConfig.DEFAULT_ZONE_ID
		end
	end
end

-- RollService bu fonksiyonu roll ANINDA çağırır (D6: zone her zaman TAZE ölçülür, client'tan
-- gelen/önbelleklenmiş bir değere güvenilmez). Oyuncu hiç ölçülmediyse (yeni katıldı, ilk
-- Heartbeat tick'i henüz geçmedi) güvenli varsayılan: "default".
function ZoneService.getPlayerZone(player: Player): string
	return playerZone[player] or ZoneConfig.DEFAULT_ZONE_ID
end

function ZoneService.init()
	ensureEmberGroveGeometry()

	Players.PlayerRemoving:Connect(function(player: Player)
		playerZone[player] = nil
	end)

	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accumulator += dt
		if accumulator < ZONE_CHECK_INTERVAL_SECONDS then
			return
		end
		accumulator = 0
		updateZones()
	end)
end

function ZoneService.start()
end

return ZoneService
