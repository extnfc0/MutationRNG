--!strict
-- Placeholder UI (MRNG-009, 0.1). Kodla üretilen ScreenGui: Roll butonu, sonuç metni,
-- odds listesi, envanter listesi. FİNAL görsel değildir (ADR-009; 0.6'da polish edilir).
-- Yalnızca yerel cila/state binding; oyun mantığı içermez (D2: UIController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local RNGShared = require(ReplicatedStorage.Shared.RNGShared)
local Types = require(ReplicatedStorage.Shared.Types)
local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)

local UIController = {}

-- Sabit sıra: ProgressionService.LEVEL_FIELD_BY_UPGRADE ile birebir eşleşir.
local UPGRADE_IDS: { EconomyConfig.UpgradeId } = { "Luck", "RollSpeed", "Storage" }
local UPGRADE_LEVEL_FIELD: { [EconomyConfig.UpgradeId]: string } = {
	Luck = "luckLevel",
	RollSpeed = "rollSpeedLevel",
	Storage = "storageLevel",
}

export type Handles = {
	rollButton: TextButton,
	resultLabel: TextLabel,
	shardsLabel: TextLabel,
	upgradeButtons: { [string]: TextButton },
	oddsFrame: ScrollingFrame,
	collectionHeader: TextLabel,
	collectionFrame: ScrollingFrame,
	inventoryFrame: ScrollingFrame,
	announceBanner: TextLabel,
	ftueGlow: UIStroke,
	ftueArrow: TextLabel,
	onInventoryItemClick: (mutationId: string) -> (), -- RollController tarafından atanır (equip/unequip)
	onInventoryItemSalvage: (mutationId: string) -> (), -- MRNG-030: sağ tık = salvage niyeti
}

local function makeListRow(parent: Instance, layoutOrder: number, text: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = `Row{layoutOrder}`
	label.LayoutOrder = layoutOrder
	label.Size = UDim2.new(1, 0, 0, 24)
	label.BackgroundTransparency = 1
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.SourceSans
	label.TextSize = 16
	label.Text = text
	label.Parent = parent
	return label
end

function UIController.build(
	playerGui: PlayerGui,
	onInventoryItemClick: (mutationId: string) -> (),
	onInventoryItemSalvage: (mutationId: string) -> (),
	onUpgradeClick: (upgradeId: string) -> ()
): Handles
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "MutationRollUI"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	-- MRNG-034: sunucu geneli nadir roll duyurusu (placeholder = düz metin banner, ADR-009).
	-- Ana panelin DIŞINDA, ekranın üst-ortasında; SocialService.AnnounceRare gelince gösterilir.
	local announceBanner = Instance.new("TextLabel")
	announceBanner.Name = "AnnounceBanner"
	announceBanner.Size = UDim2.new(0, 500, 0, 40)
	announceBanner.Position = UDim2.new(0.5, -250, 0, 16)
	announceBanner.BackgroundColor3 = Color3.fromRGB(50, 24, 70)
	announceBanner.BackgroundTransparency = 0.1
	announceBanner.Font = Enum.Font.SourceSansBold
	announceBanner.TextSize = 20
	announceBanner.TextColor3 = Color3.fromRGB(255, 215, 0)
	announceBanner.Text = ""
	announceBanner.Visible = false
	announceBanner.Parent = screenGui

	-- MRNG-045: içerik (roll + 3 upgrade + odds + collection + envanter) sabit 780px'i aşıyordu
	-- ve panel bir Frame'di (kaydırma YOK) — küçük/mobil ekranlarda envanter (ve dolayısıyla
	-- salvage) EKRANIN DIŞINDA kalıp erişilemez oluyordu (core loop'u bozan somut bir kusur,
	-- gerçek dokunmatik tıklama testiyle doğrulandı). ScrollingFrame'e çevrildi; yükseklik ekran
	-- boyuna göre (scale) verilir, böylece her cihazda panelin tamamı kaydırarak erişilebilir.
	local main = Instance.new("ScrollingFrame")
	main.Name = "Main"
	main.Size = UDim2.new(0, 340, 1, -32)
	main.Position = UDim2.new(0, 16, 0, 16)
	main.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
	main.BackgroundTransparency = 0.1
	main.ScrollBarThickness = 6
	main.CanvasSize = UDim2.new(0, 0, 0, 0)
	main.AutomaticCanvasSize = Enum.AutomaticSize.Y
	main.Parent = screenGui

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = main

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.Parent = main

	local rollButton = Instance.new("TextButton")
	rollButton.Name = "RollButton"
	rollButton.LayoutOrder = 1
	rollButton.Size = UDim2.new(1, 0, 0, 44)
	rollButton.Text = "Roll"
	rollButton.Font = Enum.Font.SourceSansBold
	rollButton.TextSize = 22
	rollButton.BackgroundColor3 = Color3.fromRGB(66, 133, 244)
	rollButton.TextColor3 = Color3.new(1, 1, 1)
	rollButton.Parent = main

	-- MRNG-037: FTUE rehberliği — yeni oyuncu ilk roll'unu yapana kadar Roll butonunda parlayan
	-- glow (UIStroke) + üstünde "↓" oku (placeholder sunum, ADR-009). RollController, ilk state
	-- boş envanterse gösterir; ilk roll sonucunda gizler.
	local ftueGlow = Instance.new("UIStroke")
	ftueGlow.Name = "FtueGlow"
	ftueGlow.Thickness = 3
	ftueGlow.Color = Color3.fromRGB(255, 215, 0)
	ftueGlow.Enabled = false
	ftueGlow.Parent = rollButton

	local ftueArrow = Instance.new("TextLabel")
	ftueArrow.Name = "FtueArrow"
	ftueArrow.Size = UDim2.new(1, 0, 0, 20)
	ftueArrow.Position = UDim2.new(0, 0, 0, -22)
	ftueArrow.BackgroundTransparency = 1
	ftueArrow.Font = Enum.Font.SourceSansBold
	ftueArrow.TextSize = 16
	ftueArrow.TextColor3 = Color3.fromRGB(255, 215, 0)
	ftueArrow.Text = "↓ İlk roll'unu yap!"
	ftueArrow.Visible = false
	ftueArrow.Parent = rollButton

	local resultLabel = Instance.new("TextLabel")
	resultLabel.Name = "ResultLabel"
	resultLabel.LayoutOrder = 2
	resultLabel.Size = UDim2.new(1, 0, 0, 32)
	resultLabel.BackgroundTransparency = 1
	resultLabel.Font = Enum.Font.SourceSansBold
	resultLabel.TextSize = 18
	resultLabel.TextColor3 = Color3.new(1, 1, 1)
	resultLabel.Text = "Henüz roll yapılmadı."
	resultLabel.Parent = main

	local shardsLabel = Instance.new("TextLabel")
	shardsLabel.Name = "ShardsLabel"
	shardsLabel.LayoutOrder = 3
	shardsLabel.Size = UDim2.new(1, 0, 0, 20)
	shardsLabel.BackgroundTransparency = 1
	shardsLabel.Font = Enum.Font.SourceSansBold
	shardsLabel.TextSize = 16
	shardsLabel.TextXAlignment = Enum.TextXAlignment.Left
	shardsLabel.TextColor3 = Color3.fromRGB(240, 200, 80)
	shardsLabel.Text = "Shards: 0"
	shardsLabel.Parent = main

	local upgradesHeader = Instance.new("TextLabel")
	upgradesHeader.Name = "UpgradesHeader"
	upgradesHeader.LayoutOrder = 4
	upgradesHeader.Size = UDim2.new(1, 0, 0, 20)
	upgradesHeader.BackgroundTransparency = 1
	upgradesHeader.Font = Enum.Font.SourceSansBold
	upgradesHeader.TextSize = 14
	upgradesHeader.TextColor3 = Color3.fromRGB(200, 200, 200)
	upgradesHeader.TextXAlignment = Enum.TextXAlignment.Left
	upgradesHeader.Text = "Upgrades"
	upgradesHeader.Parent = main

	local upgradeButtons: { [string]: TextButton } = {}
	local upgradeOrder = 4
	for _, upgradeId in UPGRADE_IDS do
		upgradeOrder += 1
		local button = Instance.new("TextButton")
		button.Name = `Upgrade{upgradeId}`
		button.LayoutOrder = upgradeOrder
		-- MRNG-045: >=44px dokunma hedefi (mobil erişilebilirlik minimumu, R-07).
		button.Size = UDim2.new(1, 0, 0, 44)
		button.BackgroundTransparency = 0.3
		button.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
		button.AutoButtonColor = true
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.Font = Enum.Font.SourceSans
		button.TextSize = 16
		button.Text = `{upgradeId} Lv.0 — {EconomyConfig.UPGRADES[upgradeId].baseCost} Shards`
		button.Parent = main
		button.MouseButton1Click:Connect(function()
			onUpgradeClick(upgradeId)
		end)
		upgradeButtons[upgradeId] = button
	end

	local oddsHeader = Instance.new("TextLabel")
	oddsHeader.Name = "OddsHeader"
	oddsHeader.LayoutOrder = upgradeOrder + 1
	oddsHeader.Size = UDim2.new(1, 0, 0, 20)
	oddsHeader.BackgroundTransparency = 1
	oddsHeader.Font = Enum.Font.SourceSansBold
	oddsHeader.TextSize = 14
	oddsHeader.TextColor3 = Color3.fromRGB(200, 200, 200)
	oddsHeader.TextXAlignment = Enum.TextXAlignment.Left
	oddsHeader.Text = "Odds (gösterilen = gerçek)"
	oddsHeader.Parent = main

	local oddsFrame = Instance.new("ScrollingFrame")
	oddsFrame.Name = "OddsList"
	oddsFrame.LayoutOrder = upgradeOrder + 2
	oddsFrame.Size = UDim2.new(1, 0, 0, 140)
	oddsFrame.BackgroundTransparency = 1
	oddsFrame.ScrollBarThickness = 4
	oddsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	oddsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	oddsFrame.Parent = main

	local oddsLayout = Instance.new("UIListLayout")
	oddsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	oddsLayout.Parent = oddsFrame

	local collectionHeader = Instance.new("TextLabel")
	collectionHeader.Name = "CollectionHeader"
	collectionHeader.LayoutOrder = upgradeOrder + 3
	collectionHeader.Size = UDim2.new(1, 0, 0, 20)
	collectionHeader.BackgroundTransparency = 1
	collectionHeader.Font = Enum.Font.SourceSansBold
	collectionHeader.TextSize = 14
	collectionHeader.TextColor3 = Color3.fromRGB(200, 200, 200)
	collectionHeader.TextXAlignment = Enum.TextXAlignment.Left
	collectionHeader.Text = `Collection (0/{MutationCatalog.TOTAL_COUNT} keşfedildi)`
	collectionHeader.Parent = main

	local collectionFrame = Instance.new("ScrollingFrame")
	collectionFrame.Name = "CollectionList"
	collectionFrame.LayoutOrder = upgradeOrder + 4
	collectionFrame.Size = UDim2.new(1, 0, 0, 140)
	collectionFrame.BackgroundTransparency = 1
	collectionFrame.ScrollBarThickness = 4
	collectionFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	collectionFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	collectionFrame.Parent = main

	local collectionLayout = Instance.new("UIListLayout")
	collectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	collectionLayout.Parent = collectionFrame

	local inventoryHeader = Instance.new("TextLabel")
	inventoryHeader.Name = "InventoryHeader"
	inventoryHeader.LayoutOrder = upgradeOrder + 5
	inventoryHeader.Size = UDim2.new(1, 0, 0, 20)
	inventoryHeader.BackgroundTransparency = 1
	inventoryHeader.Font = Enum.Font.SourceSansBold
	inventoryHeader.TextSize = 14
	inventoryHeader.TextColor3 = Color3.fromRGB(200, 200, 200)
	inventoryHeader.TextXAlignment = Enum.TextXAlignment.Left
	inventoryHeader.Text = "Envanter (kalıcı — tıkla: equip/unequip)"
	inventoryHeader.Parent = main

	local inventoryFrame = Instance.new("ScrollingFrame")
	inventoryFrame.Name = "InventoryList"
	inventoryFrame.LayoutOrder = upgradeOrder + 6
	inventoryFrame.Size = UDim2.new(1, 0, 0, 140)
	inventoryFrame.BackgroundTransparency = 1
	inventoryFrame.ScrollBarThickness = 4
	inventoryFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	inventoryFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	inventoryFrame.Parent = main

	local inventoryLayout = Instance.new("UIListLayout")
	inventoryLayout.SortOrder = Enum.SortOrder.LayoutOrder
	inventoryLayout.Parent = inventoryFrame

	local handles: Handles = {
		rollButton = rollButton,
		resultLabel = resultLabel,
		shardsLabel = shardsLabel,
		upgradeButtons = upgradeButtons,
		oddsFrame = oddsFrame,
		collectionHeader = collectionHeader,
		collectionFrame = collectionFrame,
		inventoryFrame = inventoryFrame,
		announceBanner = announceBanner,
		ftueGlow = ftueGlow,
		ftueArrow = ftueArrow,
		onInventoryItemClick = onInventoryItemClick,
		onInventoryItemSalvage = onInventoryItemSalvage,
	}
	UIController.setOdds(handles, 0)
	return handles
end

-- MRNG-034: sunucudan gelen AnnounceRare payload'ını göstermek için düz metin banner (placeholder
-- sunum, ADR-009). Bir süre sonra otomatik gizlenir; arada YENİ bir duyuru gelirse (metin
-- değişmişse) eski gizleme zamanlayıcısı geçersiz sayılır (banner erken kapanmaz).
function UIController.showAnnouncement(handles: Handles, text: string)
	handles.announceBanner.Text = text
	handles.announceBanner.Visible = true
	task.delay(5, function()
		if handles.announceBanner.Text == text then
			handles.announceBanner.Visible = false
		end
	end)
