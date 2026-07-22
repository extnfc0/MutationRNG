--!strict
-- UIController: MRNG-065 Expanded UI Art Pass + MRNG-066 reveal/panel sistemi.
-- Kenar-konumlu her-zaman-görünür HUD (sol kaynak şeridi, sağ hızlı-erişim sütunu, alt-orta
-- eylem çubuğu) + açılır paneller (Backpack/Index/Upgrade/Potions-kilitli) + roll reveal
-- overlay (yalnız kasıtlı eylemden sonra görünür, dünyayı KAPATMAZ). D2: salt UI kurulum/
-- binding, oyun mantığı YOK — RollController/DailyController mevcut remote çağrılarını
-- DEĞİŞTİRMEDEN bu modülün ürettiği Instance'lara bağlanır.
-- Faceted/chamfered dil (Art Direction Bible §15): gerçek 3D facet yerine UICorner+UIStroke
-- ile "kesilmiş çerçeve" hissi; rarity-renk vurguları yalnız KENARLIKLARDA (kısıtlı, §16).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local RarityConfig = require(ReplicatedStorage.Shared.RarityConfig)
local MutationCatalog = require(ReplicatedStorage.Shared.MutationCatalog)
local RNGShared = require(ReplicatedStorage.Shared.RNGShared)
local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)
local Sfx = require(script.Parent.Parent.Sfx)

-- MRNG-070: HOOK'A BAĞLI OLMAYAN saf-UI olayları (panel aç/kapa, roll-button basma, kilitli
-- toast) — UI_* hook kategorisi yalnız FTUE highlight içerir, yeni hook icat edilmez (bkz.
-- AudioController üst yorumu). Bu yüzden bu üç ses burada DOĞRUDAN çalınır.
local SFX_CLICK = "rbxassetid://88442833509532"
local SFX_PANEL_OPEN = "rbxassetid://100832247919675"
local SFX_LOCKED = "rbxassetid://83600603085349"

local UIController = {}

-- Restrained warm-galeri paleti (MRNG-060 ile tutarlı, mevcut RollButton mavisi/Shards altını
-- KORUNDU — yalnız çerçeve/panel dili eklendi, mevcut renk kimliği DEĞİŞMEDİ).
local PANEL_BG = Color3.fromRGB(22, 20, 18)
local PANEL_BG_TRANSPARENCY = 0.06
local ACCENT_STROKE = Color3.fromRGB(196, 154, 84)
local LOCKED_BG = Color3.fromRGB(46, 44, 41)
local LOCKED_TEXT = Color3.fromRGB(150, 144, 135)
local HUD_CHIP_BG = Color3.fromRGB(18, 17, 15)

local TOUCH_TARGET = 44 -- MRNG-045/067: mobil erişilebilirlik minimumu (px eşdeğeri)

local UPGRADE_IDS: { EconomyConfig.UpgradeId } = { "Luck", "RollSpeed", "Storage" }
local UPGRADE_LEVEL_FIELD: { [EconomyConfig.UpgradeId]: string } = {
	Luck = "luckLevel",
	RollSpeed = "rollSpeedLevel",
	Storage = "storageLevel",
}
local UPGRADE_ICON: { [string]: string } = { Luck = "◆", RollSpeed = "▲", Storage = "■" }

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
	-- MRNG-065/066: panel sistemi + reveal overlay + kilitli-özellik mesajlaşması.
	panels: { [string]: Frame },
	panelButtons: { [string]: GuiButton },
	revealOverlay: Frame,
	revealTitle: TextLabel,
	revealSubtitle: TextLabel,
	revealContinueButton: TextButton,
	lockedToast: TextLabel,
	blurEffect: BlurEffect,
	onInventoryItemClick: (mutationId: string) -> (), -- RollController tarafından atanır (equip/unequip)
	onInventoryItemSalvage: (mutationId: string) -> (), -- MRNG-030: sağ tık = salvage niyeti
}

-- Ortak "chamfered" çerçeve: UICorner + ince altın UIStroke — gerçek facet dilinin 2D
-- yaklaşımı (Roblox GuiObject'lerde 3D kesim yok).
local function applyFrameStyle(guiObject: GuiObject, cornerRadius: number, strokeTransparency: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, cornerRadius)
	corner.Parent = guiObject
	local stroke = Instance.new("UIStroke")
	stroke.Color = ACCENT_STROKE
	stroke.Thickness = 1.5
	stroke.Transparency = strokeTransparency or 0.35
	stroke.Parent = guiObject
	return corner, stroke
end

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

-- Sol HUD kaynak satırı: küçük kesik-köşe ikon kabı + sayı. TÜM slotlar aynı dili paylaşır.
local function makeResourceChip(parent: Instance, order: number, icon: string, accentColor: Color3): TextLabel
	local row = Instance.new("Frame")
	row.Name = `Chip{order}`
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 30)
	row.BackgroundTransparency = 1
	row.Parent = parent

	local iconBox = Instance.new("Frame")
	iconBox.Name = "IconBox"
	iconBox.Size = UDim2.new(0, 26, 0, 26)
	iconBox.Position = UDim2.new(0, 0, 0.5, -13)
	iconBox.BackgroundColor3 = HUD_CHIP_BG
	iconBox.BackgroundTransparency = 0.15
	iconBox.Parent = row
	applyFrameStyle(iconBox, 4, 0.2)

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, 0, 1, 0)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Font = Enum.Font.SourceSansBold
	iconLabel.TextSize = 16
	iconLabel.TextColor3 = accentColor
	iconLabel.Text = icon
	iconLabel.Parent = iconBox

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "Value"
	valueLabel.Size = UDim2.new(1, -34, 1, 0)
	valueLabel.Position = UDim2.new(0, 34, 0, 0)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Font = Enum.Font.SourceSansBold
	valueLabel.TextSize = 18
	valueLabel.TextColor3 = Color3.new(1, 1, 1)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Left
	valueLabel.TextStrokeTransparency = 0.5 -- okunabilir outline (kalın kontur tipografi)
	valueLabel.Text = "0"
	valueLabel.Parent = row

	return valueLabel
