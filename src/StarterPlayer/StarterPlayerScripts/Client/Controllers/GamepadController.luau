--!strict
-- GamepadController: konsol/gamepad odak navigasyonu (MRNG-057, MRNG-067 genişletmesi).
-- Client-only. KAPSAM SINIRI: bu servis YALNIZ hangi GuiButton'ın gamepad odağında olduğunu
-- yönetir (NextSelectionUp/Down + GuiService.SelectedObject). Roll/equip/salvage/upgrade
-- AKSİYONLARI ayrı bir "gamepad roll" fonksiyonu GEREKTİRMEZ — Roblox motoru, Selected bir
-- GuiButton'da gamepad ButtonA/klavye Enter basıldığında o butonun MouseButton1Click'ini
-- OTOMATİK ateşler; RollController/UIController'daki mevcut MouseButton1Click bağlantıları
-- DEĞİŞTİRİLMEDİ (D3: gereksiz katman yasağı, D2: bu dosya salt navigasyon).
--
-- MRNG-065/066 panel mimarisi: dış zincir (her zaman erişilebilir HUD butonları) + panel
-- açıldığında o panele özel iç zincir (CloseButton + içerik butonları). Panel kapanınca odak,
-- paneli AÇAN butona geri döner (Back/Close davranışı, MRNG-067).
--
-- Bu controller diğer UI controller'ların (RollController/UIController/DailyController)
-- ÜRETTİĞİ mevcut Instance'ları PlayerGui üzerinden BULUR ve okur — onları OLUŞTURMAZ/
-- DEĞİŞTİRMEZ (read-only tüketici).
--
-- GERÇEK DONANIM NOTU: bu dosya yalnız TEKNİK navigasyon iskeletini kurar. Backlog acceptance'ı
-- ("PC'ye bağlı gamepad ile doğrulama") gerçek fiziksel donanım gerektirir — MCP ortamında
-- YAPILAMAZ; kullanıcının kendi donanımıyla doğrulaması gerekir.

local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local HookBus = require(script.Parent.Parent.HookBus)

local GamepadController = {}

local outerChain: { GuiButton } = {}
local lastOuterSelection: GuiButton? = nil
local currentPanelName: string? = nil

local rewireScheduled = false

-- MRNG-072: "visible keyboard/gamepad focus states" — Roblox'un varsayılan SelectedObject
-- vurgusu platforma göre tutarsız görünebilir; burada GuiService.SelectedObject her değiştiğinde
-- ACCENT rengi bir UIStroke ekleyip/kaldıran EXPLICIT bir odak halkası eklenir (mevcut buton
-- stiline dokunmadan, additive bir çocuk UIStroke olarak).
local FOCUS_RING_COLOR = Color3.fromRGB(255, 221, 130)
local currentFocusRing: UIStroke? = nil
local currentFocusTarget: GuiObject? = nil

local function clearFocusRing()
	if currentFocusRing ~= nil then
		currentFocusRing:Destroy()
		currentFocusRing = nil
	end
	currentFocusTarget = nil
end

local function applyFocusRing(target: GuiObject?)
	clearFocusRing()
	if target == nil then
		return
	end
	local ring = Instance.new("UIStroke")
	ring.Name = "GamepadFocusRing"
	ring.Color = FOCUS_RING_COLOR
	ring.Thickness = 2.5
	ring.Transparency = 0
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Parent = target
	currentFocusRing = ring
	currentFocusTarget = target
end

GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
	local selected = GuiService.SelectedObject
	if selected ~= currentFocusTarget then
		applyFocusRing(if selected ~= nil and selected:IsA("GuiObject") then selected :: GuiObject else nil)
	end
end)

local function sortByLayoutOrder(rows: { Instance }): { Instance }
	table.sort(rows, function(a, b)
		return (a :: any).LayoutOrder < (b :: any).LayoutOrder
	end)
	return rows
end

