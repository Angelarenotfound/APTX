--[[
APTX LIB v2.5
GENERATED FILE - DO NOT EDIT.
Source: lib/ | Rebuild: python3 tools/build.py
]]

local __APTXModuleFactories = {}
local __APTXModuleCache = {}
local __APTXModuleLoaded = {}
local __APTXModuleLoading = {}

local function __APTXRequire(id)
    if __APTXModuleLoaded[id] then
        return __APTXModuleCache[id]
    end

    local factory = __APTXModuleFactories[id]
    if not factory then
        error("[APTX] Missing bundled module: " .. tostring(id))
    end
    if __APTXModuleLoading[id] then
        error("[APTX] Circular module dependency: " .. tostring(id))
    end

    __APTXModuleLoading[id] = true
    local result = factory()
    __APTXModuleLoading[id] = nil
    __APTXModuleLoaded[id] = true
    __APTXModuleCache[id] = result
    return result
end

-- module: core.services (lib/core/services.lua)
__APTXModuleFactories["core.services"] = function()
local require = __APTXRequire
local Services = {
    TweenService = game:GetService("TweenService"),
    UserInputService = game:GetService("UserInputService"),
    Players = game:GetService("Players"),
    Debris = game:GetService("Debris"),
    GuiService = game:GetService("GuiService"),
    TextService = game:GetService("TextService"),
}

return Services
end

-- module: core.resources (lib/core/resources.lua)
__APTXModuleFactories["core.resources"] = function()
local require = __APTXRequire
local Icons = (function()
    local ok, mod = pcall(function()
        return loadstring(game:HttpGet("https://cdn.xerion.cloud/files/APTX/modules/icons.lua"))()
    end)
    return (ok and type(mod) == "table") and mod or {}
end)()

local ConfigMod = nil
do
    local ok, mod = pcall(function()
        return loadstring(game:HttpGet("https://cdn.xerion.cloud/files/APTX/modules/config.lua"))()
    end)
    if ok and type(mod) == "table" and type(mod.Init) == "function" then
        ConfigMod = mod
    end
end

return {
    Icons = Icons,
    ConfigMod = ConfigMod,
}
end

-- module: core.theme (lib/core/theme.lua)
__APTXModuleFactories["core.theme"] = function()
local require = __APTXRequire
local Theme = {
    Background = Color3.fromRGB(8, 8, 10),
    Surface = Color3.fromRGB(14, 14, 17),
    Card = Color3.fromRGB(22, 22, 26),
    CardHover = Color3.fromRGB(31, 31, 37),
    Border = Color3.fromRGB(44, 44, 52),
    BorderHover = Color3.fromRGB(78, 78, 90),
    Highlight = Color3.fromRGB(255, 255, 255),
    Accent = Color3.fromRGB(228, 228, 234),
    AccentTint = Color3.fromRGB(150, 172, 214),
    Glow = Color3.fromRGB(150, 172, 214),
    Success = Color3.fromRGB(46, 204, 113),
    Warning = Color3.fromRGB(245, 170, 40),
    Error = Color3.fromRGB(240, 82, 82),
    TextPrimary = Color3.fromRGB(240, 240, 244),
    TextSecondary = Color3.fromRGB(152, 152, 162),
    TextDisabled = Color3.fromRGB(74, 74, 82),
    SidebarActive = Color3.fromRGB(26, 26, 31),
    TopBar = Color3.fromRGB(12, 12, 15),
    Sidebar = Color3.fromRGB(10, 10, 12),
    BrandLo = Color3.fromRGB(96, 96, 104),
    BrandMid = Color3.fromRGB(196, 196, 204),
    BrandHi = Color3.fromRGB(244, 244, 248),
    FloatingBg = Color3.fromRGB(10, 10, 13),
    FloatingBorder = Color3.fromRGB(40, 40, 48),
    LogDefault = Color3.fromRGB(186, 186, 194),
}

return Theme
end

-- module: core.constants (lib/core/constants.lua)
__APTXModuleFactories["core.constants"] = function()
local require = __APTXRequire
local TOP_BAR_H = 44
local HEADER_H = 50
local CARD_H = 44
local SIDEBAR_W = 168
local PAD_SM = 12
local PAD_MD = 14
local CORNER_R = 12
local BTN_H = 28
local REF_W = 1920
local REF_H = 1080

local TI_HOVER = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TI_MED = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TI_FAST = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TI_BACK = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TI_BOUNCE = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TI_ENTRY = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

return {
    TOP_BAR_H = TOP_BAR_H,
    HEADER_H = HEADER_H,
    CARD_H = CARD_H,
    SIDEBAR_W = SIDEBAR_W,
    PAD_SM = PAD_SM,
    PAD_MD = PAD_MD,
    CORNER_R = CORNER_R,
    BTN_H = BTN_H,
    REF_W = REF_W,
    REF_H = REF_H,
    TI_HOVER = TI_HOVER,
    TI_MED = TI_MED,
    TI_FAST = TI_FAST,
    TI_BACK = TI_BACK,
    TI_BOUNCE = TI_BOUNCE,
    TI_ENTRY = TI_ENTRY,
}
end

-- module: core.state (lib/core/state.lua)
__APTXModuleFactories["core.state"] = function()
local require = __APTXRequire
local CompRegistry = setmetatable({}, {__mode = "k"})

local APTX = {}
APTX.__index = APTX
APTX.Sections = {}
APTX.CurrentSection = nil
APTX.DevMode = false
APTX.Title = "APTX"
APTX.Draggable = true
APTX.GUI = nil
APTX.MainFrame = nil
APTX.HideButton = nil
APTX.IsVisible = true
APTX._connections = {}
APTX._scale = 1
APTX._lastVisiblePos = nil
APTX._floatingFrames = {}
APTX._notifStack = {}
APTX._containers = {}
APTX._sectionOrder = 0
APTX._groupOrder = 0
APTX._searchRegistry = {}
APTX._search = nil
APTX._errors = {}
APTX._usedKeys = {}


return {
    APTX = APTX,
    CompRegistry = CompRegistry,
}
end