end

-- Sağ hızlı-erişim sütunu butonu. locked=true ise tıklama panel AÇMAZ, kısa bir "kilitli"
-- mesajı gösterir (kullanıcı talimatı: "boş fonksiyonel görünen ekran ASLA açılmaz").
local function makeQuickAccessButton(
	parent: Instance,
	order: number,
	name: string,
	icon: string,
	label: string,
	locked: boolean,
	hidden: boolean
): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.LayoutOrder = order
	button.Size = UDim2.new(0, TOUCH_TARGET, 0, TOUCH_TARGET)
	button.BackgroundColor3 = if locked then LOCKED_BG else HUD_CHIP_BG
	button.BackgroundTransparency = 0.1
	button.AutoButtonColor = not locked
	button.Font = Enum.Font.SourceSansBold
	button.TextSize = 18
	button.TextColor3 = if locked then LOCKED_TEXT else Color3.new(1, 1, 1)
	button.Text = icon
	button.Visible = not hidden
	button.Parent = parent
	applyFrameStyle(button, 6, if locked then 0.55 else 0.3)

	if locked then
		local badge = Instance.new("TextLabel")
		badge.Name = "LockBadge"
		badge.Size = UDim2.new(0, 14, 0, 14)
		badge.Position = UDim2.new(1, -12, 1, -12)
		badge.BackgroundTransparency = 1
		badge.Font = Enum.Font.SourceSansBold
		badge.TextSize = 12
		badge.TextColor3 = LOCKED_TEXT
		badge.Text = "🔒"
		badge.Parent = button
	end

	local tip = Instance.new("TextLabel")
	tip.Name = "Tooltip"
	tip.Size = UDim2.new(0, 96, 0, 20)
	tip.Position = UDim2.new(-1, -6, 0.5, -10)
	tip.BackgroundTransparency = 1
	tip.Font = Enum.Font.SourceSans
	tip.TextSize = 13
	tip.TextColor3 = Color3.new(1, 1, 1)
	tip.TextXAlignment = Enum.TextXAlignment.Right
	tip.Text = label
	tip.Visible = false
	tip.Parent = button
	button.MouseEnter:Connect(function()
		tip.Visible = true
	end)
	button.MouseLeave:Connect(function()
		tip.Visible = false
	end)

	return button
end

