--!strict
-- EquipVisualConfig: mutation equip görsellerinin sunum verisi (MRNG-040 placeholder -> MRNG-063
-- Mutation Asset Pass ile final 0.6 sunumuna yükseltildi). ADR-009: 0.6 = final presentation.
-- Signature shape language (Art Direction Bible §15): her equip görseli bir "cut-crystal shard"
-- ikilisidir - yarı-saydam Glass kabuk (facet-okuma) + küçük Neon çekirdek (rarity-renk, uzaktan
-- okunabilirlik). Specimen Ring/Facet Seam motifleriyle aynı dil: parlaklık kaynağı küçük ve
-- odaklı, gövde donuk/materyal-öncelikli.
-- Salt veri; fonksiyon/instance oluşturma CharacterVisualController'dadır (D2 ayrımı).

export type SlotVisualDef = {
	-- R15 birincil, R6 fallback (rig R15 dogrulandi - commit 709a670 - ama savunmaci kalinir).
	r15Part: string,
	r6Part: string,
	offset: CFrame,
	shellSize: Vector3,
	shellShape: Enum.PartType,
	coreSize: Vector3,
}

local EquipVisualConfig = {
	-- FullForm ayrı ele alınır (D4: FullForm equipliyken diğer 5 slot render EDİLMEZ, yalnız
	-- data'da korunur) — CharacterVisualController bu tabloyu FullForm HARİÇ slotlar için okur.
	SLOT_VISUALS = {
		Head = {
			r15Part = "Head",
			r6Part = "Head",
			offset = CFrame.new(0, 0.9, 0) * CFrame.Angles(math.rad(18), math.rad(35), math.rad(8)),
			shellSize = Vector3.new(0.55, 0.55, 0.55),
			shellShape = Enum.PartType.Wedge,
			coreSize = Vector3.new(0.22, 0.22, 0.22),
		},
		Torso = {
			r15Part = "UpperTorso",
			r6Part = "Torso",
			offset = CFrame.new(0, 0, -0.6) * CFrame.Angles(math.rad(14), math.rad(45), 0),
			shellSize = Vector3.new(0.62, 0.62, 0.34),
			shellShape = Enum.PartType.Wedge,
			coreSize = Vector3.new(0.24, 0.24, 0.14),
		},
		Arms = {
			r15Part = "RightUpperArm",
			r6Part = "Right Arm",
			offset = CFrame.new(0, 0.2, 0) * CFrame.Angles(math.rad(25), math.rad(60), math.rad(15)),
			shellSize = Vector3.new(0.48, 0.48, 0.48),
			shellShape = Enum.PartType.Wedge,
			coreSize = Vector3.new(0.2, 0.2, 0.2),
		},
		Legs = {
			r15Part = "RightUpperLeg",
			r6Part = "Right Leg",
			offset = CFrame.new(0, 0.2, 0) * CFrame.Angles(math.rad(-20), math.rad(-50), math.rad(10)),
			shellSize = Vector3.new(0.48, 0.48, 0.48),
			shellShape = Enum.PartType.Wedge,
			coreSize = Vector3.new(0.2, 0.2, 0.2),
		},
		Aura = {
			r15Part = "UpperTorso",
			r6Part = "Torso",
			offset = CFrame.new(0, 0, 0),
			shellSize = Vector3.new(2.2, 2.8, 2.2),
			shellShape = Enum.PartType.Ball,
			coreSize = Vector3.new(0.9, 0.9, 0.9),
		},
	} :: { [string]: SlotVisualDef },

	-- Kabuk/çekirdek materyal dili (tüm slotlarda tutarlı — MRNG-060 §15/§16).
	SHELL_MATERIAL = Enum.Material.Glass,
	SHELL_TRANSPARENCY = 0.35,
	CORE_MATERIAL = Enum.Material.Neon,

	-- LOD (MRNG-040): iki basamaklı kalite — yakında tam detay, uzakta gizli (perf bütçesi, 05).
	LOD_FULL_DETAIL_STUDS = 60,
	LOD_HIDDEN_STUDS = 150,

	-- FullForm sunumu: Highlight ile tüm karakter dış-hat rengi (D4: diğer slotları BASTIRIR,
	-- tek görsel gösterge FullForm'dur). Geometri değil outline-efekti olduğundan facet dili
	-- uygulanamaz; rarity rengi tek gösterge olarak kalır.
	FULLFORM_FILL_TRANSPARENCY = 0.85,
	FULLFORM_OUTLINE_TRANSPARENCY = 0.1,
}

table.freeze(EquipVisualConfig.SLOT_VISUALS)
table.freeze(EquipVisualConfig)

return EquipVisualConfig
