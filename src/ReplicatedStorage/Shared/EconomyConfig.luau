--!strict
-- Ekonomi/monetization değerleri (MRNG-030/031, ADR-011). Gameplay koduna hardcode edilmez;
-- EconomyService/ProgressionService bu tabloları okur. SALT VERİ; davranış içermez.
-- Kalibrasyon: tools/economy_sim.luau (MRNG-036) ile playtest verisi olmadan öngörülen
-- başlangıç değerleri — 0.3 DoD'sinde bilanço bandına göre ayarlanabilir (kod değişikliği
-- gerektirmez, yalnız bu dosyadaki sayılar).

local Types = require(script.Parent.Types)

export type UpgradeCurve = {
	baseCost: number, -- seviye 0 -> 1 maliyeti (Shards, pozitif tamsayı)
	growth: number, -- her seviyede maliyet çarpanı (>1)
	maxLevel: number, -- bu seviyede PurchaseUpgradeRequest MAX_LEVEL ile reddedilir
}

export type UpgradeId = "Luck" | "RollSpeed" | "Storage" | "ShardGain" | "PotionDuration" | "PotionStrength"

local EconomyConfig = {
	-- Salvage: envanterden bir MUT_* örneği düşer, rarity'ye göre Shards kazandırır.
	SALVAGE_VALUE_BY_RARITY = {
		COMMON = 5,
		UNCOMMON = 15,
		RARE = 50,
		EPIC = 200,
		LEGENDARY = 1000,
	} :: { [Types.RarityId]: number },

	-- Upgrade maliyet eğrileri: cost(level) = floor(baseCost * growth^level), level = mevcut seviye (0-indexed).
	-- Kalibrasyon (MRNG-036, tools/economy_sim.luau): Luck BİLEREK 1 saatlik üst-sınır (cooldown-
	-- bound maksimum roll oranı) senaryosunda bile maxLevel'a ulaşmaz — RNG'yi doğrudan güçlendiren
	-- "prestij" hattı, çok oturumlu bir hedef olarak tasarlandı. RollSpeed/Storage QoL hatları
	-- olduğundan aynı üst-sınır senaryoda maxlanabilir (kabul edilebilir — bkz. economy_sim raporu).
	UPGRADES = {
		Luck = { baseCost = 100, growth = 1.30, maxLevel = 20 },
		RollSpeed = { baseCost = 150, growth = 1.22, maxLevel = 15 },
		Storage = { baseCost = 200, growth = 1.24, maxLevel = 10 },
		-- MRNG-084: Shard Gain — baseCost/growth/maxLevel spec-KARARLI (18_0_7_ECONOMY_REVIEW_SPEC.md
		-- §13b: "baseCost=150, growth=1.28, maxLevel=15, her seviye +2%, maxLevel'da toplam +30%").
		-- Yine de GEÇİCİ işaretlidir (diğer 0.7 ekonomi sabitleri gibi motor-içi doğrulama bekliyor,
		-- bkz. MRNG-080/082 emsali).
		ShardGain = { baseCost = 150, growth = 1.28, maxLevel = 15 },
		-- MRNG-084: Potion Duration — GEÇİCİ, spec kaynağı YOK. maxLevel=10 Potion Strength ile
		-- simetri için seçildi; baseCost/growth RollSpeed-Storage arası bir QoL eğrisi olacak şekilde
		-- tahmin edildi. Seviye-başına gerçek süre etkisi TANIMSIZ — MRNG-086 (potion sistemi) bu
		-- etkiyi tasarladığında kalibre edilecek.
		PotionDuration = { baseCost = 175, growth = 1.24, maxLevel = 10 },
		-- MRNG-084: Potion Strength — maxLevel=10 spec-KARARLI (18_0_7_ECONOMY_REVIEW_SPEC.md §9:
		-- "POTION_CAP = 0.10, Potion Strength upgrade'inin maxLevel=10'da ulaşılan tavan"). baseCost/
		-- growth GEÇİCİ (PotionDuration ile aynı, ayırt edici bir kararın henüz gerekçesi yok).
		PotionStrength = { baseCost = 175, growth = 1.24, maxLevel = 10 },
	} :: { [UpgradeId]: UpgradeCurve },

	-- MRNG-032: her Luck seviyesi RNG'ye eklediği ek "etkin ağırlık" oranı (D8 önbellekli
	-- tablo formülü EconomyService/RNGEngine'de uygulanır; burada yalnız katsayı).
	LUCK_BONUS_PER_LEVEL = 0.02, -- seviye başına nadir katmanlara %2 göreli kayma

	-- MRNG-084: Shard Gain upgrade bonusu (18_0_7_ECONOMY_REVIEW_SPEC.md §13b). Salvage'daki
	-- shardsGained'e ADDITIVE çarpan olarak uygulanır: combinedBonus = min(SHARD_GAIN_HARD_CAP,
	-- SHARD_GAIN_BONUS_PER_LEVEL*shardGainLevel + potionBonus). potionBonus şimdilik 0 (Shard Gain
	-- Potion henüz YOK) — MRNG-086 bu terimi TOPLAMSAL ekleyecek, buradaki sabitler DEĞİŞMEYECEK
	-- (TOTAL_HARD_CAP/ZONE_CAP'teki aynı desen, yukarıdaki yorum).
	SHARD_GAIN_BONUS_PER_LEVEL = 0.02,
	SHARD_GAIN_HARD_CAP = 0.45,

	-- MRNG-082: zone-luck terimi sabitleri (18_0_7_ECONOMY_REVIEW_SPEC.md §9-12). LuckMath bu
	-- değerleri okur: combined = min(TOTAL_HARD_CAP, LUCK_BONUS_PER_LEVEL*luckLevel + zoneBonusTerm).
	-- zoneBonusTerm(n) = ZONE_CAP * (1 - 1/(1 + ZONE_K*n)) — genuinely diminishing returns,
	-- asimptotik olarak ZONE_CAP'e yaklaşır, asla aşmaz. Bu üç sabit luck+zone terimi için ARTIK
	-- FİNALDİR (motor-içi doğrulama tamamlandı, MRNG-082). Gelecek potion terimi TOPLAMSAL eklenir
	-- ve TOTAL_HARD_CAP zaten onu hesaba katar — potion geldiğinde buradaki sayılar DEĞİŞMEZ.
	ZONE_CAP = 0.12,
	ZONE_K = 1.2,
	TOTAL_HARD_CAP = 0.55,

	-- MRNG-081: zone-kilit eşikleri (ZoneProgressionService okur). "default" (Ana Kavşak) hiç
	-- görünmez — kalıcı erişilebilir, unlock kaydı gerektirmez. thresholdRolls =
	-- data.lifetimeRollCount karşı sınanır (18_0_7_ECONOMY_REVIEW_SPEC.md §13, TEK bileşen: roll
	-- sayısı — koleksiyon/shards/luck EKLENMEDİ, "aşırı bileşik ilk-kilit YASAK" kısıtı).
	-- DOĞRULAMA (motor-içi, gerçek Config.luau'ya karşı — MRNG-080'in yapması beklenen ama
	-- fiilen yapılmamış kontrol, burada tamamlandı): ROLL_COOLDOWN_SECONDS=2sn ⇒ 100 roll
	-- cooldown-bound teorik minimum = 200sn = 3.33dk — ekonomi spec'inin "3.3 dk" tahminiyle
	-- BİREBİR eşleşiyor (spec Node-mirror simülasyonu değil, gerçek Config sabitini kullanmış).
	-- Bu eşik RNG/luck/tier olasılıklarına bağlı DEĞİL (salt roll-istek SAYISI), bu yüzden
	-- TOTAL_HARD_CAP/ZONE_CAP gibi diğer GEÇİCİ sabitlerin gerektirdiği tam ekonomi simülasyonu
	-- (MRNG-082+ kapsamı) bu sayı için gerekmez.
	ZONE_UNLOCK = {
		ember_grove = { thresholdRolls = 100 },
	} :: { [string]: { thresholdRolls: number } },
}

