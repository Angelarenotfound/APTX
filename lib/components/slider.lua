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
local clamp = Utils.clamp
local safeCall = Utils.safeCall
local makeNilProxy = Primitives.makeNilProxy
local initComponent = Base.initComponent
local initHover = Base.initHover
local sectionMeta = Section.sectionMeta
local registerSearch = Search.registerSearch
local Services = require("core.services")
local Config = require("core.config")
local UserInputService = Services.UserInputService
local APTXConfig = Config.APTXConfig
local bindConfig = Config.bindConfig
local PAD_SM = Constants.PAD_SM
local TI_HOVER = Constants.TI_HOVER

function APTX:Slider(sectionName, text, icon, min, max, default, callback)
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

        if max == min then
            max = min + 1
        end

        local configKey = opts.config or opts.configKey
        local value = clamp(default or min, min, max)

        local card, stroke, layout, row = makeCard(section.Container, 58)
        layout:Destroy()
        row:Destroy()

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, PAD_SM)
        pad.PaddingRight = UDim.new(0, PAD_SM)
        pad.PaddingTop = UDim.new(0, 8)
        pad.PaddingBottom = UDim.new(0, 10)
        pad.Parent = card

        local topRow = newF({Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1}, card)

        if icon then
            local ip = newI(icon, 14, topRow)
            setIconColor(ip, Theme.TextSecondary)
            ip.Position = UDim2.new(0, 0, 0.5, -7)
        end

        local label = newL({
            Size = UDim2.new(1, -50, 1, 0),
            Position = UDim2.new(0, icon and 20 or 0, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, topRow)

        local valueLabel = newL({
            Size = UDim2.new(0, 40, 1, 0),
            Position = UDim2.new(1, -40, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(value),
            TextColor3 = Theme.AccentTint,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, topRow)

        local trackHitbox = newF({
            Size = UDim2.new(1, 0, 0, 30),
            Position = UDim2.new(0, 0, 0, 20),
            BackgroundTransparency = 1,
            Active = true,
        }, card)

        local track = newF({
            Size = UDim2.new(1, 0, 0, 6),
            Position = UDim2.new(0, 0, 0.5, -3),
            BackgroundColor3 = Color3.fromRGB(18, 18, 22),
            BorderSizePixel = 0,
        }, trackHitbox)
        newC(track, 3)
        local trackBorder = newS(track, Theme.Border, 1)
        trackBorder.Transparency = 0.5

        local fill = newF({
            Size = UDim2.new((value - min) / (max - min), 0, 1, 0),
            BackgroundColor3 = Theme.AccentTint,
            BorderSizePixel = 0,
        }, track)
        newC(fill, 3)

        local knob = newF({
            Size = UDim2.new(0, 18, 0, 18),
            Position = UDim2.new((value - min) / (max - min), -9, 0.5, -9),
            BackgroundColor3 = Color3.fromRGB(235, 235, 240),
            BorderSizePixel = 0,
        }, track)
        newC(knob, 9)
        local knobBorder = newS(knob, Theme.AccentTint, 1.5)
        knobBorder.Transparency = 0.3

        local comp = {}
        initComponent(comp, card, section)
        initHover(comp, card, stroke)

        local dragging = false

        local function updateSlider(input)
            if comp._disabled then
                return
            end
            local relX = input.Position.X - track.AbsolutePosition.X
            local trackW = track.AbsoluteSize.X
            if trackW <= 0 then
                return
            end
            local pos = clamp(relX / trackW, 0, 1)
            value = math.floor(min + (max - min) * pos + 0.5)
            valueLabel.Text = tostring(value)
            fill.Size = UDim2.new(pos, 0, 1, 0)
            knob.Position = UDim2.new(pos, -9, 0.5, -9)
            if configKey then
                APTXConfig.set(configKey, value)
            end
            safeCall(cb, value)
        end

        table.insert(comp._connections, trackHitbox.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                updateSlider(input)
                tw(knob, {Size = UDim2.new(0, 22, 0, 22)}, TI_HOVER)
            end
        end))

        table.insert(comp._connections, UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                updateSlider(input)
            end
        end))

        table.insert(comp._connections, UserInputService.InputEnded:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                tw(knob, {Size = UDim2.new(0, 18, 0, 18)}, TI_HOVER)
            end
        end))

        local _, _, inset = sectionMeta(section)
        applyDescription(card, opts.description, 58, inset)

        function comp:Edit(params)
            pcall(function()
                params = params or {}
                if params.text then
                    label.Text = params.text
                end
                if params.min then
                    min = params.min
                end
                if params.max then
                    max = params.max
                    if max == min then
                        max = min + 1
                    end
                end
                if params.value ~= nil then
                    value = clamp(params.value, min, max)
                    local pos = (value - min) / (max - min)
                    valueLabel.Text = tostring(value)
                    fill.Size = UDim2.new(pos, 0, 1, 0)
                    knob.Position = UDim2.new(pos, -9, 0.5, -9)
                end
                if params.callback then
                    cb = params.callback
                end
            end)
        end

        function comp:GetValue()
            return value
        end

        function comp:SetValue(v)
            value = clamp(v, min, max)
            local pos = (value - min) / (max - min)
            valueLabel.Text = tostring(value)
            fill.Size = UDim2.new(pos, 0, 1, 0)
            knob.Position = UDim2.new(pos, -9, 0.5, -9)
        end

        if configKey then
            bindConfig(comp, "slider", configKey)
        end

        local secName, grp = sectionMeta(section)
        registerSearch({name = text, desc = opts.description, icon = icon, sectionName = secName, group = grp, card = card, stroke = stroke})

        return comp
    end)

    if not ok then
        errLog("Slider:" .. tostring(text), result)
        return makeNilProxy("Slider")
    end

    return result
end

return {}
