--!strict
-- Client bootstrap (D2). Framework kullanılmaz (ADR-006); açık sıralı init().

local RollController = require(script.Parent.Controllers.RollController)
local CharacterVisualController = require(script.Parent.Controllers.CharacterVisualController)

RollController.init()
CharacterVisualController.init()
