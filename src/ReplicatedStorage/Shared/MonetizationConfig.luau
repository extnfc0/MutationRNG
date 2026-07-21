--!strict
-- Monetization ürün-ID tablosu (MRNG-051, ADR-011). SALT VERİ; davranış içermez.
-- productId alanları BİLEREK nil — ADR-011 korunan kural: "GamePass/Developer Product OLUŞTURMA
-- yalnız açık kullanıcı talimatıyla". Bu tablo, ürünler gerçekten oluşturulduğunda productId
-- alanlarının doldurulacağı contract iskeletidir (MonetizationService bu tabloyu ProductId'ye
-- göre eşleştirir; productId nil olduğu sürece hiçbir gerçek satın alma bu kayıtla eşleşemez).

export type ProductKind = "DeveloperProduct" | "GamePass"

-- grantType: hangi grant uygulanacağını belirtir. SHARDS DIŞINDAKİLER (kalıcı gamepass
-- bonusları) MonetizationService'te BİLEREK henüz uygulanmıyor — ADR-011'in "Luck hesaplama
-- contract'ı" (Base/Progression/Permanent Gamepass/Temporary Boost/Premium Pass/Event Luck
-- stack sırası) ayrı bir tasarım kararı gerektirir, MRNG-051 kapsamı DEĞİLDİR. Buradaki tablo
-- yalnız kayıt/idempotency altyapısı + ürün sözlüğü içindir.
export type GrantType = "SHARDS" | "PERMANENT_LUCK" | "PERMANENT_ROLL_SPEED" | "PERMANENT_STORAGE" | "PERMANENT_AUTO_ROLL"

export type ProductEntry = {
	internalId: string, -- stable, kod-içi referans (productId'den BAĞIMSIZ — ürün henüz yok)
	productId: number?, -- Roblox Developer Product/GamePass Id'si; ürün oluşturulunca doldurulur
	kind: ProductKind,
	grantType: GrantType,
	amount: number?, -- yalnız miktar gerektiren grantType'lar (örn. SHARDS) için
	displayName: string,
}

local MonetizationConfig = {
	-- ADR-011 §"Desteklenmesi gereken ürün contract'ları" listesinden — iskelet, tam liste değil
	-- (Premium Pass/Seasonal Pass/Starter Bundle gibi çok-ödüllü paketler ayrı tasarım gerektirir,
	-- MRNG-051 kapsamı dışı; burada yalnız TEKİL grant'li basit örnekler + gamepass placeholder'ları).
	Products = {
		SHARD_PACK_SMALL = {
			internalId = "SHARD_PACK_SMALL",
			productId = nil,
			kind = "DeveloperProduct",
			grantType = "SHARDS",
			amount = 500,
			displayName = "Küçük Shard Paketi",
		},
		SHARD_PACK_LARGE = {
			internalId = "SHARD_PACK_LARGE",
			productId = nil,
			kind = "DeveloperProduct",
			grantType = "SHARDS",
			amount = 2500,
			displayName = "Büyük Shard Paketi",
		},
		PERMANENT_LUCK_GAMEPASS = {
			internalId = "PERMANENT_LUCK_GAMEPASS",
			productId = nil,
			kind = "GamePass",
			grantType = "PERMANENT_LUCK",
			amount = nil,
			displayName = "Kalıcı Luck",
		},
		PERMANENT_ROLL_SPEED_GAMEPASS = {
			internalId = "PERMANENT_ROLL_SPEED_GAMEPASS",
			productId = nil,
			kind = "GamePass",
			grantType = "PERMANENT_ROLL_SPEED",
			amount = nil,
			displayName = "Kalıcı Roll Hızı",
		},
		PERMANENT_STORAGE_GAMEPASS = {
			internalId = "PERMANENT_STORAGE_GAMEPASS",
			productId = nil,
			kind = "GamePass",
			grantType = "PERMANENT_STORAGE",
			amount = nil,
			displayName = "Kalıcı Depo",
		},
		AUTO_ROLL_GAMEPASS = {
			internalId = "AUTO_ROLL_GAMEPASS",
			productId = nil,
			kind = "GamePass",
			grantType = "PERMANENT_AUTO_ROLL",
			amount = nil,
			displayName = "Auto Roll",
		},
	} :: { [string]: ProductEntry },

	-- MRNG-051 kullanıcı kuralı 5: receipt geçmişinin sınırsız büyümesi engellenir. Roblox
	-- ProcessReceipt replay'i pratikte çok kısa pencerede olur (retry'ler NotProcessedYet
	-- döndükçe tekrarlanır, birkaç gün içinde durur); 180 gün güvenlik payı olarak seçildi —
	-- gerçek satın alma hacmi/DataStore boyutu kısıtı ortaya çıkarsa bu sayı küçültülebilir
	-- (yalnız bu config değişir, kod değişmez).
	RECEIPT_RETENTION_SECONDS = 60 * 60 * 24 * 180,
}

for _, entry in MonetizationConfig.Products do
	table.freeze(entry)
end
table.freeze(MonetizationConfig.Products)
table.freeze(MonetizationConfig)

return MonetizationConfig
