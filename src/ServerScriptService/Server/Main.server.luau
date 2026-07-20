--!strict
-- Bootstrap: servisleri açık sıralı init()/start() ile başlatır (D3; framework kullanılmaz, ADR-006).

local AnalyticsService = require(script.Parent.Services.AnalyticsService)
local DataService = require(script.Parent.Services.DataService)
local ProfileSync = require(script.Parent.Services.ProfileSync)
local EquipService = require(script.Parent.Services.EquipService)
local RollService = require(script.Parent.Services.RollService)
local EconomyService = require(script.Parent.Services.EconomyService)
local ProgressionService = require(script.Parent.Services.ProgressionService)
local SocialService = require(script.Parent.Services.SocialService)

AnalyticsService.init()
AnalyticsService.start()

DataService.init()
DataService.start()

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
