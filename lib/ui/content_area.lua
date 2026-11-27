local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local newF = Primitives.newF
local newC = Primitives.newC
local newI = Primitives.newI
local newL = Primitives.newL
local setIconColor = Primitives.setIconColor
local HEADER_H = Constants.HEADER_H
local SIDEBAR_W = Constants.SIDEBAR_W
local PAD_MD = Constants.PAD_MD
local CORNER_R = Constants.CORNER_R

function APTX:CreateContentArea(parent)
    local success, err = pcall(function()
        local content = newF({
            Name = "ContentArea",
            Size = UDim2.new(1, -SIDEBAR_W, 1, 0),
            Position = UDim2.new(0, SIDEBAR_W, 0, 0),
            BackgroundColor3 = Theme.Surface,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, parent)
        newC(content, CORNER_R)

        local header = newF({
            Name = "SectionHeader",
            Size = UDim2.new(1, 0, 0, HEADER_H),
            BackgroundTransparency = 1,
        }, content)

        local headerIcon = newI("home", 18, header)
        headerIcon.Name = "HeaderIcon"
        headerIcon.Position = UDim2.new(0, PAD_MD, 0.5, -9)
        setIconColor(headerIcon, Theme.BrandMid)

        local headerTitle = newL({
            Name = "HeaderTitle",
            Size = UDim2.new(1, -80, 0, 20),
            Position = UDim2.new(0, PAD_MD + 26, 0, 9),
            BackgroundTransparency = 1,
            Text = APTX.Title,
            TextColor3 = Theme.BrandHi,
            Font = Enum.Font.GothamBold,
            TextSize = 16,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, header)

        local headerCaption = newL({
            Name = "HeaderCaption",
            Size = UDim2.new(1, -80, 0, 12),
            Position = UDim2.new(0, PAD_MD + 26, 0, 29),
            BackgroundTransparency = 1,
            Text = "// SECTION",
            TextColor3 = Theme.BrandLo,
            Font = Enum.Font.Code,
            TextSize = 9,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, header)

        local headerLine = newF({
            Size = UDim2.new(1, -PAD_MD * 2, 0, 1),
            Position = UDim2.new(0, PAD_MD, 1, -1),
            BackgroundColor3 = Theme.Border,
            BorderSizePixel = 0,
        }, header)

        local lineGrad = Instance.new("UIGradient")
        lineGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.2),
            NumberSequenceKeypoint.new(0.5, 0.6),
            NumberSequenceKeypoint.new(1, 1),
        })
        lineGrad.Parent = headerLine

        local host = newF({
            Name = "SectionsHost",
            Size = UDim2.new(1, 0, 1, -HEADER_H),
            Position = UDim2.new(0, 0, 0, HEADER_H),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
        }, content)

        APTX.ContentArea = content
        APTX.ContentHost = host
        APTX.HeaderIcon = headerIcon
        APTX.HeaderTitle = headerTitle
        APTX.HeaderCaption = headerCaption
    end)

    if not success then
        errLog("CreateContentArea", err)
    end
end

return {}