local function makePanelBase(screenGui: ScreenGui, name: string, title: string): (Frame, ScrollingFrame)
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.new(0.5, 0, 0.5, 0)
	panel.Size = UDim2.new(0.7, 0, 0.72, 0)
	-- MRNG-067: konsol-güvenli/tablet oranlarda taşmayı önlemek için makul üst sınır.
	panel.SizeConstraint = Enum.SizeConstraint.RelativeYY
	panel.BackgroundColor3 = PANEL_BG
	panel.BackgroundTransparency = PANEL_BG_TRANSPARENCY
	panel.Visible = false
	panel.ZIndex = 10
	panel.Parent = screenGui
	applyFrameStyle(panel, 10, 0.2)

	-- MRNG-068: panel aç/kapa tweeni bu UIScale üzerinden (openPanel/closeAllPanels'de kullanılır).
	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = panel

	local header = Instance.new("TextLabel")
	header.Name = "Header"
	header.Size = UDim2.new(1, -56, 0, 36)
	header.Position = UDim2.new(0, 16, 0, 8)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.SourceSansBold
	header.TextSize = 22
	header.TextColor3 = Color3.new(1, 1, 1)
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = title
	header.Parent = panel

	local closeButton = Instance.new("TextButton")
	closeButton.Name = "CloseButton"
	closeButton.Size = UDim2.new(0, TOUCH_TARGET, 0, TOUCH_TARGET)
	closeButton.Position = UDim2.new(1, -TOUCH_TARGET - 8, 0, 4)
	closeButton.BackgroundColor3 = HUD_CHIP_BG
	closeButton.BackgroundTransparency = 0.1
	closeButton.Font = Enum.Font.SourceSansBold
	closeButton.TextSize = 20
	closeButton.TextColor3 = Color3.new(1, 1, 1)
	closeButton.Text = "✕"
	closeButton.Parent = panel
	applyFrameStyle(closeButton, 6, 0.3)

	local body = Instance.new("ScrollingFrame")
	body.Name = "Body"
	body.Size = UDim2.new(1, -32, 1, -60)
	body.Position = UDim2.new(0, 16, 0, 52)
	body.BackgroundTransparency = 1
	body.ScrollBarThickness = 6
	body.CanvasSize = UDim2.new(0, 0, 0, 0)
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.Parent = panel

	return panel, body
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

	-- MRNG-066: arka plan bulanıklaştırma — YALNIZ büyük paneller açıkken (kısıtlı kullanım,
	-- kullanıcı talimatı). Mevcut MRNG-062R4 Cinematic* efektlerine DOKUNMAZ (ayrı, additive
	-- bir BlurEffect — isim çakışması yok).
	local blurEffect = Instance.new("BlurEffect")
	blurEffect.Name = "MRNG_UIBlur"
	blurEffect.Size = 0
	blurEffect.Parent = Lighting

	-- MRNG-034: sunucu geneli nadir roll duyurusu (placeholder = düz metin banner, ADR-009).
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
	announceBanner.ZIndex = 20
	announceBanner.Parent = screenGui
	applyFrameStyle(announceBanner, 6, 0.3)

	----------------------------------------------------------------------
	-- SOL HUD: kaynak şeridi (Shards + 3 mevcut upgrade seviyesi)
	----------------------------------------------------------------------
	local leftHud = Instance.new("Frame")
	leftHud.Name = "LeftHud"
	leftHud.AnchorPoint = Vector2.new(0, 0)
	leftHud.Position = UDim2.new(0, 12, 0, 64)
	leftHud.Size = UDim2.new(0, 150, 0, 150)
	leftHud.BackgroundColor3 = PANEL_BG
	leftHud.BackgroundTransparency = 0.25
	leftHud.Parent = screenGui
	applyFrameStyle(leftHud, 8, 0.4)

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
	leftLayout.Padding = UDim.new(0, 4)
	leftLayout.Parent = leftHud
	local leftPadding = Instance.new("UIPadding")
	leftPadding.PaddingTop = UDim.new(0, 8)
	leftPadding.PaddingLeft = UDim.new(0, 8)
	leftPadding.PaddingRight = UDim.new(0, 8)
	leftPadding.PaddingBottom = UDim.new(0, 8)
	leftPadding.Parent = leftHud

	local shardsLabel = makeResourceChip(leftHud, 1, "◆", Color3.fromRGB(240, 200, 80))
	local luckChip = makeResourceChip(leftHud, 2, "◆", RarityConfig.ById.LEGENDARY.color)
	local rollSpeedChip = makeResourceChip(leftHud, 3, "▲", Color3.fromRGB(120, 200, 255))
	local storageChip = makeResourceChip(leftHud, 4, "■", Color3.fromRGB(150, 200, 150))
	shardsLabel.Text = "0"

	----------------------------------------------------------------------
	-- SAĞ HUD: dikey hızlı-erişim sütunu (Shop/Index/Teleport/Potions/Upgrades)
	----------------------------------------------------------------------
	local rightHud = Instance.new("Frame")
	rightHud.Name = "RightHud"
	rightHud.AnchorPoint = Vector2.new(1, 0.5)
	rightHud.Position = UDim2.new(1, -12, 0.5, 0)
	rightHud.Size = UDim2.new(0, TOUCH_TARGET, 0, (TOUCH_TARGET + 8) * 5)
	rightHud.BackgroundTransparency = 1
	rightHud.Parent = screenGui

	local rightLayout = Instance.new("UIListLayout")
	rightLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rightLayout.Padding = UDim.new(0, 8)
	rightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rightLayout.Parent = rightHud

	-- MRNG-062R4/proposal §3: Shop/Teleport gerçek ürün/zone akışı olmadan GİZLİ (kullanıcı
	-- kararı). Potions görünür-kilitli. Rebirth EKLENMEZ.
	local shopButton = makeQuickAccessButton(rightHud, 1, "ShopButton", "$", "Shop (0.7)", true, true)
	local indexButton = makeQuickAccessButton(rightHud, 2, "IndexButton", "☰", "Collection Index", false, false)
	local teleportButton = makeQuickAccessButton(rightHud, 3, "TeleportButton", "→", "Teleport (0.7)", true, true)
	local potionsButton = makeQuickAccessButton(rightHud, 4, "PotionsButton", "⚗", "Potions — 0.7'de geliyor", true, false)
	local upgradesQuickButton = makeQuickAccessButton(rightHud, 5, "UpgradesButton", "⬆", "Upgrades", false, false)

	----------------------------------------------------------------------
	-- ALT-ORTA: birincil döngü eylemleri (Backpack / Roll / Upgrade)
	----------------------------------------------------------------------
	local bottomBar = Instance.new("Frame")
	bottomBar.Name = "BottomBar"
	bottomBar.AnchorPoint = Vector2.new(0.5, 1)
	bottomBar.Position = UDim2.new(0.5, 0, 1, -16)
	bottomBar.Size = UDim2.new(0, 3 * TOUCH_TARGET + 2 * 10 + 160, 0, TOUCH_TARGET + 10)
	bottomBar.BackgroundTransparency = 1
	bottomBar.Parent = screenGui

	local bottomLayout = Instance.new("UIListLayout")
	bottomLayout.FillDirection = Enum.FillDirection.Horizontal
	bottomLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bottomLayout.Padding = UDim.new(0, 10)
	bottomLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bottomLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	bottomLayout.Parent = bottomBar

	local backpackButton = Instance.new("TextButton")
	backpackButton.Name = "BackpackButton"
	backpackButton.LayoutOrder = 1
	backpackButton.Size = UDim2.new(0, 90, 0, TOUCH_TARGET)
	backpackButton.BackgroundColor3 = HUD_CHIP_BG
	backpackButton.BackgroundTransparency = 0.1
	backpackButton.Font = Enum.Font.SourceSansBold
	backpackButton.TextSize = 16
	backpackButton.TextColor3 = Color3.new(1, 1, 1)
	backpackButton.Text = "Backpack"
	backpackButton.Parent = bottomBar
	applyFrameStyle(backpackButton, 6, 0.3)

	local rollButton = Instance.new("TextButton")
	rollButton.Name = "RollButton"
	rollButton.LayoutOrder = 2
	rollButton.Size = UDim2.new(0, 140, 0, TOUCH_TARGET + 10)
	rollButton.Text = "Roll"
	rollButton.Font = Enum.Font.SourceSansBold
	rollButton.TextSize = 24
	rollButton.BackgroundColor3 = Color3.fromRGB(66, 133, 244)
	rollButton.TextColor3 = Color3.new(1, 1, 1)
	rollButton.TextStrokeTransparency = 0.4
	rollButton.Parent = bottomBar
	applyFrameStyle(rollButton, 8, 0.15)

	local ftueGlow = Instance.new("UIStroke")
	ftueGlow.Name = "FtueGlow"
	ftueGlow.Thickness = 3
	ftueGlow.Color = Color3.fromRGB(255, 215, 0)
	ftueGlow.Enabled = false
	ftueGlow.Parent = rollButton

	local ftueArrow = Instance.new("TextLabel")
	ftueArrow.Name = "FtueArrow"
	ftueArrow.Size = UDim2.new(1, 40, 0, 20)
	ftueArrow.Position = UDim2.new(0, -20, 0, -24)
	ftueArrow.BackgroundTransparency = 1
	ftueArrow.Font = Enum.Font.SourceSansBold
	ftueArrow.TextSize = 15
	ftueArrow.TextColor3 = Color3.fromRGB(255, 215, 0)
	ftueArrow.Text = "↓ İlk roll'unu yap!"
	ftueArrow.Visible = false
	ftueArrow.Parent = rollButton

	local upgradeButtonBottom = Instance.new("TextButton")
	upgradeButtonBottom.Name = "UpgradeButton"
	upgradeButtonBottom.LayoutOrder = 3
	upgradeButtonBottom.Size = UDim2.new(0, 90, 0, TOUCH_TARGET)
	upgradeButtonBottom.BackgroundColor3 = HUD_CHIP_BG
	upgradeButtonBottom.BackgroundTransparency = 0.1
	upgradeButtonBottom.Font = Enum.Font.SourceSansBold
	upgradeButtonBottom.TextSize = 16
	upgradeButtonBottom.TextColor3 = Color3.new(1, 1, 1)
	upgradeButtonBottom.Text = "Upgrade"
	upgradeButtonBottom.Parent = bottomBar
	applyFrameStyle(upgradeButtonBottom, 6, 0.3)

	-- MRNG-066: kısa ömürlü durum bildirimi (equip/unequip/salvage/upgrade/roll-hata mesajları) —
	-- alt çubuğun hemen üstünde, dünyayı KAPATMAYAN küçük bir toast. Eski davranış (resultLabel
	-- her zaman görünür kalıcı panel içinde) YERİNE geçti.
	local lockedToast = Instance.new("TextLabel")
	lockedToast.Name = "StatusToast"
	lockedToast.AnchorPoint = Vector2.new(0.5, 1)
	lockedToast.Position = UDim2.new(0.5, 0, 1, -16 - TOUCH_TARGET - 18)
	lockedToast.Size = UDim2.new(0, 420, 0, 30)
	lockedToast.BackgroundColor3 = PANEL_BG
	lockedToast.BackgroundTransparency = 0.15
	lockedToast.Font = Enum.Font.SourceSansBold
	lockedToast.TextSize = 15
	lockedToast.TextColor3 = Color3.new(1, 1, 1)
	lockedToast.TextWrapped = true
	lockedToast.Text = "Henüz roll yapılmadı."
	lockedToast.Visible = false
	lockedToast.Parent = screenGui
	applyFrameStyle(lockedToast, 6, 0.4)

	----------------------------------------------------------------------
	-- REVEAL OVERLAY: yalnız kasıtlı roll eyleminden SONRA görünür, dünyayı geçici olarak
	-- ortalar ama arkasında tam-ekran bir engel OLUŞTURMAZ (MRNG-066: "clean return to world").
	----------------------------------------------------------------------
	local revealOverlay = Instance.new("Frame")
	revealOverlay.Name = "RevealOverlay"
	revealOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
	revealOverlay.Position = UDim2.new(0.5, 0, 0.42, 0)
	revealOverlay.Size = UDim2.new(0, 360, 0, 150)
	revealOverlay.BackgroundColor3 = PANEL_BG
	revealOverlay.BackgroundTransparency = 0.08
	revealOverlay.Visible = false
	revealOverlay.ZIndex = 15
	revealOverlay.Parent = screenGui
	applyFrameStyle(revealOverlay, 10, 0.1)

	-- MRNG-068: reveal overlay giriş/çıkış tweeni bu UIScale üzerinden.
	local revealScale = Instance.new("UIScale")
	revealScale.Scale = 1
	revealScale.Parent = revealOverlay

	local revealTitle = Instance.new("TextLabel")
	revealTitle.Name = "Title"
	revealTitle.Size = UDim2.new(1, -24, 0, 50)
	revealTitle.Position = UDim2.new(0, 12, 0, 16)
	revealTitle.BackgroundTransparency = 1
	revealTitle.Font = Enum.Font.SourceSansBold
	revealTitle.TextSize = 26
	revealTitle.TextColor3 = Color3.new(1, 1, 1)
	revealTitle.TextWrapped = true
	revealTitle.Text = ""
	revealTitle.Parent = revealOverlay

	local revealSubtitle = Instance.new("TextLabel")
	revealSubtitle.Name = "Subtitle"
	revealSubtitle.Size = UDim2.new(1, -24, 0, 28)
	revealSubtitle.Position = UDim2.new(0, 12, 0, 64)
	revealSubtitle.BackgroundTransparency = 1
	revealSubtitle.Font = Enum.Font.SourceSansBold
	revealSubtitle.TextSize = 18
	revealSubtitle.TextColor3 = Color3.fromRGB(240, 200, 80)
	revealSubtitle.Text = ""
	revealSubtitle.Parent = revealOverlay

	local revealContinueButton = Instance.new("TextButton")
	revealContinueButton.Name = "ContinueButton"
	revealContinueButton.AnchorPoint = Vector2.new(0.5, 1)
	revealContinueButton.Position = UDim2.new(0.5, 0, 1, -12)
	revealContinueButton.Size = UDim2.new(0, 140, 0, 36)
	revealContinueButton.BackgroundColor3 = Color3.fromRGB(66, 133, 244)
	revealContinueButton.TextColor3 = Color3.new(1, 1, 1)
	revealContinueButton.Font = Enum.Font.SourceSansBold
	revealContinueButton.TextSize = 16
	revealContinueButton.Text = "Devam"
	revealContinueButton.Parent = revealOverlay
	applyFrameStyle(revealContinueButton, 6, 0.2)

	----------------------------------------------------------------------
	-- PANELLER: Backpack / Index / Upgrade / Potions (kilitli) — birinde-bir-anda açık.
	----------------------------------------------------------------------
	local panels: { [string]: Frame } = {}
	local panelButtons: { [string]: GuiButton } = {
		Backpack = backpackButton,
		Index = indexButton,
		Upgrade = upgradesQuickButton,
		UpgradeQuick = upgradeButtonBottom,
		Potions = potionsButton,
	}

	-- Backpack
	local backpackPanel, backpackBody = makePanelBase(screenGui, "BackpackPanel", "Backpack")
	panels.Backpack = backpackPanel
	local inventoryFrame = backpackBody
	inventoryFrame.Name = "InventoryList"
	local inventoryGrid = Instance.new("UIGridLayout")
	inventoryGrid.CellSize = UDim2.new(0, 150, 0, 56)
	inventoryGrid.CellPadding = UDim2.new(0, 8, 0, 8)
	inventoryGrid.SortOrder = Enum.SortOrder.LayoutOrder
	inventoryGrid.Parent = inventoryFrame

	-- Collection Index
	local indexPanel, indexBody = makePanelBase(screenGui, "IndexPanel", "Collection Index")
	panels.Index = indexPanel
	local collectionHeader = indexPanel.Header :: TextLabel
	local collectionFrame = indexBody
	collectionFrame.Name = "CollectionList"
	local collectionGrid = Instance.new("UIGridLayout")
	collectionGrid.CellSize = UDim2.new(0, 150, 0, 40)
	collectionGrid.CellPadding = UDim2.new(0, 8, 0, 8)
	collectionGrid.SortOrder = Enum.SortOrder.LayoutOrder
	collectionGrid.Parent = collectionFrame

	-- Upgrade (mevcut 3 track — fonksiyonel; Odds listesi de burada, Luck ile doğrudan ilişkili)
	local upgradePanel, upgradeBody = makePanelBase(screenGui, "UpgradePanel", "Upgrades")
	panels.Upgrade = upgradePanel
	local upgradeList = Instance.new("UIListLayout")
	upgradeList.SortOrder = Enum.SortOrder.LayoutOrder
	upgradeList.Padding = UDim.new(0, 8)
	upgradeList.Parent = upgradeBody

	local upgradeButtons: { [string]: TextButton } = {}
	local upgradeOrder = 0
	for _, upgradeId in UPGRADE_IDS do
		upgradeOrder += 1
		local button = Instance.new("TextButton")
		button.Name = `Upgrade{upgradeId}`
		button.LayoutOrder = upgradeOrder
		button.Size = UDim2.new(1, 0, 0, TOUCH_TARGET)
		button.BackgroundTransparency = 0.15
		button.BackgroundColor3 = HUD_CHIP_BG
		button.AutoButtonColor = true
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.Font = Enum.Font.SourceSans
		button.TextSize = 16
		button.Text = `{UPGRADE_ICON[upgradeId]} {upgradeId} Lv.0 — {EconomyConfig.UPGRADES[upgradeId].baseCost} Shards`
		button.Parent = upgradeBody
		applyFrameStyle(button, 6, 0.4)
		button.MouseButton1Click:Connect(function()
			onUpgradeClick(upgradeId)
		end)
		upgradeButtons[upgradeId] = button
	end

	local newTrackNote = Instance.new("TextLabel")
	newTrackNote.Name = "NewTrackNote"
	newTrackNote.LayoutOrder = upgradeOrder + 1
	newTrackNote.Size = UDim2.new(1, 0, 0, 28)
	newTrackNote.BackgroundTransparency = 1
	newTrackNote.Font = Enum.Font.SourceSans
	newTrackNote.TextSize = 13
	newTrackNote.TextColor3 = LOCKED_TEXT
	newTrackNote.TextWrapped = true
	newTrackNote.TextXAlignment = Enum.TextXAlignment.Left
	newTrackNote.Text = "🔒 Yeni track'ler 0.7'de geliyor."
	newTrackNote.Parent = upgradeBody

	local oddsHeader = Instance.new("TextLabel")
	oddsHeader.Name = "OddsHeader"
	oddsHeader.LayoutOrder = upgradeOrder + 2
	oddsHeader.Size = UDim2.new(1, 0, 0, 20)
	oddsHeader.BackgroundTransparency = 1
	oddsHeader.Font = Enum.Font.SourceSansBold
	oddsHeader.TextSize = 14
	oddsHeader.TextColor3 = Color3.fromRGB(200, 200, 200)
	oddsHeader.TextXAlignment = Enum.TextXAlignment.Left
	oddsHeader.Text = "Odds (gösterilen = gerçek)"
	oddsHeader.Parent = upgradeBody

	local oddsFrame = Instance.new("ScrollingFrame")
	oddsFrame.Name = "OddsList"
	oddsFrame.LayoutOrder = upgradeOrder + 3
	oddsFrame.Size = UDim2.new(1, 0, 0, 140)
	oddsFrame.BackgroundTransparency = 1
	oddsFrame.ScrollBarThickness = 4
	oddsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	oddsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	oddsFrame.Parent = upgradeBody

	local oddsLayout = Instance.new("UIListLayout")
	oddsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	oddsLayout.Parent = oddsFrame

	-- Potions — 0.6'da TAMAMEN kilitli, boş fonksiyonel ekran YOK (kullanıcı talimatı).
	local potionsPanel, potionsBody = makePanelBase(screenGui, "PotionsPanel", "Potions")
	panels.Potions = potionsPanel
	local potionsLocked = Instance.new("TextLabel")
	potionsLocked.Name = "LockedMessage"
	potionsLocked.Size = UDim2.new(1, 0, 0, 80)
	potionsLocked.BackgroundTransparency = 1
	potionsLocked.Font = Enum.Font.SourceSansBold
	potionsLocked.TextSize = 18
	potionsLocked.TextColor3 = LOCKED_TEXT
	potionsLocked.TextWrapped = true
	potionsLocked.Text = "🔒 Potion sistemi 0.7'de geliyor.\nBu panel şimdilik yalnız bir önizlemedir."
	potionsLocked.Parent = potionsBody

	-- MRNG-066: paneller arasında GÜVENLİ geçiş — bir panel açılırken diğerleri KAPANIR,
	-- reveal overlay açıkken panel AÇILAMAZ (çakışma/overlap önleme).
	local currentOpenPanel: string? = nil
	local blurTween: Tween? = nil

	local function setBlur(target: number)
		if blurTween ~= nil then
			blurTween:Cancel()
		end
		local tween = TweenService:Create(blurEffect, TweenInfo.new(0.18), { Size = target })
		blurTween = tween
		tween:Play()
	end

	-- MRNG-068: panel aç/kapa artık ani Visible-toggle DEĞİL, kısık bir scale+fade tween
	-- (bounce/elastic YOK - kullanıcı talimatı, yalnız Quad tek-yönlü).
	local function animatePanelIn(panel: Frame)
		local scale = panel:FindFirstChildOfClass("UIScale") :: UIScale
		panel.Visible = true
		scale.Scale = 0.88
		panel.BackgroundTransparency = 1
		TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(panel, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = PANEL_BG_TRANSPARENCY }):Play()
	end

	local function animatePanelOut(panel: Frame)
		local scale = panel:FindFirstChildOfClass("UIScale") :: UIScale
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.92 }):Play()
		local fade = TweenService:Create(panel, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 })
		fade:Play()
		fade.Completed:Connect(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed then
				panel.Visible = false
				scale.Scale = 1
				panel.BackgroundTransparency = PANEL_BG_TRANSPARENCY
			end
		end)
	end

	local function closeAllPanels()
		local wasOpen = currentOpenPanel ~= nil
		for _, panel in panels do
			if panel.Visible then
				animatePanelOut(panel)
			end
		end
		currentOpenPanel = nil
		setBlur(0)
		if wasOpen then
			Sfx.play(SFX_PANEL_OPEN, 0.18, 0.85)
		end
	end

	local function openPanel(name: string)
		if revealOverlay.Visible then
			return -- reveal açıkken panel açılmaz (overlap önleme)
		end
		if currentOpenPanel == name then
			closeAllPanels()
			return
		end
		closeAllPanels()
		local panel = panels[name]
		if panel ~= nil then
			animatePanelIn(panel)
			currentOpenPanel = name
			setBlur(14)
			Sfx.play(SFX_PANEL_OPEN, 0.3, 1.1)
		end
	end

	for panelName, panel in panels do
		local closeButton = panel:FindFirstChild("CloseButton") :: TextButton
		closeButton.MouseButton1Click:Connect(closeAllPanels)
	end

	backpackButton.MouseButton1Click:Connect(function()
		openPanel("Backpack")
	end)
	indexButton.MouseButton1Click:Connect(function()
		openPanel("Index")
	end)
	upgradesQuickButton.MouseButton1Click:Connect(function()
		openPanel("Upgrade")
	end)
	upgradeButtonBottom.MouseButton1Click:Connect(function()
		openPanel("Upgrade")
	end)

	-- Kilitli butonlar: panel AÇMAZ, kısa toast gösterir.
	local function showLockedToast(message: string)
		lockedToast.Text = "🔒 " .. message
		lockedToast.Visible = true
		Sfx.play(SFX_LOCKED, 0.3)
		task.delay(2.5, function()
			if lockedToast.Text == "🔒 " .. message then
				lockedToast.Visible = false
			end
		end)
	end

	-- MRNG-068: roll butonu basma geri bildirimi - kısa bir renk-koyulaşma round-trip (Size
	-- DEĞİL, çünkü BottomBar UIListLayout içinde - Size tweeni komşu butonları kaydırırdı).
	-- MouseButton1Click kullanılır (Down/Up DEĞİL) - GamepadController'ın belgelediği gibi
	-- gamepad ButtonA/dokunmatik hepsi Click'i tetikler, cihaz-bağımsız garanti.
	local rollButtonBaseColor = rollButton.BackgroundColor3
	rollButton.MouseButton1Click:Connect(function()
		rollButton.BackgroundColor3 = rollButtonBaseColor:Lerp(Color3.new(0, 0, 0), 0.22)
		TweenService:Create(rollButton, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = rollButtonBaseColor }):Play()
		Sfx.play(SFX_CLICK, 0.3, 0.9)
	end)
	shopButton.MouseButton1Click:Connect(function()
		showLockedToast("Shop 0.7'de geliyor.")
	end)
	teleportButton.MouseButton1Click:Connect(function()
		showLockedToast("Teleport, yeni zone'lar 0.7'de gelince aktif olacak.")
	end)
	potionsButton.MouseButton1Click:Connect(function()
		openPanel("Potions") -- kilitli AMA bilgilendirici bir önizleme paneli göstermesi istendi
	end)

	local handles: Handles = {
		rollButton = rollButton,
		resultLabel = lockedToast,
		shardsLabel = shardsLabel,
		upgradeButtons = upgradeButtons,
		oddsFrame = oddsFrame,
		collectionHeader = collectionHeader,
		collectionFrame = collectionFrame,
		inventoryFrame = inventoryFrame,
		announceBanner = announceBanner,
		ftueGlow = ftueGlow,
		ftueArrow = ftueArrow,
		panels = panels,
		panelButtons = panelButtons,
		revealOverlay = revealOverlay,
		revealTitle = revealTitle,
		revealSubtitle = revealSubtitle,
		revealContinueButton = revealContinueButton,
		lockedToast = lockedToast,
		blurEffect = blurEffect,
		onInventoryItemClick = onInventoryItemClick,
		onInventoryItemSalvage = onInventoryItemSalvage,
	}

	-- MRNG-064R-eşdeğeri okunabilirlik: luckChip/rollSpeedChip/storageChip değerleri
	-- setProgression'da güncellenir (aşağıda closures ile Handles dışı saklanır).
	local handlesAny = handles :: any
	handlesAny._luckChip = luckChip
	handlesAny._rollSpeedChip = rollSpeedChip
	handlesAny._storageChip = storageChip

	revealContinueButton.MouseButton1Click:Connect(function()
		UIController.hideReveal(handles)
	end)

	UIController.setOdds(handles, 0)
	return handles
