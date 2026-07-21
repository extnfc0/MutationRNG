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

local InputController = {}

-- Mobil erişilebilirlik minimumu (Apple HIG / Google Material ortak alt sınırı ~44-48px).
InputController.MIN_TOUCH_TARGET_PX = 44

-- Dokunmatik BİRİNCİL girdi mi (salt touch, fare yok) — masaüstü dokunmatik ekranları
-- (hem touch hem mouse) "mobil" saymaz, yalnız gerçek mobil/tablet profillerini hedefler.
function InputController.isTouchPrimary(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

function InputController.init()
	-- Aktif başlatma adımı yok: cihaz tespiti saf fonksiyon (isTouchPrimary), state veya
	-- bağlantı gerektirmez. Diğer controller'lar ihtiyaç duyarsa doğrudan çağırır.
end

return InputController
