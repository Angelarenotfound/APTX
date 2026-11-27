local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer      = Players.LocalPlayer
local PlayerGui        = LocalPlayer:WaitForChild("PlayerGui")

local BRAND    = "APTX"
local BASE_URL = "https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main"

local function GetScriptURL(ep)
    return BASE_URL:gsub("/+$", "") .. "/" .. ep:gsub("^/+", "")
end

local Games = {
    { Name = "Forsaken",          UniverseId = 6331902150, Endpoint = "scripts/Forsaken.lua", Description = "Backstab Assist, STAMINA MODIFIER, Killers aimbot",                 Version = "1.0.0", Enabled = true },
    { Name = "Basically FNF",     UniverseId = 2443177453, Endpoint = "scripts/B-FNF.lua",    Description = "Auto Play, Anti AFK, 100% Accuracy",                            Version = "1.0.1", Enabled = true },
    { Name = "Outcome Memories",  UniverseId = 5039839070, Endpoint = "scripts/OM.lua",       Description = "Speed Modifier, Fly, Aim Assist, Survivors & Killers advantages", Version = "1.8.5", Enabled = true },
    { Name = "Friday Night Funky",UniverseId = 2404080894, Endpoint = "scripts/FNF.lua",      Description = "Auto Play, Anti AFK, 100% Accuracy",                            Version = "1.0.3", Enabled = true },
}
local function GetGameIcon(uid, size)
    size = size or 256
    return ("rbxthumb://type=GameIcon&id=%d&w=%d&h=%d"):format(uid, size, size)
end

local firstEnabled = nil
local enabledCount = 0
for i, g in ipairs(Games) do
    if g.Enabled then enabledCount += 1; if not firstEnabled then firstEnabled = i end end
end

local T = {
    overlay  = Color3.fromRGB(0, 0, 0),
    main_top = Color3.fromRGB(16, 16, 18),
    main_bot = Color3.fromRGB(9, 9, 10),
    panel    = Color3.fromRGB(15, 15, 16),
    card     = Color3.fromRGB(20, 20, 22),
    btn      = Color3.fromRGB(24, 24, 26),
    btn_hov  = Color3.fromRGB(33, 33, 36),
    sel      = Color3.fromRGB(30, 30, 33),
    t1 = Color3.fromRGB(237, 237, 239),
    t2 = Color3.fromRGB(161, 161, 170),
    t3 = Color3.fromRGB(113, 113, 122),
    hi  = Color3.fromRGB(245, 245, 247),
    mid = Color3.fromRGB(192, 192, 196),
    lo  = Color3.fromRGB(120, 120, 126),
    b_def  = Color3.fromRGB(32, 32, 32),
    b_str  = Color3.fromRGB(56, 56, 56),
    b_glow = Color3.fromRGB(150, 150, 150),
    ok   = Color3.fromRGB(34, 197, 94),
    fail = Color3.fromRGB(239, 68, 68),
    fDisp = Enum.Font.GothamBlack, fHead = Enum.Font.GothamBold,
    fBody = Enum.Font.GothamMedium, fMono = Enum.Font.Code,
}

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local function track(s) return (s:gsub(".", "%1 ")):gsub("%s$", "") end
local function nsk(t, v) return NumberSequenceKeypoint.new(t, v) end
local function trim(s) return (s:match("^%s*(.-)%s*$")) end

local function New(c, p) local o = Instance.new(c) for k, v in pairs(p or {}) do o[k] = v end return o end
local function Corner(r, p) return New("UICorner", { CornerRadius = UDim.new(0, r or 8), Parent = p }) end
local function Pad(p, t, b, l, r)
    return New("UIPadding", { PaddingTop = UDim.new(0, t or 0), PaddingBottom = UDim.new(0, b or 0),
        PaddingLeft = UDim.new(0, l or 0), PaddingRight = UDim.new(0, r or 0), Parent = p })
