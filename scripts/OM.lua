local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local function trim(s)
    if type(s) ~= "string" then
        return s
    end
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local HTTP_ATTEMPTS = 3
local HTTP_BACKOFF = 0.4

local function safeLoad(name, url)
    name = trim(name)
    url = trim(url)
    local code
    for attempt = 1, HTTP_ATTEMPTS do
        local ok, result = pcall(game.HttpGet, game, url)
        if ok and type(result) == "string" and #result > 0 then
            code = result
            break
        end
        warn("[APTX] HTTP attempt " .. attempt .. " failed for " .. name .. ": " .. tostring(result))
        if attempt < HTTP_ATTEMPTS then
            task.wait(HTTP_BACKOFF * attempt)
        end
    end
    if not code then
        warn("[APTX] HTTP failed for " .. name .. " after " .. HTTP_ATTEMPTS .. " attempts")
        return nil
    end
    local fn, err = loadstring(code)
    if not fn then
        warn("[APTX] Syntax error in " .. name .. ": " .. tostring(err))
        return nil
    end
    local ok2, a, b, c, d, e = pcall(fn)
    if not ok2 then
        warn("[APTX] Execution error in " .. name .. ": " .. tostring(a))
        return nil
    end
    return a, b, c, d, e
end

local APTX = safeLoad("APTX", "https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/main.lua")
task.wait(0.1)
local Fonting = safeLoad("Fonting", "https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/modules/fonting.lua")
task.wait(0.1)
local tpeve = safeLoad("kolossos-charge", "https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/modules/kolossos-charge.lua")
task.wait(0.1)
local fly, unfly = safeLoad("fly", "https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/modules/fly.lua")
task.wait(0.1)
local Icons = safeLoad("icons", "https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/modules/icons.lua")
task.wait(0.1)
local Opt = safeLoad("opt", "https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/modules/opt.lua")
task.wait(0.1)
local Config = safeLoad("config", "https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/modules/config.lua")

if not APTX then
    warn("[APTX] UI failed to load")
    return
end

local player = Players.LocalPlayer
_G.player = player

local chractive = nil
local chr = "Sonic"
local texe = false
local xchr = false
local mhealing = false
local exe = nil

local connections = {
    sit = nil,
}

local function disconnectAll()
    for name, conn in pairs(connections) do
        if conn then
            pcall(function()
                conn:Disconnect()
            end)
            connections[name] = nil
        end
    end
end

local function getRoot(character)
    return character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso")
end

local function sitTeleport(targetPlayer, offset)
    if not targetPlayer then
        return
    end
    local char = player.Character
    if not char then
        return
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then
        return
    end
    if connections.sit then
        pcall(function()
            connections.sit:Disconnect()
        end)
        connections.sit = nil
    end
    local off = offset or CFrame.new(0, 0, 5)
    pcall(function()
        hum.Sit = true
    end)
    connections.sit = RunService.Heartbeat:Connect(function()
        if not targetPlayer
            or not Players:FindFirstChild(targetPlayer.Name)
            or not targetPlayer.Character
            or not targetPlayer.Character:FindFirstChild("HumanoidRootPart")
            or not char
            or not char.Parent
            or not char:FindFirstChild("HumanoidRootPart")
            or not char:FindFirstChildOfClass("Humanoid")
            or not char:FindFirstChildOfClass("Humanoid").Sit then
            pcall(function()
                connections.sit:Disconnect()
            end)
            connections.sit = nil
            return
        end
        local myRoot = getRoot(char)
        local targetRoot = getRoot(targetPlayer.Character)
        if myRoot and targetRoot then
            myRoot.CFrame = targetRoot.CFrame * CFrame.Angles(0, math.rad(180), 0) * off
        end
    end)
end

local force = nil
local speedLinearVel = nil
local speedBodyVel = nil

local function getChar()
    local ok, result = pcall(function()
        local obj = Workspace.Players:WaitForChild(player.Name, 5)
        return obj and obj:GetAttribute("Character")
    end)
    return ok and result or nil
end

local function gameState()
    local ok, result = pcall(function()
        return Workspace.GameProperties.State.Value
    end)
    return ok and result or nil
end

local function getCooldown(ab)
    local ok, result = pcall(function()
        return Players.LocalPlayer.PlayerGui.Round.Game.Ability.Bar:WaitForChild("AB" .. ab, 5).CD.Text
    end)
    return ok and result or nil
end

local function findExePlayer()
    local folder = Workspace:FindFirstChild("Players")
    if not folder then
        return nil
    end
    for _, p in ipairs(Players:GetPlayers()) do
        local obj = folder:FindFirstChild(p.Name)
        if obj and obj:GetAttribute("Team") == "EXE" then
            return p
        end
    end
    return nil
end

local _running = true

local function isRunning()
    return _running
end

local op_min = 30
local op_e = false
local mapCulling = true
local showFps = false

local function optSet(k, v)
    if Opt and Opt.Set then
        return Opt.Set(k, v)
    end
    return false
end

local function optConfigure()
    if not Opt then
        return
    end
    local maps = Workspace:FindFirstChild("Maps")
    if Opt.Set then
        Opt.Set("directory", maps or Workspace)
        Opt.Set("targetFPS", op_min)
        Opt.Set("recoverMargin", 12)
        Opt.Set("farPlaneTarget", 400)
        Opt.Set("particleScale", 0.5)
        Opt.Set("MapsFolder", "Maps")
        Opt.Set("MapContentModelName", "MAP")
    elseif Opt.Init then
        Opt.Init({
            directory = maps or Workspace,
            targetFPS = op_min,
            recoverMargin = 12,
            farPlaneTarget = 400,
            particleScale = 0.5,
        })
    end
end

optConfigure()

if Opt and Opt.StartMap then
    pcall(Opt.StartMap)
end

local function icon(name)
    return Icons and Icons[name] or name
end

local function getValue(obj)
    local ok, v = pcall(function()
        return obj and obj.GetValue and obj:GetValue()
    end)
    return ok and v or nil
end

local function setValue(obj, v)
    pcall(function()
        if obj and obj.SetValue then
            obj:SetValue(v)
        end
    end)
end

local function edit(obj, props)
    pcall(function()
        if obj and obj.Edit then
            obj:Edit(props)
        end
    end)
end

local function configBatch(fn)
    if not Config then
        return
    end
    if Config.batch then
        Config.batch(fn)
    else
        fn()
    end
end

local function configSet(k, v)
    if Config and Config.set then
        Config.set(k, v)
    end
end

local function configGet(k)
    if Config and Config.get then
        return Config.get(k)
    end
end

local function configHas(k)
    return Config and Config.has and Config.has(k)
end

local configAutoLoad = false
local autoLoadToggle

if Config and Config.Init then
    pcall(function()
        Config:Init({
            folder = "APTX",
            file = "config.json",
            autoSave = false,
        })
    end)
end

local function requireOpt(title)
    if Opt then
        return true
    end
    APTX:Notify({
        title = title,
        content = "Optimizer module did not load. Check the executor console for [APTX] warnings.",
        size = 0.9,
        ["topbar-icon"] = icon("alert-triangle"),
        ["content-icon"] = icon("info"),
        duration = 4,
        type = "error",
    })
    return false
end

local perfControls = {}
local cfgState = {}

local function optGet(key, fallback)
    if Opt and Opt.Get then
        local v = Opt.Get(key)
        if v ~= nil then
            return v
        end
    end
    return fallback
end

local function cfgSlider(label, ic, key, min, max, fallback, toCfg, toUi)
    local cur = optGet(key, fallback)
    local uiDef = toUi and toUi(cur) or cur
    cfgState[key] = uiDef
    local obj = APTX:Slider("Performance", label, ic, min, max, uiDef, function(v)
        cfgState[key] = v
        optSet(key, toCfg and toCfg(v) or v)
    end)
    table.insert(perfControls, { obj = obj, kind = "slider", cfgKey = key, saveKey = "pc." .. key, toCfg = toCfg, fallback = uiDef })
    return obj