table.freeze(EconomyConfig.SALVAGE_VALUE_BY_RARITY)
for _, curve in EconomyConfig.UPGRADES do
	table.freeze(curve)
end
table.freeze(EconomyConfig.UPGRADES)
for _, def in EconomyConfig.ZONE_UNLOCK do
	table.freeze(def)
end
table.freeze(EconomyConfig.ZONE_UNLOCK)

-- luau-reviewer bulgusu (MRNG-082, F2): regression-zero (zoneUnlockedCount=0) yalnız Luck
-- maxLevel'in tek başına TOTAL_HARD_CAP'i aşmamasına ÖRTÜK olarak bağlıdır — bu bağlantıyı
-- sessiz bırakmak yerine burada zorunlu kılınır (Luck maxLevel veya LUCK_BONUS_PER_LEVEL ileride
-- yükseltilirse, zone'u hiç açmamış yüksek-luck oyuncuların odds'unu sessizce değiştirmesin).
assert(
	EconomyConfig.UPGRADES.Luck.maxLevel * EconomyConfig.LUCK_BONUS_PER_LEVEL <= EconomyConfig.TOTAL_HARD_CAP,
	"EconomyConfig: Luck maxLevel*LUCK_BONUS_PER_LEVEL TOTAL_HARD_CAP'i aşıyor - zone=0 regresyon garantisi bozulur"
)

-- MRNG-084: yukarıdaki desenin Shard Gain eşdeğeri — ShardGain maxLevel veya
-- SHARD_GAIN_BONUS_PER_LEVEL ileride yükseltilirse SHARD_GAIN_HARD_CAP'i sessizce aşmasın.
assert(
	EconomyConfig.UPGRADES.ShardGain.maxLevel * EconomyConfig.SHARD_GAIN_BONUS_PER_LEVEL <= EconomyConfig.SHARD_GAIN_HARD_CAP,
	"EconomyConfig: ShardGain maxLevel*SHARD_GAIN_BONUS_PER_LEVEL SHARD_GAIN_HARD_CAP'i aşıyor"
)

table.freeze(EconomyConfig)

return EconomyConfig
