local Config = nil
local APTX = nil
local StaminaModule = nil

local staminaEnabled = false
local staminaInputs = {}
local checkConnection = nil
local STAMINA_FIELDS = { "MaxStamina", "StaminaGain", "StaminaLoss", "SprintSpeed" }

local veeEnabled, killersEnabled, daggerEnabled, aimbotEnabled, autoblockEnabled

local uiToggles = {}
local uiInputs = {}
local uiMenus = {}

local daggerInputs = {}
local killersInputs = {}
local autoblockInputs = {}
local aimbotInputs = {}

local function loadModule(url)
    print("═══════════════════════════════════════════")
    print("  LOADING MODULE")
    print("  URL: ", url)
    print("═══════════════════════════════════════════")

    local success, result = pcall(function()
        local content = game:HttpGet(url)
        if not content or content == "" then
            error("Empty response from server")
        end

        local fn, compileErr = loadstring(content)
        if not fn then
            error("Compilation error: " .. tostring(compileErr))
        end

        return fn()
    end)

    if not success then
        warn("✗ Error loading module:")
        warn("      " .. tostring(result))
        print("═══════════════════════════════════════════")
        return nil
    end

    print("✓ Module loaded successfully")
    print("  Return type: ", type(result))

    if type(result) == "table" then
        local keys = {}
        for k, v in pairs(result) do
            table.insert(keys, tostring(k) .. " (" .. type(v) .. ")")
        end
        print("  Keys found: ", table.concat(keys, ", "))
    end

    return result
end

local function setRecording(state)
    if type(APTX.Recording) == "function" then
        APTX:Recording(state)
    else
        warn("[APTX] Recording API missing — push the updated main.lua")
    end
end

print("═══════════════════════════════════════════")
print("  LOADING APTX FORSAKEN MODULES")
print("═══════════════════════════════════════════")

local BASE_URL = "https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/scripts"
local CFG_OPTS = { folder = "APTX", file = "forsaken.json", autoSave = true }

APTX = loadModule(BASE_URL .. "/main.lua")
if not APTX then
    warn("Failed to load APTX core module")
    return
end

pcall(function()
    APTX:Config("APTX — Forsaken", true, true, CFG_OPTS)
end)

if type(APTX.Config) == "table" and type(APTX.Config.get) == "function" then
    Config = APTX.Config
else
    Config = loadModule(BASE_URL .. "/modules/config.lua")
end

if type(Config) == "table" and type(Config.Init) == "function" then
    pcall(Config.Init, CFG_OPTS)
end

if type(Config) ~= "table" then
    Config = {
        get = function() return nil end,
        set = function() end,
        remove = function() end,
    }
end

local function getCfg(key, default)
    local ok, v = pcall(function()
        return Config.get(key)
    end)
    if ok and v ~= nil then
        return v
    end
    return default
end

local function setCfg(key, value)
    pcall(function()
        Config.set(key, value)
    end)
end

local function removeCfg(key)
    pcall(function()
        Config.remove(key)
    end)
end

local function notify(title, content, notifType)
    pcall(function()
        if type(APTX.Notify) == "function" then
            APTX:Notify({
                title = title,
                content = content,
                type = notifType or "info",
                duration = 2,
            })
        end
    end)
end

local EXTENDED = type(APTX.SubSection) == "function" and type(APTX.Collapsible) == "function"

local function cb(fn, opts)
    if EXTENDED then
        local o = {}
        if type(opts) == "table" then
            for k, v in pairs(opts) do
                o[k] = v
            end
        end
        o.callback = fn
        return o
    end
    return fn
end

local function collapsible(sectionName, title, icon, open)
    if type(sectionName) == "table" and sectionName.IsGroup then
        warn("[Forsaken UI] Collapsible anidado bloqueado: " .. tostring(title))
        return sectionName
    end

    if type(APTX.Collapsible) == "function" then
        local ok, group = pcall(function()
            return APTX:Collapsible(sectionName, title, icon, open)
        end)
        if ok and group and group.Container then
            return group
        end
    end
    return sectionName
end

local function createSubSection(parentName, text, icon, default)
    if type(APTX.SubSection) == "function" then
        local ok, comp = pcall(function()
            return APTX:SubSection(parentName, text, icon, default)
        end)

        if ok and type(comp) == "table" then
            local frame = comp._frame

            if type(frame) == "Instance" and typeof(frame.Name) == "string" then
                -- gsub devuelve 2 valores; los paréntesis garantizan
                -- que la función retorne solo la clave.
                return (frame.Name:gsub("_Container$", ""))
            end
        end

        return text
    end

    pcall(function()
        APTX:Section(text, icon, default)
    end)

    return text
end

local function setToggle(name, value)
    local comp = uiToggles[name]
    if comp and comp.Edit then
        pcall(function()
            comp:Edit({ value = value })
        end)
    end
end

local function setInput(name, value)
    local comp = uiInputs[name]
    if not comp then
        return
    end
    if comp.SetValue then
        pcall(function()
            comp:SetValue(value)
        end)
    elseif comp.Edit then
        pcall(function()
            comp:Edit({ value = value })
        end)
    end
end

local function setMenu(name, value)
    local comp = uiMenus[name]
    if not comp then
        return
    end
    if comp.SetValue then
        pcall(function()
            comp:SetValue(value, true)
        end)
    elseif comp.Edit then
        pcall(function()
            comp:Edit({ selected = value })
        end)
    end
end

local function platformDisplay(v)
    local s = tostring(v or ""):lower()
    if s == "console" then
        return "Console"
    end
    if s == "phone" or s == "mobile" then
        return "Phone"
    end
    return "PC"
end

local function veePlatformDisplay(v)
    local s = tostring(v or ""):lower()
    if s == "console" then
        return "Console"
    end
    if s == "mobile" then
        return "Mobile"
    end
    return "PC"
end

local function aimbotModeDisplay(v)
    local s = tostring(v or ""):lower()
    if s == "camlock" then
        return "Cam Lock"
    end
    return "Character Lock"
end

