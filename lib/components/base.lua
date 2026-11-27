local APTX = require("core.state").APTX
local CompRegistry = require("core.state").CompRegistry
local Theme = require("core.theme")
local Services = require("core.services")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Utils = require("core.utils")

local TextService = Services.TextService
local newF = Primitives.newF
local newL = Primitives.newL
local newC = Primitives.newC
local newS = Primitives.newS
local makeOverlay = Primitives.makeOverlay
local tw = Primitives.tw
local disconnectAllFor = Utils.disconnectAllFor
local TI_HOVER = Constants.TI_HOVER
local TI_FAST = Constants.TI_FAST
local TI_ENTRY = Constants.TI_ENTRY

local function initComponent(comp, frame, sectionRef)
    comp._frame = frame
    comp._disabled = false
    comp._overlay = nil
    comp._section = sectionRef
    comp._connections = {}
    comp._tooltipObj = nil
    comp._tooltipCons = nil
    CompRegistry[frame] = comp

    function comp:Remove()
        pcall(function()
            if self._tooltipObj then
                self._tooltipObj:Destroy()
                self._tooltipObj = nil
            end
            disconnectAllFor(self)
            CompRegistry[self._frame] = nil
            if self._frame and self._frame.Parent then
                self._frame:Destroy()
                self._frame = nil
            end
        end)
    end

    function comp:Disable()
        pcall(function()
            if self._disabled then
                return
            end
            self._disabled = true
            if self._frame then
                self._overlay = makeOverlay(self._frame)
                if self._frame:IsA("ScrollingFrame") then
                    self._frame.ScrollingEnabled = false
                end
            end
        end)
    end

    function comp:Enable()
        pcall(function()
            if not self._disabled then
                return
            end
            self._disabled = false
            if self._overlay then
                self._overlay:Destroy()
                self._overlay = nil
                if self._frame:IsA("ScrollingFrame") then
                    self._frame.ScrollingEnabled = true
                end
            end
        end)
    end

    function comp:IsDisabled()
        return self._disabled
    end

    function comp:MoveTo(targetSectionName)
        pcall(function()
            local targetSection = APTX:GetSection(targetSectionName)
            if not targetSection then
                return
            end
            if self._frame then
                self._frame.Parent = targetSection.Container
                self._section = targetSection
            end
        end)
    end

    function comp:SetTooltip(text)
        pcall(function()
            if self._tooltipObj then
                self._tooltipObj:Destroy()
                self._tooltipObj = nil
            end
            if self._tooltipCons then
                disconnectAllFor(self)
            end
            if not text or text == "" or not APTX.GUI then
                return
            end

            local tip = newF({
                Name = "Tooltip",
                Size = UDim2.new(0, 252, 0, 24),
                BackgroundColor3 = Theme.Card,
                BorderSizePixel = 0,
                ZIndex = 9999,
                Visible = false,
            }, APTX.GUI)
            newC(tip, 6)
            local tipStroke = newS(tip, Theme.AccentTint, 1)
            tipStroke.Transparency = 0.4

            local bounds = TextService:GetTextSize(tostring(text), 12, Enum.Font.Gotham, Vector2.new(240, 1000))
            local h = math.max(16, bounds.Y + 8)
            tip.Size = UDim2.new(0, 252, 0, h)

            local tipLbl = newL({
                Size = UDim2.new(0, 240, 0, bounds.Y),
                Position = UDim2.new(0, 6, 0, 4),
                BackgroundTransparency = 1,
                Text = tostring(text),
                TextColor3 = Theme.TextPrimary,
                Font = Enum.Font.Gotham,
                TextSize = 12,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
                ZIndex = 10000,
            }, tip)

            local showThread = nil
            self._tooltipObj = tip

            local function showTooltip()
                if not tip or not tip.Parent or not self._frame or not self._frame.Parent then
                    return
                end
                tip.Visible = true
                tip.BackgroundTransparency = 1
                tipLbl.TextTransparency = 1

                local absPos = self._frame.AbsolutePosition
                local absSize = self._frame.AbsoluteSize
                local guiSize = APTX.GUI.AbsoluteSize
                local x = absPos.X
                local y = absPos.Y - tip.AbsoluteSize.Y - 6

                if x + tip.AbsoluteSize.X > guiSize.X then
                    x = guiSize.X - tip.AbsoluteSize.X - 4
                end
                if x < 0 then
                    x = 4
                end
                if y < 0 then
                    y = absPos.Y + absSize.Y + 22
                end

                tip.Position = UDim2.new(0, x, 0, y)
                tw(tip, {BackgroundTransparency = 0}, TI_HOVER)
                tw(tipLbl, {TextTransparency = 0}, TI_HOVER)
                tw(tipStroke, {Transparency = 0}, TI_HOVER)
            end

            local function hideTooltip()
                if showThread then
                    pcall(task.cancel, showThread)
                    showThread = nil
                end
                if not tip or not tip.Parent then
                    return
                end
                tw(tip, {BackgroundTransparency = 1}, TI_FAST)
                tw(tipLbl, {TextTransparency = 1}, TI_FAST)
                tw(tipStroke, {Transparency = 0.4}, TI_FAST)
                task.delay(0.12, function()
                    if tip and tip.Parent then
                        tip.Visible = false
                    end
                end)
            end

            self._tooltipCons = {
                self._frame.MouseEnter:Connect(function()
                    if self._disabled then
                        return
                    end
                    if showThread then
                        pcall(task.cancel, showThread)
                    end
                    showThread = task.delay(0.45, showTooltip)
                end),
                self._frame.MouseLeave:Connect(hideTooltip),
            }
        end)
    end

    return comp