end

local ftuePulseTween: Tween? = nil

-- MRNG-037: Roll butonundaki glow+ok rehberliğini aç/kapat. Yeni oyuncu ilk roll'a kadar
-- gösterilir (RollController: initialState.inventory boşsa aç, ilk başarılı roll'da kapat).
function UIController.setFtueHighlight(handles: Handles, active: boolean)
	handles.ftueGlow.Enabled = active
	handles.ftueArrow.Visible = active
	if active then
		if ftuePulseTween == nil then
			ftuePulseTween = TweenService:Create(
				handles.ftueGlow,
				TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Transparency = 0.6 }
			)
		end
		ftuePulseTween:Play()
	elseif ftuePulseTween ~= nil then
		ftuePulseTween:Cancel()
		handles.ftueGlow.Transparency = 0
	end
end

function UIController.setResultText(handles: Handles, text: string, color: Color3)
	handles.resultLabel.Text = text
	handles.resultLabel.TextColor3 = color
end

function UIController.setShards(handles: Handles, shards: number)
	handles.shardsLabel.Text = `Shards: {shards}`
end

-- Odds listesini luckLevel'e göre yeniden çizer. Gösterilen odds = gerçek odds (ADR-005):
-- RNGShared, RNGEngine'in seçimde kullandığı AYNI LuckMath önbellekli tablosundan türetilir —
-- bu yüzden Luck seviyesi değiştikçe burası da güncellenmelidir (MRNG-032).
function UIController.setOdds(handles: Handles, luckLevel: number)
	for _, child in handles.oddsFrame:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local order = 0
	for _, row in RNGShared.getAllOdds(luckLevel) do
		order += 1
		local tier = RarityConfig.ById[row.rarityId]
		makeListRow(handles.oddsFrame, order, `{row.displayName} ({row.rarityId}) — {RNGShared.formatOneInN(row.probability)}`, tier.color)
	end
