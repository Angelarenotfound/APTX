local RS = game:GetService("RunService")
local VI = game:GetService("VirtualInputManager")
local P = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local APTX = loadstring(game:HttpGet("https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/main.lua"))()
local CFM = loadstring(game:HttpGet("https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/modules/config.lua"))()
CFM.Init({folder = "APTX", file = "autoplay.json"})

local PG = P.LocalPlayer:WaitForChild("PlayerGui")
local localPlayer = P.LocalPlayer

local KEYMAP = {[1] = Enum.KeyCode.A, [2] = Enum.KeyCode.S, [3] = Enum.KeyCode.W, [4] = Enum.KeyCode.D}
local GPAD = {[1] = Enum.KeyCode.ButtonX, [2] = Enum.KeyCode.ButtonA, [3] = Enum.KeyCode.ButtonY, [4] = Enum.KeyCode.ButtonB}
local RDEF = {Sick = {0, 15}, Good = {50, 82}, Bad = {90, 122}, Ok = {128, 150}}
local JLIST = {"Sick", "Good", "Bad", "Ok"}
local CLICK_DURATION = 0.065
local TapGen = {}

local function g(p, d) return CFM.getOrDefault(p, d) end
local function st(p, v) CFM.set(p, v) end

local CFG = {
    enabled = g({"enabled"}, false),
    weights = {Sick = g({"weights", "Sick"}, 100), Good = g({"weights", "Good"}, 0), Bad = g({"weights", "Bad"}, 0), Ok = g({"weights", "Ok"}, 0), Miss = g({"weights", "Miss"}, 0)},
    ranges = {},
    off = g({"timing", "off"}, 0),
    max = g({"timing", "max"}, 15),
}
for _, j in ipairs(JLIST) do
    CFG.ranges[j] = {g({"ranges", j, "min"}, RDEF[j][1]), g({"ranges", j, "max"}, RDEF[j][2])}
end

local Active, Loop, WinConn = false, nil, nil
local Proc, NState, Act, Down = {}, {}, {}, {}
local Clock = 0
local CurrentSide = nil

local function findSide()
    local stages = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Stages")
    if not stages then return nil end
    
    for _, stage in ipairs(stages:GetChildren()) do
        local workspaces = stage:FindFirstChild("Workspaces")
        if workspaces then
            local right = workspaces:FindFirstChild("Right_1")
            if right and right:FindFirstChild(localPlayer.Name) then
                return "Right"
            end
            
            local left = workspaces:FindFirstChild("Left_1")
            if left and left:FindFirstChild(localPlayer.Name) then
                return "Left"
            end
        end
    end
    
    return nil
end

local function keycode(i) return KEYMAP[i] end
local function press(kc) VI:SendKeyEvent(true, kc, false, game) end
local function release(kc) VI:SendKeyEvent(false, kc, false, game) end

local function setKey(i, want)
    if Down[i] == want then return end
    Down[i] = want
    local kc = keycode(i)
    if want then press(kc) else release(kc) end
end

APTX:Config("Auto-Player", true, false)

local function lane(i)
    if not CurrentSide then return nil end
    local s, r = pcall(function()
        return PG.Window.Game.Fields[CurrentSide].Inner["Lane" .. i]
    end)
    return s and r or nil
end

local function cy(o) return o.AbsolutePosition.Y + o.AbsoluteSize.Y * 0.5 end
local function ishold(o)
    local c = 0
    for _, ch in pairs(o:GetChildren()) do
        if ch.Name == "LayeredSprite" then c = c + 1; if c > 1 then return true end end
    end
    return false
end

local function relLane(i)
    if Act[i] then
        Act[i] = nil
        setKey(i, false)
    end
end

local function tap(i)
    relLane(i)
    if Down[i] then
        Down[i] = false
        release(keycode(i))
    end
    TapGen[i] = (TapGen[i] or 0) + 1
    local gen = TapGen[i]
    Down[i] = true
    press(keycode(i))
    task.delay(CLICK_DURATION, function()
        if TapGen[i] == gen and not Act[i] then setKey(i, false) end
    end)
end

local function hold(i, o)
    relLane(i)
    Act[i] = {obj = o, t0 = Clock}
    setKey(i, true)
end

local function pick()
    local w = CFG.weights
    local tot = w.Sick + w.Good + w.Bad + w.Ok
    local den = w.Miss + tot
    if den <= 0 then return "Hit", 0 end
    if math.random() * den < w.Miss then return "Miss", 0 end
    local r, cum, j = math.random() * tot, 0, "Sick"
    for _, x in ipairs(JLIST) do cum = cum + w[x]; if r <= cum then j = x; break end end
    local rg = CFG.ranges[j]
    local lo, hi = rg[1], rg[2]
    if hi < lo then lo, hi = hi, lo end
    return "Hit", lo == hi and lo or (lo + math.random() * (hi - lo))
end

