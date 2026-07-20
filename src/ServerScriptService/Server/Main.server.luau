--!strict
-- Bootstrap: servisleri açık sıralı init()/start() ile başlatır (D3; framework kullanılmaz, ADR-006).

local RollService = require(script.Parent.Services.RollService)

RollService.init()
RollService.start()
