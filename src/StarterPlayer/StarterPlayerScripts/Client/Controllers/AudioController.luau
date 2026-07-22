--!strict
-- AudioController: MRNG-070 Audio Pass. Client-only, salt HookBus DİNLEYİCİSİ (D2) — hiçbir
-- gameplay/remote/DataStore koduna dokunmaz, yalnız var olan DONDURULMUŞ hook ID'lerine
-- HookBus.connect() ile bağlanır (CONTRACT_VERSION değişmedi, yeni ID eklenmedi).
--
-- SÖZLEŞME NOTU: HookRegistry.AudioHooks yalnız AUDIO_EQUIP_DEFAULT + AUDIO_RARITY_ANNOUNCE_GLOBAL
-- içerir — "roll sonucu reveal" için AYRI bir AUDIO_REVEAL_* hook'u YOKTUR (kasıtlı: kullanıcı
-- talimatı "hook ID ekleme/yeniden adlandırma/kaldırma YOK"). Reveal sesi bu yüzden VFX_REVEAL_*
-- kancalarına bağlanır — bu kanca kategorisi VFX olarak adlandırılmış olsa da HookBus mekanizması
-- kategori sınırı ZORLAMAZ (yalnız geçerli bir ID ister); aynı fire noktası zaten
-- {mutationId, rarityId} payload'ı taşıdığı için audio dinleyicisi ek bir sözleşme değişikliği
-- OLMADAN bu veriyi tüketebilir. Bu, mevcut dondurulmuş sözleşmeyi ÇİĞNEMEZ, yalnız var olan
-- fire noktasını ikinci bir (audio) amaç için de kullanır.
--
-- Panel aç/kapa, roll-button basma, kilitli-toast sesleri HOOK'A BAĞLI DEĞİLDİR (UI_* kancaları
-- yalnız FTUE highlight içerir) — bunlar UIController içinde doğrudan Sfx.play() ile çalınır
-- (aynı "yeni hook icat etme" kısıtı, D2: saf-UI olayı zaten UIController'da senkron ele alınıyor).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local HookBus = require(script.Parent.Parent.HookBus)
local Sfx = require(script.Parent.Parent.Sfx)

local AudioController = {}

-- Roblox Creator Store, ücretsiz, gerçek asset ID'ler (search_asset ile doğrulandı).
local SFX = {
	REVEAL_SOFT = "rbxassetid://88442833509532", -- ui-simple-button-click: Common/Uncommon, kısık
	REVEAL_CHIME = "rbxassetid://17669541424", -- mixkit-game-magic-hint-962: Rare/Epic
	REVEAL_LEGENDARY = "rbxassetid://128460880879263", -- "Rare Achievement" sting: Legendary
	EQUIP = "rbxassetid://9060788686", -- "Success"
	ANNOUNCE_GLOBAL = "rbxassetid://128460880879263", -- aynı dramatik sting, tam ses
}

-- rank 1..5 -> (assetId, volume, pitch). Common SESSIZ DEĞİL ama kısık/kısa; Legendary belirgin
-- ama "loud/repetitive/fatiguing" yasak (kullanıcı talimatı) — volume 0.7'yi geçmez.
local REVEAL_BY_RANK: { [number]: { id: string, volume: number, pitch: number } } = {
	[1] = { id = SFX.REVEAL_SOFT, volume = 0.25, pitch = 0.95 },
	[2] = { id = SFX.REVEAL_SOFT, volume = 0.35, pitch = 1.05 },
	[3] = { id = SFX.REVEAL_CHIME, volume = 0.45, pitch = 1.0 },
	[4] = { id = SFX.REVEAL_CHIME, volume = 0.55, pitch = 1.08 },
	[5] = { id = SFX.REVEAL_LEGENDARY, volume = 0.65, pitch = 1.0 },
}

function AudioController.init()
	for rarityId, tier in RarityConfig.ById do
		HookBus.connect(`VFX_REVEAL_{rarityId}`, function()
			local spec = REVEAL_BY_RANK[tier.rank] or REVEAL_BY_RANK[1]
			Sfx.play(spec.id, spec.volume, spec.pitch)
		end)
	end

	HookBus.connect("AUDIO_EQUIP_DEFAULT", function(payload: any)
		local entry = payload.mutationId and MutationCatalog.ById[payload.mutationId]
		local rank = if entry then RarityConfig.ById[entry.rarityId].rank else 1
		-- Legendary equip biraz daha belirgin, ama hâlâ kısa/tek atımlık (fatiguing DEĞİL).
		Sfx.play(SFX.EQUIP, 0.3 + 0.05 * rank, 1)
	end)

	HookBus.connect("AUDIO_RARITY_ANNOUNCE_GLOBAL", function()
		Sfx.play(SFX.ANNOUNCE_GLOBAL, 0.6, 1)
	end)
end

return AudioController