-- module: core.logging (lib/core/logging.lua)
__APTXModuleFactories["core.logging"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX

local function log(...)
    if APTX.DevMode then
        print("[APTX]", ...)
    end
end

local function errLog(ctx, err)
    local msg = "[APTX][ERROR][" .. tostring(ctx) .. "] " .. tostring(err)
    warn(msg)
    print(msg)
    table.insert(APTX._errors, {ctx = ctx, err = tostring(err), time = os.clock()})
end

function APTX:GetErrors()
    return APTX._errors
end

return {
    log = log,
    errLog = errLog,
}
end

-- module: core.config (lib/core/config.lua)
__APTXModuleFactories["core.config"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Resources = require("core.resources")
local Logging = require("core.logging")

local ConfigMod = Resources.ConfigMod
local errLog = Logging.errLog
-- Config
local _fsOk = (
    type(writefile) == "function" and type(readfile) == "function"
    and type(isfolder) == "function" and type(isfile) == "function"
    and type(makefolder) == "function"
)

local function useRemote()
    return ConfigMod ~= nil and _fsOk
end

local function cfgPath(key)
    if type(key) == "table" then
        return key
    end
    return {key}
end

local function cfgDeepGet(t, ks)
    for _, k in ipairs(ks) do
        if type(t) ~= "table" or t[k] == nil then
            return nil
        end
        t = t[k]
    end
    return t
end

local function cfgDeepSet(t, ks, v)
    for i = 1, #ks - 1 do
        local k = ks[i]
        if type(t[k]) ~= "table" then
            t[k] = {}
        end
        t = t[k]
    end
    t[ks[#ks]] = v
end

local function cfgDeepRemove(t, ks)
    for i = 1, #ks - 1 do
        local k = ks[i]
        if type(t[k]) ~= "table" then
            return
        end
        t = t[k]
    end
    t[ks[#ks]] = nil
end

local _mem = {}
local _cfgInited = false
local APTXConfig = {}

function APTXConfig.Init(opts)
    opts = opts or {}
    if useRemote() then
        local ok, err = pcall(ConfigMod.Init, opts)
        if not ok then
            errLog("Config.Init", err)
        end
    end
    _cfgInited = true
end

function APTXConfig.get(key)
    if useRemote() then
        return ConfigMod.get(key)
    end
    return cfgDeepGet(_mem, cfgPath(key))
end

function APTXConfig.set(key, value)
    if useRemote() then
        if not _cfgInited then
            APTXConfig.Init({folder = "APTX", file = "config.json"})
        end
        ConfigMod.set(key, value)
        return
    end
    cfgDeepSet(_mem, cfgPath(key), value)
end

function APTXConfig.has(key)
    return APTXConfig.get(key) ~= nil
end

function APTXConfig.getOrDefault(key, default)
    local v = APTXConfig.get(key)
    return v ~= nil and v or default
end

function APTXConfig.remove(key)
    if useRemote() then
        return ConfigMod.remove(key)
    end
    cfgDeepRemove(_mem, cfgPath(key))
end

function APTXConfig.reset()
    if useRemote() then
        return ConfigMod.reset()
    end
    _mem = {}
end

function APTXConfig.flush()
    if useRemote() then
        return ConfigMod.flush()
    end
end

function APTXConfig.toggle(key)
    if useRemote() then
        return ConfigMod.toggle(key)
    end
    local v = APTXConfig.get(key)
    APTXConfig.set(key, not (type(v) == "boolean" and v or false))
end

function APTXConfig.add(key, n)
    if useRemote() then
        return ConfigMod.add(key, n)
    end
    local v = APTXConfig.get(key)
    APTXConfig.set(key, (type(v) == "number" and v or 0) + (n or 1))
end

function APTXConfig.isRemote()
    return useRemote()
end

local function bindConfig(comp, kind, configKey)
    if not configKey or configKey == "" then
        return
    end
    local saved = APTXConfig.get(configKey)
    if saved == nil then
        return
    end

    if kind == "toggle" and comp.Edit then
        comp:Edit({value = saved})
    elseif kind == "slider" and comp.SetValue then
        comp:SetValue(saved)
    elseif kind == "input" and comp.SetValue then
        comp:SetValue(saved)
    elseif kind == "menu" and comp.SetValue then
        comp:SetValue(saved, true)
    end
end

return {
    APTXConfig = APTXConfig,
    bindConfig = bindConfig,
}
end

-- module: core.utils (lib/core/utils.lua)
__APTXModuleFactories["core.utils"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return
    end
    local args = table.pack(...)
    task.spawn(function()
        local ok, err = pcall(fn, table.unpack(args, 1, args.n))
        if not ok then
            errLog("callback", err)
        end
    end)
end

local function parseOpts(callback)
    if type(callback) == "table" then
        return callback.callback, callback
    end
    return callback, {}
end

local function disconnectAllFor(comp)
    if not comp then
        return
    end
    if comp._connections then
        for _, c in ipairs(comp._connections) do
            pcall(function() c:Disconnect() end)
        end
        comp._connections = {}
    end
    if comp._tooltipCons then
        for _, c in ipairs(comp._tooltipCons) do
            pcall(function() c:Disconnect() end)
        end
        comp._tooltipCons = nil
    end
end

local function uniqueKey(text)
    local key = text
    local n = 2
    while APTX._usedKeys[key] do
        key = text .. " (" .. n .. ")"
        n = n + 1
    end
    APTX._usedKeys[key] = true
    return key
end

return {
    clamp = clamp,
    safeCall = safeCall,
    parseOpts = parseOpts,
    disconnectAllFor = disconnectAllFor,
    uniqueKey = uniqueKey,
}
end

-- module: ui.primitives (lib/ui/primitives.lua)
__APTXModuleFactories["ui.primitives"] = function()
local require = __APTXRequire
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
end

-- module: ui.responsive (lib/ui/responsive.lua)
__APTXModuleFactories["ui.responsive"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Theme = require("core.theme")
local Services = require("core.services")
local Constants = require("core.constants")
local Utils = require("core.utils")

local GuiService = Services.GuiService
local clamp = Utils.clamp
local REF_W = Constants.REF_W
local REF_H = Constants.REF_H

local function topInset()
    local ok, v = pcall(function()
        return GuiService:GetGuiInset()
    end)
    return (ok and v) and v.Y or 0
end

local function initResponsive()
    if not APTX.GUI then
        return
    end

    local existing = APTX.GUI:FindFirstChildOfClass("UIScale")
    if existing then
        existing:Destroy()
    end

    local uiScale = Instance.new("UIScale")
    uiScale.Name = "APTXScale"
    uiScale.Parent = APTX.GUI

    local function updateScale()
        if not APTX.GUI then
            return
        end
        local screenSize = APTX.GUI.AbsoluteSize
        local scale

        if screenSize.X < 768 then
            scale = math.min(screenSize.X / 580, screenSize.Y / 400)
            scale = math.max(scale, 0.8)
        else
            scale = math.min(screenSize.X / REF_W, screenSize.Y / REF_H)
        end

        scale = clamp(scale, 0.8, 2.5)
        APTX._scale = scale
        uiScale.Scale = scale

        if APTX.HideButton then
            APTX.HideButton.Position = UDim2.new(0.5, 0, 0, topInset())
        end
    end

    table.insert(APTX._connections, APTX.GUI:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))
    updateScale()
end

return {
    topInset = topInset,
    initResponsive = initResponsive,
}
end

-- module: ui.search (lib/ui/search.lua)
__APTXModuleFactories["ui.search"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")

local tw = Primitives.tw
local newB = Primitives.newB
local newC = Primitives.newC
local newI = Primitives.newI
local newL = Primitives.newL
local setIconColor = Primitives.setIconColor
local TI_MED = Constants.TI_MED
local TI_FAST = Constants.TI_FAST
-- Search

local function registerSearch(entry)
    table.insert(APTX._searchRegistry, entry)
end

local function clearSearchResults()
    local S = APTX._search
    if not S then
        return
    end
    for _, child in ipairs(S.scroll:GetChildren()) do
        if child:IsA("GuiObject") and child.Name == "ResultRow" then
            child:Destroy()
        end
    end
end

local function closeSearch()
    local S = APTX._search
    if not S then
        return
    end
    S.open = false
    S.titleContainer.Visible = true
    S.box.Visible = false
    S.frame.Visible = false
    S.box.Text = ""
    clearSearchResults()
end

local function gotoResult(e)
    closeSearch()

    if e.sectionName then
        APTX:SelectSection(e.sectionName)
    end

    if e.group and e.group.Open then
        pcall(function()
            e.group:Open()
        end)
    end

    if e.stroke and e.stroke.Parent then
        tw(e.stroke, {Color = Theme.AccentTint, Transparency = 0}, TI_FAST)
        task.delay(0.9, function()
            if e.stroke and e.stroke.Parent then
                tw(e.stroke, {Color = Theme.Border}, TI_MED)
            end
        end)
    end
end

local function addSearchRow(e)
    local S = APTX._search
    local row = newB({
        Name = "ResultRow",
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = Theme.Card,
        BackgroundTransparency = 0.4,
        Text = "",
        BorderSizePixel = 0,
        AutoButtonColor = false,
    }, S.scroll)
    newC(row, 8)

    if e.icon then
        local i = newI(e.icon, 14, row)
        i.Position = UDim2.new(0, 10, 0.5, -7)
        setIconColor(i, Theme.TextSecondary)
    end

    newL({
        Size = UDim2.new(0, 150, 0, 16),
        Position = UDim2.new(0, e.icon and 30 or 10, 0, 5),
        BackgroundTransparency = 1,
        Text = e.name or "",
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)

    newL({
        Size = UDim2.new(0, 120, 0, 12),
        Position = UDim2.new(1, -130, 0, 7),
        BackgroundTransparency = 1,
        Text = "// " .. (e.sectionName or ""),
        TextColor3 = Theme.BrandLo,
        Font = Enum.Font.Code,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)

    newL({
        Size = UDim2.new(1, -20, 0, 12),
        Position = UDim2.new(0, e.icon and 30 or 10, 0, 22),
        BackgroundTransparency = 1,
        Text = e.desc or "",
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)

    row.MouseEnter:Connect(function()
        row.BackgroundTransparency = 0
    end)
    row.MouseLeave:Connect(function()
        row.BackgroundTransparency = 0.4
    end)
    row.MouseButton1Click:Connect(function()
        gotoResult(e)
    end)
end

local function runSearch(q)
    local S = APTX._search
    if not S then
        return
    end

    clearSearchResults()

    local ql = (q or ""):lower()
    local count = 0

    for _, e in ipairs(APTX._searchRegistry) do
        if count >= 30 then
            break
        end
        local hay = ((e.name or "") .. " " .. (e.desc or "") .. " " .. (e.sectionName or "")):lower()
        if ql == "" or hay:find(ql, 1, true) then
            pcall(addSearchRow, e)
            count = count + 1
        end
    end

    S.frame.Size = UDim2.new(1, -8, 0, math.min(count * 42 + 8, 260))
    S.frame.Visible = S.open and count > 0
end

local function openSearch()
    local S = APTX._search
    if not S then
        return
    end
    S.open = true
    S.titleContainer.Visible = false
    S.box.Visible = true
    S.box.Text = ""
    runSearch("")
    task.defer(function()
        if S.box and S.box.Parent then
            S.box:CaptureFocus()
        end
    end)
end

return {
    registerSearch = registerSearch,
    clearSearchResults = clearSearchResults,
    closeSearch = closeSearch,
    gotoResult = gotoResult,
    addSearchRow = addSearchRow,
    runSearch = runSearch,
    openSearch = openSearch,
}
end

-- module: ui.window (lib/ui/window.lua)
__APTXModuleFactories["ui.window"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Services = require("core.services")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Responsive = require("ui.responsive")
local Search = require("ui.search")
local Players = Services.Players
local UserInputService = Services.UserInputService
local disconnectAllFor = Primitives.disconnectAllFor
local makeDraggable = Primitives.makeDraggable
local newF = Primitives.newF
local newC = Primitives.newC
local newS = Primitives.newS
local initResponsive = Responsive.initResponsive
local closeSearch = Search.closeSearch
local TOP_BAR_H = Constants.TOP_BAR_H

function APTX:CreateGUI()
    local success, err = pcall(function()
        disconnectAllFor({_connections = APTX._connections})
        APTX._connections = {}

        local player = Players.LocalPlayer
        if not player then
            Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
            player = Players.LocalPlayer
        end

        local playerGui = player:WaitForChild("PlayerGui")
        if playerGui:FindFirstChild("APTXGui") then
            playerGui.APTXGui:Destroy()
        end

        APTX.GUI = Instance.new("ScreenGui")
        APTX.GUI.Name = "APTXGui"
        APTX.GUI.IgnoreGuiInset = true
        APTX.GUI.ResetOnSpawn = false
        APTX.GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        APTX.GUI.Parent = playerGui

        initResponsive()

        local isMobile = APTX.GUI.AbsoluteSize.X < 768
        local mfW = isMobile and math.min(580, APTX.GUI.AbsoluteSize.X - 16) or 580
        local mfH = isMobile and math.min(400, APTX.GUI.AbsoluteSize.Y - 16) or 400

        APTX.MainFrame = newF({
            Name = "MainFrame",
            Size = UDim2.new(0, mfW, 0, mfH),
            Position = UDim2.new(0.5, -mfW / 2, 0.5, -mfH / 2),
            BackgroundColor3 = Theme.Background,
            BorderSizePixel = 0,
        }, APTX.GUI)
        newC(APTX.MainFrame, 12)
        newS(APTX.MainFrame, Theme.Border, 1)

        local glow = newF({
            Name = "AmbientGlow",
            Size = UDim2.new(1, 0, 0, 220),
            BackgroundColor3 = Theme.Glow,
            BorderSizePixel = 0,
        }, APTX.MainFrame)

        local glowGrad = Instance.new("UIGradient")
        glowGrad.Rotation = 90
        glowGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.90),
            NumberSequenceKeypoint.new(0.55, 0.985),
            NumberSequenceKeypoint.new(1, 1),
        })
        glowGrad.Parent = glow

        APTX:CreateTopBar()

        local container = newF({
            Name = "Container",
            Size = UDim2.new(1, 0, 1, -TOP_BAR_H),
            Position = UDim2.new(0, 0, 0, TOP_BAR_H),
            BackgroundTransparency = 1,
        }, APTX.MainFrame)

        APTX:CreateSidebar(container)
        APTX:CreateContentArea(container)

        if APTX.Draggable then
            local dragConns = makeDraggable(APTX.TopBar, APTX.MainFrame)
            for _, conn in ipairs(dragConns) do
                table.insert(APTX._connections, conn)
            end
        end

        table.insert(APTX._connections, UserInputService.InputBegan:Connect(function(input, processed)
            if not processed and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
                if APTX._search and APTX._search.open then
                    closeSearch()
                end
            end
        end))
    end)

    if not success then
        errLog("CreateGUI", err)
    end
end

return {}
end

-- module: ui.top_bar (lib/ui/top_bar.lua)
__APTXModuleFactories["ui.top_bar"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Search = require("ui.search")
local tw = Primitives.tw
local newF = Primitives.newF
local newC = Primitives.newC
local newS = Primitives.newS
local newB = Primitives.newB
local newI = Primitives.newI
local newL = Primitives.newL
local setIconColor = Primitives.setIconColor
local openSearch = Search.openSearch
local closeSearch = Search.closeSearch
local runSearch = Search.runSearch
local TOP_BAR_H = Constants.TOP_BAR_H
local PAD_SM = Constants.PAD_SM
local CORNER_R = Constants.CORNER_R
local BTN_H = Constants.BTN_H
local TI_HOVER = Constants.TI_HOVER

function APTX:CreateTopBar()
    local success, err = pcall(function()
        local topBar = newF({
            Name = "TopBar",
            Size = UDim2.new(1, 0, 0, TOP_BAR_H),
            BackgroundColor3 = Theme.TopBar,
            BorderSizePixel = 0,
            ZIndex = 12,
        }, APTX.MainFrame)
        newC(topBar, CORNER_R)

        newF({
            Size = UDim2.new(1, 0, 0, PAD_SM),
            Position = UDim2.new(0, 0, 1, -PAD_SM),
            BackgroundColor3 = Theme.TopBar,
            BorderSizePixel = 0,
        }, topBar)
        newS(topBar, Theme.Border, 1)

        local titleContainer = newF({
            Size = UDim2.new(0, 240, 1, 0),
            Position = UDim2.new(0, PAD_SM, 0, 0),
            BackgroundTransparency = 1,
        }, topBar)

        newL({
            Size = UDim2.new(1, 0, 0, 20),
            Position = UDim2.new(0, 0, 0, 4),
            BackgroundTransparency = 1,
            Text = APTX.Title,
            TextColor3 = Theme.BrandHi,
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, titleContainer)

        newL({
            Size = UDim2.new(1, 0, 0, 14),
            Position = UDim2.new(0, 0, 0, 24),
            BackgroundTransparency = 1,
            Text = "// APTX UI",
            TextColor3 = Theme.BrandLo,
            Font = Enum.Font.Code,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, titleContainer)

        local btnFrame = newF({
            Name = "WindowControls",
            Size = UDim2.new(0, 96, 0, BTN_H),
            Position = UDim2.new(1, -108, 0.5, -BTN_H / 2),
            BackgroundTransparency = 1,
        }, topBar)

        local bl = Instance.new("UIListLayout")
        bl.FillDirection = Enum.FillDirection.Horizontal
        bl.HorizontalAlignment = Enum.HorizontalAlignment.Right
        bl.VerticalAlignment = Enum.VerticalAlignment.Center
        bl.Padding = UDim.new(0, 4)
        bl.Parent = btnFrame

        local CTRL_BG = Color3.fromRGB(28, 28, 33)
        local CTRL_REST = Color3.fromRGB(124, 124, 134)

        local searchBtn = newB({
            Size = UDim2.new(0, BTN_H, 0, BTN_H),
            BackgroundColor3 = CTRL_BG,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = 1,
        }, btnFrame)
        newC(searchBtn, 14)

        local sHolder = newF({
            Size = UDim2.new(0, 14, 0, 14),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            BackgroundTransparency = 1,
        }, searchBtn)

        local sCircle = newF({
            Size = UDim2.new(0, 9, 0, 9),
            Position = UDim2.new(0, 1, 0, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, sHolder)
        newC(sCircle, 5)
        local sStroke = newS(sCircle, CTRL_REST, 1.5)

        local sHandle = newF({
            Size = UDim2.new(0, 5, 0, 1.5),
            Position = UDim2.new(0, 9, 0, 10),
            Rotation = 45,
            BackgroundColor3 = CTRL_REST,
            BorderSizePixel = 0,
        }, sHolder)

        searchBtn.MouseEnter:Connect(function()
            tw(searchBtn, {BackgroundColor3 = Theme.AccentTint}, TI_HOVER)
            sStroke.Color = Color3.new(1, 1, 1)
            sHandle.BackgroundColor3 = Color3.new(1, 1, 1)
        end)
        searchBtn.MouseLeave:Connect(function()
            tw(searchBtn, {BackgroundColor3 = CTRL_BG}, TI_HOVER)
            sStroke.Color = CTRL_REST
            sHandle.BackgroundColor3 = CTRL_REST
        end)

        local maxBtn = newB({
            Size = UDim2.new(0, BTN_H, 0, BTN_H),
            BackgroundColor3 = CTRL_BG,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = 2,
        }, btnFrame)
        newC(maxBtn, 14)

        local maxIcon = newI("maximize", 14, maxBtn)
        maxIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        maxIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        setIconColor(maxIcon, CTRL_REST)

        local isMaximized = false
        local origSize = APTX.MainFrame.Size
        local origPos = APTX.MainFrame.Position

        maxBtn.MouseEnter:Connect(function()
            tw(maxBtn, {BackgroundColor3 = Theme.Success}, TI_HOVER)
            setIconColor(maxIcon, Color3.new(1, 1, 1))
        end)
        maxBtn.MouseLeave:Connect(function()
            tw(maxBtn, {BackgroundColor3 = CTRL_BG}, TI_HOVER)
            setIconColor(maxIcon, CTRL_REST)
        end)

        maxBtn.MouseButton1Click:Connect(function()
            isMaximized = not isMaximized
            if isMaximized then
                origSize = APTX.MainFrame.Size
                origPos = APTX.MainFrame.Position
                APTX.MainFrame.Size = UDim2.new(0.9, 0, 0.9, 0)
                APTX.MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
                APTX.MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
            else
                APTX.MainFrame.Size = origSize
                APTX.MainFrame.Position = origPos
                APTX.MainFrame.AnchorPoint = Vector2.new(0, 0)
            end
        end)

        local closeBtn = newB({
            Size = UDim2.new(0, BTN_H, 0, BTN_H),
            BackgroundColor3 = CTRL_BG,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = 3,
        }, btnFrame)
        newC(closeBtn, 14)

        local closeIcon = newI("x", 14, closeBtn)
        closeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        closeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        setIconColor(closeIcon, CTRL_REST)

        closeBtn.MouseEnter:Connect(function()
            tw(closeBtn, {BackgroundColor3 = Theme.Error}, TI_HOVER)
            setIconColor(closeIcon, Color3.new(1, 1, 1))
        end)
        closeBtn.MouseLeave:Connect(function()
            tw(closeBtn, {BackgroundColor3 = CTRL_BG}, TI_HOVER)
            setIconColor(closeIcon, CTRL_REST)
        end)

        closeBtn.MouseButton1Click:Connect(function()
            APTX:Hide()
        end)

        searchBtn.MouseButton1Click:Connect(function()
            if APTX._search and APTX._search.open then
                closeSearch()
            else
                openSearch()
            end
        end)

        local searchBox = Instance.new("TextBox")
        searchBox.Name = "SearchBox"
        searchBox.Size = UDim2.new(1, -120, 0, 28)
        searchBox.Position = UDim2.new(0, PAD_SM, 0, 8)
        searchBox.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
        searchBox.BorderSizePixel = 0
        searchBox.PlaceholderText = "Search components..."
        searchBox.PlaceholderColor3 = Theme.TextDisabled
        searchBox.Text = ""
        searchBox.TextColor3 = Theme.TextPrimary
        searchBox.Font = Enum.Font.Gotham
        searchBox.TextSize = 12
        searchBox.TextXAlignment = Enum.TextXAlignment.Left
        searchBox.ClearTextOnFocus = false
        searchBox.Visible = false
        searchBox.ZIndex = 14
        searchBox.Parent = topBar
        newC(searchBox, 6)
        newS(searchBox, Theme.Border, 1)

        local boxPad = Instance.new("UIPadding")
        boxPad.PaddingLeft = UDim.new(0, 8)
        boxPad.Parent = searchBox

        local resultsFrame = newF({
            Name = "SearchResults",
            Size = UDim2.new(1, -8, 0, 0),
            Position = UDim2.new(0, 4, 0, TOP_BAR_H + 2),
            BackgroundColor3 = Theme.Surface,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = false,
            ZIndex = 40,
        }, APTX.MainFrame)
        newC(resultsFrame, 10)
        newS(resultsFrame, Theme.Border, 1)

        local resultsScroll = Instance.new("ScrollingFrame")
        resultsScroll.Size = UDim2.new(1, 0, 1, 0)
        resultsScroll.BackgroundTransparency = 1
        resultsScroll.BorderSizePixel = 0
        resultsScroll.ScrollBarThickness = 3
        resultsScroll.ScrollBarImageColor3 = Theme.BorderHover
        resultsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        resultsScroll.ZIndex = 41
        resultsScroll.Parent = resultsFrame

        local resultsLayout = Instance.new("UIListLayout")
        resultsLayout.SortOrder = Enum.SortOrder.LayoutOrder
        resultsLayout.Padding = UDim.new(0, 2)
        resultsLayout.Parent = resultsScroll

        local resultsPad = Instance.new("UIPadding")
        resultsPad.PaddingTop = UDim.new(0, 4)
        resultsPad.PaddingBottom = UDim.new(0, 4)
        resultsPad.PaddingLeft = UDim.new(0, 4)
        resultsPad.PaddingRight = UDim.new(0, 4)
        resultsPad.Parent = resultsScroll

        APTX._search = {
            open = false,
            box = searchBox,
            frame = resultsFrame,
            scroll = resultsScroll,
            titleContainer = titleContainer,
        }

        searchBox:GetPropertyChangedSignal("Text"):Connect(function()
            pcall(runSearch, searchBox.Text)
        end)

        APTX.TopBar = topBar
    end)

    if not success then
        errLog("CreateTopBar", err)
    end
end

return {}
end

-- module: ui.sidebar (lib/ui/sidebar.lua)
__APTXModuleFactories["ui.sidebar"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local newF = Primitives.newF
local newC = Primitives.newC
local SIDEBAR_W = Constants.SIDEBAR_W
local CORNER_R = Constants.CORNER_R

function APTX:CreateSidebar(parent)
    local success, err = pcall(function()
        local sidebar = newF({
            Name = "Sidebar",
            Size = UDim2.new(0, SIDEBAR_W, 1, 0),
            BackgroundColor3 = Theme.Sidebar,
            BorderSizePixel = 0,
        }, parent)
        newC(sidebar, CORNER_R)

        newF({
            Size = UDim2.new(0, 1, 1, 0),
            Position = UDim2.new(1, -1, 0, 0),
            BackgroundColor3 = Theme.Border,
            BorderSizePixel = 0,
        }, sidebar)

        local sectionList = newF({
            Name = "SectionList",
            Size = UDim2.new(1, -8, 1, -8),
            Position = UDim2.new(0, 4, 0, 4),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, sidebar)

        local scrolling = Instance.new("ScrollingFrame")
        scrolling.Size = UDim2.new(1, 0, 1, 0)
        scrolling.BackgroundTransparency = 1
        scrolling.BorderSizePixel = 0
        scrolling.ScrollBarThickness = 3
        scrolling.ScrollBarImageColor3 = Theme.BrandLo
        scrolling.ScrollBarImageTransparency = 0.5
        scrolling.ScrollingEnabled = true
        scrolling.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scrolling.Parent = sectionList

        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 2)
        layout.Parent = scrolling

        APTX.SectionList = scrolling
    end)

    if not success then
        errLog("CreateSidebar", err)
    end
end

return {}
end

-- module: ui.content_area (lib/ui/content_area.lua)
__APTXModuleFactories["ui.content_area"] = function()
local require = __APTXRequire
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
end

-- module: ui.hide_button (lib/ui/hide_button.lua)
__APTXModuleFactories["ui.hide_button"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Responsive = require("ui.responsive")
local newB = Primitives.newB
local newI = Primitives.newI
local setIconColor = Primitives.setIconColor
local topInset = Responsive.topInset

function APTX:CreateHideButton()
    local success, err = pcall(function()
        if APTX.HideButton and APTX.HideButton.Parent then
            APTX.HideButton:Destroy()
        end

        local hideBtn = newB({
            Name = "HideButton",
            Size = UDim2.new(0, 44, 0, 44),
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, topInset()),
            ZIndex = 50,
            BackgroundTransparency = 1,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Visible = false,
        }, APTX.GUI)

        local inverseScale = Instance.new("UIScale")
        inverseScale.Name = "InverseScale"
        inverseScale.Parent = hideBtn

        local function updateInverseScale()
            if APTX._scale and APTX._scale ~= 0 then
                inverseScale.Scale = 1 / APTX._scale
            end
            hideBtn.Position = UDim2.new(0.5, 0, 0, topInset())
        end

        table.insert(APTX._connections, APTX.GUI:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateInverseScale))
        updateInverseScale()

        local hideIcon = newI("chevron-down", 26, hideBtn)
        hideIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        hideIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        setIconColor(hideIcon, Color3.fromRGB(210, 210, 216))

        hideBtn.MouseEnter:Connect(function()
            setIconColor(hideIcon, Theme.BrandHi)
        end)
        hideBtn.MouseLeave:Connect(function()
            setIconColor(hideIcon, Color3.fromRGB(210, 210, 216))
        end)
        hideBtn.MouseButton1Click:Connect(function()
            APTX:Show()
        end)

        APTX.HideButton = hideBtn
    end)

    if not success then
        errLog("CreateHideButton", err)
    end
end

return {}
end

-- module: ui.lifecycle (lib/ui/lifecycle.lua)
__APTXModuleFactories["ui.lifecycle"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Constants = require("core.constants")
local Utils = require("core.utils")
local Primitives = require("ui.primitives")
local Responsive = require("ui.responsive")
local Search = require("ui.search")
local disconnectAllFor = Utils.disconnectAllFor
local tw = Primitives.tw
local topInset = Responsive.topInset
local closeSearch = Search.closeSearch
local TI_BOUNCE = Constants.TI_BOUNCE

function APTX:Recording(state)
    APTX._recording = state == true
    pcall(function()
        local btn = APTX.HideButton
        if not btn then
            return
        end
        local t = APTX._recording and 1 or 0
        for _, d in ipairs(btn:GetDescendants()) do
            if d:IsA("ImageLabel") then
                d.ImageTransparency = t
            elseif d:IsA("TextLabel") then
                d.TextTransparency = t
            end
        end
    end)
    return APTX
end

function APTX:SetVisible(state)
    if not APTX.MainFrame then
        return
    end

    state = state == true
    if state == APTX.IsVisible then
        return
    end

    APTX.IsVisible = state

    if state then
        if APTX._search and APTX._search.open then
            closeSearch()
        end
        if APTX.HideButton then
            APTX.HideButton.Visible = false
        end
        local restorePos = APTX._lastVisiblePos or UDim2.new(0.5, -(APTX.MainFrame.Size.X.Offset / 2), 0.5, -(APTX.MainFrame.Size.Y.Offset / 2))
        tw(APTX.MainFrame, {Position = restorePos}, TI_BOUNCE)
    else
        if APTX._search and APTX._search.open then
            closeSearch()
        end
        APTX._lastVisiblePos = APTX.MainFrame.Position
        tw(APTX.MainFrame, {
            Position = UDim2.new(0.5, -(APTX.MainFrame.Size.X.Offset / 2), 1.5, 0),
        }, TI_BOUNCE)

        task.delay(TI_BOUNCE.Time, function()
            if not APTX.IsVisible then
                if not APTX.HideButton or not APTX.HideButton.Parent then
                    APTX:CreateHideButton()
                end
                if APTX.HideButton then
                    APTX.HideButton.Position = UDim2.new(0.5, 0, 0, topInset())
                    APTX.HideButton.Visible = true
                end
            end
        end)
    end
end

function APTX:Show()
    APTX:SetVisible(true)
end

function APTX:Hide()
    APTX:SetVisible(false)
end

function APTX:Close()
    APTX:SetVisible(false)
end

function APTX:ToggleVisibility()
    APTX:SetVisible(not APTX.IsVisible)
end

function APTX:Destroy()
    local success, err = pcall(function()
        for _, group in pairs(APTX._containers) do
            if group._compRef then
                disconnectAllFor(group._compRef)
            end
        end
        APTX._containers = {}

        for _, section in ipairs(APTX.Sections) do
            if section._compRef then
                disconnectAllFor(section._compRef)
            end
        end

        disconnectAllFor({_connections = APTX._connections})
        APTX._connections = {}

        for _, ff in ipairs(APTX._floatingFrames) do
            pcall(function()
                ff:Destroy()
            end)
        end
        APTX._floatingFrames = {}

        for i = #APTX._notifStack, 1, -1 do
            local n = APTX._notifStack[i]
            if n and n._gui and n._gui.Parent then
                n._gui:Destroy()
            end
        end
        APTX._notifStack = {}

        APTX.Sections = {}
        APTX.CurrentSection = nil
        APTX._searchRegistry = {}
        APTX._search = nil
        APTX._usedKeys = {}

        if APTX.GUI then
            APTX.GUI:Destroy()
            APTX.GUI = nil
        end
    end)

    if not success then
        errLog("Destroy", err)
    end
end

return {}
end

-- module: components.base (lib/components/base.lua)
__APTXModuleFactories["components.base"] = function()
local require = __APTXRequire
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
end

-- module: components.section (lib/components/section.lua)
__APTXModuleFactories["components.section"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local CompRegistry = require("core.state").CompRegistry
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Resources = require("core.resources")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Utils = require("core.utils")
local Base = require("components.base")
local Icons = Resources.Icons
local tw = Primitives.tw
local newF = Primitives.newF
local newB = Primitives.newB
local newC = Primitives.newC
local newI = Primitives.newI
local newL = Primitives.newL
local setIconColor = Primitives.setIconColor
local uniqueKey = Utils.uniqueKey
local disconnectAllFor = Utils.disconnectAllFor
local makeNilProxy = Primitives.makeNilProxy
local animEntry = Base.animEntry
local createSectionContainer = Base.createSectionContainer
local TI_HOVER = Constants.TI_HOVER
local TI_MED = Constants.TI_MED

function APTX:Section(text, icon, default)
    local ok, result = pcall(function()
        local key = uniqueKey(text)

        local section = {
            Name = key,
            DisplayName = text,
            Icon = icon,
            IsSubSection = false,
            SubSections = {},
            _subCount = 0,
        }

        APTX._sectionOrder = APTX._sectionOrder + 1
        section.Button = newB({
            Name = key,
            Size = UDim2.new(1, -4, 0, 38),
            BackgroundTransparency = 1,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = APTX._sectionOrder * 1000,
        }, APTX.SectionList)
        newC(section.Button, 8)

        newF({
            Name = "AccentBar",
            Size = UDim2.new(0, 3, 1, 0),
            BackgroundColor3 = Theme.AccentTint,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, section.Button)

        local row = newF({
            Size = UDim2.new(1, -8, 1, 0),
            Position = UDim2.new(0, 8, 0, 0),
            BackgroundTransparency = 1,
        }, section.Button)

        local iconLabel
        if icon then
            iconLabel = newI(icon, 16, row)
            iconLabel.Position = UDim2.new(0, 0, 0.5, -8)
            setIconColor(iconLabel, Theme.TextSecondary)
        end

        newL({
            Name = "Label",
            Size = UDim2.new(1, icon and -24 or 0, 1, 0),
            Position = UDim2.new(0, icon and 24 or 0, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        section.Container, section._compRef = createSectionContainer(key)
        local comp = section._compRef

        table.insert(comp._connections, section.Button.MouseButton1Click:Connect(function()
            APTX:SelectSection(key)
        end))

        table.insert(comp._connections, section.Button.MouseEnter:Connect(function()
            if APTX.CurrentSection ~= key then
                tw(section.Button, {BackgroundColor3 = Theme.CardHover, BackgroundTransparency = 0.7}, TI_HOVER)
                local lbl = section.Button:FindFirstChild("Label", true)
                if lbl then
                    lbl.TextColor3 = Theme.TextPrimary
                end
                if iconLabel then
                    setIconColor(iconLabel, Theme.TextPrimary)
                end
            end
        end))

        table.insert(comp._connections, section.Button.MouseLeave:Connect(function()
            if APTX.CurrentSection ~= key then
                tw(section.Button, {BackgroundTransparency = 1}, TI_HOVER)
                local lbl = section.Button:FindFirstChild("Label", true)
                if lbl then
                    lbl.TextColor3 = Theme.TextSecondary
                end
                if iconLabel then
                    setIconColor(iconLabel, Theme.TextSecondary)
                end
            end
        end))

        table.insert(APTX.Sections, section)

        function comp:Remove()
            pcall(function()
                for i = #APTX.Sections, 1, -1 do
                    local s = APTX.Sections[i]
                    if s.IsSubSection and s.ParentKey == key and s._compRef then
                        pcall(function() s._compRef:Remove() end)
                    end
                end

                disconnectAllFor(comp)

                if section.Button then
                    section.Button:Destroy()
                end
                if section.Container then
                    section.Container:Destroy()
                end

                for i = #APTX.Sections, 1, -1 do
                    if APTX.Sections[i] == section then
                        table.remove(APTX.Sections, i)
                        break
                    end
                end

                APTX._usedKeys[key] = nil

                if APTX.CurrentSection == key then
                    APTX.CurrentSection = nil
                end
            end)
        end

        function comp:Clear()
            pcall(function()
                local toRemove = {}
                for _, child in ipairs(section.Container:GetChildren()) do
                    if not child:IsA("UIListLayout")
                        and not child:IsA("UIPadding")
                        and child.Name ~= "_EmptyPlaceholder" then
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

        if default == true or #APTX.Sections == 1 then
            APTX:SelectSection(key)
        end

        return comp
    end)

    if not ok then
        errLog("Section:" .. tostring(text), result)
        return makeNilProxy("Section")
    end

    return result
end

function APTX:SubSection(parentName, text, icon, default)
    local ok, result = pcall(function()
        local parent = APTX:GetSection(parentName)
        if not parent or parent.IsSubSection then
            error("Parent section not found: " .. tostring(parentName))
        end

        local key = uniqueKey(text)

        local section = {
            Name = key,
            DisplayName = text,
            Icon = icon,
            IsSubSection = true,
            ParentKey = parent.Name,
            ParentDisplayName = parent.DisplayName,
        }

        parent._subCount = parent._subCount + 1
        section.Button = newB({
            Name = key,
            Size = UDim2.new(1, -4, 0, 32),
            BackgroundTransparency = 1,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Visible = false,
            LayoutOrder = parent.Button.LayoutOrder + parent._subCount,
        }, APTX.SectionList)
        newC(section.Button, 8)

        newF({
            Name = "AccentBar",
            Size = UDim2.new(0, 3, 1, 0),
            Position = UDim2.new(0, 10, 0, 0),
            BackgroundColor3 = Theme.AccentTint,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, section.Button)

        local row = newF({
            Size = UDim2.new(1, -18, 1, 0),
            Position = UDim2.new(0, 18, 0, 0),
            BackgroundTransparency = 1,
        }, section.Button)

        local iconLabel
        if icon then
            iconLabel = newI(icon, 14, row)
            iconLabel.Position = UDim2.new(0, 0, 0.5, -7)
            setIconColor(iconLabel, Theme.TextSecondary)
        end

        newL({
            Name = "Label",
            Size = UDim2.new(1, icon and -22 or 0, 1, 0),
            Position = UDim2.new(0, icon and 22 or 0, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        section.Container, section._compRef = createSectionContainer(key)
        local comp = section._compRef

        table.insert(comp._connections, section.Button.MouseButton1Click:Connect(function()
            APTX:SelectSection(key)
        end))

        parent.SubSections = parent.SubSections or {}
        table.insert(parent.SubSections, section)
        table.insert(APTX.Sections, section)

        function comp:Remove()
            pcall(function()
                disconnectAllFor(comp)

                if section.Button then
                    section.Button:Destroy()
                end
                if section.Container then
                    section.Container:Destroy()
                end

                for i = #APTX.Sections, 1, -1 do
                    if APTX.Sections[i] == section then
                        table.remove(APTX.Sections, i)
                        break
                    end
                end

                parent._subCount = math.max(0, parent._subCount - 1)
                APTX._usedKeys[key] = nil

                if APTX.CurrentSection == key then
                    APTX:SelectSection(parent.Name)
                end
            end)
        end

        if default == true then
            APTX:SelectSection(key)
        end

        return comp
    end)

    if not ok then
        errLog("SubSection:" .. tostring(text), result)
        return makeNilProxy("SubSection")
    end

    return result
end

function APTX:GetSection(name)
    if type(name) == "table" and name.Container then
        return name
    end

    for _, section in ipairs(APTX.Sections) do
        if section.Name == name then
            return section
        end
    end

    for _, section in ipairs(APTX.Sections) do
        if section.DisplayName == name then
            return section
        end
    end

    return APTX._containers[name]
end

function APTX:SelectSection(name)
    pcall(function()
        local target = APTX:GetSection(name)
        if not target or not target.Container then
            return
        end

        local activeParentKey = target.IsSubSection and target.ParentKey or target.Name

        for _, section in ipairs(APTX.Sections) do
            if section.IsSubSection then
                section.Button.Visible = (section.ParentKey == activeParentKey)
            end

            if section.Name == target.Name then
                section.Container.Visible = true
                section.Container.CanvasPosition = Vector2.new(0, 0)
                if not section._entered then
                    section._entered = true
                    animEntry(section.Container)
                end
            else
                section.Container.Visible = false
            end
        end

        for _, section in ipairs(APTX.Sections) do
            local isActive = section.IsSubSection and (section.Name == target.Name) or (section.Name == activeParentKey)

            local bar = section.Button:FindFirstChild("AccentBar")
            local lbl = section.Button:FindFirstChild("Label", true)
            local iconImg = section.Button:FindFirstChild("Icon", true)

            if isActive then
                section.Button.BackgroundColor3 = Theme.SidebarActive
                section.Button.BackgroundTransparency = 0
                if bar then
                    tw(bar, {BackgroundTransparency = 0}, TI_MED)
                end
                if lbl then
                    lbl.TextColor3 = Theme.BrandHi
                end
                if iconImg then
                    setIconColor(iconImg, Theme.BrandMid)
                end
            else
                section.Button.BackgroundTransparency = 1
                if bar then
                    tw(bar, {BackgroundTransparency = 1}, TI_MED)
                end
                if lbl then
                    lbl.TextColor3 = Theme.TextSecondary
                end
                if iconImg then
                    setIconColor(iconImg, Theme.TextSecondary)
                end
            end
        end

        if APTX.HeaderTitle then
            APTX.HeaderTitle.Text = target.DisplayName or target.Name
        end

        if APTX.HeaderCaption then
            APTX.HeaderCaption.Text = target.IsSubSection
                and ("// " .. string.upper(target.ParentDisplayName or target.ParentKey) .. " / " .. string.upper(target.DisplayName or target.Name))
                or ("// " .. string.upper(target.DisplayName or target.Name))
        end

        if APTX.HeaderIcon then
            local asset = target.Icon and Icons[target.Icon]
            if type(asset) == "string" and asset ~= "" then
                APTX.HeaderIcon.Visible = true
                if APTX.HeaderIcon:IsA("ImageLabel") then
                    APTX.HeaderIcon.Image = asset
                end
                setIconColor(APTX.HeaderIcon, Theme.BrandMid)
            else
                APTX.HeaderIcon.Visible = false
            end
        end

        if APTX.SectionList and target.Button then
            local btnAbsY = target.Button.AbsolutePosition.Y
            local scrollAbsY = APTX.SectionList.AbsolutePosition.Y
            local scrollH = APTX.SectionList.AbsoluteSize.Y
            local btnH = target.Button.AbsoluteSize.Y

            if btnAbsY < scrollAbsY or btnAbsY + btnH > scrollAbsY + scrollH then
                local btnContentY = (btnAbsY - scrollAbsY) + APTX.SectionList.CanvasPosition.Y
                APTX.SectionList.CanvasPosition = Vector2.new(0, math.max(0, btnContentY - scrollH / 2 + btnH / 2))
            end
        end

        APTX.CurrentSection = target.Name
    end)
end

local function sectionMeta(section)
    local secName = section.IsGroup and (section._parentSectionKey or section.Name) or section.Name
    local grp = section.IsGroup and section or nil
    local inset = section.IsGroup and 32 or 16
    return secName, grp, inset
end

return {
    sectionMeta = sectionMeta,
}
end

-- module: components.button (lib/components/button.lua)
__APTXModuleFactories["components.button"] = function()
local require = __APTXRequire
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
end

-- module: components.toggle (lib/components/toggle.lua)
__APTXModuleFactories["components.toggle"] = function()
local require = __APTXRequire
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
end

-- module: components.slider (lib/components/slider.lua)
__APTXModuleFactories["components.slider"] = function()
local require = __APTXRequire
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
end

-- module: components.menu (lib/components/menu.lua)
__APTXModuleFactories["components.menu"] = function()
local require = __APTXRequire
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
end

-- module: components.input (lib/components/input.lua)
__APTXModuleFactories["components.input"] = function()
local require = __APTXRequire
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
end

-- module: components.label (lib/components/label.lua)
__APTXModuleFactories["components.label"] = function()
local require = __APTXRequire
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
end

-- module: components.collapsible (lib/components/collapsible.lua)
__APTXModuleFactories["components.collapsible"] = function()
local require = __APTXRequire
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
end

-- module: ui.notifications (lib/ui/notifications.lua)
__APTXModuleFactories["ui.notifications"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Services = require("core.services")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Utils = require("core.utils")
local Players = Services.Players
local tw = Primitives.tw
local newF = Primitives.newF
local newC = Primitives.newC
local newS = Primitives.newS
local newL = Primitives.newL
local newB = Primitives.newB
local safeCall = Utils.safeCall
local CORNER_R = Constants.CORNER_R
local TI_MED = Constants.TI_MED
local TI_BOUNCE = Constants.TI_BOUNCE
-- Notifications
local notifCounter = 0

local function removeFromNotifStack(n)
    for i = #APTX._notifStack, 1, -1 do
        if APTX._notifStack[i] == n then
            table.remove(APTX._notifStack, i)
            break
        end
    end
end

local function repositionStack()
    pcall(function()
        local offset = 12
        for i = #APTX._notifStack, 1, -1 do
            local n = APTX._notifStack[i]
            if n and n._alive and n._card and n._card.Parent then
                tw(n._card, {
                    Position = UDim2.new(1, -(n._w + 12), 1, -(offset + n._h)),
                }, TI_BOUNCE)
                offset = offset + n._h + 8
            end
        end
    end)
end

function APTX:Notify(params)
    local ok, notif = pcall(function()
        if type(params) == "string" then
            params = {title = "Notice", content = params}
        end

        assert(type(params) == "table", "params must be table")

        local title = params.title or "Notice"
        local content = params.content or ""
        local duration = params.duration or 4
        local notifType = params.type or "neutral"
        local buttons = params.buttons

        local accentMap = {
            info = Theme.AccentTint,
            success = Theme.Success,
            error = Theme.Error,
            warning = Theme.Warning,
            neutral = Theme.Accent,
        }
        local accent = accentMap[notifType] or Theme.Accent

        local hasBtns = type(buttons) == "table" and #buttons > 0
        local w = 300
        local h = hasBtns and 112 or 86

        local player = Players.LocalPlayer
        if not player then
            Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
            player = Players.LocalPlayer
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "APTXNotifGui"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 900
        gui.Parent = player:WaitForChild("PlayerGui")

        notifCounter = notifCounter + 1

        local card = newF({
            Name = "NotifCard_" .. notifCounter,
            Size = UDim2.new(0, w, 0, h),
            Position = UDim2.new(1, w + 20, 1, -100),
            BackgroundColor3 = Color3.fromRGB(12, 12, 15),
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, gui)
        newC(card, CORNER_R)
        newS(card, Theme.Border, 1)

        newF({
            Size = UDim2.new(0, 3, 1, 0),
            BackgroundColor3 = accent,
            BorderSizePixel = 0,
        }, card)

        newL({
            Size = UDim2.new(1, -34, 0, 18),
            Position = UDim2.new(0, 12, 0, 8),
            BackgroundTransparency = 1,
            Text = title,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, card)

        newL({
            Size = UDim2.new(1, -34, 0, hasBtns and 42 or 48),
            Position = UDim2.new(0, 12, 0, 28),
            BackgroundTransparency = 1,
            Text = content,
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
        }, card)

        local closeBtn = newB({
            Size = UDim2.new(0, 20, 0, 20),
            Position = UDim2.new(1, -26, 0, 6),
            BackgroundTransparency = 1,
            Text = "✕",
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            BorderSizePixel = 0,
            AutoButtonColor = false,
        }, card)

        local entry = {
            _card = card,
            _gui = gui,
            _w = w,
            _h = h,
            _alive = true,
            _thread = nil,
        }

        local function close()
            if not entry._alive then
                return
            end
            entry._alive = false
            if entry._thread then
                pcall(task.cancel, entry._thread)
                entry._thread = nil
            end
            removeFromNotifStack(entry)
            repositionStack()
            tw(card, {
                Position = UDim2.new(1, w + 40, 1, card.Position.Y.Offset),
                BackgroundTransparency = 1,
            }, TI_MED)
            task.delay(0.25, function()
                if card and card.Parent then
                    card:Destroy()
                end
            end)
        end

        entry.Close = close

        closeBtn.MouseButton1Click:Connect(close)

        if hasBtns then
            local bf = newF({
                Size = UDim2.new(1, -24, 0, 24),
                Position = UDim2.new(0, 12, 1, -32),
                BackgroundTransparency = 1,
            }, card)

            local bl = Instance.new("UIListLayout")
            bl.FillDirection = Enum.FillDirection.Horizontal
            bl.HorizontalAlignment = Enum.HorizontalAlignment.Right
            bl.VerticalAlignment = Enum.VerticalAlignment.Center
            bl.Padding = UDim.new(0, 6)
            bl.Parent = bf

            for i = 1, math.min(#buttons, 3) do
                local b = buttons[i]
                local btn = newB({
                    Size = UDim2.new(0, 82, 0, 22),
                    BackgroundColor3 = b.color or Color3.fromRGB(45, 45, 52),
                    Text = b.label or ("Button " .. i),
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    TextColor3 = Color3.new(1, 1, 1),
                    BorderSizePixel = 0,
                    AutoButtonColor = false,
                }, bf)
                newC(btn, 6)

                btn.MouseButton1Click:Connect(function()
                    safeCall(b.callback)
                    if b.close ~= false then
                        close()
                    end
                end)
            end
        end

        if duration > 0 then
            local fill = newF({
                Size = UDim2.new(1, 0, 0, 2),
                Position = UDim2.new(0, 0, 1, -2),
                BackgroundColor3 = accent,
                BorderSizePixel = 0,
            }, card)
            tw(fill, {Size = UDim2.new(0, 0, 0, 2)}, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out))
            entry._thread = task.delay(duration, close)
        end

        table.insert(APTX._notifStack, entry)
        repositionStack()
        return entry
    end)

    if not ok then
        errLog("Notify", notif)
        return nil
    end

    return notif
end

return {}
end

-- module: ui.floating_frame (lib/ui/floating_frame.lua)
__APTXModuleFactories["ui.floating_frame"] = function()
local require = __APTXRequire
local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Services = require("core.services")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Utils = require("core.utils")
local Players = Services.Players
local tw = Primitives.tw
local newF = Primitives.newF
local newC = Primitives.newC
local newS = Primitives.newS
local newL = Primitives.newL
local newB = Primitives.newB
local makeDraggable = Primitives.makeDraggable
local TI_MED = Constants.TI_MED

function APTX:FloatingFrame(title, width, height, opts)
    opts = opts or {}

    local ok, ffRef = pcall(function()
        local player = Players.LocalPlayer
        if not player then
            Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
            player = Players.LocalPlayer
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "FFrame_" .. tostring(#APTX._floatingFrames + 1)
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.DisplayOrder = 200 + #APTX._floatingFrames
        gui.Parent = player:WaitForChild("PlayerGui")

        local w = width or 420
        local h = height or 300
        local headerH = 32
        local x = opts.x or (80 + (#APTX._floatingFrames * 30))
        local y = opts.y or (80 + (#APTX._floatingFrames * 30))

        local frame = newF({
            Name = "FloatingFrame",
            Size = UDim2.new(0, w, 0, h),
            Position = UDim2.new(0, x, 0, y),
            BackgroundColor3 = Theme.FloatingBg,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            ZIndex = 10,
        }, gui)
        newC(frame, 10)
        newS(frame, Theme.FloatingBorder, 1)

        local shadow = newF({
            Size = UDim2.new(1, 12, 1, 12),
            Position = UDim2.new(0, -6, 0, -6),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.86,
            BorderSizePixel = 0,
            ZIndex = 1,
        }, gui)
        newC(shadow, 12)

        local header = newF({
            Name = "FFHeader",
            Size = UDim2.new(1, 0, 0, headerH),
            BackgroundColor3 = Color3.fromRGB(14, 14, 18),
            BorderSizePixel = 0,
            ZIndex = 12,
        }, frame)

        local titleLbl = newL({
            Size = UDim2.new(1, -80, 1, 0),
            Position = UDim2.new(0, 10, 0, 0),
            BackgroundTransparency = 1,
            Text = title,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 13,
        }, header)

        local btnFrame = newF({
            Size = UDim2.new(0, 72, 1, 0),
            Position = UDim2.new(1, -76, 0, 0),
            BackgroundTransparency = 1,
            ZIndex = 13,
        }, header)

        local btnLayout = Instance.new("UIListLayout")
        btnLayout.FillDirection = Enum.FillDirection.Horizontal
        btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
        btnLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        btnLayout.Padding = UDim.new(0, 4)
        btnLayout.Parent = btnFrame

        local pinBtn = newB({
            Size = UDim2.new(0, 22, 0, 22),
            BackgroundTransparency = 1,
            Text = "P",
            TextColor3 = Theme.TextSecondary,
            TextSize = 12,
            Font = Enum.Font.GothamBold,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 14,
        }, btnFrame)

        local closeBtn = newB({
            Size = UDim2.new(0, 22, 0, 22),
            BackgroundTransparency = 1,
            Text = "✕",
            TextColor3 = Theme.TextSecondary,
            TextSize = 14,
            Font = Enum.Font.Gotham,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 14,
        }, btnFrame)

        local content = newF({
            Name = "FFContent",
            Size = UDim2.new(1, -4, 1, -(headerH + 4)),
            Position = UDim2.new(0, 2, 0, headerH + 2),
            BackgroundTransparency = 1,
            ZIndex = 12,
        }, frame)

        local ff = {
            _gui = gui,
            _frame = frame,
            _content = content,
            _cons = {},
            _alive = true,
            _pinned = false,
            _visible = true,
        }

        local cleaned = false
        local function cleanup()
            if cleaned then
                return
            end
            cleaned = true
            for _, c in ipairs(ff._cons) do
                pcall(function() c:Disconnect() end)
            end
            ff._cons = {}
            for i = #APTX._floatingFrames, 1, -1 do
                if APTX._floatingFrames[i] == ff then
                    table.remove(APTX._floatingFrames, i)
                    break
                end
            end
        end

        function ff:Destroy()
            self._alive = false
            cleanup()
            if gui and gui.Parent then
                gui:Destroy()
            end
        end

        function ff:SetTitle(t)
            titleLbl.Text = t or title
        end

        function ff:Show()
            frame.Visible = true
            shadow.Visible = true
            self._visible = true
        end

        function ff:Hide()
            frame.Visible = false
            shadow.Visible = false
            self._visible = false
        end

        function ff:BringToFront()
            gui.DisplayOrder = 300 + #APTX._floatingFrames
        end

        table.insert(ff._cons, frame:GetPropertyChangedSignal("Position"):Connect(function()
            shadow.Position = UDim2.new(0, frame.Position.X.Offset - 6, 0, frame.Position.Y.Offset - 6)
        end))

        local dragConns = makeDraggable(header, frame)
        for _, c in ipairs(dragConns) do
            table.insert(ff._cons, c)
        end

        table.insert(ff._cons, frame.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                ff:BringToFront()
            end
        end))

        pinBtn.MouseButton1Click:Connect(function()
            ff._pinned = not ff._pinned
            pinBtn.TextColor3 = ff._pinned and Theme.AccentTint or Theme.TextSecondary
            if ff._pinned then
                gui.DisplayOrder = 950
            else
                ff:BringToFront()
            end
        end)

        closeBtn.MouseButton1Click:Connect(function()
            if not ff._alive then
                return
            end
            ff._alive = false
            tw(frame, {Size = UDim2.new(0, w, 0, 0), BackgroundTransparency = 1}, TI_MED)
            tw(shadow, {BackgroundTransparency = 1}, TI_MED)
            task.delay(0.25, function()
                cleanup()
                if gui and gui.Parent then
                    gui:Destroy()
                end
            end)
        end)

        local logList = Instance.new("ScrollingFrame")
        logList.Name = "FFLogList"
        logList.Size = UDim2.new(1, -4, 1, -30)
        logList.BackgroundTransparency = 1
        logList.BorderSizePixel = 0
        logList.ScrollBarThickness = 2
        logList.ScrollBarImageColor3 = Theme.BorderHover
        logList.AutomaticCanvasSize = Enum.AutomaticSize.Y
        logList.Parent = content

        local logLayout = Instance.new("UIListLayout")
        logLayout.SortOrder = Enum.SortOrder.LayoutOrder
        logLayout.Padding = UDim.new(0, 1)
        logLayout.Parent = logList

        local bottomBar = newF({
            Size = UDim2.new(1, -4, 0, 26),
            Position = UDim2.new(0, 2, 1, -28),
            BackgroundTransparency = 1,
            ZIndex = 13,
        }, content)

        local statusLabel = newL({
            Size = UDim2.new(0, 120, 1, 0),
            BackgroundTransparency = 1,
            Text = "",
            TextColor3 = Theme.TextDisabled,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 14,
        }, bottomBar)

        local autoScroll = true
        local autoScrollBtn = newB({
            Size = UDim2.new(0, 50, 1, 0),
            Position = UDim2.new(1, -104, 0, 0),
            BackgroundTransparency = 1,
            Text = "AUTO",
            TextColor3 = Theme.AccentTint,
            TextSize = 9,
            Font = Enum.Font.GothamBold,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 14,
        }, bottomBar)

        local clearBtn = newB({
            Size = UDim2.new(0, 50, 1, 0),
            Position = UDim2.new(1, -52, 0, 0),
            BackgroundTransparency = 1,
            Text = "CLEAR",
            TextColor3 = Theme.TextSecondary,
            TextSize = 9,
            Font = Enum.Font.GothamBold,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 14,
        }, bottomBar)

        autoScrollBtn.MouseButton1Click:Connect(function()
            autoScroll = not autoScroll
            autoScrollBtn.TextColor3 = autoScroll and Theme.AccentTint or Theme.TextDisabled
        end)

        clearBtn.MouseButton1Click:Connect(function()
            for _, child in ipairs(logList:GetChildren()) do
                if child:IsA("Frame") then
                    child:Destroy()
                end
            end
        end)

        function ff:AddLog(text, color, icon)
            if not self._alive then
                return
            end

            local line = newF({
                Size = UDim2.new(1, -4, 0, 18),
                BackgroundTransparency = 1,
                ZIndex = 13,
            }, logList)

            if icon then
                newL({
                    Size = UDim2.new(0, 16, 1, 0),
                    Position = UDim2.new(0, 2, 0, 0),
                    BackgroundTransparency = 1,
                    Text = icon,
                    TextColor3 = color or Theme.TextSecondary,
                    TextSize = 10,
                    Font = Enum.Font.Gotham,
                    ZIndex = 14,
                }, line)
            end

            newL({
                Size = UDim2.new(1, icon and -22 or -6, 1, 0),
                Position = UDim2.new(0, icon and 20 or 4, 0, 0),
                BackgroundTransparency = 1,
                Text = tostring(text),
                TextColor3 = color or Theme.LogDefault,
                TextSize = 11,
                Font = Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 14,
            }, line)

            local count = 0
            for _, child in ipairs(logList:GetChildren()) do
                if child:IsA("Frame") then
                    count = count + 1
                end
            end
            if count > 500 then
                for _, child in ipairs(logList:GetChildren()) do
                    if child:IsA("Frame") then
                        child:Destroy()
                        break
                    end
                end
            end

            if autoScroll then
                task.delay(0.02, function()
                    if logList and logList.Parent then
                        logList.CanvasPosition = Vector2.new(0, math.huge)
                    end
                end)
            end
        end

        function ff:SetStatus(text, color)
            statusLabel.Text = text or ""
            statusLabel.TextColor3 = color or Theme.TextDisabled
        end

        function ff:Clear()
            for _, child in ipairs(logList:GetChildren()) do
                if child:IsA("Frame") then
                    child:Destroy()
                end
            end
        end

        table.insert(APTX._floatingFrames, ff)
        return ff
    end)

    if not ok then
        errLog("FloatingFrame", ffRef)
        return nil
    end

    return ffRef
end

return {}
end

-- module: app (lib/app.lua)
__APTXModuleFactories["app"] = function()
local require = __APTXRequire
--[[
APTX LIB v2.5
local APTX = loadstring(game:HttpGet("https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/main.lua"))()
]]

require("core.services")
local Resources = require("core.resources")
local Theme = require("core.theme")
require("core.constants")
local APTX = require("core.state").APTX
local Config = require("core.config")
local Logging = require("core.logging")

local Icons = Resources.Icons
local ConfigMod = Resources.ConfigMod
local APTXConfig = Config.APTXConfig
local log = Logging.log
-- Register the public API on the single shared APTX table.
require("ui.window")
require("ui.top_bar")
require("ui.sidebar")
require("ui.content_area")
require("ui.hide_button")
require("ui.lifecycle")
require("components.section")
require("components.button")
require("components.toggle")
require("components.slider")
require("components.menu")
require("components.input")
require("components.label")
require("components.collapsible")
require("ui.notifications")
require("ui.floating_frame")

function APTX.Setup(a, b, c, d)
    local opts = a
    if type(a) ~= "table" then
        opts = {title = a, draggable = b, devmode = c, persist = d}
    end

    opts = opts or {}

    if APTX.GUI then
        APTX:Destroy()
    end

    APTX.Title = opts.title or "APTX"
    APTX.Draggable = opts.draggable ~= false
    APTX.DevMode = opts.devmode == true

    if type(opts.persist) == "table" then
        APTXConfig.Init(opts.persist)
    elseif opts.persist == true then
        APTXConfig.Init({folder = "APTX", file = "config.json"})
    end

    APTX:CreateGUI()
    APTX:CreateHideButton()
    log("APTX initialized")
    return APTX
end

setmetatable(APTXConfig, {
    __call = function(_, ...)
        local args = table.pack(...)
        if args[1] == APTX then
            return APTX.Setup(args[2], args[3], args[4], args[5])
        end
        return APTX.Setup(args[1], args[2], args[3], args[4])
    end,
})

APTX.Initialize = APTX.Setup
APTX.Theme = Theme
APTX.Icons = Icons
APTX.ConfigModule = ConfigMod
APTX.Config = APTXConfig

return APTX
end

return __APTXRequire("app")
