--!strict
-- PityConfig: Pity v1 eşikleri (MRNG-050, D8 "pity override" seam — RNGEngine.roll). SALT VERİ.
-- "Nadir" tanımı RollService/RarityConfig ile AYNI: tier.announceGlobal == true (EPIC/LEGENDARY).
-- Pity sayacı bu tanıma göre artar/sıfırlanır — ayrı bir eşik tanımı İCAT EDİLMEDİ.

export type PityConfigType = {
	threshold: number,
	guaranteedRarityId: string,
}

local PityConfig = {
	-- 50 ardışık EPIC-altı roll sonrası bir sonraki roll GARANTİ EPIC (veya üstü, ama tier
	-- override doğrudan EPIC'i hedefler — LEGENDARY'ye "yükseltme" pity'nin işi değil, yalnız
	-- taban garanti). D8 modifier zincirinde luck/zone SONRASI, mutation-içi seçim ÖNCESİ uygulanır.
	THRESHOLD = 50,
	GUARANTEED_RARITY_ID = "EPIC",
}

table.freeze(PityConfig)

return PityConfig
