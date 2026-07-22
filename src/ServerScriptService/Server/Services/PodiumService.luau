--!strict
-- PodiumService: sergileme podyumları (MRNG-048, MRNG-073 final pass). Server-only.
-- Inspect mekanizması (MRNG-041, InspectService) HER karakterin HumanoidRootPart'ına ClickDetector
-- ekler — konumdan BAĞIMSIZDIR. Bu yüzden podyumun kendisi hiçbir özel mantık GEREKTİRMEZ: yalnız
-- oyuncuların "sergilenmek" için durabileceği belirgin bir yer sağlar; "podyumda inspect çalışır"
-- kabulü zaten var olan genel mekanizmanın doğal bir sonucudur (bkz. test kanıtı, commit mesajı).
-- MRNG-073: eski placeholder-görünümlü YÜZEN BillboardGui isim tabelası ("Sergileme Podyumu 1/2")
-- KALDIRILDI — ekran görüntülerinde debug-metni gibi okunuyordu (kullanıcı talimatı). Yerine Art
-- Direction Bible §16 "Catalogue Mark" motifiyle tutarlı, RollStation Specimen Ring diliyle aynı
-- kısık altın-halka inlay eklendi — dünyaya gömülü, metin İÇERMEYEN bir sunum işareti.

local Workspace = game:GetService("Workspace")

local PodiumService = {}

export type PodiumDef = {
	name: string,
	position: Vector3,
}

local PODIUMS: { PodiumDef } = {
	{ name = "ShowcasePodium1", position = Vector3.new(40, 1, 40) },
	{ name = "ShowcasePodium2", position = Vector3.new(40, 1, -40) },
}

local PODIUM_SIZE = Vector3.new(8, 2, 8)
local CATALOGUE_MARK_COLOR = Color3.fromRGB(210, 170, 100) -- ACCENT_STROKE ile aynı restrained altın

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

	-- MRNG-073: metin YOK — dünyaya gömülü kısık bir "Catalogue Mark" halka inlay'i (Specimen
	-- Ring/Facet Seam ile AYNI restrained-glow dili, §16). Podyum üst yüzeyine gömülü ince bir
	-- Neon halka; kalıcı ama SÖNÜK (RollStation Ring'in aksine "sürekli açık" bir sunum aracı
	-- DEĞİL, yalnız sabit bir zemin işareti — bu yüzden PointLight/parlama EKLENMEDİ).
	local mark = Instance.new("Part")
	mark.Name = "CatalogueMark"
	mark.Shape = Enum.PartType.Cylinder
	mark.Size = Vector3.new(0.08, PODIUM_SIZE.Z * 0.5, PODIUM_SIZE.X * 0.5)
	mark.CFrame = CFrame.new(def.position + Vector3.new(0, PODIUM_SIZE.Y / 2 + 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90))
	mark.Anchored = true
	mark.CanCollide = false
	mark.Material = Enum.Material.Neon
	mark.Color = CATALOGUE_MARK_COLOR
	mark.Transparency = 0.55
	mark.Parent = map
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
