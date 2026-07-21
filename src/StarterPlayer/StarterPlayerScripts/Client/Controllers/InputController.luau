--!strict
-- InputController: mobil dokunmatik hazırlık (MRNG-045). Client-only. 0.4 kapsamı BİLEREK
-- HAFİF — gamepad/konsol eşlemesi 0.5'e ertelendi (plan: "InputController — console mapping
-- 0.5'e alındı; 0.4 yükü hafifletildi"). Bu sürümde: (1) dokunmatik cihaz tespiti + diğer
-- controller'ların okuyabileceği paylaşılan bilgi, (2) dünya-uzayı etkileşimleri (Inspect
-- ClickDetector) zaten Roblox motoru tarafından dokunmaya çevrilir — ek kod GEREKMEZ (Roblox
-- resmi davranışı). UI dokunma hedefi boyutları (>=44px) ve salvage'in artık sağ-tık'a MECBUR
-- olmaması gibi düzeltmeler ilgili controller'ların KENDİ dosyalarında yapıldı (D2: her
-- controller kendi UI'ini kurar) — bkz. UIController (envanter satırı ayrı Parçala butonu),
-- DailyController (Claim butonu 44px + varsayılan mobil zıplama butonuyla çakışmayan konum).

local UserInputService = game:GetService("UserInputService")
local HookBus = require(script.Parent.Parent.HookBus)

local InputController = {}

-- Mobil erişilebilirlik minimumu (Apple HIG / Google Material ortak alt sınırı ~44-48px).
InputController.MIN_TOUCH_TARGET_PX = 44

-- Dokunmatik BİRİNCİL girdi mi (salt touch, fare yok) — masaüstü dokunmatik ekranları
-- (hem touch hem mouse) "mobil" saymaz, yalnız gerçek mobil/tablet profillerini hedefler.
function InputController.isTouchPrimary(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

function InputController.init()
	-- MRNG-053: hook contract freeze — 0.6'nın cihaza özgü sunum ayarlamaları (örn. konsol HUD
	-- büyütme) için tek seferlik cihaz tespiti bildirimi. Diğer davranış DEĞİŞMEDİ (isTouchPrimary
	-- saf fonksiyon olarak kalır, controller'lar onu doğrudan çağırmaya devam eder).
	if InputController.isTouchPrimary() then
		HookBus.fire("INPUT_DEVICE_TOUCH_DETECTED", { isTouch = true })
	end
end

return InputController