end
local function Grad(p, c1, c2, rot) return New("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 0, Parent = p }) end
local function GradA(p, col, keys, rot) return New("UIGradient", { Color = ColorSequence.new(col), Transparency = NumberSequence.new(keys), Rotation = rot or 0, Parent = p }) end

local allStrokes = {}
local function Stroke(col, th, p, trans, layer)
    local s = New("UIStroke", { Color = col or T.b_def, Thickness = th or 1, Transparency = trans or 0, Parent = p })
    s:SetAttribute("rest", trans or 0); s:SetAttribute("layer", layer or 1)
    table.insert(allStrokes, s); return s
end

local function Tw(o, d, pr, st, dr, dl)
    local tw = TweenService:Create(o, TweenInfo.new(d or 0.3, st or Enum.EasingStyle.Quint, dr or Enum.EasingDirection.Out, 0, false, dl or 0), pr)
    tw:Play(); return tw
end

local function hide(o)
    if o:IsA("UIStroke") then o.Transparency = 1
    elseif o:IsA("TextButton") then o.BackgroundTransparency = 1; o.TextTransparency = 1
    elseif o:IsA("TextLabel") then o.TextTransparency = 1
    elseif o:IsA("ImageLabel") then o.ImageTransparency = 1
    elseif o:IsA("Frame") then o.BackgroundTransparency = 1 end
end
local function reveal(o, dl)
    if o:IsA("UIStroke") then Tw(o, 0.3, { Transparency = o:GetAttribute("rest") or 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, dl)
    elseif o:IsA("TextButton") then Tw(o, 0.3, { BackgroundTransparency = 0, TextTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, dl)
    elseif o:IsA("TextLabel") then Tw(o, 0.3, { TextTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, dl)
    elseif o:IsA("ImageLabel") then Tw(o, 0.3, { ImageTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, dl)
    elseif o:IsA("Frame") then Tw(o, 0.3, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, dl) end
end

local GUI_NAME = "APTX_Loader"
local old = PlayerGui:FindFirstChild(GUI_NAME) if old then old:Destroy() end
local oldIntro = PlayerGui:FindFirstChild("APTX_Intro") if oldIntro then oldIntro:Destroy() end

local cam = workspace.CurrentCamera or workspace:FindFirstChildOfClass("Camera")
local vp  = (cam and cam.ViewportSize) or Vector2.new(1920, 1080)
local mob = vp.X < 760

local W = math.min(mob and math.floor(vp.X * 0.92) or clamp(math.floor(vp.X * 0.30), 460, 520), math.floor(vp.X) - 24)
local H = math.min(mob and clamp(math.floor(vp.Y * 0.74), 440, 99999) or clamp(math.floor(vp.Y * 0.62), 470, 600), math.floor(vp.Y) - 24)

local LEFT_W = mob and 132 or 210
local GAP    = mob and 8 or 14
local ICON   = mob and 52 or 62
local MINI   = mob and 26 or 30
local TOP_H  = mob and 48 or 52
local PAD    = mob and 12 or 16
local ROW_H  = mob and 44 or 48

local Gui = New("ScreenGui", { Name = GUI_NAME, IgnoreGuiInset = true, ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999, Enabled = false, Parent = PlayerGui })
local Overlay = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.overlay, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = Gui })
local Main = New("Frame", { Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, 0, 0.5, 0),
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.main_bot, BorderSizePixel = 0,
    BackgroundTransparency = 1, ClipsDescendants = true, Parent = Gui })
Corner(12, Main); local mainStroke = Stroke(T.b_def, 1, Main, 0, 1); Grad(Main, T.main_top, T.main_bot, 90)
local Sheen = New("Frame", { Size = UDim2.new(1, -2, 0, 1), Position = UDim2.new(0, 1, 0, 0),
    BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, BackgroundTransparency = 1, ZIndex = 2, Parent = Main })
GradA(Sheen, Color3.fromRGB(255, 255, 255), { nsk(0, 1), nsk(0.5, 0.55), nsk(1, 1) }, 0)

local TopBar = New("Frame", { Size = UDim2.new(1, 0, 0, TOP_H), BackgroundColor3 = T.panel, BorderSizePixel = 0, BackgroundTransparency = 1, Parent = Main })
Corner(12, TopBar)
local TopFix = New("Frame", { Size = UDim2.new(1, 0, 0, 12), Position = UDim2.new(0, 0, 1, -12), BackgroundColor3 = T.panel, BorderSizePixel = 0, BackgroundTransparency = 1, Parent = TopBar })
local TopLine = New("Frame", { Size = UDim2.new(0, 0, 0, 1), Position = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.mid, BorderSizePixel = 0, BackgroundTransparency = 0, Parent = TopBar })
GradA(TopLine, T.mid, { nsk(0, 0.7), nsk(0.5, 0.15), nsk(1, 0.85) }, 0)

local MarkWrap = New("Frame", { Size = UDim2.new(0, 18, 0, 18), Position = UDim2.new(0, 16, 0.5, -9), BackgroundTransparency = 1, Parent = TopBar })
local Mark = New("Frame", { Size = UDim2.new(0, 10, 0, 10), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
    Rotation = 45, BackgroundColor3 = T.hi, BorderSizePixel = 0, BackgroundTransparency = 1, Parent = MarkWrap })
Corner(2, Mark); local markGrad = Grad(Mark, T.hi, T.lo, 45)
TweenService:Create(markGrad, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, 0), { Rotation = 405 }):Play()

local Word = New("TextLabel", { Size = UDim2.new(0, 60, 1, 0), Position = UDim2.new(0, 40, 0, 0), BackgroundTransparency = 1,
    Text = BRAND, TextColor3 = T.hi, TextSize = mob and 14 or 15, Font = T.fDisp, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, Parent = TopBar })

local Close = New("TextButton", { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -42, 0.5, -15), BackgroundColor3 = T.btn, BorderSizePixel = 0,
    Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Parent = TopBar })
Corner(8, Close); local closeStroke = Stroke(T.b_def, 1, Close, 0, 1)
local xL1 = New("Frame", { Size = UDim2.new(0, 12, 0, 2), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
    Rotation = 45, BackgroundColor3 = T.t2, BorderSizePixel = 0, BackgroundTransparency = 1, Parent = Close })
local xL2 = New("Frame", { Size = UDim2.new(0, 12, 0, 2), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
    Rotation = -45, BackgroundColor3 = T.t2, BorderSizePixel = 0, BackgroundTransparency = 1, Parent = Close })

local Body = New("Frame", { Size = UDim2.new(1, -PAD * 2, 1, -(TOP_H + PAD + 8)), Position = UDim2.new(0, PAD, 0, TOP_H + 8), BackgroundTransparency = 1, Parent = Main })
local Left = New("Frame", { Size = UDim2.new(0, LEFT_W, 1, 0), BackgroundColor3 = T.panel, BorderSizePixel = 0, BackgroundTransparency = 1, Parent = Body })
Corner(10, Left); Stroke(T.b_def, 1, Left, 0, 1)