-- ============================================================
-- ROUND LIFECYCLE — game.lua se carga PRIMERO y se expone en el
-- entorno del executor. Los módulos lo leen al cargar y suscriben
-- su ciclo de vida: setup en OnRoundReady, teardown en OnEnd.
-- ============================================================
local Game = loadModule(BASE_URL .. "/modules/forsaken/game.lua")

if Game then
	pcall(function()
		if type(getgenv) == "function" then
			getgenv().APTXGame = Game
		end
	end)
	pcall(function()
		if type(shared) == "table" then
			shared.__APTXGame = Game
		end
	end)
	pcall(function()
		if type(_G) == "table" then
			_G.APTXGame = Game
		end
	end)
	print("✓ Round lifecycle ready — state:", tostring(Game.State))
else
	warn("✗ game.lua failed to load — modules will stay idle (no round lifecycle)")
end

local Dagger = loadModule(BASE_URL .. "/modules/forsaken/dagger.lua")
local Vee = loadModule(BASE_URL .. "/modules/forsaken/vee.lua")
local Killers = loadModule(BASE_URL .. "/modules/forsaken/killers.lua")
local AutoBlock = loadModule(BASE_URL .. "/modules/forsaken/autoblock.lua")
local Aimbot = loadModule(BASE_URL .. "/modules/forsaken/aimbot.lua")

veeEnabled = getCfg({ "vee", "enabled" }, false)
killersEnabled = getCfg({ "killers", "enabled" }, false)
daggerEnabled = getCfg({ "dagger", "enabled" }, true)
aimbotEnabled = getCfg({ "aimbot", "enabled" }, false)
autoblockEnabled = getCfg({ "autoblock", "enabled" }, false)

if Dagger then
    pcall(function()
        Dagger.State(daggerEnabled)
        Dagger.Debug(getCfg({ "dagger", "debug" }, true))
        Dagger.Smart(getCfg({ "dagger", "smart" }, true))
        Dagger.Ratio(getCfg({ "dagger", "ratio" }, false))

        if getCfg({ "dagger", "range" }, nil) ~= nil then Dagger.Range(getCfg({ "dagger", "range" }, 15)) end
        if getCfg({ "dagger", "behindDist" }, nil) ~= nil then Dagger.BehindDist(getCfg({ "dagger", "behindDist" }, 2.1)) end
        if getCfg({ "dagger", "cooldown" }, nil) ~= nil then Dagger.Cooldown(getCfg({ "dagger", "cooldown" }, 1.5)) end
        if getCfg({ "dagger", "hold" }, nil) ~= nil then Dagger.Hold(getCfg({ "dagger", "hold" }, 0.5)) end
        if getCfg({ "dagger", "speed" }, nil) ~= nil then Dagger.Speed(getCfg({ "dagger", "speed" }, 0.08)) end
        if getCfg({ "dagger", "arcHeight" }, nil) ~= nil then Dagger.ArcHeight(getCfg({ "dagger", "arcHeight" }, 1.8)) end
        if getCfg({ "dagger", "keybind" }, nil) ~= nil then Dagger.Keybind(getCfg({ "dagger", "keybind" }, "Q")) end
        if getCfg({ "dagger", "altKey" }, nil) ~= nil then Dagger.AltKey(getCfg({ "dagger", "altKey" }, "ButtonL2")) end
    end)
end

if Killers then
    pcall(function()
        Killers.Set("Platform", getCfg({ "killers", "platform" }, "pc"))
        Killers.Set("Duration", getCfg({ "killers", "duration" }, 1))
        Killers.Set("Distance", getCfg({ "killers", "distance" }, 20))
        Killers.Set("Cooldown", getCfg({ "killers", "cooldown" }, 2))
        Killers.State(killersEnabled)
    end)
end

if AutoBlock then
    pcall(function()
        AutoBlock.State(autoblockEnabled)
        AutoBlock.set("distance", getCfg({ "autoblock", "distance" }, 20))
        AutoBlock.set("lookAtKiller", getCfg({ "autoblock", "lookAtKiller" }, true))
        AutoBlock.set("lookAtDuration", getCfg({ "autoblock", "lookAtDuration" }, 0.3))
        AutoBlock.set("verboseLogging", getCfg({ "autoblock", "verboseLogging" }, true))
    end)
end

if Aimbot then
    pcall(function()
        Aimbot.Set("FOV", getCfg({ "aimbot", "fov" }, 150))
        Aimbot.Set("Smoothness", getCfg({ "aimbot", "smoothness" }, 0.15))
        Aimbot.Set("TargetPart", getCfg({ "aimbot", "targetPart" }, "UpperTorso"))
        Aimbot.Set("RequireLineOfSight", getCfg({ "aimbot", "requireLineOfSight" }, false))
        Aimbot.Set("ShowFOV", getCfg({ "aimbot", "showFov" }, true))
        Aimbot.State(aimbotEnabled)
    end)
end

if Vee then
    pcall(function()
        -- Restaurar la plataforma guardada (antes solo se aplicaba
        -- desde el menú y el módulo quedaba con su default interno).
        Vee.SetPlatform(getCfg({ "vee", "platform" }, "PC"))
    end)
    if veeEnabled then
        pcall(function()
            Vee.Start()
        end)
    end
end

local function applyStaminaValues()
    if not StaminaModule or not staminaEnabled then
        return
    end

    pcall(function()
        for _, field in ipairs(STAMINA_FIELDS) do
            local val = getCfg({ "stamina", field }, nil)
            if val ~= nil then
                StaminaModule[field] = val
            end
        end
    end)
end

local function stopStaminaCheck()
    if checkConnection then
        checkConnection:Disconnect()
        checkConnection = nil
    end
end

-- Claves de config pre-calculadas: el Heartbeat de stamina corre
-- cada frame y antes alocaba una tabla por campo por frame.
local STAMINA_KEYS = {}
for _, field in ipairs(STAMINA_FIELDS) do
    STAMINA_KEYS[field] = { "stamina", field }
end

