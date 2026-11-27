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
local tw = Primitives.tw
local newF = Primitives.newF
local newL = Primitives.newL
local newI = Primitives.newI
local newC = Primitives.newC
local newS = Primitives.newS
local setIconColor = Primitives.setIconColor
local makeCard = Primitives.makeCard
local applyDescription = Primitives.applyDescription
local parseOpts = Utils.parseOpts
local safeCall = Utils.safeCall
local makeNilProxy = Primitives.makeNilProxy
local initComponent = Base.initComponent
local initHover = Base.initHover
local sectionMeta = Section.sectionMeta
local registerSearch = Search.registerSearch
local Config = require("core.config")
local bindConfig = Config.bindConfig
local APTXConfig = Config.APTXConfig
local PAD_SM = Constants.PAD_SM
local TI_HOVER = Constants.TI_HOVER

function APTX:Input(sectionName, text, icon, placeholder, callback)
    if type(icon) == "function" then
        callback = icon
        icon = nil
    end

    local ok, result = pcall(function()
        local cb, opts = parseOpts(callback)
        local section = APTX:GetSection(sectionName)
        if not section then
            error("Section not found: " .. tostring(sectionName))
        end

        local configKey = opts.config or opts.configKey
        local card, stroke, layout, row = makeCard(section.Container, 60)
        layout:Destroy()
        row:Destroy()

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, PAD_SM)
        pad.PaddingRight = UDim.new(0, PAD_SM)
        pad.PaddingTop = UDim.new(0, 8)
        pad.PaddingBottom = UDim.new(0, 8)
        pad.Parent = card

        local topRow = newF({Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1}, card)

        if icon then
            local ip = newI(icon, 14, topRow)
            setIconColor(ip, Theme.TextSecondary)
            ip.Position = UDim2.new(0, 0, 0.5, -7)
        end

        local label = newL({
            Size = UDim2.new(1, 0, 1, 0),
            Position = UDim2.new(0, icon and 20 or 0, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, topRow)

        local inputBox = Instance.new("TextBox")
        inputBox.Name = "InputBox"
        inputBox.Size = UDim2.new(1, 0, 0, 24)
        inputBox.Position = UDim2.new(0, 0, 0, 24)
        inputBox.BackgroundColor3 = Color3.fromRGB(12, 12, 15)
        inputBox.BorderSizePixel = 0
        inputBox.PlaceholderText = placeholder or ""
        inputBox.PlaceholderColor3 = Theme.TextDisabled
        inputBox.Text = ""
        inputBox.TextColor3 = Theme.TextPrimary
        inputBox.Font = Enum.Font.Gotham
        inputBox.TextSize = 12
        inputBox.TextXAlignment = Enum.TextXAlignment.Left
        inputBox.ClearTextOnFocus = false
        inputBox.Parent = card
        newC(inputBox, 6)

        local inputStroke = newS(inputBox, Theme.Border, 1)

        local inputPad = Instance.new("UIPadding")
        inputPad.PaddingLeft = UDim.new(0, 8)
        inputPad.Parent = inputBox

        local comp = {}
        initComponent(comp, card, section)
        initHover(comp, card, stroke)

        table.insert(comp._connections, inputBox.Focused:Connect(function()
            tw(inputStroke, {Color = Theme.AccentTint, Transparency = 0, Thickness = 1.5}, TI_HOVER)
            tw(inputBox, {BackgroundColor3 = Color3.fromRGB(18, 18, 22)}, TI_HOVER)
        end))

        table.insert(comp._connections, inputBox.FocusLost:Connect(function(enterPressed)
            tw(inputStroke, {Color = Theme.Border, Transparency = 0, Thickness = 1}, TI_HOVER)
            tw(inputBox, {BackgroundColor3 = Color3.fromRGB(12, 12, 15)}, TI_HOVER)

            if comp._disabled then
                return
            end

            if enterPressed then
                if configKey then
                    APTXConfig.set(configKey, inputBox.Text)
                end
                safeCall(cb, inputBox.Text)
            end
        end))

        local _, _, inset = sectionMeta(section)
        applyDescription(card, opts.description, 60, inset)

        function comp:Edit(params)
            pcall(function()
                params = params or {}
                if params.text then
                    label.Text = params.text
                end
                if params.placeholder then
                    inputBox.PlaceholderText = params.placeholder
                end
                if params.value ~= nil then
                    inputBox.Text = tostring(params.value)
                end
                if params.callback then
                    cb = params.callback
                end
            end)
        end

        function comp:GetValue()
            return inputBox.Text
        end

        function comp:SetValue(v)
            inputBox.Text = tostring(v or "")
        end

        if configKey then
            bindConfig(comp, "input", configKey)
        end

        local secName, grp = sectionMeta(section)
        registerSearch({name = text, desc = opts.description, icon = icon, sectionName = secName, group = grp, card = card, stroke = stroke})

        return comp
    end)

    if not ok then
        errLog("Input:" .. tostring(text), result)
        return makeNilProxy("Input")
    end

    return result
end

return {}
