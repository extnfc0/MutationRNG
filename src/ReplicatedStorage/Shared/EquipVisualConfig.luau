--!strict
-- EquipVisualConfig: equip görsellerinin PLACEHOLDER sunumu için veri (MRNG-040).
-- ADR-009: 0.1-0.5'te FİNAL görsel üretim YOK — burada tanımlanan şekiller/renkler yalnız
-- "bir şey equipli" bilgisini iletir (basit Part + tier rengi); gerçek accessory/texture
-- asset'leri 0.6'da MutationCatalog.assets alanları doldukça devreye girer.
-- Salt veri; fonksiyon/instance oluşturma CharacterVisualController'dadır (D2 ayrımı).

export type SlotVisualDef = {
	-- R15 birincil, R6 fallback (rig R15 dogrulandi - commit 709a670 - ama savunmaci kalinir).
	r15Part: string,
	r6Part: string,
	offset: CFrame,
	size: Vector3,
	shape: Enum.PartType,
}

local EquipVisualConfig = {
	-- FullForm ayrı ele alınır (D4: FullForm equipliyken diğer 5 slot render EDİLMEZ, yalnız
	-- data'da korunur) — CharacterVisualController bu tabloyu FullForm HARİÇ slotlar için okur.
	SLOT_VISUALS = {
		Head = {
			r15Part = "Head",
			r6Part = "Head",
			offset = CFrame.new(0, 0.9, 0),
			size = Vector3.new(0.5, 0.5, 0.5),
			shape = Enum.PartType.Ball,
		},
		Torso = {
			r15Part = "UpperTorso",
			r6Part = "Torso",
			offset = CFrame.new(0, 0, -0.6),
			size = Vector3.new(0.6, 0.6, 0.3),
			shape = Enum.PartType.Block,
		},
		Arms = {
			r15Part = "RightUpperArm",
			r6Part = "Right Arm",
			offset = CFrame.new(0, 0.2, 0),
			size = Vector3.new(0.45, 0.45, 0.45),
			shape = Enum.PartType.Ball,
		},
		Legs = {
			r15Part = "RightUpperLeg",
			r6Part = "Right Leg",
			offset = CFrame.new(0, 0.2, 0),
			size = Vector3.new(0.45, 0.45, 0.45),
			shape = Enum.PartType.Ball,
		},
		Aura = {
			r15Part = "UpperTorso",
			r6Part = "Torso",
			offset = CFrame.new(0, 0, 0),
			size = Vector3.new(2.2, 2.8, 2.2),
			shape = Enum.PartType.Ball,
		},
	} :: { [string]: SlotVisualDef },

	-- LOD (MRNG-040): iki basamaklı kalite — yakında tam detay, uzakta gizli (perf bütçesi, 05).
	LOD_FULL_DETAIL_STUDS = 60,
	LOD_HIDDEN_STUDS = 150,

	-- FullForm placeholder sunumu: Highlight ile tüm karakter dış-hat rengi (D4: diğer
	-- slotları BASTIRIR, tek görsel gösterge FullForm'dur).
	FULLFORM_FILL_TRANSPARENCY = 0.85,
	FULLFORM_OUTLINE_TRANSPARENCY = 0.1,
}

table.freeze(EquipVisualConfig.SLOT_VISUALS)
table.freeze(EquipVisualConfig)

return EquipVisualConfig
