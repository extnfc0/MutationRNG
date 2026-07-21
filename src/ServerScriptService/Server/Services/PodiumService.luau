--!strict
-- PodiumService: sergileme podyumları — placeholder dünya geometrisi (MRNG-048). Server-only.
-- Inspect mekanizması (MRNG-041, InspectService) HER karakterin HumanoidRootPart'ına ClickDetector
-- ekler — konumdan BAĞIMSIZDIR. Bu yüzden podyumun kendisi hiçbir özel mantık GEREKTİRMEZ: yalnız
-- oyuncuların "sergilenmek" için durabileceği belirgin bir yer sağlar; "podyumda inspect çalışır"
-- kabulü zaten var olan genel mekanizmanın doğal bir sonucudur (bkz. test kanıtı, commit mesajı).
-- ADR-009 placeholder: düz renkli yükseltilmiş Part + isim tabelası; final görsel/asset 0.6'da
-- (GÖRSEL AGENT KİLİDİ — showcase-photographer 0.6 öncesi çağrılmaz; bu basit Part'lar doğrudan
-- MCP ile kurulur, ZoneService/EmberGroveZone ile AYNI disiplin).

local Workspace = game:GetService("Workspace")

local PodiumService = {}

export type PodiumDef = {
	name: string,
	position: Vector3,
	displayLabel: string,
}

local PODIUMS: { PodiumDef } = {
	{ name = "ShowcasePodium1", position = Vector3.new(40, 1, 40), displayLabel = "Sergileme Podyumu 1" },
	{ name = "ShowcasePodium2", position = Vector3.new(40, 1, -40), displayLabel = "Sergileme Podyumu 2" },
}

local PODIUM_SIZE = Vector3.new(8, 2, 8)

-- Idempotent: zaten varsa yeniden oluşturmaz (ZoneService/InspectService attach deseniyle aynı
-- disiplin — init() birden fazla çağrılabilir senaryolara karşı savunma).
local function ensurePodium(def: PodiumDef, map: Folder)
	if map:FindFirstChild(def.name) ~= nil then
		return
	end

	local platform = Instance.new("Part")
	platform.Name = def.name
	platform.Size = PODIUM_SIZE
	platform.Position = def.position
	platform.Anchored = true
	platform.CanCollide = true
	platform.Material = Enum.Material.Marble
	platform.Color = Color3.fromRGB(220, 210, 190)
	platform.Parent = map

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "PodiumLabel"
	billboard.Size = UDim2.new(0, 180, 0, 36)
	billboard.StudsOffset = Vector3.new(0, 5, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = platform

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.SourceSansBold
	label.TextSize = 18
	label.TextColor3 = Color3.fromRGB(255, 240, 210)
	label.TextStrokeTransparency = 0.3
	label.Text = def.displayLabel
	label.Parent = billboard
end

function PodiumService.init()
	local map = Workspace:WaitForChild("Map") :: Folder
	for _, def in PODIUMS do
		ensurePodium(def, map)
	end
end

function PodiumService.start()
end

return PodiumService
