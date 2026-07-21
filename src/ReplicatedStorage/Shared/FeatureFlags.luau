--!strict
-- Feature flag'ler (MRNG-052, kullanıcı kuralı 7). SALT VERİ.
-- Auto-roll/quick-roll VARSAYILAN KAPALI — kapalıyken bu dosyanın dışında hiçbir kod yolu bu
-- özelliklere erişim SAĞLAMAZ (AutoRollService flag false iken hiçbir remote bile oluşturmaz,
-- bkz. AutoRollService.luau — "soft guard" değil, yapısal yokluk).

local FeatureFlags = {
	AUTO_ROLL_ENABLED = false,
	QUICK_ROLL_ENABLED = false,
}

table.freeze(FeatureFlags)

return FeatureFlags