local LeftTitle = New("TextLabel", { Size = UDim2.new(0, 80, 0, 24), Position = UDim2.new(0, 14, 0, 12), BackgroundTransparency = 1,
    Text = track("SCRIPTS"), TextColor3 = T.t3, TextSize = 10, Font = T.fHead, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, Parent = Left })
local CountLbl = New("TextLabel", { Size = UDim2.new(0, 30, 0, 24), Position = UDim2.new(1, -42, 0, 12), BackgroundTransparency = 1,
    Text = "· " .. enabledCount, TextColor3 = T.lo, TextSize = 10, Font = T.fMono, TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 1, Parent = Left })

local List = New("ScrollingFrame", { Size = UDim2.new(1, -14, 1, -14), Position = UDim2.new(0, 7, 0, 40), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = T.lo, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = Left })
New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = List })

local Sep = New("Frame", { Size = UDim2.new(0, 1, 0, 0), Position = UDim2.new(0, LEFT_W + GAP, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
    BackgroundColor3 = T.mid, BorderSizePixel = 0, BackgroundTransparency = 0, Parent = Body })
GradA(Sep, T.mid, { nsk(0, 1), nsk(0.5, 0.35), nsk(1, 1) }, 90)

local RX = LEFT_W + GAP * 2 + 1
local Right = New("Frame", { Size = UDim2.new(1, -RX, 1, 0), Position = UDim2.new(0, RX, 0, 0), BackgroundColor3 = T.panel, BorderSizePixel = 0, BackgroundTransparency = 1, Parent = Body })
Corner(10, Right); local rightStroke = Stroke(T.b_def, 1, Right, 0, 1)

local PH = New("Frame", { Size = UDim2.new(1, -28, 0, 120), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false, Parent = Right })
New("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = PH })
local PHMark = New("Frame", { Size = UDim2.new(0, 22, 0, 22), Rotation = 45, BackgroundColor3 = T.lo, BorderSizePixel = 0, BackgroundTransparency = 1, LayoutOrder = 1, Parent = PH }); Corner(3, PHMark); Grad(PHMark, T.lo, T.b_def, 45)
local PHT1 = New("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "Select a script", TextColor3 = T.t2, TextSize = mob and 13 or 14, Font = T.fHead, TextTransparency = 1, LayoutOrder = 2, Parent = PH })
local PHT2 = New("TextLabel", { Size = UDim2.new(1, -8, 0, 30), BackgroundTransparency = 1, Text = "No scripts available.", TextColor3 = T.t3, TextSize = 11, Font = T.fBody, TextWrapped = true, TextTransparency = 1, LayoutOrder = 3, Parent = PH })

local Detail = New("Frame", { Size = UDim2.new(1, -28, 1, -70), Position = UDim2.new(0, 14, 0, 14), BackgroundTransparency = 1, ClipsDescendants = true, Visible = false, Parent = Right })
New("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Top,
    Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = Detail })

local Header = New("Frame", { Size = UDim2.new(1, 0, 0, ICON), BackgroundTransparency = 1, LayoutOrder = 1, Parent = Detail })
local GIcon = New("ImageLabel", { Size = UDim2.new(0, ICON, 0, ICON), BackgroundColor3 = T.card, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Parent = Header })
Corner(10, GIcon); local GIconStroke = Stroke(T.b_glow, 1, GIcon, 0.6, 1)
local GName = New("TextLabel", { Size = UDim2.new(1, -(ICON + 12), 0, 22), Position = UDim2.new(0, ICON + 12, 0, 2), BackgroundTransparency = 1,
    Text = "", TextColor3 = T.t1, TextSize = mob and 14 or 17, Font = T.fHead, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = Header })
local GBadge = New("TextLabel", { Size = UDim2.new(0, 0, 0, 18), Position = UDim2.new(0, ICON + 12, 0, 26), AutomaticSize = Enum.AutomaticSize.X,
    BackgroundColor3 = T.card, BorderSizePixel = 0, Text = "", TextColor3 = T.mid, TextSize = 10, Font = T.fMono, Parent = Header })
Corner(5, GBadge); Pad(GBadge, 0, 0, 8, 8); local GBadgeStroke = Stroke(T.b_def, 1, GBadge, 0, 1)

local SepH = New("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.mid, BorderSizePixel = 0, LayoutOrder = 2, Parent = Detail })
GradA(SepH, T.mid, { nsk(0, 0.8), nsk(0.5, 0.2), nsk(1, 0.8) }, 0)

local FeatTitle = New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = track("FEATURES"),
    TextColor3 = T.t3, TextSize = 9.5, Font = T.fHead, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3, Parent = Detail })

local FeatList = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 4, Parent = Detail })
New("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder, Parent = FeatList })

local function buildFeatures(desc)
    for _, c in ipairs(FeatList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    local rows = {}; local i = 0
    for part in desc:gmatch("[^,]+") do
        i += 1; local txt = trim(part)
        local row = New("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, LayoutOrder = i, Parent = FeatList })
        local ck = New("TextLabel", { Size = UDim2.new(0, 14, 1, 0), BackgroundTransparency = 1, Text = "✓", TextColor3 = T.ok,
            TextSize = 11, Font = T.fHead, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, Parent = row })
        local ft = New("TextLabel", { Size = UDim2.new(1, -16, 1, 0), Position = UDim2.new(0, 16, 0, 0), BackgroundTransparency = 1,
            Text = txt, TextColor3 = T.t2, TextSize = mob and 10.5 or 11.5, Font = T.fBody, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, TextTransparency = 1, Parent = row })
        table.insert(rows, { ck, ft })
    end
    return rows
end

local Load = New("TextButton", { Size = UDim2.new(1, -28, 0, 42), Position = UDim2.new(0, 14, 1, -56), BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    BorderSizePixel = 0, Text = "▶   " .. track("LOAD"), TextColor3 = T.main_bot, TextSize = mob and 12 or 13, Font = T.fHead,
    AutoButtonColor = false, Visible = false, Parent = Right })
Corner(9, Load); local loadStroke = Stroke(T.b_str, 1, Load, 0, 1); local LoadGrad = Grad(Load, T.hi, T.lo, 120)

local introLoops = {}
local function loopTw(o, d, pr, st, dl)
    local tw = TweenService:Create(o, TweenInfo.new(d, st or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, dl or 0), pr)
    table.insert(introLoops, tw); tw:Play(); return tw
end
local function stopLoops()
    for _, t in ipairs(introLoops) do pcall(function() t:Cancel() end) end
    introLoops = {}
end

local INTRO = New("ScreenGui", { Name = "APTX_Intro", IgnoreGuiInset = true, ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 1000, Enabled = false, Parent = PlayerGui })
local IntroOverlay = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BorderSizePixel = 0, Parent = IntroOverlay })
Grad(IntroOverlay, Color3.fromRGB(11, 11, 13), Color3.fromRGB(0, 0, 0), 90)

local IntroGrid = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = IntroOverlay })
local gridLines = {}
local GV, GH = 7, 5
for i = 1, GV do
    local ln = New("Frame", { Size = UDim2.new(0, 1, 0, 0), Position = UDim2.new(i / (GV + 1), 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.b_str, BorderSizePixel = 0, Parent = IntroGrid })
    GradA(ln, T.b_str, { nsk(0, 0.95), nsk(0.5, 0.55), nsk(1, 0.95) }, 90)
    table.insert(gridLines, { ln, "V" })
end
for i = 1, GH do
    local ln = New("Frame", { Size = UDim2.new(0, 0, 0, 1), Position = UDim2.new(0.5, 0, i / (GH + 1), 0),
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.b_str, BorderSizePixel = 0, Parent = IntroGrid })
    GradA(ln, T.b_str, { nsk(0, 0.95), nsk(0.5, 0.55), nsk(1, 0.95) }, 0)
    table.insert(gridLines, { ln, "H" })
end

local IntroHalo = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = IntroOverlay })
local HaloOuter = New("ImageLabel", { Size = UDim2.new(0, 620, 0, 620), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1, Image = "rbxassetid://6015897843", ImageColor3 = Color3.fromRGB(150, 152, 165),
    ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), Parent = IntroHalo })
