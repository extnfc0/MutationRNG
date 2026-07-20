--!strict
-- ZoneConfig: zone tanımları + zone-bazlı mutation havuzu (MRNG-043). SALT VERİ.
-- "default" zone HER ZAMAN tüm kataloğu içerir (kısıtlama yok) — RollService/AnalyticsService'in
-- 0.3'ten beri kullandığı ZONE_DEFAULT placeholder'ının gerçek karşılığıdır (fiziksel zone
-- sistemi olmadığı için o zamana kadar sabitti). Yeni "ember_grove" zonu KISITLI bir havuz —
-- boş-havuz fallback davranışını (RNGEngine) gerçek/test edilebilir kılmak için kasten dar
-- tutuldu (yalnız 4 mutasyon; diğer tüm mutasyonlar bu zonda ÇIKMAZ, global pool'a düşülmez —
-- bu zonun havuzu asla boşalmaz, dolayısıyla RNGEngine'in "boş pool -> global fallback" yolu
-- fuzz/edge-case testinde AYRICA sıfır-eleman senaryosuyla tetiklenir, bkz. tools/).

export type ZoneDef = {
	id: string,
	displayName: string,
	-- nil = kısıtlama yok (tüm katalog). Boş olmayan set ise YALNIZ bu ID'ler bu zonda çıkar.
	enabledMutationIds: { [string]: boolean }?,
}

local ZoneConfig = {
	DEFAULT_ZONE_ID = "default",
	Zones = {
		default = {
			id = "default",
			displayName = "Ana Alan",
			enabledMutationIds = nil,
		},
		ember_grove = {
			id = "ember_grove",
			displayName = "Kor Korusu",
			enabledMutationIds = {
				MUT_EMBER_AURA = true,
				MUT_MAGMA_FISTS = true,
				MUT_CRYSTAL_SKULL = true,
				MUT_GILDED_VEINS = true,
			},
		},
	} :: { [string]: ZoneDef },
}

for _, zone in ZoneConfig.Zones do
	if zone.enabledMutationIds ~= nil then
		table.freeze(zone.enabledMutationIds)
	end
	table.freeze(zone)
end
table.freeze(ZoneConfig.Zones)
table.freeze(ZoneConfig)

return ZoneConfig
