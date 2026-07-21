--!strict
-- PerfProbe: performans bütçe ölçüm aracı (MRNG-046, 05_PERFORMANCE_BUDGET.md). Server-only,
-- RunService:IsStudio() korumalı (DevTools emsali — üretimde asla require edilmez). Sunucu
-- bellek/instance sayımlarını örnekler, rapor üretir. Client FPS/gerçek-cihaz ölçümleri bu
-- aracın kapsamı DIŞINDA (gerçek mobil cihaz gerekir — bkz. docs/handoffs/0.4_PERF_REPORT.md
-- "ölçülemedi" notları).

local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local PerfProbe = {}

export type Sample = {
	timestamp: number,
	serverMemoryMb: number,
	playerCount: number,
	workspacePartCount: number,
	soundInstanceCount: number,
	streamingEnabled: boolean,
}

local function assertStudio()
	if not RunService:IsStudio() then
		error("PerfProbe: yalnızca Studio içinde kullanılabilir")
	end
end

local function countParts(root: Instance): number
	local count = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

local function countSounds(): number
	local count = 0
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("Sound") then
			count += 1
		end
	end
	for _, descendant in SoundService:GetDescendants() do
		if descendant:IsA("Sound") then
			count += 1
		end
	end
	return count
end

-- 05 §"Sunucu ve Oturum"/"Dünya ve Streaming" bütçeleri: sunucu belleği, Workspace Part sayısı
-- (≤500 placeholder harita bütçesi), Sound sayısı (≤8), StreamingEnabled durumu.
function PerfProbe.sample(): Sample
	assertStudio()
	return {
		timestamp = os.time(),
		serverMemoryMb = Stats:GetTotalMemoryUsageMb(),
		playerCount = #Players:GetPlayers(),
		workspacePartCount = countParts(Workspace),
		soundInstanceCount = countSounds(),
		streamingEnabled = Workspace.StreamingEnabled,
	}
end

-- 05 §"Karakter ve Mutation Görselleri": "Mutation instance/karakter ≤ 40 ek Instance (tüm
-- slotlar dolu)". MRNG-040'ın CharacterVisualController'ının ürettiği Part (+ WeldConstraint
-- çocuğu) veya FullForm Highlight sayılır.
-- ÖNEMLİ: bu görseller CLIENT-side (LocalScript) oluşturulur, sunucuya/diğer client'lara
-- REPLİKE OLMAZ (Roblox varsayılan davranışı) — bu fonksiyon SUNUCUDAN çağrılırsa her zaman
-- 0 döner (server'ın Character kopyasında bu Instance'lar hiç yok). Anlamlı sonuç için CLIENT
-- datamodel'inden, ilgili oyuncunun kendi görebildiği bir Character referansıyla çağrılmalı.
function PerfProbe.countCharacterEquipInstances(character: Model): number
	assertStudio()
	local count = 0
	for _, descendant in character:GetDescendants() do
		if string.sub(descendant.Name, 1, 16) == "MRNG_EquipVisual" or descendant.Name == "MRNG_FullFormHighlight" then
			count += 1
			count += #descendant:GetChildren() -- ör. WeldConstraint
		end
	end
	return count
end

return PerfProbe
