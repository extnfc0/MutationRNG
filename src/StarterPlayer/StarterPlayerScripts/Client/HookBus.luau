--!strict
-- HookBus: 0.6 sunum kancaları için event bus (MRNG-053, hook contract freeze). Client-only.
-- KAPSAM: bu SÖZLEŞME MEKANİZMASIDIR (event isimleri HookRegistry'de DONDURULDU) — gerçek VFX/
-- SFX/animasyon/kamera ÜRETİMİ 0.6'dadır (ADR-009, GÖRSEL AGENT KİLİDİ). 0.5'te yalnız BUS
-- mekanizması + var olan tetikleme noktalarında ADDİTİF fire() çağrıları + stub-dinleyici smoke
-- testi vardır — production'da HENÜZ hiçbir gerçek dinleyici YOK (0.6'ya kadar sessiz kalır).
--
-- HookRegistry (ReplicatedStorage/Shared) geçerli ID kelime hazinesidir; burası çalışma zamanı
-- fire/connect mekanizmasıdır. Geçersiz bir ID ile fire/connect çağrısı SESSİZCE yutulmaz,
-- YÜKSEK SESLE hata verir (D7 disiplini) — 0.6 ekibi yanlış yazılmış bir hook adını ANINDA fark eder.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HookRegistry = require(ReplicatedStorage.Shared.HookRegistry)

local HookBus = {}

-- HOOK_CONTRACT.md ile birlikte sürümlenir; sözleşmeye YENİ bir ID eklemek (kaldırma/yeniden
-- adlandırma DEĞİL) bu sayıyı artırmaz (additive), yalnız yapısal/anlamsal değişiklik artırır.
HookBus.CONTRACT_VERSION = HookRegistry.CONTRACT_VERSION

local listeners: { [string]: { (payload: any) -> () } } = {}

-- Dönüş değeri: disconnect fonksiyonu (RBXScriptConnection:Disconnect() ile aynı çağrı deseni).
function HookBus.connect(hookId: string, callback: (payload: any) -> ()): () -> ()
	if not HookRegistry.isValidHookId(hookId) then
		error(`HookBus.connect: bilinmeyen hook ID '{hookId}' (HookRegistry'de kayıtlı değil)`)
	end
	local list = listeners[hookId]
	if list == nil then
		list = {}
		listeners[hookId] = list
	end
	table.insert(list, callback)

	local disconnected = false
	return function()
		if disconnected then
			return
		end
		disconnected = true
		local idx = table.find(list, callback)
		if idx ~= nil then
			table.remove(list, idx)
		end
	end
end

function HookBus.fire(hookId: string, payload: any)
	if not HookRegistry.isValidHookId(hookId) then
		error(`HookBus.fire: bilinmeyen hook ID '{hookId}' (HookRegistry'de kayıtlı değil)`)
	end
	local list = listeners[hookId]
	if list == nil then
		return
	end
	-- Bir dinleyicideki hata diğerlerini ENGELLEMEMELİ (0.6'da bir VFX agent'ın hatası tüm
	-- sunum katmanını çökertmemeli) — pcall ile izole edilir.
	for _, callback in list do
		local ok, err = pcall(callback, payload)
		if not ok then
			warn(`HookBus: '{hookId}' dinleyicisi hata verdi: {err}`)
		end
	end
end

return HookBus