end

----------------------------------------------------------------------
-- Reveal: yalnız kasıtlı roll eyleminden SONRA çağrılır (RollController). Panel açıksa
-- otomatik kapatılır (overlap önleme) — reveal her zaman ÖNCELİKLİDİR.
----------------------------------------------------------------------
-- MRNG-068: reveal artık ani Visible=true DEĞİL, rank'a göre ölçeklenen bir giriş tweeni
-- (Common=hızlı/kısık ~0.2s, Legendary=daha belirgin ~0.36s - "fast and restrained" / "longer
-- and more dramatic ama frustrating DEĞİL" kullanıcı talimatı). rank verilmezse Common varsayılır.
function UIController.showReveal(handles: Handles, title: string, subtitle: string, color: Color3, rank: number?)
	local r = math.clamp(rank or 1, 1, 5)
	for _, panel in handles.panels do
		panel.Visible = false
	end
	local overlay = handles.revealOverlay
	local scale = overlay:FindFirstChildOfClass("UIScale") :: UIScale
	handles.blurEffect.Size = 10
	handles.revealTitle.Text = title
	handles.revealTitle.TextColor3 = color
	handles.revealSubtitle.Text = subtitle
	overlay.Visible = true
	overlay.BackgroundTransparency = 1
	scale.Scale = 0.82

	local inDuration = 0.16 + 0.04 * r
	TweenService:Create(scale, TweenInfo.new(inDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(overlay, TweenInfo.new(inDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.08 }):Play()

	local autoDismiss = 3.2 + 0.3 * r -- Common ~3.5s .. Legendary ~4.7s
	task.delay(autoDismiss, function()
		if handles.revealTitle.Text == title then
			UIController.hideReveal(handles)
		end
	end)
end

-- MRNG-068: reveal çıkış tweeni - "Devam" butonu VEYA otomatik dismiss ile aynı yoldan geçer.
function UIController.hideReveal(handles: Handles)
	local overlay = handles.revealOverlay
	if not overlay.Visible then
		return
	end
	local scale = overlay:FindFirstChildOfClass("UIScale") :: UIScale
	TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.86 }):Play()
	local fade = TweenService:Create(overlay, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 })
	fade:Play()
	fade.Completed:Connect(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed then
			overlay.Visible = false
			scale.Scale = 1
			handles.blurEffect.Size = 0
		end
	end)
