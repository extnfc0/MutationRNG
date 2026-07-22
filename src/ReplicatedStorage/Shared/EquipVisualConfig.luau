--!strict
-- EquipVisualConfig: mutation equip görsellerinin sunum verisi (MRNG-063R2 - slot-özgü silüet
-- dili + rarity escalation, kullanıcı revizyon talimatı üzerine v1 shell+core tekdüzeliğinin
-- yerine geçti). ADR-009: 0.6 = final presentation.
-- Her slot AYRI bir aile kullanır (Head=taç parçaları, Torso=göğüs plakası, Arms=kolu izleyen
-- bıçak/eldiven, Legs=baldırı izleyen zırh, Aura=kısıtlı yörünge parçaları) — hepsi jenerik
-- "yuvarlak blob" yerine tanınabilir bir siluet taşır (Art Direction Bible §15).
-- Rarity farkı yalnız RENK değil: facetCount/seamCount/shellTransparency/coreSizeScale rank'a
-- göre kademeli artar (Common=basit, Legendary=belirgin şekilde karmaşık) — §16 Facet Seam
-- motifiyle tutarlı ince Neon dikişler üst katmanlarda eklenir.
-- Salt veri; fonksiyon/instance oluşturma CharacterVisualController'dadır (D2 ayrımı).

export type SlotAnchor = {
	-- R15 birincil (uzuv parçaları alt-segmente taşındı - kol/bacak artık üst gövdeye
	-- gömülü GÖRÜNMEMESİ için LowerArm/LowerLeg'e bağlanıyor), R6 fallback tek-parça uzuv.
	r15Part: string,
	r6Part: string,
	family: string, -- "Head" | "Torso" | "Arms" | "Legs" | "Aura"
}

export type RarityEscalation = {
	facetCount: number, -- aile-başına ikincil facet/parça sayısı
	seamCount: number, -- ince Neon dikiş şeridi sayısı (rank 1-2'de yok)
	shellTransparency: number, -- düşük rank = daha saydam/hayalet, yüksek rank = daha katı
	coreSizeScale: number, -- çekirdek boyut çarpanı
}

local EquipVisualConfig = {
	SLOT_ANCHORS = {
		Head = { r15Part = "Head", r6Part = "Head", family = "Head" },
		Torso = { r15Part = "UpperTorso", r6Part = "Torso", family = "Torso" },
		-- Alt-kol/alt-bacağa bağlanır (üst-kol DEĞİL) - gövdeye gömülü görünmeyi önler,
		-- parça uzvun dış yüzeyini takip eder ("eldiven/zırh" okuması, gövdeden bağımsız).
		Arms = { r15Part = "RightLowerArm", r6Part = "Right Arm", family = "Arms" },
		Legs = { r15Part = "RightLowerLeg", r6Part = "Right Leg", family = "Legs" },
		Aura = { r15Part = "UpperTorso", r6Part = "Torso", family = "Aura" },
	} :: { [string]: SlotAnchor },

	-- rank 1 (Common) .. 5 (Legendary), RarityConfig.Tiers[].rank ile birebir eşlenir.
	RARITY_ESCALATION = {
		[1] = { facetCount = 1, seamCount = 0, shellTransparency = 0.50, coreSizeScale = 0.85 },
		[2] = { facetCount = 2, seamCount = 0, shellTransparency = 0.42, coreSizeScale = 0.92 },
		[3] = { facetCount = 3, seamCount = 1, shellTransparency = 0.34, coreSizeScale = 1.00 },
		[4] = { facetCount = 4, seamCount = 2, shellTransparency = 0.24, coreSizeScale = 1.10 },
		[5] = { facetCount = 5, seamCount = 3, shellTransparency = 0.10, coreSizeScale = 1.30 },
	} :: { [number]: RarityEscalation },

	-- Aile-bazlı taban boyutlar (rank'tan bağımsız, escalation bunların üzerine eklenir).
	FAMILY_BASE = {
		Head = { facetSize = Vector3.new(0.16, 0.34, 0.11), coreSize = Vector3.new(0.16, 0.16, 0.16) },
		Torso = { facetSize = Vector3.new(0.22, 0.26, 0.13), coreSize = Vector3.new(0.16, 0.16, 0.16) },
		Arms = { facetSize = Vector3.new(0.22, 0.46, 0.22), coreSize = Vector3.new(0.13, 0.13, 0.13) },
		Legs = { facetSize = Vector3.new(0.22, 0.46, 0.22), coreSize = Vector3.new(0.13, 0.13, 0.13) },
		Aura = { facetSize = Vector3.new(0.16, 0.24, 0.05), coreSize = Vector3.new(0.14, 0.14, 0.14) },
	},

	-- Aura: kısıtlı yörünge halkası (BÜYÜK, kamerayı/diğer oyuncuları KAPATAN katı küre DEĞİL -
	-- kullanıcı talimatı). Parça sayısı = facetCount + AURA_EXTRA_FRAGMENTS, yarıçap rank'la
	-- hafifçe büyür.
	AURA_EXTRA_FRAGMENTS = 2,
	AURA_BASE_RADIUS = 1.15,
	AURA_RADIUS_PER_RANK = 0.07,

	-- FullForm: Highlight (mevcut, D4 bastırma kuralı DEĞİŞMEDİ) + gövde-geneli EK kristaller
	-- (omuz x2, sırt x1-2, kafa x1) - "küçük, tek bir eklenti" değil, "materyal olarak daha
	-- büyük" bir tüm-vücut dönüşümü hissi için normal slot facet'lerinden BÜYÜK.
	FULLFORM_EXTRA_SCALE = 1.7,
	FULLFORM_EXTRA_COUNT = 5,

	-- Kabuk/çekirdek/dikiş materyal dili (tüm slotlarda tutarlı — MRNG-060 §15/§16).
	SHELL_MATERIAL = Enum.Material.Glass,
	CORE_MATERIAL = Enum.Material.Neon,
	SEAM_MATERIAL = Enum.Material.Neon,
	SEAM_SIZE = Vector3.new(0.04, 0.22, 0.04),

	-- LOD (MRNG-040): iki basamaklı kalite — yakında tam detay, uzakta gizli (perf bütçesi, 05).
	LOD_FULL_DETAIL_STUDS = 60,
	LOD_HIDDEN_STUDS = 150,

	-- FullForm Highlight sunumu: D4 bastırma kuralı (diğer slotlar render EDİLMEZ) DEĞİŞMEDİ.
	FULLFORM_FILL_TRANSPARENCY = 0.85,
	FULLFORM_OUTLINE_TRANSPARENCY = 0.1,
}

table.freeze(EquipVisualConfig.SLOT_ANCHORS)
table.freeze(EquipVisualConfig.RARITY_ESCALATION)
for _, def in EquipVisualConfig.FAMILY_BASE do
	table.freeze(def)
end
table.freeze(EquipVisualConfig.FAMILY_BASE)
table.freeze(EquipVisualConfig)

return EquipVisualConfig
