--[[
APTX LIB v2.5
local APTX = loadstring(game:HttpGet("https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/main.lua"))()
]]

require("core.services")
local Resources = require("core.resources")
local Theme = require("core.theme")
require("core.constants")
local APTX = require("core.state").APTX
local Config = require("core.config")
local Logging = require("core.logging")

local Icons = Resources.Icons
local ConfigMod = Resources.ConfigMod
local APTXConfig = Config.APTXConfig
local log = Logging.log
-- Register the public API on the single shared APTX table.
require("ui.window")
require("ui.top_bar")
require("ui.sidebar")
require("ui.content_area")
require("ui.hide_button")
require("ui.lifecycle")
require("components.section")
require("components.button")
require("components.toggle")
require("components.slider")
require("components.menu")
require("components.input")
require("components.label")
require("components.collapsible")
require("ui.notifications")
require("ui.floating_frame")

function APTX.Setup(a, b, c, d)
    local opts = a
    if type(a) ~= "table" then
        opts = {title = a, draggable = b, devmode = c, persist = d}
    end

    opts = opts or {}

    if APTX.GUI then
        APTX:Destroy()
    end

    APTX.Title = opts.title or "APTX"
    APTX.Draggable = opts.draggable ~= false
    APTX.DevMode = opts.devmode == true

    if type(opts.persist) == "table" then
        APTXConfig.Init(opts.persist)
    elseif opts.persist == true then
        APTXConfig.Init({folder = "APTX", file = "config.json"})
    end

    APTX:CreateGUI()
    APTX:CreateHideButton()
    log("APTX initialized")
    return APTX
end

setmetatable(APTXConfig, {
    __call = function(_, ...)
        local args = table.pack(...)
        if args[1] == APTX then
            return APTX.Setup(args[2], args[3], args[4], args[5])
        end
        return APTX.Setup(args[1], args[2], args[3], args[4])
    end,
})

APTX.Initialize = APTX.Setup
APTX.Theme = Theme
APTX.Icons = Icons
APTX.ConfigModule = ConfigMod
APTX.Config = APTXConfig

return APTX