local function startStaminaCheck()
    stopStaminaCheck()

    if not staminaEnabled then
        return
    end

    checkConnection = game:GetService("RunService").Heartbeat:Connect(function()
        if not StaminaModule or not staminaEnabled then
            return
        end

        for _, field in ipairs(STAMINA_FIELDS) do
            local target = getCfg(STAMINA_KEYS[field], nil)
            if target ~= nil and StaminaModule[field] ~= target then
                StaminaModule[field] = target
            end
        end
    end)
end

print("Loading Stamina module...")

local sucStamina, m = pcall(function()
    local Sprinting = game:GetService("ReplicatedStorage")
        and game:GetService("ReplicatedStorage"):FindFirstChild("Systems")
        and game:GetService("ReplicatedStorage").Systems:FindFirstChild("Character")
        and game:GetService("ReplicatedStorage").Systems.Character:FindFirstChild("Game")
        and game:GetService("ReplicatedStorage").Systems.Character.Game:FindFirstChild("Sprinting")

    if not Sprinting then
        error("Sprinting module not found")
    end

    return require(Sprinting)
end)

if sucStamina and type(m) == "table" then
    StaminaModule = m
    print("✓ Stamina module loaded successfully")
else
    warn("✗ Error loading Stamina module: ", tostring(m))
end

staminaEnabled = getCfg({ "stamina", "enabled" }, false)
if staminaEnabled and StaminaModule then
    applyStaminaValues()
    startStaminaCheck()
end

setRecording(getCfg({ "utils", "recording" }, false))

local AIMBOT_KILLER_CHARS = { "Azure", "c00lkidd", "Sixer", "Noli", "JohnDoe" }
local AIMBOT_SURVIVOR_CHARS = { "Chance", "Guest1337" }
local AIMBOT_ALL_CHARS = {}

for _, c in ipairs(AIMBOT_KILLER_CHARS) do table.insert(AIMBOT_ALL_CHARS, c) end
for _, c in ipairs(AIMBOT_SURVIVOR_CHARS) do table.insert(AIMBOT_ALL_CHARS, c) end

local DEFAULTS = {
    dagger = {
        enabled = true,
        smart = true,
        ratio = false,
        debug = true,
        range = 15,
        behindDist = 2.1,
        cooldown = 1.5,
        hold = 0.5,
        speed = 0.08,
        arcHeight = 1.8,
        keybind = "Q",
        altKey = "ButtonL2",
    },
    vee = {
        enabled = false,
        platform = "PC",
    },
    killers = {
        enabled = false,
        duration = 1,
        distance = 20,
        cooldown = 2,
        platform = "pc",
    },
    autoblock = {
        enabled = false,
        distance = 20,
        lookAtKiller = true,
        lookAtDuration = 0.3,
        verboseLogging = true,
    },
    aimbot = {
        enabled = false,
        fov = 150,
        smoothness = 0.15,
        targetPart = "UpperTorso",
        requireLineOfSight = false,
        showFov = true,
    },
}

local function applyDaggerValue(key, val)
    if not Dagger then
        return
    end

    pcall(function()
        if key == "range" then
            Dagger.Range(val)
        elseif key == "behindDist" then
            Dagger.BehindDist(val)
        elseif key == "cooldown" then
            Dagger.Cooldown(val)
        elseif key == "hold" then
            Dagger.Hold(val)
        elseif key == "speed" then
            Dagger.Speed(val)
        elseif key == "arcHeight" then
            Dagger.ArcHeight(val)
        elseif key == "keybind" then
            Dagger.Keybind(val)
        elseif key == "altKey" then
            Dagger.AltKey(val)
        elseif key == "smart" then
            Dagger.Smart(val)
        elseif key == "ratio" then
            Dagger.Ratio(val)
        elseif key == "debug" then
            Dagger.Debug(val)
        elseif key == "enabled" then
            Dagger.State(val)
        end
    end)
end

local function applyAimbotValue(key, val)
    if not Aimbot then
        return
    end

    pcall(function()
        if key == "enabled" then
            Aimbot.State(val)
        elseif key == "fov" then
            Aimbot.Set("FOV", val)
        elseif key == "smoothness" then
            Aimbot.Set("Smoothness", val)
        elseif key == "targetPart" then
            Aimbot.Set("TargetPart", val)
        elseif key == "requireLineOfSight" then
            Aimbot.Set("RequireLineOfSight", val)
        elseif key == "showFov" then
            Aimbot.Set("ShowFOV", val)
        end
    end)
end

local function applyAimbotCharacterValue(charName, key, val)
    if not Aimbot then
        return
    end

    pcall(function()
        if key == "enabled" then
            Aimbot.SetCharacterEnabled(charName, val)
        elseif key == "duration" then
            Aimbot.SetCharacterDuration(charName, val)
        elseif key == "mode" then
            Aimbot.SetCharacterMode(charName, val)
        elseif key == "prediction" then
            Aimbot.SetCharacterPrediction(charName, val)
        elseif key == "stopOnClose" then
            Aimbot.SetCharacterStopOnClose(charName, val)
        end
    end)
end

