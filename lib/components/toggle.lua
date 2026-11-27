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
local newB = Primitives.newB
local newI = Primitives.newI
local newC = Primitives.newC
local newS = Primitives.newS
local setIconColor = Primitives.setIconColor
local makeCard = Primitives.makeCard
local applyDescription = Primitives.applyDescription
local connectClick = Primitives.connectClick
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
local CARD_H = Constants.CARD_H
local PAD_SM = Constants.PAD_SM
local TI_MED = Constants.TI_MED

function APTX:Toggle(sectionName, text, icon, default, callback)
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
        local card, stroke, _, row = makeCard(section.Container, CARD_H)
        local comp = {}
        initComponent(comp, card, section)
        initHover(comp, card, stroke)

        local isOn = default == true
        local debounce = false

        if icon then
            local i = newI(icon, 16, row)
            i.LayoutOrder = 1
            setIconColor(i, Theme.TextSecondary)
        end

        newL({
            Name = "Label",
            Size = UDim2.new(1, -64, 1, 0),
            LayoutOrder = 2,
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local track = newB({
            Name = "Track",
            Size = UDim2.new(0, 44, 0, 24),
            Position = UDim2.new(1, -(44 + PAD_SM), 0, (CARD_H - 24) / 2),
            BackgroundColor3 = Color3.fromRGB(40, 40, 46),
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 2,
        }, card)
        newC(track, 12)

        local trackStroke = newS(track, Theme.Border, 1)
        trackStroke.Transparency = 0.3

        local knob = newF({
            Name = "Knob",
            Size = UDim2.new(0, 20, 0, 20),
            Position = UDim2.new(0, 2, 0.5, -10),
            BackgroundColor3 = Color3.fromRGB(150, 150, 158),
            BorderSizePixel = 0,
        }, track)
        newC(knob, 10)

        local function setToggleState(state, instant)
            isOn = state
            local kPos = isOn and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)

            if instant then
                knob.Position = kPos
                track.BackgroundColor3 = isOn and Theme.AccentTint or Color3.fromRGB(40, 40, 46)
                knob.BackgroundColor3 = isOn and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 158)
                trackStroke.Transparency = isOn and 0.85 or 0.3
            else
                tw(knob, {Position = kPos}, TI_MED)
                tw(track, {BackgroundColor3 = isOn and Theme.AccentTint or Color3.fromRGB(40, 40, 46)}, TI_MED)
                tw(knob, {BackgroundColor3 = isOn and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 158)}, TI_MED)
                tw(trackStroke, {Transparency = isOn and 0.85 or 0.3}, TI_MED)
            end
        end

        if isOn then
            setToggleState(true, true)
        end

        local function toggleAction()
            if comp._disabled or debounce then
                return
            end
            debounce = true
            setToggleState(not isOn)
            if configKey then
                APTXConfig.set(configKey, isOn)
            end
            safeCall(cb, isOn)
            task.delay(0.1, function()
                debounce = false
            end)
        end

        table.insert(comp._connections, track.MouseButton1Click:Connect(toggleAction))
        for _, c in ipairs(connectClick(card, toggleAction)) do
            table.insert(comp._connections, c)
        end

        local _, _, inset = sectionMeta(section)
        applyDescription(card, opts.description, CARD_H, inset)

        function comp:Edit(params)
            pcall(function()
                params = params or {}
                if params.text then
                    local lbl = row:FindFirstChild("Label")
                    if lbl then
                        lbl.Text = params.text
                    end
                end
                if params.value ~= nil then
                    setToggleState(params.value == true, true)
                end
                if params.callback then
                    cb = params.callback
                end
            end)
        end

        function comp:GetValue()
            return isOn
        end

        function comp:SetValue(v)
            setToggleState(v == true, true)
        end

        if configKey then
            bindConfig(comp, "toggle", configKey)
        end

        local secName, grp = sectionMeta(section)
        registerSearch({name = text, desc = opts.description, icon = icon, sectionName = secName, group = grp, card = card, stroke = stroke})

        return comp
    end)

    if not ok then
        errLog("Toggle:" .. tostring(text), result)
        return makeNilProxy("Toggle")
    end

    return result
end

return {}
