--!strict
-- GamepadController: konsol/gamepad odak navigasyonu (MRNG-057). Client-only.
-- KAPSAM SINIRI: bu servis YALNIZ hangi GuiButton'ın gamepad odağında olduğunu yönetir
-- (NextSelectionUp/Down + GuiService.SelectedObject). Roll/equip/salvage/upgrade AKSİYONLARI
-- ayrı bir "gamepad roll" fonksiyonu GEREKTİRMEZ — Roblox motoru, Selected bir GuiButton'da
-- gamepad ButtonA/klavye Enter basıldığında o butonun MouseButton1Click'ini OTOMATİK ateşler;
-- UIController/DailyController'daki mevcut MouseButton1Click bağlantıları (RollController,
-- DailyController) DEĞİŞTİRİLMEDİ (D3: gereksiz katman yasağı, D2: bu dosya salt navigasyon).
--
-- Bu controller diğer UI controller'ların (RollController/UIController/DailyController)
-- ÜRETTİĞİ mevcut Instance'ları PlayerGui üzerinden BULUR ve okur — onları OLUŞTURMAZ/
-- DEĞİŞTİRMEZ (read-only tüketici; MRNG-045'te test edilmiş kırılgan UI kodu dokunulmadan kalır).
--
-- GERÇEK DONANIM NOTU: bu dosya yalnız TEKNİK navigasyon iskeletini kurar. Backlog acceptance'ı
-- ("PC'ye bağlı gamepad ile doğrulama") gerçek fiziksel donanım gerektirir — 0.4'teki gerçek
-- Android/iOS testleri gibi MCP ortamında YAPILAMAZ; kullanıcının kendi donanımıyla doğrulaması
-- gerekir (bkz. CURRENT_STATE.json notu).

local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local HookBus = require(script.Parent.Parent.HookBus)

local GamepadController = {}

local rollButton: GuiButton? = nil
local upgradeButtonsOrdered: { GuiButton } = {}
local inventoryFrame: Instance? = nil
local dailyClaimButton: GuiButton? = nil

local rewireScheduled = false

-- Envanter satırları (EquipButton + SalvageButton çiftleri) her StateSync'te yeniden çizilir
-- (UIController.setInventory: eski Frame'ler Destroy edilip yeniden oluşturulur) — bu yüzden
-- zincir STATİK kurulamaz, içerik her değiştiğinde YENİDEN kurulur (bkz. scheduleRewire).
local function collectInventoryButtons(): { GuiButton }
	local buttons: { GuiButton } = {}
	if inventoryFrame == nil then
		return buttons
	end
	local rows: { Instance } = {}
	for _, child in inventoryFrame:GetChildren() do
		if child:IsA("Frame") then
			table.insert(rows, child)
		end
	end
	table.sort(rows, function(a, b)
		return (a :: Frame).LayoutOrder < (b :: Frame).LayoutOrder
	end)
	for _, row in rows do
		local equipBtn = row:FindFirstChild("EquipButton")
		local salvageBtn = row:FindFirstChild("SalvageButton")
		if equipBtn ~= nil and equipBtn:IsA("GuiButton") then
			table.insert(buttons, equipBtn)
		end
		if salvageBtn ~= nil and salvageBtn:IsA("GuiButton") then
			table.insert(buttons, salvageBtn)
		end
	end
	return buttons
end

-- Basit doğrusal zincir: RollButton -> Upgrade butonları -> envanter (Equip/Salvage çiftleri) ->
-- Daily claim (görünürse). Yön hassasiyeti (satır-içi Left/Right vs satırlar-arası Up/Down)
-- BİLEREK uygulanmadı — placeholder UI (ADR-009), 0.6'da final UI polish'inde ayrıntılı
-- yön haritası yeniden kurulabilir; kabul kriteri ("odak navigasyonuyla roll/equip yapılır")
-- doğrusal zincirle de tam karşılanır.
local function rewireChain()
	rewireScheduled = false

	local chain: { GuiButton } = {}
	if rollButton ~= nil then
		table.insert(chain, rollButton)
	end
	for _, btn in upgradeButtonsOrdered do
		table.insert(chain, btn)
	end
	for _, btn in collectInventoryButtons() do
		table.insert(chain, btn)
	end
	if dailyClaimButton ~= nil and dailyClaimButton.Visible then
		table.insert(chain, dailyClaimButton)
	end

	for i, btn in chain do
		btn.SelectionOrder = i
		btn.NextSelectionUp = chain[i - 1]
		btn.NextSelectionDown = chain[i + 1]
	end
end

local function scheduleRewire()
	if rewireScheduled then
		return
	end
	rewireScheduled = true
	task.defer(rewireChain)
end

local function ensureInitialSelection()
	if GuiService.SelectedObject == nil and rollButton ~= nil then
		GuiService.SelectedObject = rollButton
	end
end

local hasFiredGamepadHook = false
-- MRNG-053: hook contract freeze — 0.6'nın gamepad-özel sunum ayarlamaları için tek seferlik
-- bildirim (yalnız İLK bağlantıda; her yeniden bağlanışta tekrar tekrar ateşlemez).
local function fireGamepadConnectedHookOnce()
	if hasFiredGamepadHook then
		return
	end
	hasFiredGamepadHook = true
	HookBus.fire("INPUT_GAMEPAD_CONNECTED", {})
end

function GamepadController.init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

	local rollUi = playerGui:WaitForChild("MutationRollUI")
	local main = rollUi:WaitForChild("Main")
	rollButton = main:WaitForChild("RollButton") :: GuiButton
	upgradeButtonsOrdered = {
		main:WaitForChild("UpgradeLuck") :: GuiButton,
		main:WaitForChild("UpgradeRollSpeed") :: GuiButton,
		main:WaitForChild("UpgradeStorage") :: GuiButton,
	}
	inventoryFrame = main:WaitForChild("InventoryList")

	local dailyUi = playerGui:WaitForChild("DailyPanelGui")
	local dailyPanel = dailyUi:WaitForChild("DailyPanel")
	dailyClaimButton = dailyPanel:WaitForChild("ClaimButton") :: GuiButton

	local inv = inventoryFrame :: Instance
	inv.ChildAdded:Connect(scheduleRewire)
	inv.ChildRemoved:Connect(scheduleRewire)

	local claimBtn = dailyClaimButton :: GuiButton
	claimBtn:GetPropertyChangedSignal("Visible"):Connect(scheduleRewire)

	rewireChain()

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