end

-- Her upgrade butonunun metnini mevcut seviye + bir sonraki maliyetle günceller (tavana
-- ulaşmışsa maliyet gösterilmez). Gösterilen maliyet = gerçek maliyet: EconomyConfig'ten
-- aynı formülle türetilir (ProgressionService.costForLevel ile aynı formül).
function UIController.setProgression(handles: Handles, progression: { [string]: number })
	for _, upgradeId in UPGRADE_IDS do
		local button = handles.upgradeButtons[upgradeId]
		local curve = EconomyConfig.UPGRADES[upgradeId]
		local level = progression[UPGRADE_LEVEL_FIELD[upgradeId]] or 0
		if level >= curve.maxLevel then
			button.Text = `{upgradeId} Lv.{level} — MAX`
		else
			local cost = math.floor(curve.baseCost * curve.growth ^ level)
			button.Text = `{upgradeId} Lv.{level} — {cost} Shards`
		end
	end
end

-- MRNG-033: koleksiyon dizini. TÜM katalog gösterilir — keşfedilmemiş kayıtlar "???" ile
-- gizlenir (ad/rarity spoiler değil), keşfedilenler gerçek isim+rarity ile. collectionDiscovered
-- inventory'den BAĞIMSIZ (salvage ile envanterden düşse bile keşif kalıcıdır).
function UIController.setCollection(handles: Handles, collectionDiscovered: { [string]: boolean })
	for _, child in handles.collectionFrame:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local discoveredCount = 0
	local order = 0
	for _, entry in MutationCatalog.Entries do
		order += 1
		if collectionDiscovered[entry.id] == true then
			discoveredCount += 1
			local tier = RarityConfig.ById[entry.rarityId]
			makeListRow(handles.collectionFrame, order, `{entry.displayName} ({entry.rarityId})`, tier.color)
		else
			makeListRow(handles.collectionFrame, order, "??? (henüz keşfedilmedi)", Color3.fromRGB(90, 90, 90))
		end
	end
	handles.collectionHeader.Text = `Collection ({discoveredCount}/{MutationCatalog.TOTAL_COUNT} keşfedildi)`
