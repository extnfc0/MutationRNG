--!strict
-- MutationCatalog v1 (MRNG-005; hooks alanı MRNG-013). TEK kaynak: tüm mutation tanımları bu dosyada (D4).
-- SALT VERİ + saf lookup; fonksiyon/hesaplama içermez. Deterministik; yüklemede fail-fast doğrulama.
-- Yeni mutation ekleme maliyeti = yalnız bu dosya (+ 0.6'da asset). Kod değişikliği gerektiren ekleme tasarım hatasıdır.
-- ADR-002: hiçbir kayıt gameplay/ekonomi etkisi taşımaz; FullForm yalnız çok nadir katmanlarda.
-- 0.1: tüm asset referansları placeholder (0). Gerçek Roblox asset ID'si UYDURULMAZ (0.6'da dolar).

local Types = require(script.Parent.Types)
local RarityConfig = require(script.Parent.RarityConfig)
local HookRegistry = require(script.Parent.HookRegistry)

type Mutation = Types.Mutation

local VALID_SLOTS: { [string]: boolean } = {
	Head = true,
	Torso = true,
	Arms = true,
	Legs = true,
	Aura = true,
	FullForm = true,
}

-- ADR-002 yapısal güvencesi: FullForm yalnız EPIC (rank 4) ve üstü katmanlarda tanımlanabilir.
local FULLFORM_MIN_RANK = 4

-- Rarity -> varsayılan reveal hook eşlemesi (MRNG-013; HookRegistry.RevealHooks ile birebir).
local REVEAL_HOOK_BY_RARITY: { [Types.RarityId]: string } = {
	COMMON = "VFX_REVEAL_COMMON",
	UNCOMMON = "VFX_REVEAL_UNCOMMON",
	RARE = "VFX_REVEAL_RARE",
	EPIC = "VFX_REVEAL_EPIC",
	LEGENDARY = "VFX_REVEAL_LEGENDARY",
}

-- equip DİZİSİ KLONLANIR: birden fazla entry aynı DEFAULT_EQUIP_HOOKS referansını paylaşırsa
-- ikinci table.freeze çağrısı "already frozen" hatasıyla patlar (her entry bağımsız dondurulur).
local function hooksFor(rarityId: Types.RarityId, equip: { string }): Types.MutationHooks
	return { reveal = REVEAL_HOOK_BY_RARITY[rarityId], equip = table.clone(equip) }
end

local DEFAULT_EQUIP_HOOKS: { string } = { "VFX_EQUIP_DEFAULT" }

local entries: { Mutation } = {
	-- COMMON
	{ id = "MUT_MOSS_SCALP", displayName = "Moss Scalp", rarityId = "COMMON", weight = 100, slot = "Head", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("COMMON", DEFAULT_EQUIP_HOOKS) },
	{ id = "MUT_STONE_HIDE", displayName = "Stone Hide", rarityId = "COMMON", weight = 100, slot = "Torso", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("COMMON", DEFAULT_EQUIP_HOOKS) },
	{ id = "MUT_BARK_ARMS", displayName = "Bark Arms", rarityId = "COMMON", weight = 80, slot = "Arms", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("COMMON", DEFAULT_EQUIP_HOOKS) },
	{ id = "MUT_SPRING_HEELS", displayName = "Spring Heels", rarityId = "COMMON", weight = 70, slot = "Legs", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("COMMON", DEFAULT_EQUIP_HOOKS) },

	-- UNCOMMON
	{ id = "MUT_MAGMA_FISTS", displayName = "Magma Fists", rarityId = "UNCOMMON", weight = 60, slot = "Arms", incompatibleWith = { "MUT_GLASS_RIBS" }, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("UNCOMMON", DEFAULT_EQUIP_HOOKS) },
	{ id = "MUT_SHADOW_STRIDE", displayName = "Shadow Stride", rarityId = "UNCOMMON", weight = 50, slot = "Legs", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("UNCOMMON", DEFAULT_EQUIP_HOOKS) },
	{ id = "MUT_EMBER_AURA", displayName = "Ember Aura", rarityId = "UNCOMMON", weight = 40, slot = "Aura", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("UNCOMMON", DEFAULT_EQUIP_HOOKS) },

	-- RARE
	{ id = "MUT_THIRD_EYE", displayName = "Third Eye", rarityId = "RARE", weight = 50, slot = "Head", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("RARE", DEFAULT_EQUIP_HOOKS) },
	{ id = "MUT_GLASS_RIBS", displayName = "Glass Ribs", rarityId = "RARE", weight = 30, slot = "Torso", incompatibleWith = { "MUT_MAGMA_FISTS" }, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("RARE", DEFAULT_EQUIP_HOOKS) },

	-- EPIC
	{ id = "MUT_CRYSTAL_SKULL", displayName = "Crystal Skull", rarityId = "EPIC", weight = 40, slot = "Head", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("EPIC", { "VFX_EQUIP_DEFAULT", "AUDIO_EQUIP_DEFAULT" }) },
	{ id = "MUT_VOID_HALO", displayName = "Void Halo", rarityId = "EPIC", weight = 25, slot = "Aura", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("EPIC", { "VFX_EQUIP_DEFAULT", "AUDIO_EQUIP_DEFAULT" }) },
	{ id = "MUT_OBSIDIAN_COLOSSUS", displayName = "Obsidian Colossus", rarityId = "EPIC", weight = 10, slot = "FullForm", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("EPIC", { "VFX_EQUIP_DEFAULT", "AUDIO_EQUIP_DEFAULT" }) },

	-- LEGENDARY
	{ id = "MUT_GILDED_VEINS", displayName = "Gilded Veins", rarityId = "LEGENDARY", weight = 12, slot = "Torso", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("LEGENDARY", { "VFX_EQUIP_DEFAULT", "AUDIO_EQUIP_DEFAULT" }) },
	{ id = "MUT_PRISMATIC_WRAITH", displayName = "Prismatic Wraith", rarityId = "LEGENDARY", weight = 4, slot = "FullForm", incompatibleWith = {}, assets = { accessory = 0, texture = 0 }, hooks = hooksFor("LEGENDARY", { "VFX_EQUIP_DEFAULT", "AUDIO_EQUIP_DEFAULT" }) },
}