end

local function initHover(comp, card, stroke)
    local inner = card:FindFirstChild("InnerHL")

    table.insert(comp._connections, card.MouseEnter:Connect(function()
        if comp._disabled then
            return
        end
        tw(card, {BackgroundColor3 = Theme.CardHover}, TI_HOVER)
        if stroke then
            tw(stroke, {Color = Theme.BorderHover}, TI_HOVER)
        end
        if inner then
            tw(inner, {Transparency = 0.62}, TI_HOVER)
        end
    end))

    table.insert(comp._connections, card.MouseLeave:Connect(function()
        tw(card, {BackgroundColor3 = Theme.Card}, TI_HOVER)
        if stroke then
            tw(stroke, {Color = Theme.Border}, TI_HOVER)
        end
        if inner then
            tw(inner, {Transparency = 0.90}, TI_HOVER)
        end
    end))
end

local function animEntry(container)
    pcall(function()
        if not container then
            return
        end
        for _, child in ipairs(container:GetChildren()) do
            if not child:IsA("UIListLayout")
                and not child:IsA("UIPadding")
                and child.Name ~= "_EmptyPlaceholder" then
                if child:IsA("TextLabel") then
                    child.TextTransparency = 1
                    tw(child, {TextTransparency = 0}, TI_ENTRY)
                else
                    local old = child.BackgroundTransparency
                    child.BackgroundTransparency = 1
                    tw(child, {BackgroundTransparency = old}, TI_ENTRY)
                end
            end
        end
    end)
end

local function createSectionContainer(key)
    local container = Instance.new("ScrollingFrame")
    container.Name = key .. "_Container"
    container.Size = UDim2.new(1, 0, 1, 0)
    container.BackgroundTransparency = 1
    container.BorderSizePixel = 0
    container.ScrollBarThickness = 3
    container.ScrollBarImageColor3 = Theme.BorderHover
    container.ScrollBarImageTransparency = 0.4
    container.ScrollingEnabled = true
    container.AutomaticCanvasSize = Enum.AutomaticSize.Y
    container.Visible = false
    container.Parent = APTX.ContentHost

    local compLayout = Instance.new("UIListLayout")
    compLayout.SortOrder = Enum.SortOrder.LayoutOrder
    compLayout.Padding = UDim.new(0, 6)
    compLayout.Parent = container

    local sectionPad = Instance.new("UIPadding")
    sectionPad.PaddingTop = UDim.new(0, 8)
    sectionPad.PaddingBottom = UDim.new(0, 8)
    sectionPad.PaddingLeft = UDim.new(0, 8)
    sectionPad.PaddingRight = UDim.new(0, 8)
    sectionPad.Parent = container

    local emptyLabel = newL({
        Name = "_EmptyPlaceholder",
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Text = "No hay elementos en esta sección.",
        TextColor3 = Theme.TextDisabled,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Center,
    }, container)

    local sectionComp = {}
    initComponent(sectionComp, container, nil)

    local function syncEmpty()
        local hasContent = false
        for _, child in ipairs(container:GetChildren()) do
            if not child:IsA("UIListLayout")
                and not child:IsA("UIPadding")
                and child.Name ~= "_EmptyPlaceholder" then
                hasContent = true
                break
            end
        end
        emptyLabel.Visible = not hasContent
    end

    table.insert(sectionComp._connections, compLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncEmpty))
    table.insert(sectionComp._connections, container.ChildAdded:Connect(function()
        task.defer(syncEmpty)
    end))
    table.insert(sectionComp._connections, container.ChildRemoved:Connect(function()
        task.defer(syncEmpty)
    end))

    task.defer(syncEmpty)

    return container, sectionComp
end

return {
    initComponent = initComponent,
    initHover = initHover,
    animEntry = animEntry,
    createSectionContainer = createSectionContainer,
}
