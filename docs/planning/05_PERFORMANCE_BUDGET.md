# 05 — Performans Bütçeleri

Tarih: 2026-07-20
Referans cihaz: düşük-orta segment Android telefon (oyuncu tabanının çoğunluğu mobil varsayımı). Her bütçe: hedef değer + ölçüm yöntemi + 0.5 çıkış kriteri.

## Sunucu ve Oturum

| Bütçe | Hedef | Ölçüm | 0.5 çıkış kriteri |
|---|---|---|---|
| Sunucu oyuncu sayısı | **15** (sosyal görünürlük için yeterli, karakter görsel bütçesini korur; 0.4 testinden sonra 12-20 bandında kalibre) | Start Server + Players ile doluluk simülasyonu | 15 oyunculu test sunucusunda server heartbeat > 55/60 |
| Server script activity | < %3 sürekli (roll patlamalarında < %10 tepe) | Developer Console ScriptProfiler | Soak testte aşım yok |
| Server memory | Oturum boyunca artışsız plato (leak yok) | `Stats:GetTotalMemoryUsageMb()` periyodik log (0.4 enstrümantasyonu) | 30 dk soak'ta net artış < 50 MB |
| Network: StateSync | Oyuncu başına ≤ 4 msg/sn, ortalama payload < 1 KB | Network Stats penceresi + sayaç | Aşımda batching zorunlu |

## Karakter ve Mutation Görselleri

| Bütçe | Hedef | Ölçüm | 0.5 çıkış kriteri |
|---|---|---|---|
| Mutation instance/karakter | ≤ 40 ek Instance (tüm slotlar dolu) | `#character:GetDescendants()` farkı, otomatik test komutu | 15 tam-donanımlı karakterde FPS kriteri sağlanır |
| ParticleEmitter/karakter | 0.x'te ≤ 2 placeholder; 0.6 tavanı: ≤ 6 aktif, toplam Rate ≤ 60 | Emitter sayım komutu | Tavan Config'te sabit; validate_catalog kontrol eder |
| Trail/Beam | 0.x'te 0; 0.6'da karakter başına ≤ 2 | Aynı | — |
| AnimationTrack lifecycle | Track'ler yeniden kullanılır; respawn'da eski track referansları bırakılır | Leak testi: 20 respawn sonrası track sayısı sabit | 09 §Memory regression |
| Uzak oyuncu LOD | 50 stud üzeri: Aura/parçacık placeholder'ları kapatılır (0.6'da final LOD kuralı) | CharacterVisualController mesafe kontrolü | LOD kodu 0.4'te çalışır durumda |

## Client

| Bütçe | Hedef | Ölçüm | 0.5 çıkış kriteri |
|---|---|---|---|
| Client FPS | Referans mobilde ≥ 30 sürekli; PC'de ≥ 60 | Cihazda test + MicroProfiler | 15 oyunculu sahnede sağlanır |
| Client memory | < 1.2 GB (düşük cihaz güvenlik bandı) | Developer Console Memory | 30 dk oturumda plato |
| UI update frequency | Data-bind güncellemeleri olay bazlı; RenderStepped'te UI yazımı YASAK | Kod incelemesi + profiler | luau-reviewer denetimi |
| Heartbeat/RenderStepped kullanımı | RenderStepped yalnızca kamera/reveal anında geçici; sürekli döngüler Heartbeat + throttle | Kod incelemesi | Sürekli RenderStepped bağlantısı 0 |
| Connection cleanup | Her `:Connect` sahipli (janitor deseni); respawn/leave'de disconnect | 09 §Memory regression: 20 respawn + 10 rejoin sonrası bağlantı sayımı | Artış yok |

## Dünya ve Streaming

| Bütçe | Hedef | Ölçüm | 0.5 çıkış kriteri |
|---|---|---|---|
| StreamingEnabled | AÇIK kalır (şablon değeri); zone geometrisi streaming uyumlu (script'ler WaitForChild/CollectionService ile) | 0.4'te düşük `StreamingTargetRadius` ile test | Zone geçişinde hata yok |
| Placeholder map | Toplam ≤ 500 Part (0.x) | Part sayım komutu | — |
| Sound instance | 0.x'te yalnızca placeholder tık sesleri (≤ 8 kalıcı Sound); 0.6 bütçesi ayrıca yazılır | SoundService sayımı | — |
| Object pooling | 0.x'te GEREKMEZ (server kalıcı obje üretmiyor, reveal client-side ve tekil); 0.6'da VFX pool kararı vfx bütçesiyle | — | Karar 0.6 başında |

## Ölçüm Altyapısı

- 0.4'te `DevTools/PerfProbe.luau`: memory/instance/FPS örneklerini periyodik loglar; testlerde rapor üretir.
- Her sürümün DoD'sinde "performans bütçe tablosunda kırmızı yok" maddesi vardır; bütçe aşımı release blocker'dır (severity: high).
