--!strict
-- TitleConfig: koleksiyon sayısına göre unvan (titles v1, MRNG-042). SALT VERİ + saf türeme
-- fonksiyonu. PERSIST EDİLMEZ — mevcut collectionDiscovered alanından HER ZAMAN türetilir
-- (D7: yeni şema alanı/migration gerekmez, 06_VERSION_ROADMAP'in "v2→v3 titles" varsayımı
-- bu yüzden burada uygulanmadı — repo'daki yerleşik kural: ProfileStore:Reconcile() ile
-- otomatik dolan katkısal alanlar şemaVersion artışı gerektirmez, bkz. Migrations.luau
-- shards/progression/collectionDiscovered örneği; titles hiç persist edilmediğinden bu
-- kuralın bile ötesinde — sıfır şema etkisi).
-- Eşikler MutationCatalog.TOTAL_COUNT'a ORANLA tanımlanır — katalog büyüdükçe (0.4/0.5 içerik
-- pipeline'ı) sabit kalması gerekmez.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)

export type TitleDef = {
	id: string,
	displayName: string,
	minRatio: number, -- 0..1: collectionDiscovered sayısı / TOTAL_COUNT bu eşiği geçmeli
}

local TitleConfig = {
	-- Artan minRatio sırasında; son geçerli eşleşme kullanılır (bkz. getTitleForCount).
	Tiers = {
		{ id = "NEWCOMER", displayName = "Yeni Başlayan", minRatio = 0 },
		{ id = "COLLECTOR", displayName = "Koleksiyoncu", minRatio = 0.2 },
		{ id = "EXPERT", displayName = "Uzman Koleksiyoncu", minRatio = 0.5 },
		{ id = "MASTER", displayName = "Usta Koleksiyoncu", minRatio = 0.8 },
		{ id = "COMPLETIONIST", displayName = "Tamamlayıcı", minRatio = 1.0 },
	} :: { TitleDef },
}

function TitleConfig.getTitleForCount(discoveredCount: number): TitleDef
	local ratio = if MutationCatalog.TOTAL_COUNT > 0 then discoveredCount / MutationCatalog.TOTAL_COUNT else 0
	local current = TitleConfig.Tiers[1]
	for _, tier in TitleConfig.Tiers do
		if ratio >= tier.minRatio then
			current = tier
		end
	end
	return current
end

for _, tier in TitleConfig.Tiers do
	table.freeze(tier)
end
table.freeze(TitleConfig.Tiers)
table.freeze(TitleConfig)

return TitleConfig
