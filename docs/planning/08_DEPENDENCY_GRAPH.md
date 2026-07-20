# 08 — Bağımlılık Grafiği

Tarih: 2026-07-20
Kaynak: `07_IMPLEMENTATION_BACKLOG.md`. Kritik yol kalın çizgiyle özetlenmiştir.

## Kritik Yol (özet)

`MRNG-001 (git) → 002 (deploy akışı) → 003 (Config) → 005/006 (katalog+RNG) → 008 (RollService) → [PUBLISH KAPISI S-1] → 020/021 (persistence) → 023/024/025 (envanter/equip/görsel) → 030/031/032 (ekonomi/luck) → 040 (replikasyon) → 053 (hook freeze) → 0.6`

## Mermaid

```mermaid
graph TD
  subgraph V01["0.1"]
    A001[001 git repo] --> A002[002 deploy akisi]
    A002 --> A003[003 Config/Types/Rarity]
    A003 --> A005[005 MutationCatalog]
    A003 --> A007[007 Validators/RateLimiter]
    A005 --> A006[006 RNGEngine]
    A003 --> A006
    A006 --> A008[008 RollService+Remotes]
    A007 --> A008
    A008 --> A009[009 Placeholder UI]
    A005 --> A010[010 validate+sim tools]
    A006 --> A010
    A003 --> A013[013 HookRegistry taslagi]
    A013 --> A005
    A013 --> A010
    A008 --> A011[011 DevTools]
    A002 --> A012[012 Roll bolgesi]
    A012 --> A008
  end

  A008 --> GATE1{{PUBLISH KAPISI S-1}}

  subgraph V02["0.2"]
    GATE1 --> B020[020 ProfileStore]
    B020 --> B021[021 DataService]
    B021 --> B022[022 Sema v1 + migration]
    B022 --> B023[023 InventoryService]
    B023 --> B024[024 EquipService]
    B024 --> B025[025 CharacterVisual v1]
    A004[004 rig dogrulama] --> B025
    B021 --> B026[026 persistence testleri]
  end

  subgraph V03["0.3"]
    B023 --> C030[030 EconomyService]
    C030 --> C031[031 ProgressionService]
    C031 --> C032[032 Luck-RNG baglama]
    A006 --> C032
    B023 --> C033[033 Collection]
    A008 --> C034[034 Announce]
    B021 --> C035[035 Analytics]
    C030 --> C036[036 economy_sim]
    C031 --> C036
  end

  subgraph V04["0.4"]
    B025 --> D040[040 Replikasyon+LOD]
    D040 --> D041[041 Inspect]
    C033 --> D042[042 Leaderboard+Titles]
    C032 --> D043[043 Zone sistemi]
    B022 --> D044[044 Daily + sema v3]
    C031 --> D044
    A009 --> D045[045 InputController]
    D040 --> D046[046 PerfProbe olcum]
    A010 --> D047[047 validate zorunlu adim]
    D040 --> D048[048 Showcase podyum]
  end

  subgraph V05["0.5"]
    C032 --> E050[050 Pity + sema v4]
    B021 --> E051[051 Monetization temeli]
    C031 --> E052[052 Auto/quick-roll iskeleti]
    E051 --> E052
    D040 --> E053[053 HOOK FREEZE]
    A009 --> E053
    D046 --> E055[055 Leak regresyonu]
    E050 --> E054[054 Guvenlik regresyonu]
    E053 --> E056[056 Alpha checklist + build]
    E054 --> E056
    E055 --> E056
  end

  E056 --> GATE2{{0.5 KAPISI: kullanici onayi + freeze}}
  GATE2 --> V06[0.6 Presentation pass'leri]

  M090[090 reviewer uyarlama] -.gecikirse review ana Claude'da.-> A008
  M092[092 playtester uyarlama] -.-> B026
  M094[094 gorsel agent uyarlamalari] -.-> V06
```

## Darboğaz Notları

1. **S-1 publish kapısı** tek dış bağımlılıktır (kullanıcı işlemi). 0.1 bitmeden karar alınmazsa 0.2 bloklanır.
2. **MRNG-021 (DataService)** en yüksek riskli düğümdür; 0.2'nin 4 task'ını bloklar — ilk sıraya alınır.
3. **MRNG-025 (server-side görsel uygulama)** mimari yükü 0.2'ye çekilmiştir (feasibility düzeltmesi); 0.4'teki MRNG-040 artık doğrulama+LOD işidir ve hook freeze'i bloklamaya devam eder.
4. **MRNG-053 (hook freeze)** 0.6'nın TAMAMINI bloklar; 0.5'in çıkış kriteridir.
