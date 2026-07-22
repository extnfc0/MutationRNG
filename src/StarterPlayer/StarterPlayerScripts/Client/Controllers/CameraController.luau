--!strict
-- CameraController: MRNG-071 Camera/Game-Feel Pass. Client-only, salt HookBus dinleyicisi.
-- Tek kanca: CAMERA_RARITY_FOCUS (HOOK_CONTRACT.md: yalnız sunucu-geneli nadir duyuru anına
-- bağlı, HER reveal'da DEĞİL). Kamera CFrame'i asla ELE GEÇİRİLMEZ (yeniden konumlandırma/
-- yeniden hedefleme YOK) — yalnız Camera.FieldOfView üzerinde kısa, yumuşak bir "punch-in/out"
-- tweeni. Bu seçim kasıtlı: gerçek CFrame manipülasyonu mobil/konsol/farklı en-boy oranlarında
-- kliplenme ve oyuncu girişini kısa süreliğine de olsa ELE GEÇİRME riski taşır (kullanıcı
-- talimatı: "reveal focus must not remove player control", "no camera clipping"); FOV pulse ise
-- kontrolü hiç kaybetmeden "vurgu" hissi verir ve her cihazda güvenlidir.

local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local RarityConfig = require(game:GetService("ReplicatedStorage").Shared.RarityConfig)
local HookBus = require(script.Parent.Parent.HookBus)
local AccessibilitySettings = require(script.Parent.Parent.AccessibilitySettings)

local CameraController = {}

local BASE_FOV = 70
local activeTween: Tween? = nil

-- MRNG-072: "camera shake must be removable or reducible" — bu projede gerçek CFrame shake YOK,
-- FOV punch tek kamera-hareketi efekti; reduced-motion açıkken TAMAMEN atlanır (kamera BASE_FOV'da
-- sabit kalır, kontrol/CFrame zaten hiç ele geçirilmiyordu).
local function pulseFov(dip: number, duration: number)
	if AccessibilitySettings.isReducedMotion() then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	if activeTween ~= nil then
		activeTween:Cancel()
	end
	camera.FieldOfView = BASE_FOV
	local tweenIn = TweenService:Create(camera, TweenInfo.new(duration * 0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { FieldOfView = BASE_FOV - dip })
	activeTween = tweenIn
	tweenIn:Play()
	tweenIn.Completed:Connect(function(state: Enum.PlaybackState)
		if state ~= Enum.PlaybackState.Completed then
			return
		end
		local tweenOut = TweenService:Create(camera, TweenInfo.new(duration * 0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { FieldOfView = BASE_FOV })
		activeTween = tweenOut
		tweenOut:Play()
	end)
end

function CameraController.init()
	local camera = Workspace.CurrentCamera
	if camera ~= nil then
		BASE_FOV = camera.FieldOfView
	end

	HookBus.connect("CAMERA_RARITY_FOCUS", function(payload: any)
		if payload.kind == "single" and payload.rarityId ~= nil then
			local tier = RarityConfig.ById[payload.rarityId]
			if tier ~= nil then
				-- Rare bu kancayı pratikte tetiklemez (yalnız Epic/Legendary announceGlobal=true),
				-- ama gelecekte değişirse rank'a göre ölçeklenmeye hazır: Epic=küçük, Legendary=daha güçlü.
				local dip = 2 + 2 * (tier.rank - 3)
				pulseFov(math.clamp(dip, 2, 8), 0.35 + 0.1 * tier.rank)
				return
			end
		end
		-- "batch" (birden fazla nadir aynı pencerede) — belirli bir hedef YOK, orta-yoğunluk genel puls.
		pulseFov(4, 0.5)
	end)
end

return CameraController
