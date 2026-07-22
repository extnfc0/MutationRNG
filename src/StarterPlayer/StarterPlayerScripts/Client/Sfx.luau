--!strict
-- Sfx: tek-atımlık ses çalma yardımcı fonksiyonu (MRNG-070). Client-only, salt UTILITY —
-- HookBus/HookRegistry sözleşmesinin BİR PARÇASI DEĞİL (D2: hook mekanizması ayrı, bu yalnız
-- "bir asset ID'yi çal ve temizle" işlevi). UIController (panel/roll-button/locked-toast gibi
-- HOOK'A BAĞLI OLMAYAN saf UI olayları) ve AudioController (hook'a bağlı SFX) ORTAK olarak
-- kullanır — iki yerde aynı 6 satırı tekrarlamamak için (D2).
-- Kullanılan tüm asset ID'leri Roblox Creator Store'dan (ücretsiz, gerçek) alınmıştır —
-- CLAUDE.md/MutationCatalog disiplini: "Gerçek Roblox asset ID'si UYDURULMAZ".

local SoundService = game:GetService("SoundService")

local Sfx = {}

function Sfx.play(assetId: string, volume: number?, pitch: number?)
	local sound = Instance.new("Sound")
	sound.SoundId = assetId
	sound.Volume = volume or 0.5
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	sound:Play()
	-- SoundId bulunamazsa/yüklenemezse Ended asla ateşlenmeyebilir — güvenlik ağı temizliği.
	task.delay(8, function()
		if sound.Parent ~= nil then
			sound:Destroy()
		end
	end)
end

return Sfx
