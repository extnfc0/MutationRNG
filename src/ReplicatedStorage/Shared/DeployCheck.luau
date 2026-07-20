--!strict
-- MRNG-002 deploy round-trip doğrulama modülü. Gameplay kodu değildir.
-- Amaç: src/ → Studio → src/ kopyasının bayt düzeyinde birebir aynı kaldığını kanıtlamak.
-- Türkçe karakterler, tab girintisi ve kaçış dizileri kasıtlı olarak dahildir: çğıöşüÇĞİÖŞÜ

local DeployCheck = {}

DeployCheck.VERSION = "0.1.0"
DeployCheck.MARKER = "MRNG-002-ROUNDTRIP"
DeployCheck.SPECIAL = "tırnak \"içinde\" ters bölü \\ ve 'tek tırnak' — em dash"

function DeployCheck.echo(value: string): string
	return value
end

function DeployCheck.checksum(text: string): number
	local sum = 0
	for index = 1, #text do
		sum = (sum * 31 + string.byte(text, index)) % 2147483647
	end
	return sum
end

return DeployCheck
