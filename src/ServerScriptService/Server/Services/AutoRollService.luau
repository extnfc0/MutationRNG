--!strict
-- AutoRollService: auto-roll teknik iskeleti (MRNG-052, T-12). Server-only. FeatureFlags.
-- AUTO_ROLL_ENABLED VARSAYILAN FALSE (kullanıcı kuralı 7) — flag kapalıyken init() HİÇBİR
-- remote bağlamaz, hiçbir loop başlatmaz, hiçbir state oluşturmaz; mevcut manuel roll akışı
-- (RollService) bu servisin var/yok oluşundan TAMAMEN bağımsızdır (D2 sorumluluk ayrımı —
-- RollService bu görevde HİÇ değiştirilmedi).
--
-- T-12 (04_SECURITY_THREAT_MODEL.md): AFK macro/bot. Flag açıldığında (gelecek görev): Auto
-- Roll yalnızca GamePass sahipliği doğrulanmış oyunculara, oturum başına üst sınırlı çalışır;
-- roll YİNE RollService'in mevcut cooldown/rate-limit/TTL kilidinden GEÇER (kısayol YOK) — bu
-- servis yalnız "kim ne zaman tetikler" katmanı olacak, RNG/state kararlarına asla doğrudan
-- erişmeyecek.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FeatureFlags = require(ReplicatedStorage.Shared.FeatureFlags)

local AutoRollService = {}

function AutoRollService.init()
	if not FeatureFlags.AUTO_ROLL_ENABLED then
		-- Kasıtlı no-op: remote yok, loop yok, hiçbir state oluşturulmaz — "flag kapalıyken
		-- erişilemez" kabul kriteri böylece EN GÜÇLÜ biçimde sağlanır (soft-guard değil,
		-- yapısal yokluk — istemci tarafında da çağrılabilecek bir remote hiç mevcut değildir).
		return
	end
	-- D7 disiplini: flag açık ama implementasyon yoksa SESSİZCE yanlış/eksik davranmak yerine
	-- YÜKSEK SESLE başarısız olur (MonetizationService'teki implemente-edilmemiş grantType
	-- deseniyle aynı tutarlılık) — 0.5 kapsamı yalnız kapalı-flag iskeletidir.
	error("AutoRollService: AUTO_ROLL_ENABLED=true için implementasyon henüz yok (0.5 kapsamı yalnız kapalı-flag iskeleti)")
end

function AutoRollService.start()
	-- Ek başlatma adımı yok; flag açıldığında burada loop/remote kurulumu eklenecek.
end

return AutoRollService
