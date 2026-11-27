local APTX = require("core.state").APTX
local Theme = require("core.theme")
local Resources = require("core.resources")
local Services = require("core.services")
local Constants = require("core.constants")
local Logging = require("core.logging")
local Utils = require("core.utils")

local Icons = Resources.Icons
local TweenService = Services.TweenService
local UserInputService = Services.UserInputService
local TextService = Services.TextService
local log = Logging.log
local safeCall = Utils.safeCall
local CARD_H = Constants.CARD_H
local SIDEBAR_W = Constants.SIDEBAR_W
local PAD_SM = Constants.PAD_SM
local TI_MED = Constants.TI_MED
local ICON_GLYPH = {
    settings = "", gear = "", star = "★", zap = "⚡",
    heart = "♥", check = "✓", x = "✕", alert = "!", home = "●",
}

local function fallbackGlyph(name)
    if type(name) == "string" then
        local g = ICON_GLYPH[name:lower()]
        if g then
            return g
        end
    end
    return "●"
end

local function setIconColor(o, c)
    if not o then
        return
    end
    if o:IsA("ImageLabel") then
        o.ImageColor3 = c
    elseif o:IsA("TextLabel") then
        o.TextColor3 = c
    end
end

local function makeNilProxy(tag)
    return setmetatable({}, {
        __index = function(_, key)
            return function()
                log("Called '" .. tostring(key) .. "' on failed component (" .. tostring(tag) .. ")")
            end
        end,
        __newindex = function() end,
    })
end

local function tw(obj, props, info)
    local ok, t = pcall(function()
        return TweenService:Create(obj, info or TI_MED, props)
    end)
    if not ok then
        return nil
    end
    t:Play()
    return t
end

local function newC(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 10)
    c.Parent = parent
    return c
end

local function newS(parent, color, thick)
    local s = Instance.new("UIStroke")
    s.Color = color or Theme.Border
    s.Thickness = thick or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function newF(props, parent)
    local f = Instance.new("Frame")
    for k, v in pairs(props) do
        f[k] = v
    end
    if parent then
        f.Parent = parent
    end
    return f
end

local function newL(props, parent)
    local l = Instance.new("TextLabel")
    for k, v in pairs(props) do
        l[k] = v
    end
    if parent then
        l.Parent = parent
    end
    return l
end

local function newB(props, parent)
    local b = Instance.new("TextButton")
    for k, v in pairs(props) do
        b[k] = v
    end
    if parent then
        b.Parent = parent
    end
    return b
end

local function newI(iconName, size, parent)
    local sz = size or 16
    local asset = iconName and Icons[iconName]
    if type(asset) == "string" and asset ~= "" then
        local img = Instance.new("ImageLabel")
        img.Name = "Icon"
        img.Size = UDim2.new(0, sz, 0, sz)
        img.BackgroundTransparency = 1
        img.ImageColor3 = Theme.TextPrimary
        img.Image = asset
        img.Parent = parent
        return img
    end

    local t = Instance.new("TextLabel")
    t.Name = "Icon"
    t.Size = UDim2.new(0, sz, 0, sz)
    t.BackgroundTransparency = 1
    t.Text = fallbackGlyph(iconName)
    t.TextColor3 = Theme.TextPrimary
    t.Font = Enum.Font.GothamBold
    t.TextSize = math.max(8, math.floor(sz * 0.78))
    t.TextXAlignment = Enum.TextXAlignment.Center
    t.TextYAlignment = Enum.TextYAlignment.Center
    t.Parent = parent
    return t
end

local function newChevron(parent, size)
    local c = Instance.new("TextLabel")
    c.Name = "Chevron"
    c.Size = UDim2.new(0, size or 16, 0, size or 16)
    c.BackgroundTransparency = 1
    c.Text = ">"
    c.TextColor3 = Theme.TextSecondary
    c.Font = Enum.Font.GothamBold
    c.TextSize = 12
    c.TextXAlignment = Enum.TextXAlignment.Center
    c.TextYAlignment = Enum.TextYAlignment.Center
    c.Rotation = 90
    c.Parent = parent
    return c
end

local function makeOverlay(parent)
    local o = newF({
        Name = "_DisabledOverlay",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 100,
        Active = true,
    }, parent)
    newC(o, 10)
    o.InputBegan:Connect(function() end)
    return o
end

local function makeDraggable(handle, target)
    local dragging = false
    local dragStart, startPos
    local cons = {}

    table.insert(cons, handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = target.Position
        end
    end))

    table.insert(cons, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end))

    table.insert(cons, UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
        end
    end))

    return cons
end

local function connectClick(frame, fn)
    local conns = {}
    local touchStart = nil

    table.insert(conns, frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            safeCall(fn)
        elseif input.UserInputType == Enum.UserInputType.Touch then
            touchStart = input.Position
        end
    end))

    table.insert(conns, frame.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch and touchStart then
            local delta = input.Position - touchStart
            if math.abs(delta.X) < 10 and math.abs(delta.Y) < 10 then
                safeCall(fn)
            end
            touchStart = nil
        end
    end))

    return conns
end

local CARD_W_OFF = -16

local function makeCard(parent, height)
    height = height or CARD_H
    local c = newF({
        Name = "Card",
        Size = UDim2.new(1, CARD_W_OFF, 0, height),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
        Active = true,
    }, parent)
    newC(c, 10)

    local borderStroke = newS(c, Theme.Border, 1)
    local ih = Instance.new("UIStroke")
    ih.Name = "InnerHL"
    ih.Color = Theme.Highlight
    ih.Thickness = 1
    ih.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    ih.Transparency = 0.90
    ih.Parent = c

    local row = newF({Name = "Main", Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1}, c)

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 8)
    layout.Parent = row

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, PAD_SM)
    pad.PaddingRight = UDim.new(0, PAD_SM)
    pad.Parent = row

    return c, borderStroke, layout, row
end

local function contentWidth()
    local w = (APTX.MainFrame and APTX.MainFrame.Size.X.Offset) or 580
    return math.max(220, w - SIDEBAR_W - 48)
end

local function applyDescription(card, desc, baseH, inset)
    if not desc or desc == "" then
        return baseH
    end

    local maxW = math.max(120, contentWidth() - (inset or 16) - (PAD_SM * 2) - 20)
    local ok, size = pcall(function()
        return TextService:GetTextSize(tostring(desc), 11, Enum.Font.Gotham, Vector2.new(maxW, 1000))
    end)

    local h = (ok and size) and math.max(14, size.Y) or 16

    newL({
        Name = "Description",
        Position = UDim2.new(0, PAD_SM, 0, baseH - 2),
        Size = UDim2.new(1, -PAD_SM * 2, 0, h),
        BackgroundTransparency = 1,
        Text = tostring(desc),
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
    }, card)

    local newH = baseH + h + 8
    card.Size = UDim2.new(1, CARD_W_OFF, 0, newH)
    return newH
end

return {
    fallbackGlyph = fallbackGlyph,
    setIconColor = setIconColor,
    makeNilProxy = makeNilProxy,
    tw = tw,
    newC = newC,
    newS = newS,
    newF = newF,
    newL = newL,
    newB = newB,
    newI = newI,
    newChevron = newChevron,
    makeOverlay = makeOverlay,
    makeDraggable = makeDraggable,
    connectClick = connectClick,
    CARD_W_OFF = CARD_W_OFF,
    makeCard = makeCard,
    contentWidth = contentWidth,
    applyDescription = applyDescription,
}
