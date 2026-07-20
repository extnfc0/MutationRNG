--!strict
-- Oyun geneli sistem sabitleri (MRNG-003). SALT VERİ; davranış içermez.
-- Ekonomi/monetization değerleri BURAYA GİRMEZ: ADR-011 gereği ayrı economy/monetization
-- config dosyalarında yönetilir (0.5). Buradaki değerler 0.1 çekirdek döngü placeholder'larıdır;
-- kalibrasyon playtest verisiyle yapılır.

local Config = {
	-- Roll akışı (RollService, MRNG-008)
	ROLL_COOLDOWN_SECONDS = 2, -- ardışık roll'lar arası minimum süre (server tarafında uygulanır)
	ACTIVE_ROLL_TTL_SECONDS = 10, -- aktif-roll kilidinin TTL'i; takılı kalan roll bu süre sonunda düşer

	-- Kalıcı envanter üst sınırı (MRNG-023'ten itibaren DataService/ProfileStore ile kalıcı;
	-- isim tarihsel, alan artık kalıcı profildeki inventory dizisinin üst sınırıdır).
	SESSION_INVENTORY_LIMIT = 200,

	-- Rate limit (RateLimiter, MRNG-008; T-01/T-03 yüzeyi)
	ROLL_REQUESTS_PER_WINDOW = 6,
	RATE_LIMIT_WINDOW_SECONDS = 10,

	-- RNG sayı güvenliği (ADR-005 / 03 §D8)
	LUCK_SCALE_FACTOR = 10000, -- float→int dönüşümü: çarpım 10^4 ile ölçeklenir, math.floor, taban 1

	-- Inspect (InspectService, MRNG-041; T-20 04_SECURITY_THREAT_MODEL.md)
	INSPECT_REQUESTS_PER_WINDOW = 20, -- genel istek hızı (spam)
	INSPECT_RATE_LIMIT_WINDOW_SECONDS = 60,
	INSPECT_TARGET_DIVERSITY_LIMIT = 5, -- T-20 mitigation: aynı pencerede en fazla FARKLI hedef
	INSPECT_TARGET_DIVERSITY_WINDOW_SECONDS = 60,
	INSPECT_CLICK_MAX_ACTIVATION_DISTANCE = 12, -- stud; karakter ClickDetector'ı
}

table.freeze(Config)

return Config