local function fire(i, n)
    Proc[n] = true; NState[n] = nil
    if ishold(n) then hold(i, n) else tap(i) end
end

local function scan()
    local now = Clock
    local off = CFG.off
    for i = 1, 4 do
        local ln = lane(i)
        if not ln then continue end
        local rec = ln:FindFirstChild("Receptor")
        local notes = ln:FindFirstChild("Notes")
        if not rec or not notes then continue end
        if Act[i] then
            local h = Act[i]; local o = h.obj
            local dead = (not o) or (not o.Parent) or (not o.Visible) or ((now - h.t0) > CFG.max)
            if dead then setKey(i, false); Act[i] = nil end
        end
        local recY = cy(rec)
        local sorted = {}
        for _, n in pairs(notes:GetChildren()) do
            if n:IsA("GuiObject") and n.Name ~= "Receptor" and not Proc[n] and n.AbsolutePosition and n.Visible and n:FindFirstChild("LayeredSprite") then
                sorted[#sorted + 1] = {obj = n, d = math.abs(cy(n) - recY)}
            end
        end
        table.sort(sorted, function(a, b) return a.d < b.d end)
        for _, entry in ipairs(sorted) do
            local n = entry.obj
            local s = cy(n) - recY
            local absS = math.abs(s)
            local stn = NState[n]
            if not stn then
                stn = {pAbs = absS, pS = s, pT = now, v = 0, ttc = 1e9, jud = nil, mag = 0, fired = false}
                NState[n] = stn
                n.AncestryChanged:Once(function() NState[n] = nil; Proc[n] = nil end)
                continue
            end
            local dtc = math.min(math.max(now - stn.pT, 0.001), 0.05)
            local vinst = (stn.pAbs - absS) / dtc
            stn.v = stn.v == 0 and vinst or (stn.v * 0.5 + vinst * 0.5)
            local v = stn.v
            local crossed = (stn.pS > 0 and s < 0) or (stn.pS < 0 and s > 0)
            local ttc = (v > 1) and (absS / v * 1000) or 1e9
            stn.ttc = ttc
            if not stn.jud and (ttc < 300 or absS < 300) then stn.jud, stn.mag = pick() end
            if stn.jud and not stn.fired then
                if stn.jud == "Hit" then
                    local target = stn.mag + off
                    local should = crossed or (target >= 1 and ttc <= target) or (v >= 0 and absS <= 20)
                    if should then stn.fired = true; fire(i, n) end
                else
                    stn.fired = true; Proc[n] = true; NState[n] = nil
                end
            end
            stn.pAbs, stn.pS, stn.pT = absS, s, now
        end
    end
end

local function start()
    if Loop then Loop:Disconnect() end
    Clock = 0
    for i = 1, 4 do Act[i] = nil; setKey(i, false) end
    Loop = RS.Heartbeat:Connect(function(dt)
        if not CFG.enabled or not Active then return end
        Clock = Clock + math.min(math.max(dt, 0.0005), 0.05)
        scan()
    end)
end

local function stop()
    if Loop then Loop:Disconnect(); Loop = nil end
    for i = 1, 4 do Act[i] = nil; setKey(i, false) end
end

local function check()
    local window = PG:FindFirstChild("Window")
    if window then
        local newSide = findSide()
        if newSide and newSide ~= CurrentSide then
            CurrentSide = newSide
            table.clear(Proc)
            table.clear(NState)
            for i = 1, 4 do Act[i] = nil; setKey(i, false) end
        end
        if not Active then
            Active = true
            if CFG.enabled then start() end
        end
    else
        if Active then
            Active = false
            stop()
            table.clear(Proc)
            table.clear(NState)
            CurrentSide = nil
        end
    end
end

WinConn = PG.ChildAdded:Connect(function(c)
    if c.Name == "Window" then
        check()
        c.AncestryChanged:Connect(function()
            if not c.Parent then check() end
        end)
    end
end)
PG.ChildRemoved:Connect(function(c)
    if c.Name == "Window" then check() end
end)

check()

APTX:Section("Main", "gamepad", true)
APTX:Toggle("Main", "Auto-Player", "play", CFG.enabled, function(v)
    CFG.enabled = v; st({"enabled"}, v)
    if v then if Active then start() end else stop() end
end)

APTX:Section("Weights", "target", false)
APTX:Label("Weights", "Miss = intentional miss chance.")
APTX:Label("Weights", "Sick/Good/Bad/Ok = judgment mix.")
local function mkw(nm) APTX:Slider("Weights", nm, nil, 0, 100, CFG.weights[nm], function(v) CFG.weights[nm] = v; st({"weights", nm}, v) end) end
for _, j in ipairs(JLIST) do mkw(j) end
mkw("Miss")

APTX:Notify({title = "Auto-Player v17", content = "Ahora soporta ambos lados (Left/Right) automáticamente", type = "info", duration = 3})