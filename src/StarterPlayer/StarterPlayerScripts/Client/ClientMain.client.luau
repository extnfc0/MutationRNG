--!strict
-- Client bootstrap (D2). Framework kullanılmaz (ADR-006); açık sıralı init().

local RollController = require(script.Parent.Controllers.RollController)
local CharacterVisualController = require(script.Parent.Controllers.CharacterVisualController)
local InspectController = require(script.Parent.Controllers.InspectController)
local LeaderboardController = require(script.Parent.Controllers.LeaderboardController)
local DailyController = require(script.Parent.Controllers.DailyController)
local InputController = require(script.Parent.Controllers.InputController)
local PityController = require(script.Parent.Controllers.PityController)
local GamepadController = require(script.Parent.Controllers.GamepadController)

InputController.init()
RollController.init()
CharacterVisualController.init()
InspectController.init()
LeaderboardController.init()
DailyController.init()
PityController.init()
GamepadController.init()
