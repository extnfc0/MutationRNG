--!strict
-- DailyConfig: günlük görev tipleri (MRNG-044). SALT VERİ. UTC gün sınırı DailyService'te
-- os.time() // SECONDS_PER_UTC_DAY ile hesaplanır (sunucu saati her zaman UTC — Roblox garantisi).

export type DailyObjectiveType = {
	id: string,
	displayName: string,
	target: number,
	rewardShards: number,
}

local DailyConfig = {
	SECONDS_PER_UTC_DAY = 86400,

	-- ROLL_ACTION: her başarılı roll'da +1 (RollService). DISCOVER_ACTION: her GERÇEKTEN yeni
	-- keşifte +1 (RollService, wasDiscovered=false). SALVAGE_ACTION: her başarılı salvage'de +1
	-- (EconomyService). Yeni oyuncu bu üçünden RASTGELE biriyle başlar (DailyService).
	ObjectiveTypes = {
		{ id = "ROLL_ACTION", displayName = "5 kez roll yap", target = 5, rewardShards = 30 },
		{ id = "DISCOVER_ACTION", displayName = "2 yeni mutasyon keşfet", target = 2, rewardShards = 60 },
		{ id = "SALVAGE_ACTION", displayName = "3 mutasyon parçala", target = 3, rewardShards = 25 },
	} :: { DailyObjectiveType },
}

for _, objectiveType in DailyConfig.ObjectiveTypes do
	table.freeze(objectiveType)
end
table.freeze(DailyConfig.ObjectiveTypes)
table.freeze(DailyConfig)

return DailyConfig