end

-- Envanter satırları tıklanabilir (equip/unequip). equipped: slot -> mutationId (server'ın
-- kalıcı profilinden, ProfileSync/StateSync ile gelir).
-- MRNG-045: satır iki ayrı dokunma hedefine bölündü — ana buton (equip/unequip) + ayrı
-- "Parçala" butonu (salvage). Önceki tasarım salvage'i YALNIZ sağ-tık (MouseButton2Click) ile
-- sunuyordu — dokunmatik cihazlarda "sağ tık" karşılığı YOK, mobilde salvage'e ERİŞİLEMEZDİ
-- (core loop'u bozan somut bir mobil kusur, R-07). Sağ-tık masaüstünde kısayol olarak KORUNUR.
function UIController.setInventory(handles: Handles, mutationIds: { string }, equipped: { [string]: string })
	for _, child in handles.inventoryFrame:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	local equippedIds: { [string]: boolean } = {}
	for _, id in equipped do
		equippedIds[id] = true
	end

	local order = 0
	for _, mutationId in mutationIds do
		order += 1
		local entry = MutationCatalog.ById[mutationId]
		if entry ~= nil then
			local tier = RarityConfig.ById[entry.rarityId]
			local isEquipped = equippedIds[mutationId] == true
			local prefix = if isEquipped then "[EQUIPPED] " else ""

			local row = Instance.new("Frame")
			row.Name = `Row{order}`
			row.LayoutOrder = order
			row.Size = UDim2.new(1, 0, 0, 44)
			row.BackgroundTransparency = 1
			row.Parent = handles.inventoryFrame

			local rowLayout = Instance.new("UIListLayout")
			rowLayout.FillDirection = Enum.FillDirection.Horizontal
			rowLayout.Padding = UDim.new(0, 4)
			rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
			rowLayout.Parent = row

			-- Ana buton: sol tık (masaüstü) / dokunma (mobil) — equip/unequip. >=44px yükseklik.
			local button = Instance.new("TextButton")
			button.Name = "EquipButton"
			button.LayoutOrder = 1
			button.Size = UDim2.new(1, -70, 1, 0)
			button.BackgroundTransparency = if isEquipped then 0.7 else 1
			button.BackgroundColor3 = Color3.fromRGB(66, 133, 244)
			button.AutoButtonColor = true
			button.TextColor3 = tier.color
			button.TextXAlignment = Enum.TextXAlignment.Left
			button.TextWrapped = true
			button.Font = Enum.Font.SourceSans
			button.TextSize = 16
			button.Text = `{prefix}{order}. {entry.displayName} ({entry.rarityId})`
			button.Parent = row
			button.MouseButton1Click:Connect(function()
				handles.onInventoryItemClick(mutationId)
			end)

			-- Ayrı buton: her platformda ERİŞİLEBİLİR salvage (MRNG-045). Sağ tık masaüstünde
			-- ek kısayol olarak ayrıca korunur (davranış değişmedi, yalnız ARTIK ZORUNLU değil).
			local salvageButton = Instance.new("TextButton")
			salvageButton.Name = "SalvageButton"
			salvageButton.LayoutOrder = 2
			salvageButton.Size = UDim2.new(0, 66, 1, 0)
			salvageButton.BackgroundTransparency = 0.3
			salvageButton.BackgroundColor3 = Color3.fromRGB(120, 60, 60)
			salvageButton.AutoButtonColor = true
			salvageButton.TextColor3 = Color3.new(1, 1, 1)
			salvageButton.Font = Enum.Font.SourceSans
			salvageButton.TextSize = 14
			salvageButton.Text = "Parçala"
			salvageButton.Parent = row
			salvageButton.MouseButton1Click:Connect(function()
				handles.onInventoryItemSalvage(mutationId)
			end)
			button.MouseButton2Click:Connect(function()
				handles.onInventoryItemSalvage(mutationId)
			end)
		end
	end
end

return UIController
