--!strict
-- Paylaşılan Luau tip tanımları (MRNG-003). Salt tip modülü; çalışma zamanı davranışı içermez.
-- Sahiplik: ReplicatedStorage/Shared — hem server hem client görür (03 §D2).

export type RarityId = "COMMON" | "UNCOMMON" | "RARE" | "EPIC" | "LEGENDARY"

export type Slot = "Head" | "Torso" | "Arms" | "Legs" | "Aura" | "FullForm"

export type RarityConfigEntry = {
	id: RarityId,
	displayName: string,
	-- Ordinal sıra: 1 = en yaygın, artan değer = daha nadir. Pity eşik hesapları bu alanı kullanır.
	rank: number,
	-- POZİTİF TAMSAYI (ADR-005: float yasak). Katman seçimi kümülatif tierWeight aralığından yapılır.
	tierWeight: number,
	color: Color3,
	-- Bu katman ve üstündeki sonuçlar sunucu genelinde duyurulur mu (RarityConfig duyuru eşiği).
	announceGlobal: boolean,
}

export type MutationAssets = {
	accessory: number, -- 0 = placeholder (0.6'da dolar)
	texture: number,
}

export type MutationHooks = {
	-- HookRegistry'de kayıtlı ID'ler (MRNG-013). API sözleşmesi DEĞİL, kelime hazinesi
	-- referansı; gerçek event davranışı 0.5'te HookBus ile dondurulur (MRNG-053).
	reveal: string, -- HookRegistry.RevealHooks üyesi
	equip: { string }, -- HookRegistry.EquipHooks alt kümesi (boş olabilir)
}

export type PlayerProfileData = {
	-- Şema v1 (MRNG-022, D7). Migrations.luau bu sürümü CURRENT_VERSION ile karşılaştırır.
	schemaVersion: number,
	inventory: { string }, -- MUT_* id listesi; 0.1'deki oturum-içi envanterin kalıcı hali
	createdAt: number, -- os.time(); profil ilk oluşturulduğunda sabitlenir
	-- MRNG-023/024: Slot -> equip edilmiş MUT_* id. Yeni alan (yapısal değişiklik değil);
	-- Profile:Reconcile() ile eski profillere otomatik dolar (schemaVersion artışı gerekmez).
	-- ADR-002: equip hiçbir gameplay etkisi vermez, salt kozmetik/sosyal state.
	equipped: { [string]: string },
	-- MRNG-030: oyun içi para birimi (salvage geliri, upgrade harcaması). Yeni alan, Reconcile
	-- ile eski profillere otomatik 0 dolar.
	shards: number,
	-- MRNG-031: üç upgrade hattının seviyesi (0 = yükseltilmemiş taban). ADR-011: bu alan yalnız
	-- SEVİYE tutar; seviye->etki dönüşümü EconomyConfig'ten okunur, hardcode edilmez.
	progression: {
		luckLevel: number,
		rollSpeedLevel: number,
		storageLevel: number,
		shardGainLevel: number,
		potionDurationLevel: number,
		potionStrengthLevel: number,
	},
	-- MRNG-033: bugüne kadar keşfedilen MUT_* id kümesi. inventory'den BAĞIMSIZ — salvage ile
	-- envanterden düşse bile keşif kalıcıdır (collection asla küçülmez).
	collectionDiscovered: { [string]: boolean },
	-- MRNG-044: günlük görev. Yeni alan (yapısal değişiklik DEĞİL — shards/progression/
	-- collectionDiscovered ile AYNI emsal); Profile:Reconcile() eski profillere otomatik
	-- doldurur, schemaVersion artışı GEREKMEZ (bkz. Migrations.luau, DailyService.luau).
	daily: {
		objectiveType: string, -- DailyConfig.ObjectiveTypes[].id
		progress: number,
		target: number,
		rewardShards: number,
		rewardClaimed: boolean,
		utcDay: number, -- os.time() // 86400; değişince yeni objektif atanır (UTC reset)
	},
	-- MRNG-050: pity sayacı. GERÇEK yapısal alan — schemaVersion v1→v2 migration ile eklendi
	-- (additive-Reconcile KISAYOLU BİLEREK KULLANILMADI; kullanıcı talimatı: gerçek migration
	-- egzersizi, bkz. Migrations.luau steps[1]).
	pity: {
		rollsSinceRare: number, -- EPIC+ (announceGlobal) gelmeyen ardışık roll sayısı
	},
	-- MRNG-051: işlenmiş satın alma makbuzları (ProcessReceipt idempotency — aynı purchaseId
	-- iki kez grant edilemez). Sınırsız büyümeyi önlemek için MonetizationService periyodik
	-- olarak eski kayıtları budar (bkz. MonetizationConfig.RECEIPT_RETENTION_SECONDS).
	receipts: {
		[string]: { grantedAt: number },
	},
	-- MRNG-081. Key = zone id. "default" (Ana Kavşak) bu tabloda hiç görünmez — her zaman
	-- erişilebilir. Kalıcı: bir kez true olan asla false'a dönmez.
	unlockedZones: { [string]: boolean },
	-- MRNG-085. Key = potion tipi id (POTION_LUCK / POTION_ROLLSPEED / POTION_SHARDGAIN).
	-- Value = sahip olunan, henüz aktifleştirilmemiş adet.
	potionInventory: { [string]: number },
	-- MRNG-086. Key = "{potionType}:{activationSeq}" (ör. "POTION_LUCK:1"). expiresAt
	-- sunucu-üretimli os.time() + duration; offline'da durmaz.
	activePotions: {
		[string]: { expiresAt: number, potionType: string },
	},
	-- MRNG-085. `receipts` ile AYNI şekil ama TAMAMEN AYRI namespace (ProcessReceipt'in
	-- dokunmadığı bir yer). Key formatı kaynağa göre değişir, ör. "daily:{utcDay}".
	potionGrantLog: {
		[string]: { grantedAt: number },
	},
	-- MRNG-081: kalıcı ömür-boyu roll sayacı — zone-unlock eşiği (EconomyConfig.ZONE_UNLOCK) bu
	-- alanı okur. Yeni bir "grinding currency" DEĞİL, MEVCUT roll event'inin sayımı (master plan
	-- kabul kriteri). Yapısal değişiklik değil (yalnız yeni skaler alan) — "equipped"/"shards"/
	-- "daily" emsaliyle AYNI şekilde Profile:Reconcile() ile otomatik dolar, schemaVersion artışı
	-- GEREKMEDİ (bkz. Migrations.luau yorumu, satır 4-6).
	lifetimeRollCount: number,
}

export type Mutation = {
	id: string, -- "MUT_*" kalıcı stable ID; asla değişmez
	displayName: string,
	rarityId: RarityId,
	-- POZİTİF TAMSAYI; katman İÇİ ağırlık (ADR-005: P(m) = P(tier) * weight / Σ katman weight).
	weight: number,
	slot: Slot,
	incompatibleWith: { string }, -- slot dışı özel çakışma listesi (MUT_* ID'leri)
	assets: MutationAssets,
	hooks: MutationHooks,
}

local Types = {}

return Types
