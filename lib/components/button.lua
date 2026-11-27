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
local newL = Primitives.newL
local newI = Primitives.newI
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
local CARD_H = Constants.CARD_H
local TI_FAST = Constants.TI_FAST
local TI_BACK = Constants.TI_BACK

function APTX:Button(sectionName, text, icon, callback)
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

        local card, stroke, _, row = makeCard(section.Container, CARD_H)
        local comp = {}
        initComponent(comp, card, section)
        initHover(comp, card, stroke)

        if icon then
            local i = newI(icon, 16, row)
            i.LayoutOrder = 1
            setIconColor(i, Theme.TextSecondary)
        end

        newL({
            Name = "Label",
            Size = UDim2.new(1, 0, 1, 0),
            LayoutOrder = 2,
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local _, _, inset = sectionMeta(section)
        applyDescription(card, opts.description, CARD_H, inset)

        for _, c in ipairs(connectClick(card, function()
            if comp._disabled then
                return
            end
            tw(card, {BackgroundColor3 = Theme.CardHover}, TI_FAST)
            task.delay(0.08, function()
                if card and card.Parent then
                    tw(card, {BackgroundColor3 = Theme.Card}, TI_BACK)
                end
            end)
            safeCall(cb)
        end)) do
            table.insert(comp._connections, c)
        end

        local secName, grp = sectionMeta(section)
        registerSearch({name = text, desc = opts.description, icon = icon, sectionName = secName, group = grp, card = card, stroke = stroke})

        function comp:Edit(params)
            pcall(function()
                params = params or {}
                if params.text then
                    local lbl = row:FindFirstChild("Label")
                    if lbl then
                        lbl.Text = params.text
                    end
                end
                if params.callback then
                    cb = params.callback
                end
            end)
        end

        return comp
    end)

    if not ok then
        errLog("Button:" .. tostring(text), result)
        return makeNilProxy("Button")
    end

    return result
end

return {}