local function buildAimbotCharacterGroup(targetSection, charName)
    if not Aimbot then
        return
    end

    local charGroup = collapsible(targetSection, charName, "user", false)

    local charEnabled = getCfg({ "aimbot", charName, "enabled" }, true)
    local charDuration = getCfg({ "aimbot", charName, "duration" }, 1)
    local charMode = getCfg({ "aimbot", charName, "mode" }, "CharacterLock")
    local charPrediction = getCfg({ "aimbot", charName, "prediction" }, false)
    local charStopOnClose = getCfg({ "aimbot", charName, "stopOnClose" }, false)

    pcall(function()
        Aimbot.SetCharacterEnabled(charName, charEnabled)
        Aimbot.SetCharacterDuration(charName, charDuration)
        Aimbot.SetCharacterMode(charName, charMode)
        Aimbot.SetCharacterPrediction(charName, charPrediction)
        Aimbot.SetCharacterStopOnClose(charName, charStopOnClose)
    end)

    uiToggles["aimbot_" .. charName .. "_enabled"] = APTX:Toggle(charGroup, "Enable", "toggle", charEnabled, cb(function(state)
        setCfg({ "aimbot", charName, "enabled" }, state)
        applyAimbotCharacterValue(charName, "enabled", state)
    end, {
        description = "Activa el aimbot para " .. charName .. ".",
    }))

    local durInput = APTX:Input(charGroup, "Duration", nil, tostring(charDuration), cb(function(text)
        local val = tonumber(text)
        if val and val > 0 then
            setCfg({ "aimbot", charName, "duration" }, val)
            applyAimbotCharacterValue(charName, "duration", val)
        end
    end, {
        description = "Duración del aimbot (segundos).",
    }))

    uiInputs["aimbot_" .. charName .. "_duration"] = durInput

    uiMenus["aimbot_" .. charName .. "_mode"] = APTX:Menu(
        charGroup,
        "Mode",
        "Select aimbot mode",
        "target",
        { "Character Lock", "Cam Lock" },
        aimbotModeDisplay(charMode),
        cb(function(value)
            local internalMode = value == "Cam Lock" and "CamLock" or "CharacterLock"
            setCfg({ "aimbot", charName, "mode" }, internalMode)
            applyAimbotCharacterValue(charName, "mode", internalMode)
        end, {
            description = "Modo de aimbot.",
        })
    )

    uiToggles["aimbot_" .. charName .. "_prediction"] = APTX:Toggle(charGroup, "Prediction", "activity", charPrediction, cb(function(state)
        setCfg({ "aimbot", charName, "prediction" }, state)
        applyAimbotCharacterValue(charName, "prediction", state)
    end, {
        description = "Predicción de movimiento del objetivo.",
    }))

    uiToggles["aimbot_" .. charName .. "_stopOnClose"] = APTX:Toggle(charGroup, "Stop on Close", "x-circle", charStopOnClose, cb(function(state)
        setCfg({ "aimbot", charName, "stopOnClose" }, state)
        applyAimbotCharacterValue(charName, "stopOnClose", state)
    end, {
        description = "Detiene el aimbot cuando el objetivo está muy cerca.",
    }))
end

local resetHandlers = {
    Stamina = function()
        setCfg({ "stamina", "enabled" }, false)
        staminaEnabled = false
        setToggle("stamina", false)
        stopStaminaCheck()

        for _, field in ipairs(STAMINA_FIELDS) do
            removeCfg({ "stamina", field })
            setInput("stamina_" .. field, "")
        end
    end,

    Dagger = function()
        for k, v in pairs(DEFAULTS.dagger) do
            setCfg({ "dagger", k }, v)
            applyDaggerValue(k, v)
            if uiInputs["dagger_" .. k] then
                setInput("dagger_" .. k, tostring(v))
            end
        end

        daggerEnabled = DEFAULTS.dagger.enabled
        setToggle("dagger", DEFAULTS.dagger.enabled)
        setToggle("daggerSmart", DEFAULTS.dagger.smart)
        setToggle("daggerRatio", DEFAULTS.dagger.ratio)
        setToggle("daggerDebug", DEFAULTS.dagger.debug)
    end,

    Survivors = function()
        setCfg({ "vee", "enabled" }, DEFAULTS.vee.enabled)
        setCfg({ "vee", "platform" }, DEFAULTS.vee.platform)

        veeEnabled = DEFAULTS.vee.enabled

        if Vee then
            pcall(function()
                Vee.Stop()
                Vee.SetPlatform(DEFAULTS.vee.platform)
            end)
        end

        setToggle("vee", false)
        setMenu("vee_platform", DEFAULTS.vee.platform)
    end,

    Killers = function()
        for k, v in pairs(DEFAULTS.killers) do
            setCfg({ "killers", k }, v)
        end

        killersEnabled = DEFAULTS.killers.enabled

        if Killers then
            pcall(function()
                Killers.Set("Duration", DEFAULTS.killers.duration)
                Killers.Set("Distance", DEFAULTS.killers.distance)
                Killers.Set("Cooldown", DEFAULTS.killers.cooldown)
                Killers.Set("Platform", DEFAULTS.killers.platform)
                Killers.State(killersEnabled)
            end)
        end

        setToggle("killers", killersEnabled)
        setInput("killers_duration", tostring(DEFAULTS.killers.duration))
        setInput("killers_distance", tostring(DEFAULTS.killers.distance))
        setInput("killers_cooldown", tostring(DEFAULTS.killers.cooldown))
        setMenu("killers_platform", platformDisplay(DEFAULTS.killers.platform))
    end,

    Aimbot = function()
        for k, v in pairs(DEFAULTS.aimbot) do
            setCfg({ "aimbot", k }, v)
        end

        aimbotEnabled = DEFAULTS.aimbot.enabled

        if Aimbot then
            pcall(function()
                Aimbot.Set("FOV", DEFAULTS.aimbot.fov)
                Aimbot.Set("Smoothness", DEFAULTS.aimbot.smoothness)
                Aimbot.Set("TargetPart", DEFAULTS.aimbot.targetPart)
                Aimbot.Set("RequireLineOfSight", DEFAULTS.aimbot.requireLineOfSight)
                Aimbot.Set("ShowFOV", DEFAULTS.aimbot.showFov)
                Aimbot.State(aimbotEnabled)
            end)
        end

        setToggle("aimbot_enabled", aimbotEnabled)
        setToggle("aimbot_showFov", DEFAULTS.aimbot.showFov)
        setInput("aimbot_fov", tostring(DEFAULTS.aimbot.fov))
        setInput("aimbot_smoothness", tostring(DEFAULTS.aimbot.smoothness))
        setInput("aimbot_targetPart", DEFAULTS.aimbot.targetPart)
        setToggle("aimbot_los", DEFAULTS.aimbot.requireLineOfSight)

        for _, charName in ipairs(AIMBOT_ALL_CHARS) do
            setCfg({ "aimbot", charName, "enabled" }, true)
            setCfg({ "aimbot", charName, "duration" }, 1)
            setCfg({ "aimbot", charName, "mode" }, "CharacterLock")
            setCfg({ "aimbot", charName, "prediction" }, false)
            setCfg({ "aimbot", charName, "stopOnClose" }, false)

            if Aimbot then
                pcall(function()
                    Aimbot.SetCharacterEnabled(charName, true)
                    Aimbot.SetCharacterDuration(charName, 1)
                    Aimbot.SetCharacterMode(charName, "CharacterLock")
                    Aimbot.SetCharacterPrediction(charName, false)
                    Aimbot.SetCharacterStopOnClose(charName, false)
                end)
            end

            setToggle("aimbot_" .. charName .. "_enabled", true)
            setInput("aimbot_" .. charName .. "_duration", "1")
            setMenu("aimbot_" .. charName .. "_mode", "Character Lock")
            setToggle("aimbot_" .. charName .. "_prediction", false)
            setToggle("aimbot_" .. charName .. "_stopOnClose", false)
        end
    end,

    AutoBlock = function()
        for k, v in pairs(DEFAULTS.autoblock) do
            setCfg({ "autoblock", k }, v)
        end

        autoblockEnabled = DEFAULTS.autoblock.enabled

        if AutoBlock then
            pcall(function()
                AutoBlock.State(autoblockEnabled)
                AutoBlock.set("distance", DEFAULTS.autoblock.distance)
                AutoBlock.set("lookAtKiller", DEFAULTS.autoblock.lookAtKiller)
                AutoBlock.set("lookAtDuration", DEFAULTS.autoblock.lookAtDuration)
                AutoBlock.set("verboseLogging", DEFAULTS.autoblock.verboseLogging)
            end)
        end

        setToggle("autoblock", autoblockEnabled)
        setInput("autoblock_distance", tostring(DEFAULTS.autoblock.distance))
        setToggle("autoblock_lookAtKiller", DEFAULTS.autoblock.lookAtKiller)
        setInput("autoblock_lookAtDuration", tostring(DEFAULTS.autoblock.lookAtDuration))
        setToggle("autoblock_verbose", DEFAULTS.autoblock.verboseLogging)
    end,
}

