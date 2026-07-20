--!strict
-- Bootstrap: servisleri açık sıralı init()/start() ile başlatır (D3; framework kullanılmaz, ADR-006).

local DataService = require(script.Parent.Services.DataService)
local RollService = require(script.Parent.Services.RollService)

DataService.init()
DataService.start()

RollService.init()
RollService.start()
