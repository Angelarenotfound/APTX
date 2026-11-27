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
local setIconColor = Primitives.setIconColor
local newChevron = Primitives.newChevron
local makeCard = Primitives.makeCard
local applyDescription = Primitives.applyDescription
local parseOpts = Utils.parseOpts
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
local CARD_W_OFF = Primitives.CARD_W_OFF
local CARD_H = Constants.CARD_H
local PAD_SM = Constants.PAD_SM
local TI_HOVER = Constants.TI_HOVER
local TI_MED = Constants.TI_MED

function APTX:Menu(sectionName, text, placeholder, icon, options, default, callback)
    local ok, result = pcall(function()
        local cb, opts = parseOpts(callback)
        local section = APTX:GetSection(sectionName)
        if not section then
            error("Section not found: " .. tostring(sectionName))
        end

        if not options or #options == 0 then
            options = {"(sin opciones)"}
        end

        local configKey = opts.config or opts.configKey
        local multi = opts.multi == true
        local isOpen = false

        local currentOptions = {}
        for _, v in ipairs(options) do
            table.insert(currentOptions, v)
        end

        local selected
        if multi then
            selected = {}
            if type(default) == "table" then
                for _, v in ipairs(default) do
                    table.insert(selected, v)
                end
            elseif default ~= nil then
                table.insert(selected, default)
            end
        else
            selected = default or currentOptions[1]
        end

        local card, stroke, layout, row = makeCard(section.Container, CARD_H)
        layout:Destroy()
        row:Destroy()
        card.ClipsDescendants = true

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, PAD_SM)
        pad.PaddingRight = UDim.new(0, PAD_SM)
        pad.Parent = card

        local topRow = newF({Size = UDim2.new(1, 0, 0, CARD_H), BackgroundTransparency = 1}, card)

        if icon then
            local iconImg = newI(icon, 16, topRow)
            iconImg.Position = UDim2.new(0, 0, 0.5, -8)
            setIconColor(iconImg, Theme.TextSecondary)
        end

        local label = newL({
            Size = UDim2.new(1, -60, 1, 0),
            Position = UDim2.new(0, icon and 22 or 0, 0, 0),
            BackgroundTransparency = 1,
            Text = placeholder or text,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, topRow)

        local chevron = newChevron(topRow, 16)
        chevron.Position = UDim2.new(1, -16, 0.5, -8)

        local dropBtn = newB({
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
        }, topRow)

        local _, _, inset = sectionMeta(section)
        local closedH = applyDescription(card, opts.description, CARD_H, inset)

        local optionsList = newF({
            Name = "OptionsList",
            Size = UDim2.new(1, 0, 0, 0),
            Position = UDim2.new(0, 0, 0, closedH),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, card)

        local optLayout = Instance.new("UIListLayout")
        optLayout.SortOrder = Enum.SortOrder.LayoutOrder
        optLayout.Padding = UDim.new(0, 1)
        optLayout.Parent = optionsList

        local comp = {}
        initComponent(comp, card, section)
        initHover(comp, card, stroke)

        local optionBtns = {}

        local function isSelected(opt)
            if multi then
                for _, v in ipairs(selected) do
                    if v == opt then
                        return true
                    end
                end
                return false
            end
            return selected == opt
        end

        local function copySelected()
            if not multi then
                return selected
            end
            local out = {}
            for i, v in ipairs(selected) do
                out[i] = v
            end
            return out
        end

        local function updateLabel()
            if multi then
                label.Text = #selected > 0 and (tostring(#selected) .. " seleccionados") or (placeholder or text)
            else
                label.Text = selected ~= nil and tostring(selected) or (placeholder or text)
            end
        end

        local function commit()
            local value = copySelected()
            if configKey then
                APTXConfig.set(configKey, value)
            end
            safeCall(cb, value)
        end

        local function closeDropdown()
            if not isOpen then
                return
            end
            isOpen = false
            tw(card, {Size = UDim2.new(1, CARD_W_OFF, 0, closedH)}, TI_MED)
            tw(optionsList, {Size = UDim2.new(1, 0, 0, 0)}, TI_MED)
            tw(chevron, {Rotation = 90}, TI_MED)
        end

        local function openDropdown()
            if isOpen then
                return
            end
            isOpen = true
            local listH = #currentOptions * 37
            tw(card, {Size = UDim2.new(1, CARD_W_OFF, 0, closedH + listH)}, TI_MED)
            tw(optionsList, {Size = UDim2.new(1, 0, 0, listH)}, TI_MED)
            tw(chevron, {Rotation = -90}, TI_MED)
        end

        local function rebuildOptions()
            for _, btn in ipairs(optionBtns) do
                btn:Destroy()
            end
            optionBtns = {}

            for _, opt in ipairs(currentOptions) do
                local ob = newB({
                    Size = UDim2.new(1, 0, 0, 36),
                    BackgroundTransparency = 1,
                    Text = "",
                    BorderSizePixel = 0,
                    AutoButtonColor = false,
                }, optionsList)

                newL({
                    Size = UDim2.new(1, -36, 1, 0),
                    BackgroundTransparency = 1,
                    Text = opt,
                    TextColor3 = isSelected(opt) and Theme.AccentTint or Theme.TextSecondary,
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, ob)

                newL({
                    Name = "Checkmark",
                    Size = UDim2.new(0, 16, 0, 16),
                    Position = UDim2.new(1, -24, 0.5, -8),
                    BackgroundTransparency = 1,
                    Text = isSelected(opt) and "✓" or "",
                    TextColor3 = Theme.AccentTint,
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                }, ob)

                ob.MouseEnter:Connect(function()
                    tw(ob, {BackgroundColor3 = Color3.fromRGB(36, 36, 42), BackgroundTransparency = 0.7}, TI_HOVER)
                end)

                ob.MouseLeave:Connect(function()
                    tw(ob, {BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1}, TI_HOVER)
                end)

                ob.MouseButton1Click:Connect(function()
                    if comp._disabled then
                        return
                    end

                    if multi then
                        if isSelected(opt) then
                            for i = #selected, 1, -1 do
                                if selected[i] == opt then
                                    table.remove(selected, i)
                                end
                            end
                        else
                            table.insert(selected, opt)
                        end
                        updateLabel()
                        rebuildOptions()
                        commit()
                    else
                        selected = opt
                        updateLabel()
                        rebuildOptions()
                        closeDropdown()
                        commit()
                    end
                end)

                table.insert(optionBtns, ob)
            end
        end

        rebuildOptions()
        updateLabel()

        dropBtn.MouseButton1Click:Connect(function()
            if comp._disabled then
                return
            end
            if isOpen then
                closeDropdown()
            else
                openDropdown()
            end
        end)

        table.insert(comp._connections, UserInputService.InputBegan:Connect(function(input)
            if not isOpen then
                return
            end

            if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
                closeDropdown()
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                local pos = input.Position
                local absPos = card.AbsolutePosition
                local absSize = card.AbsoluteSize
                if pos.X < absPos.X or pos.X > absPos.X + absSize.X or pos.Y < absPos.Y or pos.Y > absPos.Y + absSize.Y + 10 then
                    closeDropdown()
                end
            end
        end))

        function comp:GetValue()
            return copySelected()
        end

        function comp:SetValue(v, silent)
            if multi then
                selected = {}
                if type(v) == "table" then
                    for _, x in ipairs(v) do
                        table.insert(selected, x)
                    end
                elseif v ~= nil then
                    table.insert(selected, v)
                end
            else
                selected = v
            end

            updateLabel()
            rebuildOptions()

            if not silent then
                commit()
            end
        end

        function comp:SetOptions(newOptions)
            currentOptions = {}
            for _, v in ipairs(newOptions or {}) do
                table.insert(currentOptions, v)
            end
            rebuildOptions()
            closeDropdown()
        end

        function comp:Edit(params)
            pcall(function()
                params = params or {}
                if params.text then
                    label.Text = params.text
                end
                if params.options then
                    comp:SetOptions(params.options)
                end
                if params.selected ~= nil then
                    comp:SetValue(params.selected, true)
                end
                if params.callback then
                    cb = params.callback
                end
            end)
        end

        if configKey then
            local saved = APTXConfig.get(configKey)
            if saved ~= nil then
                comp:SetValue(saved, true)
            end
        end

        local secName, grp = sectionMeta(section)
        registerSearch({name = text, desc = opts.description, icon = icon, sectionName = secName, group = grp, card = card, stroke = stroke})

        return comp
    end)

    if not ok then
        errLog("Menu:" .. tostring(text), result)
        return makeNilProxy("Menu")
    end

    return result
end

return {}
