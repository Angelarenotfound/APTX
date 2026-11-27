local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Utils = require("core.utils")
local Base = require("components.base")
local Section = require("components.section")
local Search = require("ui.search")
local newF = Primitives.newF
local newL = Primitives.newL
local makeNilProxy = Primitives.makeNilProxy
local initComponent = Base.initComponent
local CARD_W_OFF = Primitives.CARD_W_OFF

function APTX:Label(sectionName, text)
    local ok, result = pcall(function()
        local section = APTX:GetSection(sectionName)
        if not section then
            error("Section not found: " .. tostring(sectionName))
        end

        local isSeparator = text:match("^[%-%=]+$")
        local label

        if isSeparator then
            label = newF({
                Name = "Separator",
                Size = UDim2.new(1, CARD_W_OFF, 0, 1),
                BackgroundColor3 = Theme.Border,
                BorderSizePixel = 0,
            }, section.Container)

            local sg = Instance.new("UIGradient")
            sg.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.15, 0.2),
                NumberSequenceKeypoint.new(0.85, 0.2),
                NumberSequenceKeypoint.new(1, 1),
            })
            sg.Parent = label
        else
            label = newL({
                Name = text,
                Size = UDim2.new(1, CARD_W_OFF, 0, 20),
                BackgroundTransparency = 1,
                Text = text,
                TextColor3 = Theme.BrandMid,
                Font = Enum.Font.GothamBold,
                TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextWrapped = true,
            }, section.Container)
        end

        local comp = {}
        initComponent(comp, label, section)

        function comp:Edit(params)
            pcall(function()
                params = params or {}
                if params.text and label:IsA("TextLabel") then
                    label.Text = params.text
                end
                if params.color and label:IsA("TextLabel") then
                    label.TextColor3 = params.color
                end
            end)
        end

        function comp:SetText(newText)
            if label:IsA("TextLabel") then
                label.Text = newText
            end
        end

        return comp
    end)

    if not ok then
        errLog("Label:" .. tostring(text), result)
        return makeNilProxy("Label")
    end

    return result
end

return {}
