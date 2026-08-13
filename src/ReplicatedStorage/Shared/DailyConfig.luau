--!strict
-- DailyConfig: günlük görev tipleri (MRNG-044). SALT VERİ. UTC gün sınırı DailyService'te
-- os.time() // SECONDS_PER_UTC_DAY ile hesaplanır (sunucu saati her zaman UTC — Roblox garantisi).

local PotionConfig = require(script.Parent.PotionConfig)

export type DailyObjectiveType = {
	id: string,
	displayName: string,
	target: number,
	rewardShards: number,
	rewardPotionType: string,
	rewardPotionQuantity: number,
}

local DailyConfig = {
	SECONDS_PER_UTC_DAY = 86400,

	-- ROLL_ACTION: her başarılı roll'da +1 (RollService). DISCOVER_ACTION: her GERÇEKTEN yeni
	-- keşifte +1 (RollService, wasDiscovered=false). SALVAGE_ACTION: her başarılı salvage'de +1
	-- (EconomyService). Yeni oyuncu bu üçünden RASTGELE biriyle başlar (DailyService).
	--
	-- rewardPotionType/rewardPotionQuantity: MRNG-085, GEÇİCİ/kasıtlı tematik eşleştirme kararı
	-- (bu görev talimatı) — ROLL_ACTION→POTION_ROLLSPEED, DISCOVER_ACTION→POTION_LUCK,
	-- SALVAGE_ACTION→POTION_SHARDGAIN, hepsi miktar 1. Süre/güç değerleri (MRNG-086) bu dosyanın
	-- kapsamı DIŞINDA.
	ObjectiveTypes = {
		{
			id = "ROLL_ACTION",
			displayName = "5 kez roll yap",
			target = 5,
			rewardShards = 30,
			rewardPotionType = PotionConfig.POTION_ROLLSPEED,
			rewardPotionQuantity = 1,
		},
		{
			id = "DISCOVER_ACTION",
			displayName = "2 yeni mutasyon keşfet",
			target = 2,
			rewardShards = 60,
			rewardPotionType = PotionConfig.POTION_LUCK,
			rewardPotionQuantity = 1,
		},
		{
			id = "SALVAGE_ACTION",
			displayName = "3 mutasyon parçala",
			target = 3,
			rewardShards = 25,
			rewardPotionType = PotionConfig.POTION_SHARDGAIN,
			rewardPotionQuantity = 1,
		},
	} :: { DailyObjectiveType },
}

for _, objectiveType in DailyConfig.ObjectiveTypes do
	table.freeze(objectiveType)
end
table.freeze(DailyConfig.ObjectiveTypes)
table.freeze(DailyConfig)

return DailyConfig