local HaloCore = New("ImageLabel", { Size = UDim2.new(0, 240, 0, 240), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1, Image = "rbxassetid://6015897843", ImageColor3 = Color3.fromRGB(210, 212, 225),
    ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), Parent = IntroHalo })

local IntroParts = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = IntroOverlay })
local parts = {}
for i = 1, 10 do
    local rx = 0.18 + math.random() * 0.64
    local ry = 0.28 + math.random() * 0.44
    local base = 0.45 + math.random() * 0.3
    local p = New("Frame", { Size = UDim2.new(0, 2, 0, 2), Position = UDim2.new(rx, 0, ry, 0), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.fromRGB(225, 226, 235), BorderSizePixel = 0, BackgroundTransparency = 1, Parent = IntroParts })
    Corner(1, p)
    table.insert(parts, { p = p, rx = rx, ry = ry, base = base, dur = 2.2 + math.random() * 1.6, dl = math.random() * 1.8 })
end

local IntroLock = New("Frame", { Size = UDim2.new(0, 200, 0, 120), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1, Parent = IntroOverlay })
New("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = IntroLock })

local IntroRow = New("Frame", { Size = UDim2.new(0, 150, 0, 30), BackgroundTransparency = 1, ClipsDescendants = true, LayoutOrder = 1, Parent = IntroLock })
local IntroMarkWrap = New("Frame", { Size = UDim2.new(0, 18, 0, 18), Position = UDim2.new(0, 32, 0.5, -9), BackgroundTransparency = 1, Parent = IntroRow })
local IntroMark = New("Frame", { Size = UDim2.new(0, 10, 0, 10), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
    Rotation = 45, BackgroundColor3 = T.hi, BorderSizePixel = 0, Parent = IntroMarkWrap })
Corner(2, IntroMark); Grad(IntroMark, T.hi, T.lo, 45)
local IntroWord = New("TextLabel", { Size = UDim2.new(0, 60, 1, 0), Position = UDim2.new(0, 58, 0, 0), BackgroundTransparency = 1,
    Text = BRAND, TextColor3 = T.hi, TextSize = mob and 18 or 20, Font = T.fDisp, TextXAlignment = Enum.TextXAlignment.Left, Parent = IntroRow })
Grad(IntroWord, T.hi, T.mid, 90)
local IntroSweep = New("Frame", { Size = UDim2.new(0.45, 0, 1.8, 0), Position = UDim2.new(-0.6, 0, -0.4, 0), Rotation = 18,
    BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Parent = IntroRow })
GradA(IntroSweep, Color3.fromRGB(255, 255, 255), { nsk(0, 1), nsk(0.5, 0.15), nsk(1, 1) }, 0)

local IntroLine = New("Frame", { Size = UDim2.new(0, 0, 0, 1), BackgroundColor3 = T.mid, BorderSizePixel = 0, LayoutOrder = 2, Parent = IntroLock })
GradA(IntroLine, T.mid, { nsk(0, 0.8), nsk(0.5, 0.1), nsk(1, 0.8) }, 0)
local IntroTag = New("TextLabel", { Size = UDim2.new(0, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
    Text = enabledCount .. "  " .. track("SCRIPTS READY"), TextColor3 = T.t3, TextSize = 9.5, Font = T.fMono, LayoutOrder = 3, Parent = IntroLock })

local IntroWaves = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = IntroOverlay })
local function makeWave()
    local w = New("Frame", { Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1, BorderSizePixel = 0, Parent = IntroWaves })
    Corner(999, w); local s = Stroke(T.mid, 1.5, w, 1)
    return w, s
