--!strict
-- AnimationController: MRNG-068 Animation Pass (karakter/rig sunumu). Client-only, salt HookBus
-- dinleyicisi — mevcut Animate/Humanoid state makinesini DEĞİŞTİRMEZ, yalnız ADDİTİF, kısa,
-- Action-öncelikli bir AnimationTrack oynatır (Roblox'un kendi emote mekanizmasıyla AYNI desen —
-- "core character animation systems'i DEĞİŞTİRME" kuralına uyar: hiçbir Animate script'i, hiçbir
-- Humanoid state'i ELLE değiştirilmez, yalnız üstüne kısa bir AnimationTrack biner ve kendiliğinden
-- biter).
--
-- Kullanılan animasyon ID'leri Roblox'un KENDİ varsayılan R15 emote setidir (her default rig'te
-- zaten mevcut, Studio'nun kendi Animate script'i tarafından kullanılan resmi ID'ler) — üçüncü
-- taraf/telifli içerik DEĞİL, "gerçek asset ID uydurma" yasağını ihlal etmez.
--
-- Rarity ölçeklendirmesi (kullanıcı talimatı): Common/Uncommon = JEST YOK (restrained, "fast").
-- Rare = küçük jest. Epic/Legendary = daha belirgin ama Roblox'un kendi emote süresiyle sınırlı
-- (~1.5-3s) — "frustrating" olacak kadar UZAMAZ.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local HookBus = require(script.Parent.Parent.HookBus)

local AnimationController = {}

-- Roblox varsayılan R15 emote animasyonları (her default Animate script'inde zaten kayıtlı).
local GESTURE_BY_RANK: { [number]: string } = {
	[3] = "rbxassetid://507770453", -- Point (Rare)
	[4] = "rbxassetid://507770239", -- Wave (Epic)
	[5] = "rbxassetid://507770677", -- Cheer (Legendary)
}

local function playGesture(animationId: string)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and (humanoid :: Humanoid):FindFirstChildOfClass("Animator")
	if animator == nil then
		return
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = animationId
	local ok, track = pcall(function()
		return (animator :: Animator):LoadAnimation(anim)
	end)
	if not ok or track == nil then
		return
	end
	track.Priority = Enum.AnimationPriority.Action
	track:Play(0.15)
end

function AnimationController.init()
	HookBus.connect("ANIM_ROLL_REVEAL", function(payload: any)
		local tier = payload.rarityId and RarityConfig.ById[payload.rarityId]
		if tier == nil then
			return
		end
		local gestureId = GESTURE_BY_RANK[tier.rank]
		if gestureId ~= nil then
			playGesture(gestureId)
		end
	end)

	-- MRNG-068: equip görsel geri bildirimi CharacterVisualController'daki parça spawn-tween'i
	-- ile karşılanıyor (bkz. o dosya) — burada AYRICA tam-vücut jesti OYNATILMAZ; equip Backpack
	-- panelinden art arda tıklanabildiği için tekrarlı jest "childish"/yorucu olurdu.
end

return AnimationController