local homeSec = APTX:Section("Home", "home", true)
if homeSec then
    APTX:Label("Home", "APTX — Forsaken v0.0.9")

    APTX:Button("Home", "Script info", "award", cb(function()
        print("═══════════════════════════════════════════")
        print("  APTX — Forsaken v0.0.9")
        print("  Made exclusively for Forsaken")
        print("  Built on the Xerion Design System")
        print("═══════════════════════════════════════════")
    end, {
        description = "Muestra información básica del script.",
    }))

    local navGroup = collapsible("Home", "Navigation", "zap", false)

    APTX:Button(navGroup, "Open Changelogs", "history", cb(function()
        APTX:SelectSection("Changelogs")
    end, {
        description = "Abre el historial de versiones.",
    }))

    APTX:Button(navGroup, "Open GUI Utils", "settings", cb(function()
        APTX:SelectSection("Utils")
    end, {
        description = "Abre opciones generales del GUI.",
    }))

    APTX:Button(navGroup, "Open Stamina", "battery", cb(function()
        APTX:SelectSection("Stamina")
    end, {
        description = "Abre el control de stamina.",
    }))

    APTX:Button(navGroup, "Open Aimbot", "target", cb(function()
        APTX:SelectSection("Aimbot")
    end, {
        description = "Abre la configuración de Aimbot.",
    }))

    APTX:Button(navGroup, "Open Survivors", "user", cb(function()
        APTX:SelectSection("Survivors")
    end, {
        description = "Abre utilidades y subsecciones de Survivors.",
    }))

    APTX:Button(navGroup, "Open Killers", "sword", cb(function()
        APTX:SelectSection("Killers")
    end, {
        description = "Abre utilidades y subsecciones de Killers.",
    }))
end

local changelogSec = APTX:Section("Changelogs", "history", false)
if changelogSec then
    APTX:Button("Changelogs", "v0.0.9 - Aimbot section parents fixed", "tag", cb(function()
        print("[Changelog] v0.0.9: Aimbot components now bind by section name. SubSection namespace collision resolved. createSubSection hardened.")
    end, {
        description = "Corrección de parents en la sección Aimbot y colisión de nombres de subsecciones.",
    }))

    APTX:Button("Changelogs", "v0.0.8 - Aimbot restructured", "tag", cb(function()
        print("[Changelog] v0.0.8: Aimbot moved to dedicated section. Global config centralized. Character config simplified.")
    end, {
        description = "Reestructuración completa del sistema de Aimbot.",
    }))

    APTX:Button("Changelogs", "v0.0.7 - Collapsibles corregidos + UI reorganizada", "tag", cb(function()
        print("[Changelog] v0.0.7: Collapsibles sin cortes ni anidación. UI reorganizada sin acciones de ejecución inmediata.")
    end, {
        description = "Corrección de colapsables y reorganización completa de secciones.",
    }))

    APTX:Button("Changelogs", "v0.0.6 - UI reorganized", "tag", cb(function()
        print("[Changelog] v0.0.6: GUI reorganizada en Home, Changelogs, Utils, Generators, Survivors y Killers.")
    end))

    APTX:Button("Changelogs", "v0.0.5 - AutoBlock cooldown check + fixed menus", "tag", cb(function()
        print("[Changelog] v0.0.5: AutoBlock now checks cooldown before block/punch. Fixed APTX:Menu options format.")
    end))

    APTX:Button("Changelogs", "v0.0.4 - Fixed Aimbot & added cooldown", "tag", cb(function()
        print("[Changelog] v0.0.4: Fixed Aimbot re-execution and added 20s cooldown.")
    end))

    APTX:Button("Changelogs", "v0.0.3 - Added Aimbot for Chance", "tag", cb(function()
        print("[Changelog] v0.0.3: Integrated Aimbot module.")
    end))

    APTX:Button("Changelogs", "v0.0.2 - Added Stamina Automation", "tag", cb(function()
        print("[Changelog] v0.0.2: Integrated stamina automation.")
    end))

    APTX:Button("Changelogs", "v0.0.1 - Initial Stamina Modifier", "tag", cb(function()
        print("[Changelog] v0.0.1: Started with stamina modifier.")
    end))