end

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

-- MRNG-066: kısa ömürlü durum bildirimi (equip/unequip/salvage/upgrade/roll-hata). Roll
-- BAŞARISI artık showReveal ile ayrı ele alınır (RollController).
function UIController.setResultText(handles: Handles, text: string, color: Color3)
	handles.lockedToast.Text = text
	handles.lockedToast.TextColor3 = color
	handles.lockedToast.Visible = true
	task.delay(3.5, function()
		if handles.lockedToast.Text == text then
			handles.lockedToast.Visible = false
		end
	end)
end

function UIController.setShards(handles: Handles, shards: number)
	handles.shardsLabel.Text = tostring(shards)
end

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

function UIController.setProgression(handles: Handles, progression: { [string]: number })
	for _, upgradeId in UPGRADE_IDS do
		local button = handles.upgradeButtons[upgradeId]
		local curve = EconomyConfig.UPGRADES[upgradeId]
		local level = progression[UPGRADE_LEVEL_FIELD[upgradeId]] or 0
		if level >= curve.maxLevel then
			button.Text = `{UPGRADE_ICON[upgradeId]} {upgradeId} Lv.{level} — MAX`
		else
			local cost = math.floor(curve.baseCost * curve.growth ^ level)
			button.Text = `{UPGRADE_ICON[upgradeId]} {upgradeId} Lv.{level} — {cost} Shards`
		end
	end
	local luckChip = (handles :: any)._luckChip :: TextLabel
	local rollSpeedChip = (handles :: any)._rollSpeedChip :: TextLabel
	local storageChip = (handles :: any)._storageChip :: TextLabel
	luckChip.Text = tostring(progression[UPGRADE_LEVEL_FIELD.Luck] or 0)
	rollSpeedChip.Text = tostring(progression[UPGRADE_LEVEL_FIELD.RollSpeed] or 0)
	storageChip.Text = tostring(progression[UPGRADE_LEVEL_FIELD.Storage] or 0)