local function linkChain(chain: { GuiButton }, loop: boolean)
	for i, btn in chain do
		btn.SelectionOrder = i
		btn.NextSelectionUp = if i > 1 then chain[i - 1] elseif loop then chain[#chain] else nil
		btn.NextSelectionDown = if i < #chain then chain[i + 1] elseif loop then chain[1] else nil
	end
end

function GamepadController.init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

	local rollUi = playerGui:WaitForChild("MutationRollUI")
	local rightHud = rollUi:WaitForChild("RightHud")
	local bottomBar = rollUi:WaitForChild("BottomBar")
	local backpackPanel = rollUi:WaitForChild("BackpackPanel")
	local indexPanel = rollUi:WaitForChild("IndexPanel")
	local upgradePanel = rollUi:WaitForChild("UpgradePanel")
	local potionsPanel = rollUi:WaitForChild("PotionsPanel")
	local revealOverlay = rollUi:WaitForChild("RevealOverlay")

	local rollButton = bottomBar:WaitForChild("RollButton") :: GuiButton
	local backpackButton = bottomBar:WaitForChild("BackpackButton") :: GuiButton
	local upgradeBottomButton = bottomBar:WaitForChild("UpgradeButton") :: GuiButton
	local indexButton = rightHud:WaitForChild("IndexButton") :: GuiButton
	local potionsButton = rightHud:WaitForChild("PotionsButton") :: GuiButton
	local upgradesQuickButton = rightHud:WaitForChild("UpgradesButton") :: GuiButton
	local accessibilityButton = rollUi:WaitForChild("AccessibilityButton") :: GuiButton

	local dailyUi = playerGui:WaitForChild("DailyPanelGui")
	local dailyPanel = dailyUi:WaitForChild("DailyPanel")
	local dailyClaimButton = dailyPanel:WaitForChild("ClaimButton") :: GuiButton

	------------------------------------------------------------------
	-- DIŞ ZİNCİR: her zaman erişilebilir HUD butonları (yalnız GÖRÜNÜR olanlar zincire girer —
	-- Shop/Teleport 0.7'ye kadar gizli, MRNG-062R4/proposal §3 kararı).
	------------------------------------------------------------------
	local function rewireOuterChain()
		rewireScheduled = false
		local candidates: { GuiButton } =
			{ backpackButton, rollButton, upgradeBottomButton, indexButton, potionsButton, upgradesQuickButton, accessibilityButton }
		outerChain = {}
		for _, btn in candidates do
			if btn.Visible then
				table.insert(outerChain, btn)
			end
		end
		if dailyClaimButton.Visible then
			table.insert(outerChain, dailyClaimButton)
		end
		linkChain(outerChain, true)
	end

	local function scheduleOuterRewire()
		if rewireScheduled then
			return
		end
		rewireScheduled = true
		task.defer(rewireOuterChain)
	end

	------------------------------------------------------------------
	-- PANEL İÇ ZİNCİRLERİ: panel açıldığında CloseButton + içerik butonları zincirlenir,
	-- odak panele taşınır. Panel kapanınca odak DIŞ zincirdeki tetikleyici butona döner
	-- (Back/Close davranışı).
	------------------------------------------------------------------
	local function collectRowButtons(container: Instance, buttonNames: { string }): { GuiButton }
		local rows: { Instance } = {}
		for _, child in container:GetChildren() do
			if child:IsA("Frame") or child:IsA("GuiButton") then
				table.insert(rows, child)
			end
		end
		sortByLayoutOrder(rows)
		local buttons: { GuiButton } = {}
		for _, row in rows do
			if row:IsA("GuiButton") then
				table.insert(buttons, row)
			else
				for _, name in buttonNames do
					local btn = row:FindFirstChild(name)
					if btn ~= nil and btn:IsA("GuiButton") then
						table.insert(buttons, btn)
					end
				end
			end
		end
		return buttons
	end

	local function wirePanel(panel: Instance, contentContainer: Instance?, buttonNames: { string })
		local closeButton = panel:WaitForChild("CloseButton") :: GuiButton
		local chain: { GuiButton } = { closeButton }
		if contentContainer ~= nil then
			for _, btn in collectRowButtons(contentContainer, buttonNames) do
				table.insert(chain, btn)
			end
		end
		linkChain(chain, true)
		return closeButton, chain
	end

	local function focusPanel(panelName: string, panel: Frame, contentContainer: Instance?, buttonNames: { string })
		local closeButton, _chain = wirePanel(panel, contentContainer, buttonNames)
		currentPanelName = panelName
		if GuiService.SelectedObject ~= nil and (GuiService.SelectedObject :: GuiObject):IsDescendantOf(panel) == false then
			lastOuterSelection = GuiService.SelectedObject :: GuiButton
		end
		GuiService.SelectedObject = closeButton
	end

	local function unfocusPanel()
		currentPanelName = nil
		if lastOuterSelection ~= nil and lastOuterSelection.Visible then
			GuiService.SelectedObject = lastOuterSelection
		elseif #outerChain > 0 then
			GuiService.SelectedObject = outerChain[1]
		end
	end

	backpackPanel:GetPropertyChangedSignal("Visible"):Connect(function()
		if (backpackPanel :: Frame).Visible then
			focusPanel("Backpack", backpackPanel :: Frame, backpackPanel:FindFirstChild("InventoryList"), { "EquipButton", "SalvageButton" })
		elseif currentPanelName == "Backpack" then
			unfocusPanel()
		end
	end)
	indexPanel:GetPropertyChangedSignal("Visible"):Connect(function()
		if (indexPanel :: Frame).Visible then
			focusPanel("Index", indexPanel :: Frame, nil, {})
		elseif currentPanelName == "Index" then
			unfocusPanel()
		end
	end)
	upgradePanel:GetPropertyChangedSignal("Visible"):Connect(function()
		if (upgradePanel :: Frame).Visible then
			local body = upgradePanel:FindFirstChild("Body")
			focusPanel("Upgrade", upgradePanel :: Frame, body, {})
		elseif currentPanelName == "Upgrade" then
			unfocusPanel()
		end
	end)
	potionsPanel:GetPropertyChangedSignal("Visible"):Connect(function()
		if (potionsPanel :: Frame).Visible then
			focusPanel("Potions", potionsPanel :: Frame, nil, {})
		elseif currentPanelName == "Potions" then
			unfocusPanel()
		end
	end)
	revealOverlay:GetPropertyChangedSignal("Visible"):Connect(function()
		if (revealOverlay :: Frame).Visible then
			local continueButton = revealOverlay:WaitForChild("ContinueButton") :: GuiButton
			if GuiService.SelectedObject ~= nil then
				lastOuterSelection = GuiService.SelectedObject :: GuiButton
			end
			GuiService.SelectedObject = continueButton
		elseif GuiService.SelectedObject == revealOverlay:FindFirstChild("ContinueButton") then
			unfocusPanel()
		end
	end)

	------------------------------------------------------------------
	-- Konsol Back/B tuşu: açık panel varsa kapatır (Roblox otomatik atamıyor, elle bağlanır).
	------------------------------------------------------------------
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
			if currentPanelName ~= nil then
				local panel = rollUi:FindFirstChild(currentPanelName .. "Panel")
				if panel ~= nil and panel:IsA("Frame") then
					panel.Visible = false
				end
			end
		end
	end)

	local inv = backpackPanel:FindFirstChild("InventoryList")
	if inv ~= nil then
		inv.ChildAdded:Connect(function()
			if currentPanelName == "Backpack" then
				focusPanel("Backpack", backpackPanel :: Frame, inv, { "EquipButton", "SalvageButton" })
			end
		end)
		inv.ChildRemoved:Connect(function()
			if currentPanelName == "Backpack" then
				focusPanel("Backpack", backpackPanel :: Frame, inv, { "EquipButton", "SalvageButton" })
			end
		end)
	end

	for _, btn in { backpackButton, rollButton, upgradeBottomButton, indexButton, potionsButton, upgradesQuickButton, accessibilityButton } do
		btn:GetPropertyChangedSignal("Visible"):Connect(scheduleOuterRewire)
	end
	dailyClaimButton:GetPropertyChangedSignal("Visible"):Connect(scheduleOuterRewire)

	rewireOuterChain()

	local function ensureInitialSelection()
		if GuiService.SelectedObject == nil and #outerChain > 0 then
			GuiService.SelectedObject = outerChain[1]
		end
	end

	local hasFiredGamepadHook = false
	local function fireGamepadConnectedHookOnce()
		if hasFiredGamepadHook then
			return
		end
		hasFiredGamepadHook = true
		HookBus.fire("INPUT_GAMEPAD_CONNECTED", {})
	end

	UserInputService.GamepadConnected:Connect(function()
		ensureInitialSelection()
		fireGamepadConnectedHookOnce()
	end)
	if UserInputService:GetConnectedGamepads()[1] ~= nil then
		ensureInitialSelection()
		fireGamepadConnectedHookOnce()
	end
end

return GamepadController