end

local utilsSec = APTX:Section("Utils", "settings", false)
if utilsSec then
    uiToggles.recording = APTX:Toggle("Utils", "Recording Mode", "eye", getCfg({ "utils", "recording" }, false), cb(function(state)
        setCfg({ "utils", "recording" }, state)
        setRecording(state)
    end, {
        description = "Oculta elementos visuales auxiliares para grabación.",
    }))

    APTX:Button("Utils", "Hide GUI", "x", cb(function()
        if APTX.Hide then
            APTX:Hide()
        end
    end, {
        description = "Oculta la ventana principal del GUI.",
    }))
end

local staminaSec = APTX:Section("Stamina", "battery", false)
if staminaSec then
    uiToggles.stamina = APTX:Toggle("Stamina", "Modify Stamina", "battery", staminaEnabled, cb(function(state)
        staminaEnabled = state
        setCfg({ "stamina", "enabled" }, state)

        if state then
            applyStaminaValues()
            startStaminaCheck()
        else
            stopStaminaCheck()
        end
    end, {
        description = "Sobrescribe los valores de sprint y stamina.",
    }))

    local valuesGroup = collapsible("Stamina", "Values", "settings", false)

    for _, field in ipairs(STAMINA_FIELDS) do
        local saved = getCfg({ "stamina", field }, nil)
        local placeholder = saved ~= nil and tostring(saved) or ""

        local inp = APTX:Input(valuesGroup, field, nil, placeholder, cb(function(text)
            local val = tonumber(text)
            if val and val > 0 then
                setCfg({ "stamina", field }, math.floor(val))
                if staminaEnabled then
                    applyStaminaValues()
                end
            elseif text == "" then
                removeCfg({ "stamina", field })
            end
        end, {
            description = "Override para " .. field .. ".",
        }))

        staminaInputs[field] = inp
        uiInputs["stamina_" .. field] = inp
    end

    APTX:Button("Stamina", "Clear Overrides", "refresh", cb(function()
        for _, field in ipairs(STAMINA_FIELDS) do
            removeCfg({ "stamina", field })
            setInput("stamina_" .. field, "")
        end

        if staminaEnabled and StaminaModule then
            stopStaminaCheck()
            startStaminaCheck()
        end

        notify("Stamina", "Overrides limpiados", "success")
    end, {
        description = "Elimina todos los overrides guardados.",
    }))
end

local aimbotSec = APTX:Section("Aimbot", "target", false)
if aimbotSec then
    if Aimbot then
        local fovInput = APTX:Input("Aimbot", "FOV Radius", nil, tostring(getCfg({ "aimbot", "fov" }, 150)), cb(function(text)
            local val = tonumber(text)
            if val and val > 0 then
                setCfg({ "aimbot", "fov" }, val)
                applyAimbotValue("fov", val)
            end
        end, {
            description = "Radio de detección de objetivos.",
        }))

        uiInputs["aimbot_fov"] = fovInput

        local smoothInput = APTX:Input("Aimbot", "Smoothness", nil, tostring(getCfg({ "aimbot", "smoothness" }, 0.15)), cb(function(text)
            local val = tonumber(text)
            if val and val >= 0.01 and val <= 1 then
                setCfg({ "aimbot", "smoothness" }, val)
                applyAimbotValue("smoothness", val)
            end
        end, {
            description = "Suavidad de interpolación. Rango: 0.01 - 1.00.",
        }))

        uiInputs["aimbot_smoothness"] = smoothInput

        local targetInput = APTX:Input("Aimbot", "Target Part", nil, getCfg({ "aimbot", "targetPart" }, "UpperTorso"), cb(function(text)
            if text and text ~= "" then
                setCfg({ "aimbot", "targetPart" }, text)
                applyAimbotValue("targetPart", text)
            end
        end, {
            description = "Parte del objetivo a seguir.",
        }))

        uiInputs["aimbot_targetPart"] = targetInput

        uiToggles["aimbot_enabled"] = APTX:Toggle("Aimbot", "Enable Aimbot System", "target", aimbotEnabled, cb(function(state)
            aimbotEnabled = state
            setCfg({ "aimbot", "enabled" }, state)
            applyAimbotValue("enabled", state)
        end, {
            description = "Activa o desactiva el sistema global de aimbot.",
        }))

        uiToggles["aimbot_los"] = APTX:Toggle("Aimbot", "Require Line of Sight", "eye", getCfg({ "aimbot", "requireLineOfSight" }, false), cb(function(state)
            setCfg({ "aimbot", "requireLineOfSight" }, state)
            applyAimbotValue("requireLineOfSight", state)
        end, {
            description = "Requiere línea de visión con el objetivo.",
        }))

        uiToggles["aimbot_showFov"] = APTX:Toggle("Aimbot", "Show FOV Circle", "eye", getCfg({ "aimbot", "showFov" }, true), cb(function(state)
            setCfg({ "aimbot", "showFov" }, state)
            applyAimbotValue("showFov", state)
        end, {
            description = "Muestra el círculo visual del FOV en pantalla.",
        }))

        local survivorsKey = createSubSection("Aimbot", "Survivor Characters", "user", false)

        if survivorsKey then
            for _, charName in ipairs(AIMBOT_SURVIVOR_CHARS) do
                buildAimbotCharacterGroup(survivorsKey, charName)
            end
        end

        local killersKey = createSubSection("Aimbot", "Killer Characters", "sword", false)

        if killersKey then
            for _, charName in ipairs(AIMBOT_KILLER_CHARS) do
                buildAimbotCharacterGroup(killersKey, charName)
            end
        end

        APTX:Button("Aimbot", "Reset Aimbot", "refresh", cb(function()
            resetHandlers.Aimbot()
            notify("Aimbot", "Configuración restablecida", "success")
        end))
    else
        APTX:Button("Aimbot", "Aimbot module failed to load", "alert", cb(function()
            warn("[Aimbot] Module returned nil. Check CDN for aimbot.lua.")
        end))
    end