end

function UIController.setCollection(handles: Handles, collectionDiscovered: { [string]: boolean })
	-- MRNG-065: hücreler artık Frame (ızgara kartı) - eski TextLabel-temizleme WAS eski düz-liste
	-- tasarımından kalmıştı, Frame'leri temizlemediği için her StateSync'te eski hücreler BİRİKİYORDU.
	for _, child in handles.collectionFrame:GetChildren() do
		if child:IsA("Frame") then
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
			local cell = makeListRow(handles.collectionFrame, order, `{entry.displayName}`, tier.color)
			cell.Size = UDim2.new(1, 0, 1, 0)
			cell.TextWrapped = true
			local cellFrame = Instance.new("Frame")
			cellFrame.Name = `Cell{order}`
			cellFrame.LayoutOrder = order
			cellFrame.BackgroundColor3 = HUD_CHIP_BG
			cellFrame.BackgroundTransparency = 0.3
			cellFrame.Parent = handles.collectionFrame
			applyFrameStyle(cellFrame, 4, 0.5)
			cell.Parent = cellFrame
		else
			local cellFrame = Instance.new("Frame")
			cellFrame.Name = `Cell{order}`
			cellFrame.LayoutOrder = order
			cellFrame.BackgroundColor3 = HUD_CHIP_BG
			cellFrame.BackgroundTransparency = 0.55
			cellFrame.Parent = handles.collectionFrame
			applyFrameStyle(cellFrame, 4, 0.65)
			local q = Instance.new("TextLabel")
			q.Size = UDim2.new(1, 0, 1, 0)
			q.BackgroundTransparency = 1
			q.Font = Enum.Font.SourceSans
			q.TextSize = 14
			q.TextColor3 = Color3.fromRGB(90, 90, 90)
			q.Text = "???"
			q.Parent = cellFrame
		end
	end
	handles.collectionHeader.Text = `Collection Index ({discoveredCount}/{MutationCatalog.TOTAL_COUNT})`
