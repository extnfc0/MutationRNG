--!strict
-- AccessibilitySettings: MRNG-072 accessibility pass. Client-only, IN-MEMORY yalnız (kullanıcı
-- talimatı: "client-only accessibility option may be used without profile persistence, do not add
-- schema fields" — hiçbir DataStore/profile alanına YAZMAZ, rejoin'de varsayılana döner, kasıtlı).
-- Reveal-scale/camera-focus/screen-motion azaltma tercihini tutan tek bayrak: reducedMotion.

local AccessibilitySettings = {}

local reducedMotion = false
local listeners: { (boolean) -> () } = {}

function AccessibilitySettings.isReducedMotion(): boolean
	return reducedMotion
end

-- Dönüş değeri: disconnect fonksiyonu (HookBus.connect ile aynı çağrı deseni).
function AccessibilitySettings.onChanged(callback: (boolean) -> ()): () -> ()
	table.insert(listeners, callback)
	local disconnected = false
	return function()
		if disconnected then
			return
		end
		disconnected = true
		local idx = table.find(listeners, callback)
		if idx ~= nil then
			table.remove(listeners, idx)
		end
	end
end

function AccessibilitySettings.toggle(): boolean
	reducedMotion = not reducedMotion
	for _, callback in listeners do
		local ok, err = pcall(callback, reducedMotion)
		if not ok then
			warn(`AccessibilitySettings: dinleyici hata verdi: {err}`)
		end
	end
	return reducedMotion
end

return AccessibilitySettings