end

local function cfgToggle(label, ic, key, fallback)
    local def = optGet(key, fallback) and true or false
    cfgState[key] = def
    local obj = APTX:Toggle("Performance", label, ic, def, function(state)
        cfgState[key] = state
        optSet(key, state)
    end)
    table.insert(perfControls, { obj = obj, kind = "toggle", cfgKey = key, saveKey = "pc." .. key, fallback = def })
    return obj
end

local perfToggle, perfMapToggle, perfCntr, perfTier, targetFpsSlider

APTX:Config("APTX By DrexusTeam", true, true)

APTX:Section("Home", "home", true)
APTX:Section("Performance", "flag", false)
APTX:Section("Aesthetics", "coffee", false)
APTX:Section("Lighting", "sun", false)
APTX:Section("Speed", "arrow-left-right", false)
APTX:Section("Player", "heart", false)
APTX:Section("Survivors", "shield", false)
APTX:Section("Killers", "eye", false)
APTX:Section("Utilities", "folder", false)
APTX:Section("Server", "server", false)
APTX:Section("Config", "settings", false)

APTX:Label("Home", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Home", "APTX By DrexusTeam")
APTX:Label("Home", "Outcome Memories v0.2")
APTX:Label("Home", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")

local homeDiscordBtn = APTX:Button("Home", "Join Discord", "bell", function()
    if setclipboard then
        setclipboard("https://discord.gg/mjY4sd3Un")
    end
end)
homeDiscordBtn:SetTooltip("Copies the Discord invite link to your clipboard", { delay = 0.3 })

local homeBugInput = APTX:Input("Home", "Report Bugs", "edit", "Send feedback...", function(text)
    print("[APTX] Feedback:", text)
end)
homeBugInput:SetTooltip("Send feedback or report bugs to the development team", { delay = 0.3 })

APTX:Label("Performance", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Performance", "Performance Optimization")
APTX:Label("Performance", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Performance", "Optimize your game without losing quality!")
APTX:Label("Performance", "Opt module: " .. (Opt and "loaded" or "FAILED"))

local fpc = APTX:Label("Performance", "FPS 0 | Tier 0 | Map Off")
local statsLabel = APTX:Label("Performance", "Optimized 0 | Errors 0")

task.spawn(function()
    while task.wait(1) do
        if not isRunning() then
            break
        end
        pcall(function()
            local fps = Opt and Opt.GetFPS and math.floor(Opt.GetFPS()) or 0
            local tier = Opt and Opt.GetTier and Opt.GetTier() or 0
            local stats = Opt and Opt.GetStats and Opt.GetStats() or {}
            local map = stats.mapRunning and "On" or "Off"
            fpc:SetText("FPS " .. fps .. " | Tier " .. tier .. " | Map " .. map)
            statsLabel:SetText("Optimized " .. tostring(stats.instancesOpt or 0) .. " | Errors " .. tostring(stats.errorsCaught or 0))
        end)
    end
end)

perfToggle = APTX:Toggle("Performance", "Optimizer Enabled?", "option", false, function(state)
    op_e = state
    if op_e then
        if not requireOpt("Optimizer") then
            op_e = false
            edit(perfToggle, { value = false })
            return
        end
        optConfigure()
        if Opt.Enable then
            Opt.Enable()
        end
        if mapCulling and Opt.StartMap then
            Opt.StartMap()
        end
        if showFps and Opt.Counter then
            Opt.Counter("enable")
        end
    else
        if Opt then
            if Opt.Disable then
                Opt.Disable()
            end
            if Opt.StopMap then
                Opt.StopMap()
            end
            if Opt.Counter then
                Opt.Counter("disable")
            end
        end
        mapCulling = false
        showFps = false
        edit(perfMapToggle, { value = false })
        edit(perfCntr, { value = false })
    end
end)
perfToggle:SetTooltip("Master switch. Turning it off reverts every optimization at once", { delay = 0.3 })

targetFpsSlider = APTX:Slider("Performance", "Target FPS", "bell", 20, 120, op_min, function(v)
    op_min = v
    cfgState.targetFPS = v
    optSet("targetFPS", v)
end)
targetFpsSlider:SetTooltip("Adaptive tiers raise quality reduction when FPS drops below this", { delay = 0.3 })

local perfRefreshBtn = APTX:Button("Performance", "Refresh optimizer config", "refresh-cw", function()
    if not Opt then
        return
    end
    if op_e then
        if Opt.Disable then
            Opt.Disable()
        end
        if Opt.StopMap then
            Opt.StopMap()
        end
        if Opt.Counter then
            Opt.Counter("disable")
        end
        optConfigure()
        if Opt.Enable then
            Opt.Enable()
        end
        if mapCulling and Opt.StartMap then
            Opt.StartMap()
        end
        if showFps and Opt.Counter then
            Opt.Counter("enable")
        end
    else
        optConfigure()
    end
end)
perfRefreshBtn:SetTooltip("Reset and reapply all optimization settings", { delay = 0.3 })

perfCntr = APTX:Toggle("Performance", "Show floating FPS", "refresh-cw", false, function(state)
    showFps = state
    if state then
        if not op_e then
            showFps = false
            edit(perfCntr, { value = false })
            APTX:Notify({
                title = "Floating FPS",
                content = "Enable the optimizer first.",
                size = 0.9,
                ["topbar-icon"] = icon("alert-triangle"),
                ["content-icon"] = icon("info"),
                duration = 3,
                type = "warning",
            })
            return
        end
        if not requireOpt("Floating FPS") then
            showFps = false
            edit(perfCntr, { value = false })
            return
        end
        if Opt.Counter then
            Opt.Counter("enable")
        end
    else
        if Opt and Opt.Counter then
            Opt.Counter("disable")
        end
    end
end)
perfCntr:SetTooltip("Show a draggable floating FPS counter on screen", { delay = 0.3 })

perfMapToggle = APTX:Toggle("Performance", "Map Culling", "map", true, function(state)
    mapCulling = state
    if state then
        if not op_e then
            mapCulling = false
            edit(perfMapToggle, { value = false })
            APTX:Notify({
                title = "Map Culling",
                content = "Enable the optimizer first.",
                size = 0.9,
                ["topbar-icon"] = icon("alert-triangle"),
                ["content-icon"] = icon("info"),
                duration = 3,
                type = "warning",
            })
            return
        end
        if not requireOpt("Map Culling") then
            mapCulling = false
            edit(perfMapToggle, { value = false })
            return
        end
        if Opt.StartMap then
            Opt.StartMap()
        end
    else
        if Opt and Opt.StopMap then
            Opt.StopMap()
        end
    end
end)
perfMapToggle:SetTooltip("Hide and degrade map geometry outside the camera view", { delay = 0.3 })

perfTier = APTX:Slider("Performance", "Force Tier (0 = adaptive)", "layers", 0, 7, 0, function(v)
    if not op_e then
        APTX:Notify({
            title = "Tier",
            content = "Enable the optimizer first.",
            size = 0.9,
            ["topbar-icon"] = icon("alert-triangle"),
            ["content-icon"] = icon("info"),
            duration = 3,
            type = "warning",
        })
        return
    end
    if not requireOpt("Tier") then
        return
    end
    Opt.SetTier(v)
end)
perfTier:SetTooltip("Manually apply an optimization tier to verify the pipeline works", { delay = 0.3 })

APTX:Label("Performance", "Adaptive tiers")

cfgSlider("Recover margin", "trending-up", "recoverMargin", 0, 30, 10)
cfgSlider("Confirm samples", "activity", "confirmSamples", 1, 10, 3)
cfgSlider("Max tier", "bar-chart-2", "maxTier", 0, 7, 7)

APTX:Label("Performance", "Culling distances")

cfgSlider("Max visible distance", "maximize-2", "MaxVisibleDistance", 100, 2000, 500)
cfgSlider("Far distance", "move", "FarDistance", 50, 800, 200)
cfgSlider("FOV margin (deg)", "aperture", "FovMarginDeg", 0, 25, 5)
cfgSlider("Hidden delay", "clock", "HiddenDelay", 0, 100, 10, function(v) return v / 100 end, function(v) return math.floor(v * 100 + 0.5) end)
cfgSlider("Far delay", "clock", "FarDelay", 0, 100, 20, function(v) return v / 100 end, function(v) return math.floor(v * 100 + 0.5) end)

APTX:Label("Performance", "Quality reductions")

cfgSlider("Particle scale", "sparkles", "particleScale", 0, 100, 60, function(v) return v / 100 end, function(v) return math.floor(v * 100 + 0.5) end)
cfgSlider("Decal transparency", "image", "decalTransparency", 0, 100, 50, function(v) return v / 100 end, function(v) return math.floor(v * 100 + 0.5) end)
cfgSlider("Texture transparency", "image", "textureTransparency", 0, 100, 50, function(v) return v / 100 end, function(v) return math.floor(v * 100 + 0.5) end)
cfgSlider("Sound volume reduction", "volume-2", "soundVolumeReduction", 0, 100, 50, function(v) return v / 100 end, function(v) return math.floor(v * 100 + 0.5) end)

APTX:Label("Performance", "Culling switches")

cfgToggle("Frustum culling", "box", "UseFrustumCulling", true)
cfgToggle("Distance quality", "map", "UseDistanceQuality", true)
cfgToggle("Hide offscreen parts", "eye-off", "HideOffscreenParts", true)
cfgToggle("Disable offscreen shadows", "moon", "DisableOffscreenShadows", true)
cfgToggle("Hide offscreen decals", "image", "HideOffscreenDecals", true)
cfgToggle("Disable offscreen effects", "zap-off", "DisableOffscreenEffects", true)
cfgToggle("Disable offscreen sounds", "volume-x", "DisableOffscreenSounds", true)
cfgToggle("Disable far shadows", "moon", "DisableFarShadows", true)
cfgToggle("Disable far lights", "sun", "DisableFarLights", true)
cfgToggle("Disable far decals", "image", "DisableFarDecals", true)
cfgToggle("Pause far sounds", "volume-x", "PauseFarSounds", true)
cfgToggle("Optimize textures", "grid", "OptimizeTextures", false)
cfgToggle("Optimize world UI", "layout", "OptimizeWorldUI", false)

local perfHardReset = APTX:Button("Performance", "Revert ALL optimizations", "trash", function()
    if Opt and Opt.HardReset then
        pcall(Opt.HardReset)
    end
    op_e = false
    mapCulling = false
    showFps = false
    edit(perfToggle, { value = false })
    edit(perfMapToggle, { value = false })
    edit(perfCntr, { value = false })
    setValue(perfTier, 0)
    op_min = 30
    cfgState.targetFPS = 30
    setValue(targetFpsSlider, 30)
    for _, c in ipairs(perfControls) do
        local fb = c.fallback
        cfgState[c.cfgKey] = fb
        if c.kind == "toggle" then
            edit(c.obj, { value = fb and true or false })
        else
            setValue(c.obj, fb)
        end
        optSet(c.cfgKey, c.toCfg and c.toCfg(fb) or fb)
    end
    APTX:Notify({
        title = "Reverted",
        content = "All optimizations reverted and settings reset to defaults.",
        size = 0.9,
        ["topbar-icon"] = icon("check"),
        ["content-icon"] = icon("refresh-cw"),
        duration = 3,
        type = "info",
    })
end)
perfHardReset:SetTooltip("Force-restore every modified instance and reset all optimizer settings", { delay = 0.3 })

APTX:Label("Aesthetics", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Aesthetics", "Fonting Manager")
APTX:Label("Aesthetics", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Aesthetics", "Apply custom fonts to all GUI elements in-game")

local fontingStatusLabel = APTX:Label("Aesthetics", "Status: Inactive")
local fontingFontLabel = APTX:Label("Aesthetics", "Active Font: None")
local fontingCountLabel = APTX:Label("Aesthetics", "Affected Objects: 0")

local function updateFontingStatus()
    if not Fonting then
        fontingStatusLabel:SetText("Status: Unavailable")
        fontingFontLabel:SetText("Active Font: None")
        fontingCountLabel:SetText("Affected Objects: 0")
        return
    end
    local activeResult = Fonting.Active()
    local countResult = Fonting.Count()
    local trackingResult = Fonting.Tracking()
    if activeResult.ok then
        fontingStatusLabel:SetText("Status: Active (" .. (trackingResult.data and "Auto" or "Manual") .. ")")
        fontingFontLabel:SetText("Active Font: " .. tostring(activeResult.data))
    else
        fontingStatusLabel:SetText("Status: Inactive")
        fontingFontLabel:SetText("Active Font: None")
    end
    if countResult.ok then
        fontingCountLabel:SetText("Affected Objects: " .. tostring(countResult.data))
    end
end

local fontsFonting = {}
if Fonting and Fonting.List then
    local ctlog = Fonting.List()
    if ctlog.ok then
        fontsFonting = ctlog.data
    else
        warn("[APTX] Fonting: No se pudieron cargar las fuentes: " .. tostring(ctlog.message))
        fontsFonting = { "Error loading fonts" }
        fontingStatusLabel:SetText("Status: Error loading catalog")
    end
else
    fontsFonting = { "Fonting unavailable" }
end

local fontFonting = nil
local fontingAuto = false

local fontMenu = APTX:Menu("Aesthetics", "Select Font", "Select...", "type", fontsFonting, fontsFonting[1], function(ftn)
    fontFonting = trim(ftn)
    fontingFontLabel:SetText("Selected Font: " .. tostring(fontFonting))
end)
fontMenu:SetTooltip("Choose which font to apply to all GUI elements", { delay = 0.3 })

local fontingAutoToggle = APTX:Toggle("Aesthetics", "Auto-Apply to New Elements", "refresh-cw", false, function(state)
    fontingAuto = state
    if not Fonting or not Fonting.Auto then
        return
    end
    local result = Fonting.Auto(state)
    if result.ok then
        print("[APTX] Fonting Auto: " .. tostring(result.message))
        updateFontingStatus()
    else
        warn("[APTX] Fonting Auto Error: " .. tostring(result.message))
    end
end)
fontingAutoToggle:SetTooltip("Automatically apply the selected font to new GUI elements as they appear", { delay = 0.3 })

local fontingApplyBtn = APTX:Button("Aesthetics", "Apply Fonting", "play", function()
    if not Fonting or not Fonting.Apply then
        return
    end
    if not fontFonting then
        local notif = APTX:Notify({
            title = "Fonting",
            content = "Please select a font first.",
            size = 0.9,
            ["topbar-icon"] = icon("alert-triangle"),
            ["content-icon"] = icon("info"),
            buttons = {
                { label = "Okay", color = Color3.fromRGB(88, 101, 242), callback = function() notif:Destroy() end }
            },
            duration = 3,
            type = "warning"
        })
        return
    end
    local applyResult = Fonting.Apply(fontFonting)
    if applyResult.ok then
        print("[APTX] " .. tostring(applyResult.message))
        updateFontingStatus()
        local notif = APTX:Notify({
            title = "Fonting Applied",
            content = applyResult.message,
            size = 0.9,
            ["topbar-icon"] = icon("check"),
            ["content-icon"] = icon("info"),
            buttons = {
                { label = "Okay", color = Color3.fromRGB(88, 101, 242), callback = function() notif:Destroy() end }
            },
            duration = 4,
            type = "success"
        })
    else
        warn("[APTX] Fonting Error: " .. tostring(applyResult.message))
        local notif = APTX:Notify({
            title = "Fonting Error",
            content = applyResult.message,
            size = 0.9,
            ["topbar-icon"] = icon("alert-triangle"),
            ["content-icon"] = icon("info"),
            buttons = {
                { label = "Okay", color = Color3.fromRGB(237, 66, 69), callback = function() notif:Destroy() end }
            },
            duration = 4,
            type = "error"
        })
    end
end)
fontingApplyBtn:SetTooltip("Apply the selected font to all current GUI elements in the game", { delay = 0.3 })

local fontingRevertBtn = APTX:Button("Aesthetics", "Revert Fonting", "undo-ccw", function()
    if not Fonting or not Fonting.Revert then
        return
    end
    local revertResult = Fonting.Revert()
    if revertResult.ok then
        print("[APTX] " .. tostring(revertResult.message))
        updateFontingStatus()
        local notif = APTX:Notify({
            title = "Fonting Reverted",
            content = revertResult.message,
            size = 0.9,
            ["topbar-icon"] = icon("check"),
            ["content-icon"] = icon("info"),
            buttons = {
                { label = "Okay", color = Color3.fromRGB(88, 101, 242), callback = function() notif:Destroy() end }
            },
            duration = 3,
            type = "info"
        })
    else
        warn("[APTX] Fonting Revert Error: " .. tostring(revertResult.message))
    end
end)
fontingRevertBtn:SetTooltip("Restore all GUI elements to their original fonts", { delay = 0.3 })

APTX:Label("Aesthetics", "Available fonts: " .. tostring(#fontsFonting))
updateFontingStatus()

-- ======================= LIGHTING SECTION =======================
APTX:Label("Lighting", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Lighting", "Lighting Configurator")
APTX:Label("Lighting", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Lighting", "Adjust lighting properties in real time")

-- Lighting state
local lightingEnabled = false
local lightingLoop = nil
local lightingValues = {
    Technology = "ShadowMap",
    Brightness = 2,
    EnvironmentSpecularScale = 1,
    EnvironmentDiffuseScale = 1,
    GlobalShadows = true,
    ShadowSoftness = 0.5,
    ClockTime = 14,
}

-- Function to apply all lighting settings
local function applyLighting()
    if not lightingEnabled then return end
    pcall(function()
        Lighting.Technology = Enum.Technology[lightingValues.Technology]
        Lighting.Brightness = lightingValues.Brightness
        Lighting.EnvironmentSpecularScale = lightingValues.EnvironmentSpecularScale
        Lighting.EnvironmentDiffuseScale = lightingValues.EnvironmentDiffuseScale
        Lighting.GlobalShadows = lightingValues.GlobalShadows
        Lighting.ShadowSoftness = lightingValues.ShadowSoftness
        Lighting.ClockTime = lightingValues.ClockTime
    end)
end

-- Toggle to enable/disable lighting control
local lightingToggle = APTX:Toggle("Lighting", "Enable Lighting Control", "sun", false, function(state)
    lightingEnabled = state
    if state then
        -- Apply immediately and start loop
        applyLighting()
        if not lightingLoop then
            lightingLoop = RunService.Heartbeat:Connect(function()
                if lightingEnabled then
                    applyLighting()
                end
            end)
        end
        APTX:Notify({
            title = "Lighting Control",
            content = "Lighting will be applied every 0.5s automatically.",
            size = 0.9,
            ["topbar-icon"] = icon("check"),
            ["content-icon"] = icon("sun"),
            duration = 3,
            type = "success"
        })
    else
        -- Stop loop
        if lightingLoop then
            lightingLoop:Disconnect()
            lightingLoop = nil
        end
    end
end)
lightingToggle:SetTooltip("Enable/disable automatic lighting control (applies every 0.5s)")

-- Technology dropdown
local techOptions = {"Legacy", "Voxel", "ShadowMap", "Future"}
local techMenu = APTX:Menu("Lighting", "Technology", "Select...", "settings", techOptions, "ShadowMap", function(selected)
    lightingValues.Technology = selected
    if lightingEnabled then applyLighting() end
end)
techMenu:SetTooltip("Choose the lighting technology (Future gives best reflections)")

-- Brightness slider
local brightnessSlider = APTX:Slider("Lighting", "Brightness", "sun", 0, 10, 2, function(v)
    lightingValues.Brightness = v
    if lightingEnabled then applyLighting() end
end)
brightnessSlider:SetTooltip("Global brightness level")

-- EnvironmentSpecularScale slider
local specularSlider = APTX:Slider("Lighting", "Specular Scale", "sparkles", 0, 1, 1, function(v)
    lightingValues.EnvironmentSpecularScale = v
    if lightingEnabled then applyLighting() end
end)
specularSlider:SetTooltip("Intensity of reflections on metallic surfaces")

-- EnvironmentDiffuseScale slider
local diffuseSlider = APTX:Slider("Lighting", "Diffuse Scale", "sun", 0, 1, 1, function(v)
    lightingValues.EnvironmentDiffuseScale = v
    if lightingEnabled then applyLighting() end
end)
diffuseSlider:SetTooltip("Intensity of ambient diffuse lighting")

-- GlobalShadows toggle
local globalShadowsToggle = APTX:Toggle("Lighting", "Global Shadows", "moon", true, function(state)
    lightingValues.GlobalShadows = state
    if lightingEnabled then applyLighting() end
end)
globalShadowsToggle:SetTooltip("Enable or disable all global shadows")

-- ShadowSoftness slider
local shadowSoftnessSlider = APTX:Slider("Lighting", "Shadow Softness", "aperture", 0, 10, 0.5, function(v)
    lightingValues.ShadowSoftness = v
    if lightingEnabled then applyLighting() end
end)
shadowSoftnessSlider:SetTooltip("Softness of shadow edges (higher = softer)")

-- ClockTime slider
local clockTimeSlider = APTX:Slider("Lighting", "Clock Time", "clock", 0, 24, 14, function(v)
    lightingValues.ClockTime = v
    if lightingEnabled then applyLighting() end
end)
clockTimeSlider:SetTooltip("Time of day (0-24 hours)")

-- Reset Lighting button
local resetLightingBtn = APTX:Button("Lighting", "Reset to Defaults", "refresh-cw", function()
    -- Reset values
    lightingValues.Technology = "ShadowMap"
    lightingValues.Brightness = 2
    lightingValues.EnvironmentSpecularScale = 1
    lightingValues.EnvironmentDiffuseScale = 1
    lightingValues.GlobalShadows = true
    lightingValues.ShadowSoftness = 0.5
    lightingValues.ClockTime = 14
    
    -- Update UI
    techMenu:SetValue("ShadowMap")
    brightnessSlider:SetValue(2)
    specularSlider:SetValue(1)
    diffuseSlider:SetValue(1)
    globalShadowsToggle:SetValue(true)
    shadowSoftnessSlider:SetValue(0.5)
    clockTimeSlider:SetValue(14)
    
    if lightingEnabled then applyLighting() end
    
    APTX:Notify({
        title = "Lighting Reset",
        content = "All lighting properties restored to default values.",
        size = 0.9,
        ["topbar-icon"] = icon("check"),
        ["content-icon"] = icon("refresh-cw"),
        duration = 3,
        type = "info"
    })
end)
resetLightingBtn:SetTooltip("Reset all lighting controls to their default values")

APTX:Label("Lighting", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
-- ======================= END LIGHTING SECTION =======================

APTX:Label("Speed", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Speed", "Speed Modifications")
APTX:Label("Speed", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Speed", "Select speed type and set your multiplier")

local speedType = "TP Walk"
local speedValue = 0.1
local speedConnection = nil

local function clearSpeed()
    if speedConnection then
        speedConnection:Disconnect()
        speedConnection = nil
    end
    if force then
        force:Destroy()
        force = nil
    end
    if speedLinearVel then
        speedLinearVel:Destroy()
        speedLinearVel = nil
    end
    if speedBodyVel then
        speedBodyVel:Destroy()
        speedBodyVel = nil
    end
    if _G._speedAttach then
        _G._speedAttach:Destroy()
        _G._speedAttach = nil
    end
end

local function applySpeed()
    clearSpeed()
    local char = player.Character
    if not char then
        return
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then
        return
    end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then
        return
    end
    if speedType == "TP Walk" then
        speedConnection = RunService.Heartbeat:Connect(function(delta)
            if not (char and hum and hum.Parent and hrp and hrp.Parent) then
                clearSpeed()
                return
            end
            if hum.MoveDirection.Magnitude > 0 then
                hrp.CFrame = hrp.CFrame + hum.MoveDirection * speedValue * 16 * delta
            end
        end)
    elseif speedType == "VectorForce" then
        local att = Instance.new("Attachment")
        att.Name = "SpeedAttachment"
        att.Parent = hrp
        _G._speedAttach = att
        force = Instance.new("VectorForce")
        force.Name = "SpeedVectorForce"
        force.Attachment0 = att
        force.RelativeTo = Enum.ActuatorRelativeTo.World
        force.Parent = hrp
        speedConnection = RunService.Heartbeat:Connect(function()
            if not (char and hum and hum.Parent and hrp and hrp.Parent) then
                clearSpeed()
                return
            end
            if hum.MoveDirection.Magnitude > 0 then
                force.Force = hum.MoveDirection * (speedValue * 2000)
            else
                force.Force = Vector3.zero
            end
        end)
    elseif speedType == "LinearVelocity" then
        local att = Instance.new("Attachment")
        att.Name = "SpeedAttachment"
        att.Parent = hrp
        _G._speedAttach = att
        speedLinearVel = Instance.new("LinearVelocity")
        speedLinearVel.Name = "SpeedLinearVelocity"
        speedLinearVel.Attachment0 = att
        speedLinearVel.RelativeTo = Enum.ActuatorRelativeTo.World
        speedLinearVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        speedLinearVel.Parent = hrp
        speedConnection = RunService.Heartbeat:Connect(function()
            if not (char and hum and hum.Parent and hrp and hrp.Parent) then
                clearSpeed()
                return
            end
            if hum.MoveDirection.Magnitude > 0 then
                speedLinearVel.VectorVelocity = hum.MoveDirection * speedValue * 16
            else
                speedLinearVel.VectorVelocity = Vector3.zero
            end
        end)
    elseif speedType == "AssemblyLinearVelocity" then
        speedConnection = RunService.Heartbeat:Connect(function(delta)
            if not (char and hum and hum.Parent and hrp and hrp.Parent) then
                clearSpeed()
                return
            end
            if hum.MoveDirection.Magnitude > 0 then
                hrp.AssemblyLinearVelocity = hum.MoveDirection * speedValue * 16
            else
                hrp.AssemblyLinearVelocity = Vector3.zero
            end
        end)
    elseif speedType == "BodyVelocity" then
        speedBodyVel = Instance.new("BodyVelocity")
        speedBodyVel.Name = "SpeedBodyVelocity"
        speedBodyVel.MaxForce = Vector3.new(4000, 0, 4000)
        speedBodyVel.P = 1250
        speedBodyVel.Parent = hrp
        speedConnection = RunService.Heartbeat:Connect(function()
            if not (char and hum and hum.Parent and hrp and hrp.Parent) then
                clearSpeed()
                return
            end
            if hum.MoveDirection.Magnitude > 0 then
                speedBodyVel.Velocity = hum.MoveDirection * speedValue * 16
            else
                speedBodyVel.Velocity = Vector3.zero
            end
        end)
    end
end

local speedTypeMenu = APTX:Menu("Speed", "Speed Type", "Select...", "star", {
    "TP Walk",
    "VectorForce",
    "LinearVelocity",
    "AssemblyLinearVelocity",
    "BodyVelocity"
}, "TP Walk", function(selected)
    speedType = trim(selected)
    clearSpeed()
end)
speedTypeMenu:SetTooltip("Choose how speed is applied to your character", { delay = 0.3 })

local speedInput = APTX:Input("Speed", "Speed Multiplier", "edit", "Recommended 0.1 - 1.0", function(text)
    local val = tonumber(text)
    if val and val >= 0 then
        speedValue = val
    end
end)
speedInput:SetTooltip("Enter the speed boost value (e.g. 0.1 = +10%, 0.5 = +50%)", { delay = 0.3 })

local speedSetBtn = APTX:Button("Speed", "Set Speed", "play", function()
    applySpeed()
end)
speedSetBtn:SetTooltip("Apply the selected speed type with your multiplier value", { delay = 0.3 })

local speedClearBtn = APTX:Button("Speed", "Clear Speed", "x", function()
    clearSpeed()
end)
speedClearBtn:SetTooltip("Remove all speed effects and reset character to defaults", { delay = 0.3 })

APTX:Label("Speed", "Speed cannot be automatically turned off by the game")

APTX:Label("Player", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Player", "Player Modifications")
APTX:Label("Player", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")

local playerInfJumpConn = nil

local function setInfJump(state)
    if state then
        if not playerInfJumpConn then
            playerInfJumpConn = UserInputService.JumpRequest:Connect(function()
                if player.Character and player.Character:FindFirstChild("Humanoid") then
                    player.Character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end)
        end
    else
        if playerInfJumpConn then
            playerInfJumpConn:Disconnect()
            playerInfJumpConn = nil
        end
    end
end

local playerInfJump = APTX:Toggle("Player", "Infinite Jump", "arrow-up", false, function(state)
    setInfJump(state)
    local notif = APTX:Notify({
        title = "Infinite Jump",
        content = state and "Infinite Jump enabled! Press Space to fly high." or "Infinite Jump disabled.",
        size = 0.9,
        ["topbar-icon"] = icon("arrow-up"),
        ["content-icon"] = icon("info"),
        buttons = {
            { label = "Okay", color = Color3.fromRGB(88, 101, 242), callback = function() notif:Destroy() end }
        },
        duration = 4,
        type = state and "success" or "info"
    })
end)
playerInfJump:SetTooltip("Hold Space to jump repeatedly without touching the ground", { delay = 0.3 })

local fullbrightState = false

local function setFullbright(state)
    fullbrightState = state
    if state then
        game.Lighting.Brightness = 2
        game.Lighting.ClockTime = 14
        game.Lighting.FogEnd = 100000
        game.Lighting.GlobalShadows = false
        game.Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
    else
        game.Lighting.Brightness = 1
        game.Lighting.ClockTime = 12
        game.Lighting.FogEnd = 100000
        game.Lighting.GlobalShadows = true
        game.Lighting.OutdoorAmbient = Color3.fromRGB(70, 70, 70)
    end
end

local playerBright = APTX:Toggle("Player", "Fullbright", "sun", false, function(state)
    setFullbright(state)
end)
playerBright:SetTooltip("Remove all shadows and brighten the entire map for better visibility", { delay = 0.3 })

local function setFov(value)
    pcall(function()
        Workspace.CurrentCamera.FieldOfView = value
    end)
end

local playerFov = APTX:Slider("Player", "FOV", "camera", 70, 120, 70, function(value)
    setFov(value)
end)
playerFov:SetTooltip("Adjust the camera's field of view (70 = default, 120 = wide)", { delay = 0.3 })

APTX:Label("Survivors", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Survivors", "Survivor Assist")
APTX:Label("Survivors", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Survivors", "Auto-aim & utility assists for Survivor team")

local automc = false
local automcLoop = nil
local mcstarted = false
local ready = true
local inside = false
local mh = false

local function isMetalCh()
    local ok, result = pcall(function()
        local dmr = Workspace.Players:WaitForChild(player.Name, 5)
        return dmr and dmr:GetAttribute("DamageReduction") == 1
    end)
    return ok and result == true
end

local function mheal()
    local selected = nil
    for _, p in ipairs(Players:GetPlayers()) do
        local obj = Workspace:FindFirstChild("Players") and Workspace.Players:FindFirstChild(p.Name)
        if obj then
            local charAttr = obj:GetAttribute("Character")
            if charAttr == "Eggman" then
                selected = p
                break
            elseif charAttr == "Tails" and not selected then
                selected = p
            end
        end
    end
    if not selected then
        return
    end
    sitTeleport(selected, CFrame.new(0, 0, 5))
end

local function tpexe()
    local selected = nil
    for _, p in ipairs(Players:GetPlayers()) do
        local obj = Workspace:FindFirstChild("Players") and Workspace.Players:FindFirstChild(p.Name)
        if obj and obj:GetAttribute("Team") == "EXE" then
            selected = p
            break
        end
    end
    if not selected then
        return
    end
    sitTeleport(selected, CFrame.new(0, 0, 5))
end

local function startAutomc()
    if automcLoop then
        automcLoop:Disconnect()
    end
    automcLoop = RunService.Heartbeat:Connect(function()
        if not automc then
            automcLoop:Disconnect()
            automcLoop = nil
            return
        end
        if not exe then
            return
        end
        local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local exeRoot = exe.Character and exe.Character:FindFirstChild("HumanoidRootPart")
        if not myRoot or not exeRoot then
            return
        end
        local dist = (myRoot.Position - exeRoot.Position).Magnitude
        if getChar() ~= "MetalSonic" and not isMetalCh() then
            return
        end
        if dist <= 20 and mh then
            if not inside then
                inside = true
                if ready and not connections.sit then
                    ready = false
                    tpexe()
                    task.delay(5, function()
                        ready = true
                    end)
                end
            end
        else
            inside = false
        end
    end)
end

local survStun = APTX:Toggle("Survivors", "Auto metalsonic stun", "send", false, function(state)
    texe = state
end)
survStun:SetTooltip("Press Q (or L1) near EXE to automatically stun them", { delay = 0.3 })

local survHeal = APTX:Toggle("Survivors", "Auto metalsonic eggman heal", "redo", false, function(state)
    mhealing = state
end)
survHeal:SetTooltip("Press E (or R1) near Eggman/Tails to auto-heal as MetalSonic", { delay = 0.3 })

local survHitbox = APTX:Toggle("Survivors", "Metalsonic Charge hitbox", "calculator", false, function(state)
    automc = state
    if not mcstarted then
        startAutomc()
        mcstarted = true
    end
end)
survHitbox:SetTooltip("Auto-target EXE within 20 studs when playing as MetalSonic", { delay = 0.3 })

APTX:Label("Killers", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Killers", "Killer Utilities")
APTX:Label("Killers", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Killers", "Auto-win minigames & charge assists for Killer team")

local killSilverState = false
local s = nil

local function setKillSilver(state)
    killSilverState = state
    if s then
        s:Disconnect()
        s = nil
    end
    if not state then
        return
    end
    task.spawn(function()
        local character = Workspace.Players:WaitForChild(player.Name, 10)
        if not character or not killSilverState then
            return
        end
        local function escape()
            for i = 1, 20 do
                if not killSilverState then
                    break
                end
                if not character:FindFirstChildWhichIsA("Highlight") then
                    break
                end
                pcall(function()
                    mouse2click()
                end)
                pcall(function()
                    mouse1click()
                end)
                task.wait(0.1)
            end
        end
        local function onAdd(child)
            if killSilverState and child:IsA("Highlight") then
                escape()
            end
        end
        s = character.ChildAdded:Connect(onAdd)
    end)
end

local killSilver = APTX:Toggle("Killers", "Auto Silver Minigame", "wind", false, function(state)
    setKillSilver(state)
end)
killSilver:SetTooltip("Automatically click Silver's skill check highlights to win the minigame", { delay = 0.3 })

local chargeAllStop = nil

local killChargeAll = APTX:Toggle("Killers", "Charge ALL", "check", false, function(state)
    if state then
        if tpeve then
            chargeAllStop = tpeve(0.5, Players:GetPlayers())
        end
    else
        if chargeAllStop then
            pcall(chargeAllStop)
            chargeAllStop = nil
        end
    end
end)
killChargeAll:SetTooltip("Unleash a charge attack on every player in the server", { delay = 0.3 })

local function xcharge()
    local survivors = {}
    for _, p in ipairs(Players:GetPlayers()) do
        local obj = Workspace:FindFirstChild("Players") and Workspace.Players:FindFirstChild(p.Name)
        if obj and obj:GetAttribute("Team") == "Survivor" then
            table.insert(survivors, p)
        end
    end
    if #survivors == 0 then
        return
    end
    local selected = survivors[math.random(1, #survivors)]
    sitTeleport(selected, CFrame.new(0, 0, 5))
end

local killAutoCharge = APTX:Toggle("Killers", "Auto 2011x charge", "send", false, function(state)
    xchr = state
end)
killAutoCharge:SetTooltip("Press E (or R1) as 2011x to auto-charge toward survivors", { delay = 0.3 })

APTX:Label("Utilities", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Utilities", "Utility Tools")
APTX:Label("Utilities", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Utilities", "Flight, character selection & misc tools")

local flyspeed = 1
local flystate = false
local flyKeybind = nil
local listening = false

local function setFly(state)
    flystate = state
    if flystate then
        if fly and fly.Mobile then
            fly:Mobile(flyspeed)
        end
    else
        if unfly and unfly.Mobile then
            unfly:Mobile()
        end
    end
end

local function toggleFly()
    setFly(not flystate)
end

local utilKeybind = APTX:Button("Utilities", "Set Fly Keybind", "key", function()
    if listening then
        return
    end
    listening = true
end)
utilKeybind:SetTooltip("Click then press any key to bind the fly toggle keybind", { delay = 0.3 })

local utilFlySpeed = APTX:Input("Utilities", "Fly Speed", "edit", "Recommended 1 - 3", function(text)
    flyspeed = tonumber(text) or 1
    if flystate and fly and fly.Mobile then
        fly:Mobile(flyspeed)
    end
end)
utilFlySpeed:SetTooltip("Set how fast you move while flying (1 = normal, 3 = fast)", { delay = 0.3 })

local utilFly = APTX:Toggle("Utilities", "Fly", "cloud", false, function(state)
    setFly(state)
end)
utilFly:SetTooltip("Enable or disable flight mode to move freely through the map", { delay = 0.3 })

local utilAutoChar = APTX:Toggle("Utilities", "Auto Select Character", "check", false, function(state)
    chractive = state
end)
utilAutoChar:SetTooltip("Automatically vote for your chosen character when a new round starts", { delay = 0.3 })

local utilCharMenu = APTX:Menu("Utilities", "Select Character", "Select...", "user", {
    "MetalSonic",
    "Eggman",
    "Sonic",
    "Amy",
    "Shadow",
    "Silver",
    "Blaze",
    "Cream",
    "Tails",
    "Knuckles"
}, "Sonic", function(selected)
    chr = trim(selected)
    print("[APTX] Character selected:", chr)
end)
utilCharMenu:SetTooltip("Pick which character to auto-select when Auto Select is enabled", { delay = 0.3 })

APTX:Label("Server", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Server", "Server Information")
APTX:Label("Server", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")

local plr = Players.LocalPlayer
local serverName = "Unknown"
pcall(function()
    serverName = MarketplaceService:GetProductInfo(game.PlaceId).Name or "Unknown"
end)

local serverJobIdLabel = APTX:Label("Server", "Job ID: " .. tostring(game.JobId))
local plIdLabel = APTX:Label("Server", "Place ID: " .. tostring(game.PlaceId))
local serverPlayersLabel = APTX:Label("Server", "Players: " .. tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers))
local serverPingLabel = APTX:Label("Server", "Ping: 0 ms")
local serverTimeLabel = APTX:Label("Server", "Server Time: 0s")
local serverNameLabel = APTX:Label("Server", "Server: " .. serverName)

APTX:Label("Server", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Server", "Server Actions")
APTX:Label("Server", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")

local serverJoinInput = APTX:Input("Server", "Join by JobID", "edit", "Enter Job ID...", function(text)
    text = trim(text)
    if text and #text > 0 then
        local success, err = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, text, plr)
        end)
        if not success then
            warn("[APTX] Error joining server:", err)
        end
    end
end)
serverJoinInput:SetTooltip("Paste a server's Job ID and press Enter to teleport to that server", { delay = 0.3 })

local serverRejoin = APTX:Button("Server", "Rejoin Server", "refresh-cw", function()
    pcall(function()
        TeleportService:Teleport(game.PlaceId, plr)
    end)
end)
serverRejoin:SetTooltip("Leave the current server and join a fresh instance of the same place", { delay = 0.3 })

local serverCopyJob = APTX:Button("Server", "Copy Job ID", "copy", function()
    if setclipboard then
        setclipboard(game.JobId)
    end
end)
serverCopyJob:SetTooltip("Copy the current server's unique Job ID to your clipboard", { delay = 0.3 })

local serverCopyPlace = APTX:Button("Server", "Copy Place ID", "copy", function()
    if setclipboard then
        setclipboard(tostring(game.PlaceId))
    end
end)
serverCopyPlace:SetTooltip("Copy the current game's Place ID to your clipboard", { delay = 0.3 })

task.spawn(function()
    while task.wait(2) do
        if not isRunning() then
            break
        end
        pcall(function()
            local ping = math.floor(plr:GetNetworkPing() * 1000)
            local playerCount = #Players:GetPlayers()
            local maxPlayers = Players.MaxPlayers
            local serverTime = math.floor(Workspace.DistributedGameTime)
            local hours = math.floor(serverTime / 3600)
            local minutes = math.floor((serverTime % 3600) / 60)
            local seconds = serverTime % 60
            local timeStr = string.format("%02d:%02d:%02d", hours, minutes, seconds)
            if serverPingLabel then
                serverPingLabel:SetText("Ping: " .. ping .. " ms")
            end
            if serverPlayersLabel then
                serverPlayersLabel:SetText("Players: " .. playerCount .. "/" .. maxPlayers)
            end
            if serverTimeLabel then
                serverTimeLabel:SetText("Server Time: " .. timeStr)
            end
        end)
    end
end)

-- ======================= SAVE/LOAD CONFIG =======================
local function saveSettings()
    configBatch(function()
        configSet("autoLoad", configAutoLoad)
        configSet("performance.optimizerEnabled", op_e)
        configSet("performance.minFPS", op_min)
        configSet("performance.mapCulling", mapCulling)
        configSet("performance.showFps", showFps)
        for _, c in ipairs(perfControls) do
            configSet(c.saveKey, cfgState[c.cfgKey])
        end
        configSet("speed.type", speedType)
        configSet("speed.value", speedValue)
        configSet("player.infiniteJump", playerInfJumpConn ~= nil)
        configSet("player.fullbright", fullbrightState)
        configSet("player.fov", getValue(playerFov) or 70)
        configSet("survivors.autoStun", texe)
        configSet("survivors.autoHeal", mhealing)
        configSet("survivors.chargeHitbox", automc)
        configSet("killers.autoSilver", killSilverState)
        configSet("killers.autoCharge", xchr)
        configSet("utilities.flySpeed", flyspeed)
        configSet("utilities.autoSelectChar", chractive)
        configSet("utilities.selectedChar", chr)
        configSet("utilities.flyKeybind", flyKeybind and tostring(flyKeybind.Name or flyKeybind) or nil)

        -- Save lighting settings
        configSet("lighting.enabled", lightingEnabled)
        configSet("lighting.technology", lightingValues.Technology)
        configSet("lighting.brightness", lightingValues.Brightness)
        configSet("lighting.specularScale", lightingValues.EnvironmentSpecularScale)
        configSet("lighting.diffuseScale", lightingValues.EnvironmentDiffuseScale)
        configSet("lighting.globalShadows", lightingValues.GlobalShadows)
        configSet("lighting.shadowSoftness", lightingValues.ShadowSoftness)
        configSet("lighting.clockTime", lightingValues.ClockTime)
    end)
    APTX:Notify({
        title = "Config Saved",
        content = "All settings have been saved to disk.",
        size = 0.9,
        ["topbar-icon"] = icon("check"),
        ["content-icon"] = icon("save"),
        duration = 3,
        type = "success"
    })
end

local function loadSettings()
    configBatch(function()
        if configHas("autoLoad") then
            configAutoLoad = configGet("autoLoad") == true
            edit(autoLoadToggle, { value = configAutoLoad })
        end
        if configHas("performance.optimizerEnabled") then
            op_e = configGet("performance.optimizerEnabled") == true
            edit(perfToggle, { value = op_e })
        end
        if configHas("performance.minFPS") then
            op_min = tonumber(configGet("performance.minFPS")) or op_min
            cfgState.targetFPS = op_min
            setValue(targetFpsSlider, op_min)
        end
        if configHas("performance.mapCulling") then
            mapCulling = configGet("performance.mapCulling") == true
            edit(perfMapToggle, { value = mapCulling })
        end
        if configHas("performance.showFps") then
            showFps = configGet("performance.showFps") == true
            edit(perfCntr, { value = showFps })
        end
        for _, c in ipairs(perfControls) do
            if configHas(c.saveKey) then
                local v = configGet(c.saveKey)
                if v ~= nil then
                    cfgState[c.cfgKey] = v
                    if c.kind == "toggle" then
                        edit(c.obj, { value = v and true or false })
                    else
                        setValue(c.obj, v)
                    end
                    optSet(c.cfgKey, c.toCfg and c.toCfg(v) or v)
                end
            end
        end
        if op_e then
            optConfigure()
            if Opt and Opt.Enable then
                Opt.Enable()
            end
            if mapCulling and Opt and Opt.StartMap then
                Opt.StartMap()
            end
            if showFps and Opt and Opt.Counter then
                Opt.Counter("enable")
            end
        else
            if Opt then
                if Opt.Disable then
                    Opt.Disable()
                end
                if Opt.StopMap then
                    Opt.StopMap()
                end
                if Opt.Counter then
                    Opt.Counter("disable")
                end
            end
        end
        if configHas("speed.type") then
            speedType = configGet("speed.type") or speedType
            edit(speedTypeMenu, { selected = speedType })
        end
        if configHas("speed.value") then
            speedValue = tonumber(configGet("speed.value")) or speedValue
            setValue(speedInput, tostring(speedValue))
        end
        if configHas("player.infiniteJump") then
            local v = configGet("player.infiniteJump") == true
            setInfJump(v)
            edit(playerInfJump, { value = v })
        end
        if configHas("player.fullbright") then
            local v = configGet("player.fullbright") == true
            setFullbright(v)
            edit(playerBright, { value = v })
        end
        if configHas("player.fov") then
            local fov = tonumber(configGet("player.fov")) or 70
            setFov(fov)
            setValue(playerFov, fov)
        end
        if configHas("survivors.autoStun") then
            texe = configGet("survivors.autoStun") == true
            edit(survStun, { value = texe })
        end
        if configHas("survivors.autoHeal") then
            mhealing = configGet("survivors.autoHeal") == true
            edit(survHeal, { value = mhealing })
        end
        if configHas("survivors.chargeHitbox") then
            automc = configGet("survivors.chargeHitbox") == true
            edit(survHitbox, { value = automc })
            if automc and not mcstarted then
                startAutomc()
                mcstarted = true
            end
        end
        if configHas("killers.autoSilver") then
            local v = configGet("killers.autoSilver") == true
            setKillSilver(v)
            edit(killSilver, { value = v })
        end
        if configHas("killers.autoCharge") then
            xchr = configGet("killers.autoCharge") == true
            edit(killAutoCharge, { value = xchr })
        end
        if configHas("utilities.flySpeed") then
            flyspeed = tonumber(configGet("utilities.flySpeed")) or 1
            setValue(utilFlySpeed, tostring(flyspeed))
            if flystate and fly and fly.Mobile then
                fly:Mobile(flyspeed)
            end
        end
        if configHas("utilities.autoSelectChar") then
            chractive = configGet("utilities.autoSelectChar") == true
            edit(utilAutoChar, { value = chractive })
        end
        if configHas("utilities.selectedChar") then
            chr = configGet("utilities.selectedChar") or chr
            edit(utilCharMenu, { selected = chr })
        end
        if configHas("utilities.flyKeybind") then
            local keyName = configGet("utilities.flyKeybind")
            if keyName then
                local success, keyCode = pcall(function()
                    return Enum.KeyCode[keyName]
                end)
                if success and keyCode then
                    flyKeybind = keyCode
                end
            end
        end

        -- Load lighting settings
        if configHas("lighting.enabled") then
            local enabled = configGet("lighting.enabled") == true
            lightingEnabled = enabled
            edit(lightingToggle, { value = enabled })
            if enabled then
                if not lightingLoop then
                    lightingLoop = RunService.Heartbeat:Connect(function()
                        if lightingEnabled then
                            applyLighting()
                        end
                    end)
                end
            end
        end
        if configHas("lighting.technology") then
            local tech = configGet("lighting.technology")
            lightingValues.Technology = tech
            techMenu:SetValue(tech)
        end
        if configHas("lighting.brightness") then
            local bri = tonumber(configGet("lighting.brightness")) or 2
            lightingValues.Brightness = bri
            brightnessSlider:SetValue(bri)
        end
        if configHas("lighting.specularScale") then
            local val = tonumber(configGet("lighting.specularScale")) or 1
            lightingValues.EnvironmentSpecularScale = val
            specularSlider:SetValue(val)
        end
        if configHas("lighting.diffuseScale") then
            local val = tonumber(configGet("lighting.diffuseScale")) or 1
            lightingValues.EnvironmentDiffuseScale = val
            diffuseSlider:SetValue(val)
        end
        if configHas("lighting.globalShadows") then
            local val = configGet("lighting.globalShadows") == true
            lightingValues.GlobalShadows = val
            globalShadowsToggle:SetValue(val)
        end
        if configHas("lighting.shadowSoftness") then
            local val = tonumber(configGet("lighting.shadowSoftness")) or 0.5
            lightingValues.ShadowSoftness = val
            shadowSoftnessSlider:SetValue(val)
        end
        if configHas("lighting.clockTime") then
            local val = tonumber(configGet("lighting.clockTime")) or 14
            lightingValues.ClockTime = val
            clockTimeSlider:SetValue(val)
        end
        if lightingEnabled then
            applyLighting()
        end
    end)
    APTX:Notify({
        title = "Config Loaded",
        content = "All saved settings have been restored.",
        size = 0.9,
        ["topbar-icon"] = icon("check"),
        ["content-icon"] = icon("upload"),
        duration = 3,
        type = "success"
    })
end

APTX:Label("Config", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Config", "Configuration Manager")
APTX:Label("Config", "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
APTX:Label("Config", "Save and load all your settings across sessions")

autoLoadToggle = APTX:Toggle("Config", "Auto Load Config", "refresh-cw", false, function(state)
    configAutoLoad = state
    configSet("autoLoad", state)
end)
autoLoadToggle:SetTooltip("Automatically load saved settings when the script runs", { delay = 0.3 })

local configSaveBtn = APTX:Button("Config", "Save Config", "save", function()
    saveSettings()
end)
configSaveBtn:SetTooltip("Save all current toggle states, sliders, and selections to disk", { delay = 0.3 })

local configLoadBtn = APTX:Button("Config", "Load Config", "upload", function()
    loadSettings()
end)
configLoadBtn:SetTooltip("Restore all saved settings from disk and apply them", { delay = 0.3 })

local configResetBtn = APTX:Button("Config", "Reset Config", "trash", function()
    if Config and Config.reset then
        Config.reset()
    end
    configAutoLoad = false
    edit(autoLoadToggle, { value = false })
    APTX:Notify({
        title = "Config Reset",
        content = "All saved configuration has been erased.",
        size = 0.9,
        ["topbar-icon"] = icon("check"),
        ["content-icon"] = icon("trash"),
        duration = 3,
        type = "info"
    })
end)
configResetBtn:SetTooltip("Delete all saved configuration data from disk", { delay = 0.3 })

task.spawn(function()
    task.wait(1)
    pcall(function()
        if Config and Config.getOrDefault and Config.getOrDefault("autoLoad", false) then
            configAutoLoad = true
            edit(autoLoadToggle, { value = true })
            loadSettings()
        end
    end)
end)

task.spawn(function()
    while task.wait(10) do
        if not isRunning() then
            break
        end
        exe = findExePlayer()
    end
end)

local listenerRefs = {}

pcall(function()
    listenerRefs.stateChanged = Workspace.GameProperties.State.Changed:Connect(function(value)
        task.spawn(function()
            task.wait(7)
            if value == "SEC" and chractive then
                pcall(function()
                    ReplicatedStorage:WaitForChild("Remotes", 5):WaitForChild("Voted", 5):FireServer(chr)
                end)
            end
        end)
    end)
end)

listenerRefs.inputBegan = UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end
    if input.KeyCode == Enum.KeyCode.Unknown then
        return
    end
    local key = input.KeyCode
    if listening then
        flyKeybind = key
        listening = false
        return
    end
    if flyKeybind and key == flyKeybind then
        toggleFly()
    end
    local state = gameState()
    if state ~= "ING" and state ~= "80s" then
        return
    end
    local char = getChar()
    if (key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonL1) and texe then
        if char == "Sonic" or char == "MetalSonic" then
            task.spawn(function()
                task.wait(1.5)
                tpexe()
            end)
        end
    end
    if (key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonL1) and texe and char == "MetalSonic" then
        task.spawn(function()
            local cd = tonumber(getCooldown(1))
            if cd == 0 then
                mh = true
                task.wait(10)
                mh = false
            end
        end)
    end
    if (key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonR1) and xchr and char == "2011x" then
        task.spawn(function()
            task.wait(3)
            xcharge()
        end)
    end
    if (key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonR1) and xchr and char == "MetalSonic" then
        mheal()
    end
end)

local function cleanupAll()
    _running = false
    disconnectAll()
    for _, conn in pairs(listenerRefs) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    listenerRefs = {}
    if automcLoop then
        automcLoop:Disconnect()
        automcLoop = nil
    end
    setInfJump(false)
    setKillSilver(false)
    clearSpeed()
    setFullbright(false)
    if flystate then
        flystate = false
        if unfly and unfly.Mobile then
            pcall(function()
                unfly:Mobile()
            end)
        end
    end
    if Fonting and Fonting.Auto then
        pcall(function()
            Fonting.Auto(false)
        end)
    end
    if lightingLoop then
        lightingLoop:Disconnect()
        lightingLoop = nil
    end
    if APTX and APTX.Destroy then
        pcall(function()
            APTX:Destroy()
        end)
    end
    if Opt then
        if Opt.HardReset then
            pcall(Opt.HardReset)
        else
            if Opt.Disable then
                pcall(Opt.Disable)
            end
            if Opt.Counter then
                pcall(Opt.Counter, "disable")
            end
            if Opt.StopAll then
                pcall(Opt.StopAll)
            elseif Opt.Stop then
                pcall(Opt.Stop)
            end
        end
    end
    if _G.tpevesit then
        pcall(function()
            _G.tpevesit:Disconnect()
        end)
        _G.tpevesit = nil
    end
    if chargeAllStop then
        pcall(chargeAllStop)
        chargeAllStop = nil
    end
    _G.player = nil
end

_G.APTX_cleanup = cleanupAll