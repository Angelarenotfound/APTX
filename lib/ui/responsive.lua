local APTX = require("core.state").APTX
local Theme = require("core.theme")
local Services = require("core.services")
local Constants = require("core.constants")
local Utils = require("core.utils")

local GuiService = Services.GuiService
local clamp = Utils.clamp
local REF_W = Constants.REF_W
local REF_H = Constants.REF_H

local function topInset()
    local ok, v = pcall(function()
        return GuiService:GetGuiInset()
    end)
    return (ok and v) and v.Y or 0
end

local function initResponsive()
    if not APTX.GUI then
        return
    end

    local existing = APTX.GUI:FindFirstChildOfClass("UIScale")
    if existing then
        existing:Destroy()
    end

    local uiScale = Instance.new("UIScale")
    uiScale.Name = "APTXScale"
    uiScale.Parent = APTX.GUI

    local function updateScale()
        if not APTX.GUI then
            return
        end
        local screenSize = APTX.GUI.AbsoluteSize
        local scale

        if screenSize.X < 768 then
            scale = math.min(screenSize.X / 580, screenSize.Y / 400)
            scale = math.max(scale, 0.8)
        else
            scale = math.min(screenSize.X / REF_W, screenSize.Y / REF_H)
        end

        scale = clamp(scale, 0.8, 2.5)
        APTX._scale = scale
        uiScale.Scale = scale

        if APTX.HideButton then
            APTX.HideButton.Position = UDim2.new(0.5, 0, 0, topInset())
        end
    end

    table.insert(APTX._connections, APTX.GUI:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))
    updateScale()
end

return {
    topInset = topInset,
    initResponsive = initResponsive,
}