end

local survivorsSec = APTX:Section("Survivors", "user", false)
if survivorsSec then
    local overviewGroup = collapsible("Survivors", "Componentes de utilidad", "info", true)

    APTX:Label(overviewGroup, "Utilidades para Survivors")

    APTX:Button(overviewGroup, "Dagger", "target", cb(function()
        APTX:SelectSection("Dagger")
    end, {
        description = "Abre Survivors > Dagger.",
    }))

    APTX:Button(overviewGroup, "Auto Trick", "user", cb(function()
        APTX:SelectSection("Auto Trick")
    end, {
        description = "Abre Survivors > Auto Trick.",
    }))

    APTX:Button(overviewGroup, "Auto Block", "shield", cb(function()
        APTX:SelectSection("Auto Block")
    end, {
        description = "Abre Survivors > Auto Block.",
    }))

    local daggerKey = createSubSection("Survivors", "Dagger", "target", false)

    if Dagger then
        local controlGroup = collapsible(daggerKey, "Control", "toggle", true)

        uiToggles.dagger = APTX:Toggle(controlGroup, "Enabled", "toggle", daggerEnabled, cb(function(state)
            daggerEnabled = state
            setCfg({ "dagger", "enabled" }, state)
            applyDaggerValue("enabled", state)
        end, {
            description = "Activa o desactiva el módulo Dagger.",
        }))

        uiToggles.daggerSmart = APTX:Toggle(controlGroup, "Smart Movement", "brain", getCfg({ "dagger", "smart" }, true), cb(function(state)
            setCfg({ "dagger", "smart" }, state)
            applyDaggerValue("smart", state)
        end, {
            description = "Movimiento inteligente durante el teleport.",
        }))

        uiToggles.daggerRatio = APTX:Toggle(controlGroup, "Show Range Indicator", "eye", getCfg({ "dagger", "ratio" }, false), cb(function(state)
            setCfg({ "dagger", "ratio" }, state)
            applyDaggerValue("ratio", state)
        end, {
            description = "Muestra el indicador de rango.",
        }))

        uiToggles.daggerDebug = APTX:Toggle(controlGroup, "Debug Mode", "bug", getCfg({ "dagger", "debug" }, true), cb(function(state)
            setCfg({ "dagger", "debug" }, state)
            applyDaggerValue("debug", state)
        end, {
            description = "Activa logs de depuración.",
        }))

        local configGroup = collapsible(daggerKey, "Configuration", "settings", false)

        local daggerFields = {
            { key = "range", label = "Range", default = "15", desc = "Distancia máxima de activación." },
            { key = "behindDist", label = "Behind Distance", default = "2.1", desc = "Distancia detrás del objetivo." },
            { key = "cooldown", label = "Cooldown", default = "1.5", desc = "Tiempo entre activaciones." },
            { key = "hold", label = "Hold Duration", default = "0.5", desc = "Duración de mantenimiento." },
            { key = "speed", label = "Speed", default = "0.08", desc = "Velocidad del movimiento." },
            { key = "arcHeight", label = "Arc Height", default = "1.8", desc = "Altura del arco de teleport." },
        }

        for _, f in ipairs(daggerFields) do
            local saved = getCfg({ "dagger", f.key }, nil)
            local placeholder = saved ~= nil and tostring(saved) or f.default

            local inp = APTX:Input(configGroup, f.label, nil, placeholder, cb(function(text)
                local val = tonumber(text)

                if val and val > 0 then
                    setCfg({ "dagger", f.key }, val)
                    applyDaggerValue(f.key, val)
                end
            end, {
                description = f.desc,
            }))

            daggerInputs[f.key] = inp
            uiInputs["dagger_" .. f.key] = inp
        end

        local keybindInput = APTX:Input(daggerKey, "Main Keybind", nil, getCfg({ "dagger", "keybind" }, "Q"), cb(function(text)
            if text and text ~= "" then
                setCfg({ "dagger", "keybind" }, text)
                applyDaggerValue("keybind", text)
            end
        end, {
            description = "Tecla principal para dagger.",
        }))

        uiInputs["dagger_keybind"] = keybindInput

        local altKeyInput = APTX:Input(daggerKey, "Alternative Key", nil, getCfg({ "dagger", "altKey" }, "ButtonL2"), cb(function(text)
            if text and text ~= "" then
                setCfg({ "dagger", "altKey" }, text)
                applyDaggerValue("altKey", text)
            end
        end, {
            description = "Tecla alternativa para dagger.",
        }))

        uiInputs["dagger_altKey"] = altKeyInput

        APTX:Button(daggerKey, "Reset Configuration", "refresh", cb(function()
            resetHandlers.Dagger()
            notify("Dagger", "Configuración restablecida", "success")
        end))
    else
        APTX:Button(daggerKey, "Dagger module failed to load", "alert", cb(function()
            warn("[Dagger] Module returned nil. Check CDN for dagger.lua.")
        end))
    end

    local autoTrickKey = createSubSection("Survivors", "Auto Trick", "user", false)

    if Vee then
        uiToggles.vee = APTX:Toggle(autoTrickKey, "Auto Trick", "user", veeEnabled, cb(function(state)
            veeEnabled = state
            setCfg({ "vee", "enabled" }, state)

            pcall(function()
                if state then
                    Vee.Start()
                else
                    Vee.Stop()
                end
            end)
        end, {
            description = "Activa el auto trick de Vee.",
        }))

        uiMenus.vee_platform = APTX:Menu(
            autoTrickKey,
            "Platform",
            "Select platform",
            "monitor",
            { "PC", "Console", "Mobile" },
            veePlatformDisplay(getCfg({ "vee", "platform" }, "PC")),
            cb(function(value)
                setCfg({ "vee", "platform" }, value)

                pcall(function()
                    Vee.SetPlatform(value)
                end)
            end, {
                description = "Plataforma simulada para el auto trick.",
            })
        )
    else
        APTX:Button(autoTrickKey, "Vee module failed to load", "alert", cb(function()
            warn("[Vee] Module returned nil. Check CDN for vee.lua.")
        end))
    end

    local autoBlockKey = createSubSection("Survivors", "Auto Block", "shield", false)

    if AutoBlock then
        uiToggles.autoblock = APTX:Toggle(autoBlockKey, "Enable AutoBlock", "shield", autoblockEnabled, cb(function(state)
            autoblockEnabled = state
            setCfg({ "autoblock", "enabled" }, state)

            pcall(function()
                AutoBlock.State(state)
            end)
        end, {
            description = "Activa el bloqueo automático.",
        }))

        local distanceInput = APTX:Input(autoBlockKey, "Distance (studs)", nil, tostring(getCfg({ "autoblock", "distance" }, 20)), cb(function(text)
            local val = tonumber(text)

            if val and val > 0 then
                setCfg({ "autoblock", "distance" }, val)

                pcall(function()
                    AutoBlock.set("distance", val)
                end)
            end
        end, {
            description = "Distancia máxima para detectar ataques.",
        }))

        uiInputs["autoblock_distance"] = distanceInput

        uiToggles.autoblock_lookAtKiller = APTX:Toggle(autoBlockKey, "Look At Killer", "eye", getCfg({ "autoblock", "lookAtKiller" }, true), cb(function(state)
            setCfg({ "autoblock", "lookAtKiller" }, state)

            pcall(function()
                AutoBlock.set("lookAtKiller", state)
            end)
        end, {
            description = "Gira hacia el killer al bloquear.",
        }))

        local lookDurationInput = APTX:Input(autoBlockKey, "Look At Duration (seconds)", nil, tostring(getCfg({ "autoblock", "lookAtDuration" }, 0.3)), cb(function(text)
            local val = tonumber(text)

            if val and val >= 0 then
                setCfg({ "autoblock", "lookAtDuration" }, val)

                pcall(function()
                    AutoBlock.set("lookAtDuration", val)
                end)
            end
        end, {
            description = "Duración del giro hacia el killer (segundos).",
        }))

        uiInputs["autoblock_lookAtDuration"] = lookDurationInput

        uiToggles.autoblock_verbose = APTX:Toggle(autoBlockKey, "Verbose Logging", "bug", getCfg({ "autoblock", "verboseLogging" }, true), cb(function(state)
            setCfg({ "autoblock", "verboseLogging" }, state)

            pcall(function()
                AutoBlock.set("verboseLogging", state)
            end)
        end, {
            description = "Muestra logs detallados en la consola.",
        }))

        APTX:Button(autoBlockKey, "Reset Configuration", "refresh", cb(function()
            resetHandlers.AutoBlock()
            notify("AutoBlock", "Configuración restablecida", "success")
        end))
    else
        APTX:Button(autoBlockKey, "AutoBlock module failed to load", "alert", cb(function()
            warn("[AutoBlock] Module returned nil. Check CDN for autoblock.lua.")
        end))
    end
