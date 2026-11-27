local CompRegistry = setmetatable({}, {__mode = "k"})

local APTX = {}
APTX.__index = APTX
APTX.Sections = {}
APTX.CurrentSection = nil
APTX.DevMode = false
APTX.Title = "APTX"
APTX.Draggable = true
APTX.GUI = nil
APTX.MainFrame = nil
APTX.HideButton = nil
APTX.IsVisible = true
APTX._connections = {}
APTX._scale = 1
APTX._lastVisiblePos = nil
APTX._floatingFrames = {}
APTX._notifStack = {}
APTX._containers = {}
APTX._sectionOrder = 0
APTX._groupOrder = 0
APTX._searchRegistry = {}
APTX._search = nil
APTX._errors = {}
APTX._usedKeys = {}


return {
    APTX = APTX,
    CompRegistry = CompRegistry,
}