end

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

			-- MRNG-065: Backpack kart-ızgara hücresi — kesik-köşe kap + rarity kenarlık rengi.
			local card = Instance.new("Frame")
			card.Name = `Card{order}`
			card.LayoutOrder = order
			card.BackgroundColor3 = HUD_CHIP_BG
			card.BackgroundTransparency = if isEquipped then 0 else 0.2
			card.Parent = handles.inventoryFrame
			local _corner, cardStroke = applyFrameStyle(card, 6, 0.15)
			cardStroke.Color = tier.color
			cardStroke.Thickness = if isEquipped then 2.5 else 1.5

			local nameLabel = Instance.new("TextLabel")
			nameLabel.Name = "NameLabel"
			nameLabel.Size = UDim2.new(1, -8, 0, 32)
			nameLabel.Position = UDim2.new(0, 4, 0, 2)
			nameLabel.BackgroundTransparency = 1
			nameLabel.TextColor3 = tier.color
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.TextYAlignment = Enum.TextYAlignment.Top
			nameLabel.TextWrapped = true
			nameLabel.Font = Enum.Font.SourceSansBold
			nameLabel.TextSize = 14
			nameLabel.Text = (if isEquipped then "★ " else "") .. entry.displayName
			nameLabel.Parent = card
			nameLabel.ZIndex = 2

			local clickCatcher = Instance.new("TextButton")
			clickCatcher.Name = "EquipButton"
			clickCatcher.Size = UDim2.new(1, 0, 1, -18)
			clickCatcher.BackgroundTransparency = 1
			clickCatcher.Text = ""
			clickCatcher.Parent = card
			clickCatcher.MouseButton1Click:Connect(function()
				handles.onInventoryItemClick(mutationId)
			end)

			local salvageButton = Instance.new("TextButton")
			salvageButton.Name = "SalvageButton"
			salvageButton.Size = UDim2.new(1, -8, 0, 16)
			salvageButton.Position = UDim2.new(0, 4, 1, -18)
			salvageButton.BackgroundTransparency = 0.4
			salvageButton.BackgroundColor3 = Color3.fromRGB(120, 60, 60)
			salvageButton.Font = Enum.Font.SourceSans
			salvageButton.TextSize = 11
			salvageButton.TextColor3 = Color3.new(1, 1, 1)
			salvageButton.Text = "Parçala"
			salvageButton.Parent = card
			salvageButton.MouseButton1Click:Connect(function()
				handles.onInventoryItemSalvage(mutationId)
			end)
			clickCatcher.MouseButton2Click:Connect(function()
				handles.onInventoryItemSalvage(mutationId)
			end)
		end
	end
end

return UIController