end

local killersSec = APTX:Section("Killers", "sword", false)
if killersSec then
    if Killers then
        uiToggles.killers = APTX:Toggle("Killers", "M1 Aimbot", "sword", killersEnabled, cb(function(state)
            killersEnabled = state
            setCfg({ "killers", "enabled" }, state)

            pcall(function()
                Killers.State(state)
            end)
        end, {
            description = "Activa el follow-up de M1 para killers.",
        }))

        local configGroup = collapsible("Killers", "Configuration", "settings", false)

        local durationInput = APTX:Input(configGroup, "Duration (seconds)", nil, tostring(getCfg({ "killers", "duration" }, 1)), cb(function(text)
            local val = tonumber(text)

            if val and val > 0 then
                setCfg({ "killers", "duration" }, val)

                pcall(function()
                    Killers.Set("Duration", val)
                end)
            end
        end, {
            description = "Duración de la acción.",
        }))

        local distanceInput = APTX:Input(configGroup, "Distance (studs)", nil, tostring(getCfg({ "killers", "distance" }, 20)), cb(function(text)
            local val = tonumber(text)

            if val and val > 0 then
                setCfg({ "killers", "distance" }, val)

                pcall(function()
                    Killers.Set("Distance", val)
                end)
            end
        end, {
            description = "Distancia máxima de detección.",
        }))

        local cooldownInput = APTX:Input(configGroup, "Cooldown (seconds)", nil, tostring(getCfg({ "killers", "cooldown" }, 2)), cb(function(text)
            local val = tonumber(text)

            if val and val > 0 then
                setCfg({ "killers", "cooldown" }, val)

                pcall(function()
                    Killers.Set("Cooldown", val)
                end)
            end
        end, {
            description = "Enfriamiento entre ejecuciones.",
        }))

        uiInputs["killers_duration"] = durationInput
        uiInputs["killers_distance"] = distanceInput
        uiInputs["killers_cooldown"] = cooldownInput

        uiMenus.killers_platform = APTX:Menu(
            "Killers",
            "Platform",
            "Select platform",
            "monitor",
            { "PC", "Console", "Phone" },
            platformDisplay(getCfg({ "killers", "platform" }, "pc")),
            cb(function(value)
                local lower = value:lower()
                setCfg({ "killers", "platform" }, lower)

                pcall(function()
                    Killers.Set("Platform", lower)
                end)
            end, {
                description = "Plataforma objetivo para inputs.",
            })
        )

        APTX:Button("Killers", "Reset Configuration", "refresh", cb(function()
            resetHandlers.Killers()
            notify("Killers", "Configuración restablecida", "success")
        end))
    else
        APTX:Button("Killers", "Killers module failed to load", "alert", cb(function()
            warn("[Killers] Module returned nil. Check CDN for killers.lua.")
        end))
    end
end

print("═══════════════════════════════════════════")
print("  APTX GUI LOADED SUCCESSFULLY")
print("═══════════════════════════════════════════")

notify("APTX Forsaken", "GUI cargada correctamente", "success")