end
local wave1, wave1S = makeWave()
local wave2, wave2S = makeWave()
local function fireWave(w, s, dl)
    w.Size = UDim2.new(0, 30, 0, 30); s.Transparency = 0.1
    Tw(w, 0.8, { Size = UDim2.new(0, 460, 0, 460) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, dl)
    Tw(s, 0.8, { Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, dl)
end

local btns = {}; local sel = nil; local inputReady = false; local dying = false; local dragging = false
for i, g in ipairs(Games) do
    if g.Enabled then
        local b = New("TextButton", { Size = UDim2.new(1, -12, 0, ROW_H), BackgroundColor3 = T.btn, BorderSizePixel = 0, Text = "",
            AutoButtonColor = false, BackgroundTransparency = 1, LayoutOrder = i, Parent = List })
        Corner(8, b); local bS = Stroke(T.b_def, 1, b, 0, 2)
        local acc = New("Frame", { Size = UDim2.new(0, 2.5, 0.5, 0), Position = UDim2.new(0, 0, 0.25, 0), BackgroundColor3 = T.mid, BorderSizePixel = 0, BackgroundTransparency = 1, Parent = b })
        Corner(2, acc); Grad(acc, T.hi, T.lo, 90)
        local ic = New("ImageLabel", { Size = UDim2.new(0, MINI, 0, MINI), Position = UDim2.new(0, 10 + MINI / 2, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = T.card, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Image = GetGameIcon(g.UniverseId, 150), ImageTransparency = 1, Parent = b })
        Corner(7, ic); local icS = Stroke(T.b_def, 1, ic, 0.4, 2)
        local nameRight = mob and 12 or 52
        local lb = New("TextLabel", { Size = UDim2.new(1, -(10 + MINI + 8 + nameRight), 1, 0), Position = UDim2.new(0, 10 + MINI + 8, 0, 0),
            BackgroundTransparency = 1, Text = g.Name, TextColor3 = T.t1, TextSize = mob and 12 or 13, Font = T.fBody,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextTransparency = 1, Parent = b })
        local vr = New("TextLabel", { Size = UDim2.new(0, 44, 0, 14), Position = UDim2.new(1, -50, 0.5, -7), BackgroundTransparency = 1,
            Text = "v" .. g.Version, TextColor3 = T.t3, TextSize = 9, Font = T.fMono, TextXAlignment = Enum.TextXAlignment.Right,
            TextTransparency = 1, Visible = not mob, Parent = b })
        b.MouseEnter:Connect(function()
            if sel ~= i then
                Tw(b, 0.15, { BackgroundColor3 = T.btn_hov }); Tw(bS, 0.15, { Color = T.b_str })
                Tw(ic, 0.15, { Size = UDim2.new(0, MINI + 2, 0, MINI + 2) })
            end
        end)
        b.MouseLeave:Connect(function()
            if sel ~= i then
                Tw(b, 0.15, { BackgroundColor3 = T.btn }); Tw(bS, 0.15, { Color = T.b_def })
                Tw(ic, 0.15, { Size = UDim2.new(0, MINI, 0, MINI) })
            end
        end)
        btns[i] = { b = b, bS = bS, acc = acc, ic = ic, icS = icS, lb = lb, vr = vr, g = g }
    end
end

local function Select(i)
    if not inputReady then return end
    if sel == i then return end
    if sel and btns[sel] then
        local p = btns[sel]
        Tw(p.b, 0.15, { BackgroundColor3 = T.btn }); Tw(p.bS, 0.15, { Color = T.b_def })
        Tw(p.acc, 0.15, { BackgroundTransparency = 1 }); Tw(p.lb, 0.15, { TextColor3 = T.t1 })
        Tw(p.icS, 0.15, { Color = T.b_def, Transparency = 0.4 }); Tw(p.ic, 0.15, { Size = UDim2.new(0, MINI, 0, MINI) })
    end
    sel = i; local c = btns[i]; local g = c.g
    Tw(c.b, 0.15, { BackgroundColor3 = T.sel }); Tw(c.bS, 0.15, { Color = T.b_glow, Transparency = 0.45 })
    Tw(c.acc, 0.15, { BackgroundTransparency = 0 }); Tw(c.lb, 0.15, { TextColor3 = T.hi })
    Tw(c.icS, 0.15, { Color = T.mid, Transparency = 0 }); Tw(c.ic, 0.2, { Size = UDim2.new(0, MINI + 4, 0, MINI + 4) })
    Tw(rightStroke, 0.2, { Color = T.b_str })

    PH.Visible = false; Detail.Visible = true; Load.Visible = true
    GIcon.Image = GetGameIcon(g.UniverseId, 256)
    GName.Text = g.Name; GBadge.Text = "v" .. g.Version
    LoadGrad.Enabled = true; Load.BackgroundColor3 = Color3.fromRGB(255, 255, 255); Load.TextColor3 = T.main_bot
    Load.Text = "▶   " .. track("LOAD"); Load.Active = true

    local featRows = buildFeatures(g.Description)
    local seq = { GIcon, GIconStroke, GName, GBadge, GBadgeStroke, SepH, FeatTitle }
    for _, r in ipairs(featRows) do for _, o in ipairs(r) do table.insert(seq, o) end end
    table.insert(seq, Load)
    for _, o in ipairs(seq) do hide(o) end
    for n, o in ipairs(seq) do reveal(o, n * 0.03) end
end
for i, bd in pairs(btns) do bd.b.MouseButton1Click:Connect(function() Select(i) end) end

local skipDestroy = { [Left]=true, [Right]=true, [TopBar]=true, [TopFix]=true, [Main]=true, [Overlay]=true, [Sep]=true, [TopLine]=true, [Sheen]=true }
-- Conexiones globales de input (drag / RightShift): se llenan más
-- abajo y se desconectan cuando la GUI se destruye de verdad.
local loaderInputConns = {}
local function Destroy()
    if dying then return end; dying = true; dragging = false
    stopLoops()
    if INTRO and INTRO.Parent then INTRO.Enabled = false end

    Tw(Close, 0.3, { Rotation = 90, BackgroundColor3 = T.fail }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
    Tw(closeStroke, 0.2, { Color = T.fail }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)
    Tw(xL1, 0.2, { BackgroundColor3 = T.t1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)
    Tw(xL2, 0.2, { BackgroundColor3 = T.t1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)

    mainStroke.Color = T.b_glow
    Tw(mainStroke, 0.4, { Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.05)

    Tw(Sep, 0.3, { Size = UDim2.new(0, 1, 0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0)
    Tw(TopLine, 0.3, { Size = UDim2.new(0, 0, 0, 1) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0)

    Tw(Left, 0.38, { Position = UDim2.new(0, -40, 0, 0), BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.02)
    Tw(Right, 0.38, { Position = UDim2.new(0, RX + 40, 0, 0), BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.02)
    Tw(TopBar, 0.38, { Position = UDim2.new(0, 0, 0, -28), BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.02)
    Tw(TopFix, 0.3, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.02)

    Tw(Main, 0.42, { Size = UDim2.fromOffset(W * 0.9, H * 0.9), BackgroundTransparency = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.In, 0.04)
    Tw(Overlay, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.05)
    Tw(Sheen, 0.3, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.05)

    for _, o in ipairs(Main:GetDescendants()) do
        if not skipDestroy[o] then
            if o:IsA("UIStroke") then Tw(o, 0.28, { Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.02)
            elseif o:IsA("TextLabel") then Tw(o, 0.28, { TextTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.02)
            elseif o:IsA("ImageLabel") then Tw(o, 0.28, { ImageTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.02)
            elseif o:IsA("TextButton") then Tw(o, 0.28, { BackgroundTransparency = 1, TextTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.02)
            elseif o:IsA("Frame") then Tw(o, 0.28, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In, 0.02) end
        end
    end
    task.delay(0.5, function()
        Gui:Destroy()
        -- La GUI murió de verdad: cortar también las conexiones
        -- globales de input para no dejar callbacks vivos.
        for _, conn in ipairs(loaderInputConns) do
            pcall(function() conn:Disconnect() end)
        end
        table.clear(loaderInputConns)
    end)
end

local function loadState(txt, col, tcol, grad)
    Load.Text = txt; Load.TextColor3 = tcol; LoadGrad.Enabled = grad or false
    if not grad then Load.BackgroundColor3 = col end
end
Load.MouseButton1Click:Connect(function()
    if not inputReady or not sel or not Load.Active then return end
    local g = btns[sel].g; Load.Active = false
    loadState("⟳   Loading...", T.t3, T.main_bot, false)
    task.spawn(function()
        local ok = pcall(function()
            local src = game:HttpGet(GetScriptURL(g.Endpoint))
            if not src or #src == 0 then error("Empty response") end
            local fn = loadstring(src) if not fn then error("Compile failed") end
            fn()
        end)
        if ok then
            loadState("✓   Loaded", T.ok, Color3.fromRGB(255, 255, 255), false)
            task.delay(0.6, Destroy)
        else
            loadState("✗   Error", T.fail, Color3.fromRGB(255, 255, 255), false)
            task.delay(1.5, function()
                if not dying then loadState("▶   " .. track("LOAD"), nil, T.main_bot, true); Load.BackgroundColor3 = Color3.fromRGB(255, 255, 255); Load.Active = true end
            end)
        end
    end)
end)
Load.MouseEnter:Connect(function() if Load.Active then Tw(loadStroke, 0.15, { Color = T.hi }) end end)
Load.MouseLeave:Connect(function() Tw(loadStroke, 0.15, { Color = T.b_str }) end)

local function playMain()
    Tw(Overlay, 0.45, { BackgroundTransparency = 0.45 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)
    Tw(Main, 0.7, { Size = UDim2.fromOffset(W, H), BackgroundTransparency = 0 }, Enum.EasingStyle.Quint)
    Tw(TopBar, 0.45, { Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.3)
    Tw(TopFix, 0.45, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.3)
    Tw(Mark, 0.4, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.45)
    Tw(Word, 0.4, { TextTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.5)
    Tw(Close, 0.3, { BackgroundTransparency = 0, Rotation = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.7)
    Tw(xL1, 0.3, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.75)
    Tw(xL2, 0.3, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.75)
    Tw(TopLine, 0.55, { Size = UDim2.new(1, 0, 0, 1) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.7)
    Tw(Sheen, 0.5, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.85)
    Tw(Left, 0.45, { Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.95)
    Tw(LeftTitle, 0.4, { TextTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 1.15)
    Tw(CountLbl, 0.4, { TextTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 1.17)
    Tw(Sep, 0.55, { Size = UDim2.new(0, 1, 1, -20) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 1.35)
    Tw(Right, 0.45, { Position = UDim2.new(0, RX, 0, 0), BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 1.5)
    for i, bd in pairs(btns) do
        local d = 1.7 + i * 0.1
        Tw(bd.b, 0.4, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, d)
        Tw(bd.ic, 0.35, { ImageTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, d + 0.05)
        Tw(bd.lb, 0.35, { TextTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, d + 0.08)
        if bd.vr then Tw(bd.vr, 0.35, { TextTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, d + 0.12) end
    end
    for _, s in ipairs(allStrokes) do if s:GetAttribute("layer") == 1 then reveal(s, 1.1) end end
    local li = 0
    for _, s in ipairs(allStrokes) do if s:GetAttribute("layer") == 2 then li += 1; reveal(s, 1.7 + li * 0.03) end end
    task.delay(2.5, function() mainStroke.Color = T.b_glow; Tw(mainStroke, 0.9, { Color = T.b_def }, Enum.EasingStyle.Quint) end)
    task.delay(2.6, function()
        inputReady = true
        if firstEnabled then Select(firstEnabled)
        else PH.Visible = true; for n, o in ipairs({ PHMark, PHT1, PHT2 }) do reveal(o, n * 0.06) end end
    end)
end

local function Enter()
    dying = false; inputReady = false; sel = nil; dragging = false
    stopLoops()
    Gui.Enabled = true

    Main.Size = UDim2.fromOffset(W * 0.92, H * 0.92); Main.Position = UDim2.new(0.5, 0, 0.5, 0); hide(Main); hide(Overlay)
    for _, o in ipairs(Main:GetDescendants()) do hide(o) end
    TopBar.Position = UDim2.new(0, 0, 0, -10); TopLine.Size = UDim2.new(0, 0, 0, 1)
    Left.Position = UDim2.new(0, -10, 0, 0); Right.Position = UDim2.new(0, RX, 0, 0)
    Sep.Size = UDim2.new(0, 1, 0, 0)
    Close.Rotation = 0
    PH.Visible = false; Detail.Visible = false; Load.Visible = false
    for _, bd in pairs(btns) do
        bd.b.BackgroundColor3 = T.btn; bd.bS.Color = T.b_def
        bd.acc.BackgroundTransparency = 1; bd.lb.TextColor3 = T.t1
        bd.icS.Color = T.b_def; bd.ic.Size = UDim2.new(0, MINI, 0, MINI)
    end

    INTRO.Enabled = true
    IntroOverlay.BackgroundTransparency = 0
    for _, e in ipairs(gridLines) do
        if e[2] == "V" then e[1].Size = UDim2.new(0, 1, 0, 0) else e[1].Size = UDim2.new(0, 0, 0, 1) end
    end
    HaloOuter.ImageTransparency = 1; HaloCore.ImageTransparency = 1
    for _, pt in ipairs(parts) do pt.p.BackgroundTransparency = 1 end
    IntroLock.Position = UDim2.fromScale(0.5, 0.5); IntroLock.Size = UDim2.new(0, 200, 0, 120)
    IntroMark.Size = UDim2.new(0, 2, 0, 2); IntroMark.Rotation = -135; IntroMark.BackgroundTransparency = 0
    IntroWord.TextTransparency = 1; IntroWord.Position = UDim2.new(0, 58, 0, 8)
    IntroSweep.Position = UDim2.new(-0.6, 0, -0.4, 0)
    IntroLine.Size = UDim2.new(0, 0, 0, 1); IntroLine.BackgroundTransparency = 0
    IntroTag.TextTransparency = 1; IntroTag.Position = UDim2.new(0, 0, 0, 6)
    wave1.Size = UDim2.new(0, 30, 0, 30); wave1S.Transparency = 1
    wave2.Size = UDim2.new(0, 30, 0, 30); wave2S.Transparency = 1

    for n, e in ipairs(gridLines) do
        local dl = 0.05 + n * 0.035
        if e[2] == "V" then Tw(e[1], 0.7, { Size = UDim2.new(0, 1, 1, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, dl)
        else Tw(e[1], 0.7, { Size = UDim2.new(1, 0, 0, 1) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, dl) end
    end

    Tw(HaloOuter, 0.9, { ImageTransparency = 0.62 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.15)
    Tw(HaloCore, 0.8, { ImageTransparency = 0.55 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.3)
    loopTw(HaloOuter, 3.2, { Size = UDim2.new(0, 660, 0, 660), ImageTransparency = 0.7 }, Enum.EasingStyle.Sine, 1.0)
    loopTw(HaloCore, 2.4, { ImageTransparency = 0.62 }, Enum.EasingStyle.Sine, 1.2)

    for _, pt in ipairs(parts) do
        local t1 = Tw(pt.p, 0.5, { BackgroundTransparency = pt.base }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.3 + pt.dl)
        t1.Completed:Connect(function()
            loopTw(pt.p, pt.dur, {
                Position = UDim2.new(pt.rx, 0, pt.ry - 0.06, 0),
                BackgroundTransparency = math.min(0.95, pt.base + 0.35)
            }, Enum.EasingStyle.Sine, 0)
        end)
    end

    Tw(IntroMark, 0.6, { Size = UDim2.new(0, 10, 0, 10), Rotation = 45 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.55)
    fireWave(wave1, wave1S, 1.05)
    Tw(HaloCore, 0.18, { ImageTransparency = 0.25 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 1.05)
    Tw(HaloCore, 0.5, { ImageTransparency = 0.55 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 1.23)

    Tw(IntroWord, 0.5, { TextTransparency = 0, Position = UDim2.new(0, 58, 0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0.85)
    local sweepTw = TweenService:Create(IntroSweep, TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 2, false, 1.25), { Position = UDim2.new(1.1, 0, -0.4, 0) })
    table.insert(introLoops, sweepTw); sweepTw:Play()

    Tw(IntroLine, 0.5, { Size = UDim2.new(0, 130, 0, 1) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 1.15)
    Tw(IntroTag, 0.45, { TextTransparency = 0, Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 1.4)

    local OUT = 2.55
    fireWave(wave2, wave2S, OUT)
    Tw(IntroLock, 0.62, { Position = UDim2.new(0.5, 0, 0.32, 0), Size = UDim2.new(0, 212, 0, 128) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, OUT)
    for _, o in ipairs({ IntroMark, IntroWord, IntroLine, IntroTag }) do
        if o:IsA("TextLabel") then Tw(o, 0.5, { TextTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, OUT + 0.12)
        else Tw(o, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, OUT + 0.12) end
    end
    for _, e in ipairs(gridLines) do Tw(e[1], 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, OUT + 0.05) end
    Tw(HaloOuter, 0.5, { ImageTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, OUT + 0.1)
    Tw(HaloCore, 0.5, { ImageTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, OUT + 0.1)
    Tw(IntroOverlay, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, OUT + 0.15)

    task.delay(OUT + 0.15, function() stopLoops(); playMain() end)
    task.delay(OUT + 0.8, function() if INTRO and INTRO.Parent then INTRO.Enabled = false end end)
end

local function overClose(pos)
    local ap = Close.AbsolutePosition; local as = Close.AbsoluteSize
    return pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
end
local dragStart, posStart = Vector2.new(), Vector2.new()
TopBar.InputBegan:Connect(function(input, gpe)
    if gpe or not inputReady or dying then return end
    local uit = input.UserInputType
    if uit == Enum.UserInputType.MouseButton1 or uit == Enum.UserInputType.Touch then
        if overClose(input.Position) then return end
        dragging = true
        dragStart = input.Position
        posStart = Vector2.new(Main.Position.X.Offset, Main.Position.Y.Offset)
    end
end)
-- Conexiones globales de input: se registran para poder
-- desconectarlas cuando la GUI se destruye de verdad (0.5s tras
-- Destroy). Antes quedaban vivas para siempre: InputChanged
-- disparaba un callback Lua en CADA movimiento del ratón incluso
-- con el loader cerrado.
loaderInputConns[#loaderInputConns + 1] = UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end
    local uit = input.UserInputType
    if uit == Enum.UserInputType.MouseButton1 or uit == Enum.UserInputType.Touch then
        local d = input.Position - dragStart
        Main.Position = UDim2.new(0.5, posStart.X + d.X, 0.5, posStart.Y + d.Y)
    end
end)
loaderInputConns[#loaderInputConns + 1] = UserInputService.InputEnded:Connect(function(input)
    local uit = input.UserInputType
    if uit == Enum.UserInputType.MouseButton1 or uit == Enum.UserInputType.Touch then dragging = false end
end)

Close.MouseButton1Click:Connect(Destroy)
Close.MouseEnter:Connect(function()
    if dying then return end
    Tw(Close, 0.15, { BackgroundColor3 = T.fail }); Tw(closeStroke, 0.15, { Color = T.fail })
    Tw(xL1, 0.15, { BackgroundColor3 = T.t1 }); Tw(xL2, 0.15, { BackgroundColor3 = T.t1 })
end)
Close.MouseLeave:Connect(function()
    if dying then return end
    Tw(Close, 0.15, { BackgroundColor3 = T.btn }); Tw(closeStroke, 0.15, { Color = T.b_def })
    Tw(xL1, 0.15, { BackgroundColor3 = T.t2 }); Tw(xL2, 0.15, { BackgroundColor3 = T.t2 })
end)
local shown = true
loaderInputConns[#loaderInputConns + 1] = UserInputService.InputBegan:Connect(function(inp, proc)
    if proc then return end
    if inp.KeyCode == Enum.KeyCode.RightShift then
        shown = not shown
        if shown then Enter() else Destroy() end
    end
end)

Enter()