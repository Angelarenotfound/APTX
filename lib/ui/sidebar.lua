local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local newF = Primitives.newF
local newC = Primitives.newC
local SIDEBAR_W = Constants.SIDEBAR_W
local CORNER_R = Constants.CORNER_R

function APTX:CreateSidebar(parent)
    local success, err = pcall(function()
        local sidebar = newF({
            Name = "Sidebar",
            Size = UDim2.new(0, SIDEBAR_W, 1, 0),
            BackgroundColor3 = Theme.Sidebar,
            BorderSizePixel = 0,
        }, parent)
        newC(sidebar, CORNER_R)

        newF({
            Size = UDim2.new(0, 1, 1, 0),
            Position = UDim2.new(1, -1, 0, 0),
            BackgroundColor3 = Theme.Border,
            BorderSizePixel = 0,
        }, sidebar)

        local sectionList = newF({
            Name = "SectionList",
            Size = UDim2.new(1, -8, 1, -8),
            Position = UDim2.new(0, 4, 0, 4),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, sidebar)

        local scrolling = Instance.new("ScrollingFrame")
        scrolling.Size = UDim2.new(1, 0, 1, 0)
        scrolling.BackgroundTransparency = 1
        scrolling.BorderSizePixel = 0
        scrolling.ScrollBarThickness = 3
        scrolling.ScrollBarImageColor3 = Theme.BrandLo
        scrolling.ScrollBarImageTransparency = 0.5
        scrolling.ScrollingEnabled = true
        scrolling.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scrolling.Parent = sectionList

        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 2)
        layout.Parent = scrolling

        APTX.SectionList = scrolling
    end)

    if not success then
        errLog("CreateSidebar", err)
    end
end

return {}