-- Yükleme zamanı doğrulaması (fail-fast): geçersiz katalog oyunun ayağa kalkmasını ENGELLER.
-- Tam denetim seti MRNG-010 validate_catalog'da genişler; buradaki kontroller minimum yapısal güvence.
local byId: { [string]: Mutation } = {}
for _, entry in entries do
	assert(string.sub(entry.id, 1, 4) == "MUT_", `MutationCatalog: ID "MUT_" ile başlamalı ({entry.id})`)
	assert(byId[entry.id] == nil, `MutationCatalog: duplicate ID ({entry.id})`)
	assert(#entry.displayName > 0, `MutationCatalog: displayName boş ({entry.id})`)
	local rarity = RarityConfig.ById[entry.rarityId]
	assert(rarity ~= nil, `MutationCatalog: geçersiz rarityId ({entry.id}: {entry.rarityId})`)
	assert(VALID_SLOTS[entry.slot] == true, `MutationCatalog: geçersiz slot ({entry.id}: {entry.slot})`)
	assert(entry.weight > 0 and entry.weight % 1 == 0, `MutationCatalog: weight pozitif tamsayı değil ({entry.id})`)
	assert(entry.assets.accessory >= 0 and entry.assets.accessory % 1 == 0, `MutationCatalog: geçersiz accessory asset ({entry.id})`)
	assert(entry.assets.texture >= 0 and entry.assets.texture % 1 == 0, `MutationCatalog: geçersiz texture asset ({entry.id})`)
	assert(HookRegistry.isValidHookId(entry.hooks.reveal), `MutationCatalog: geçersiz reveal hook ({entry.id}: {entry.hooks.reveal})`)
	for _, hookId in entry.hooks.equip do
		assert(HookRegistry.isValidHookId(hookId), `MutationCatalog: geçersiz equip hook ({entry.id}: {hookId})`)
	end
	if entry.slot == "FullForm" then
		assert(rarity.rank >= FULLFORM_MIN_RANK, `MutationCatalog: FullForm yalnız çok nadir olabilir ({entry.id}: {entry.rarityId})`)
	end
	byId[entry.id] = entry
end

-- İkinci geçiş: incompatibleWith referansları katalogda var olmalı; kayıtlar dondurulur.
for _, entry in entries do
	for _, otherId in entry.incompatibleWith do
		assert(otherId ~= entry.id, `MutationCatalog: kendine incompatibleWith ({entry.id})`)
		assert(byId[otherId] ~= nil, `MutationCatalog: incompatibleWith bilinmeyen ID ({entry.id} -> {otherId})`)
	end
	table.freeze(entry.incompatibleWith)
	table.freeze(entry.assets)
	table.freeze(entry.hooks.equip)
	table.freeze(entry.hooks)
	table.freeze(entry)
end

-- Kapsam güvencesi (0.1 kuralı): her rarity katmanı VE her slot en az bir kayıtla temsil edilir.
local countByRarity: { [Types.RarityId]: number } = {}
local countBySlot: { [string]: number } = {}
for _, entry in entries do
	countByRarity[entry.rarityId] = (countByRarity[entry.rarityId] or 0) + 1
	countBySlot[entry.slot] = (countBySlot[entry.slot] or 0) + 1
end
for _, tier in RarityConfig.Tiers do
	assert((countByRarity[tier.id] or 0) > 0, `MutationCatalog: katman temsil edilmiyor ({tier.id})`)
end
for slot in VALID_SLOTS do
	assert((countBySlot[slot] or 0) > 0, `MutationCatalog: slot temsil edilmiyor ({slot})`)
end
assert(#entries >= 12, "MutationCatalog: en az 12 kayıt gerekli (0.1 kuralı)")

local MutationCatalog = {
	Entries = table.freeze(entries),
	ById = table.freeze(byId),
	CountByRarity = table.freeze(countByRarity),
	CountBySlot = table.freeze(countBySlot),
	TOTAL_COUNT = #entries,
}

table.freeze(MutationCatalog)

return MutationCatalog
