--!strict
-- Bootstrap: servisleri açık sıralı init()/start() ile başlatır (D3; framework kullanılmaz, ADR-006).

local AnalyticsService = require(script.Parent.Services.AnalyticsService)
local DataService = require(script.Parent.Services.DataService)
local FTUEService = require(script.Parent.Services.FTUEService)
local ZoneService = require(script.Parent.Services.ZoneService)
local ZoneProgressionService = require(script.Parent.Services.ZoneProgressionService)
local ProfileSync = require(script.Parent.Services.ProfileSync)
local EquipService = require(script.Parent.Services.EquipService)
local RollService = require(script.Parent.Services.RollService)
local EconomyService = require(script.Parent.Services.EconomyService)
local ProgressionService = require(script.Parent.Services.ProgressionService)
local SocialService = require(script.Parent.Services.SocialService)
local InspectService = require(script.Parent.Services.InspectService)
local LeaderboardService = require(script.Parent.Services.LeaderboardService)
local DailyService = require(script.Parent.Services.DailyService)
local PodiumService = require(script.Parent.Services.PodiumService)
local MonetizationService = require(script.Parent.Services.MonetizationService)
local AutoRollService = require(script.Parent.Services.AutoRollService)

AnalyticsService.init()
AnalyticsService.start()

DataService.init()
DataService.start()

FTUEService.init()
FTUEService.start()

ZoneService.init()
ZoneService.start()

ZoneProgressionService.init()
ZoneProgressionService.start()

ProfileSync.init()

EquipService.init()
EquipService.start()

SocialService.init()
SocialService.start()

RollService.init()
RollService.start()

EconomyService.init()
EconomyService.start()

ProgressionService.init()
ProgressionService.start()

InspectService.init()
InspectService.start()

LeaderboardService.init()
LeaderboardService.start()

DailyService.init()
DailyService.start()

PodiumService.init()
PodiumService.start()

MonetizationService.init()
MonetizationService.start()

AutoRollService.init()
AutoRollService.start()
