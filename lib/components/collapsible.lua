local APTX = require("core.state").APTX
local CompRegistry = require("core.state").CompRegistry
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
local newChevron = Primitives.newChevron
local disconnectAllFor = Utils.disconnectAllFor
local makeNilProxy = Primitives.makeNilProxy
local initComponent = Base.initComponent
local animEntry = Base.animEntry
local registerSearch = Search.registerSearch
local CARD_W_OFF = Primitives.CARD_W_OFF
local CARD_H = Constants.CARD_H
local PAD_SM = Constants.PAD_SM
local TI_MED = Constants.TI_MED

function APTX:Collapsible(sectionName, title, icon, open, opts)
    if type(open) == "table" then
        opts = open
        open = opts.open
    end
    opts = opts or {}

    local ok, result = pcall(function()
        local parent = APTX:GetSection(sectionName)
        if not parent then
            error("Section not found: " .. tostring(sectionName))
        end

        local parentKey = parent.IsGroup and (parent._parentSectionKey or parent.Name) or parent.Name

        local card = newF({
            Name = "Collapsible",
            Size = UDim2.new(1, CARD_W_OFF, 0, CARD_H),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Theme.Card,
            BorderSizePixel = 0,
            Active = true,
            ClipsDescendants = true,
        }, parent.Container)
        newC(card, 10)
        local stroke = newS(card, Theme.Border, 1)

        local cardLayout = Instance.new("UIListLayout")
        cardLayout.FillDirection = Enum.FillDirection.Vertical
        cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
        cardLayout.Padding = UDim.new(0, 0)
        cardLayout.Parent = card

        local header = newB({
            Size = UDim2.new(1, 0, 0, CARD_H),
            LayoutOrder = 1,
            BackgroundTransparency = 1,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
        }, card)

        local row = newF({
            Size = UDim2.new(1, -32, 1, 0),
            Position = UDim2.new(0, PAD_SM, 0, 0),
            BackgroundTransparency = 1,
        }, header)

        local rowLayout = Instance.new("UIListLayout")
        rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
        rowLayout.FillDirection = Enum.FillDirection.Horizontal
        rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        rowLayout.Padding = UDim.new(0, 8)
        rowLayout.Parent = row

        if icon then
            local iconImg = newI(icon, 16, row)
            iconImg.LayoutOrder = 1
            setIconColor(iconImg, Theme.TextSecondary)
        end

        newL({
            Name = "Label",
            Size = UDim2.new(1, 0, 1, 0),
            LayoutOrder = 2,
            BackgroundTransparency = 1,
            Text = title or "Grupo",
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local chevron = newChevron(header, 16)
        chevron.Position = UDim2.new(1, -24, 0.5, -8)

        local content = newF({
            Name = "Content",
            Size = UDim2.new(1, 0, 0, 0),
            LayoutOrder = 2,
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Visible = open == true,
        }, card)

        local contentLayout = Instance.new("UIListLayout")
        contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
        contentLayout.Padding = UDim.new(0, 6)
        contentLayout.Parent = content

        local contentPad = Instance.new("UIPadding")
        contentPad.PaddingTop = UDim.new(0, 6)
        contentPad.PaddingBottom = UDim.new(0, 8)
        contentPad.PaddingLeft = UDim.new(0, 8)
        contentPad.PaddingRight = UDim.new(0, 8)
        contentPad.Parent = content

        if open == true then
            chevron.Rotation = -90
        end

        APTX._groupOrder = APTX._groupOrder + 1
        local groupName = (title or "Group") .. "_Group_" .. tostring(APTX._groupOrder)

        local group = {
            Name = groupName,
            Container = content,
            IsGroup = true,
            _open = open == true,
            _card = card,
            _stroke = stroke,
            _parentSectionKey = parentKey,
        }

        APTX._containers[groupName] = group

        local comp = {}
        initComponent(comp, card, parent)
        group._compRef = comp

        function group:Open()
            if self._open then
                return
            end
            self._open = true
            content.Visible = true
            tw(chevron, {Rotation = -90}, TI_MED)
            animEntry(content)
        end

        function group:Close()
            if not self._open then
                return
            end
            self._open = false
            content.Visible = false
            tw(chevron, {Rotation = 90}, TI_MED)
        end

        function group:Toggle()
            if self._open then
                self:Close()
            else
                self:Open()
            end
        end

        function group:SetTitle(newTitle)
            local lbl = row:FindFirstChild("Label")
            if lbl then
                lbl.Text = newTitle or ""
            end
        end

        table.insert(comp._connections, header.MouseButton1Click:Connect(function()
            group:Toggle()
        end))

        function comp:Remove()
            pcall(function()
                APTX._containers[groupName] = nil
                disconnectAllFor(comp)
                if card and card.Parent then
                    card:Destroy()
                end
            end)
        end

        function comp:Clear()
            pcall(function()
                local toRemove = {}
                for _, child in ipairs(content:GetChildren()) do
                    if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
                        table.insert(toRemove, child)
                    end
                end
                for _, child in ipairs(toRemove) do
                    local childComp = CompRegistry[child]
                    if childComp and childComp.Remove then
                        pcall(function() childComp:Remove() end)
                    else
                        child:Destroy()
                    end
                end
            end)
        end

        registerSearch({
            name = title or "Grupo",
            desc = "Collapsible group",
            icon = icon,
            sectionName = parentKey,
            group = group,
            card = card,
            stroke = stroke,
        })

        return group
    end)

    if not ok then
        errLog("Collapsible:" .. tostring(title), result)
        return makeNilProxy("Collapsible")
    end

    return result
end

return {}
