--[[
    Basically FNF - AutoPlayer (Corregido)
    Powered by APTX UI System
    Migrado desde BASE.lua
    v2.0 - Correcciones de estabilidad y precisión
]]

-- ============================================================
-- Protección contra doble ejecución
-- ============================================================
if _G.__BasicallyFNF_AutoPlayer then
    warn("[AutoPlayer] Ya está cargado. Ignorando ejecución duplicada.")
    return _G.__BasicallyFNF_AutoPlayer
end

local RunService = game:GetService("RunService")
local VirtualInput = game:GetService("VirtualInputManager")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- Cargar APTX
local APTX = loadstring(game:HttpGet("https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/main.lua"))() or {}
if not APTX.Config then
    warn("[AutoPlayer] Error: No se pudo cargar APTX")
    return
end

-- Cargar Config
local Config = {}
local configLoaded = pcall(function()
    local mod = loadstring(game:HttpGet("https://raw.githubusercontent.com/Angelarenotfound/APTX/refs/heads/main/modules/config.lua"))()
    if type(mod) ~= "table" then error("Config module inválido") end
    Config = mod
    if type(Config.Init) ~= "function" then error("Config.Init no es función") end
    Config.Init({
        folder = "Basically-FNF",
        file = "autoplayer.json",
    })
end)
if not configLoaded then
    warn("[AutoPlayer] Config module no disponible, usando defaults")
    Config = {
        getOrDefault = function(_, default) return default end,
        set = function() end,
    }
end

-- ============================================================
-- Constantes y estado
-- ============================================================

local LocalPlayer = Players.LocalPlayer

-- Keybinds (restaurados desde config si existen)
local KEY_BINDS = {
    [1] = Enum.KeyCode.A,
    [2] = Enum.KeyCode.S,
    [3] = Enum.KeyCode.W,
    [4] = Enum.KeyCode.D,
}

local KEY_NAMES = {
    [1] = "A",
    [2] = "S",
    [3] = "W",
    [4] = "D",
}

-- Restaurar keybinds guardados
for i = 1, 4 do
    local savedName = Config.getOrDefault("keybind_" .. i, nil)
    if savedName and Enum.KeyCode[savedName] then
        KEY_BINDS[i] = Enum.KeyCode[savedName]
        KEY_NAMES[i] = savedName
    end
end

-- Configuración (con valores guardados o defaults)
local hitPixels        = Config.getOrDefault("hitPixels", 25)
local tapDuration      = Config.getOrDefault("tapDuration", 0.05)
local holdSendInterval = Config.getOrDefault("holdSendInterval", 0.016)
local maxHoldTime      = Config.getOrDefault("maxHoldTime", 15)

-- Estado interno
local processedNotes = {}          -- tabla normal, limpieza explícita
local keyState       = {}          -- estado físico de cada tecla (1-4)
local isRunning      = false
local mainLoop       = nil
local notesProcessed = 0
local holdsProcessed = 0
local tapsProcessed  = 0
local sweepCounter   = 0

-- Accuracy system
local accuracyEnabled = Config.getOrDefault("accuracyEnabled", false)

-- Pesos como array ordenado (evita pairs() no determinista)
local accuracyWeights = {
    { rating = "Perfect", weight = Config.getOrDefault("accPerfect", 35) },
    { rating = "Sick",    weight = Config.getOrDefault("accSick", 30) },
    { rating = "Good",    weight = Config.getOrDefault("accGood", 20) },
    { rating = "Bad",     weight = Config.getOrDefault("accBad", 10) },
    { rating = "Miss",    weight = Config.getOrDefault("accMiss", 5) },
}

local RATING_DELAYS = {
    Perfect = 0,
    Sick    = 0.008,
    Good    = 0.03,
    Bad     = 0.065,
    Miss    = 0, -- no se usa, pero evita nil
}

local function getAccuracyRating()
    if not accuracyEnabled then return "Perfect" end
    local total = 0
    for _, entry in ipairs(accuracyWeights) do
        total = total + entry.weight
    end
    if total <= 0 then return "Perfect" end
    local roll = math.random() * total
    local cumulative = 0
    for _, entry in ipairs(accuracyWeights) do
        cumulative = cumulative + entry.weight
        if roll <= cumulative then return entry.rating end
    end
    return "Perfect"
end

-- Referencias a componentes APTX
local statusLabelRef   = nil
local statsLabelRef    = nil
local toggleBtnRef     = nil
local keybindLabelsRef = {}

-- ============================================================
-- Helpers de detección
-- ============================================================

local function getKeySyncContainer()
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    if not gui then return nil end
    local main = gui:FindFirstChild("Main")
    if not main then return nil end
    local match = main:FindFirstChild("MatchFrame")
    if not (match and match.Visible) then return nil end

    local file = LocalPlayer:FindFirstChild("File")
    local playerVal = file and file:FindFirstChild("CurrentPlayer")
    if playerVal and playerVal.Value then
        local side = (playerVal.Value.Name == "Player2") and "KeySync2" or "KeySync1"
        return match:FindFirstChild(side)
    end
    return nil
end

local function getReceptorY(arrowIdx)
    local KeySync = getKeySyncContainer()
    if not KeySync then return nil end
    local folder = KeySync:FindFirstChild("Arrow" .. arrowIdx)
    local receptor = folder and folder:FindFirstChild("Arrow")
    if not receptor then return nil end
    local pos = receptor.AbsolutePosition
    -- Validar que no sea (0,0) (GUI no renderizado aún)
    if pos.X == 0 and pos.Y == 0 then return nil end
    return pos.Y
end

local function findHoldContainer(notesContainer, noteId)
    -- Intentar patrón principal
    local hold = notesContainer:FindFirstChild("Hold_" .. noteId)
    if hold then return hold end
    -- Fallback: buscar por patrón alternativo
    for _, child in ipairs(notesContainer:GetChildren()) do
        if child.Name:lower():find("hold", 1, true) and child.Name:find(noteId, 1, true) then
            return child
        end
    end
    return nil
end

local function getHoldEnd(holdContainer)
    local holdPart = holdContainer:FindFirstChild("Hold")
    if not holdPart then return nil end
    return holdPart:FindFirstChild("End")
end

local function isValidPosition(guiObject)
    if not guiObject or not guiObject.Parent then return false end
    local ok, pos = pcall(function() return guiObject.AbsolutePosition end)
    if not ok or not pos then return false end
    if pos.X == 0 and pos.Y == 0 then return false end
    return true, pos
end

-- ============================================================
-- Limpieza de processedNotes (sweep periódico)
-- ============================================================

local function sweepProcessedNotes()
    sweepCounter = sweepCounter + 1
    if sweepCounter < 120 then return end -- cada ~2 segundos a 60fps
    sweepCounter = 0
    for noteObj, _ in pairs(processedNotes) do
        if not noteObj or not noteObj.Parent then
            processedNotes[noteObj] = nil
        end
    end
end

-- ============================================================
-- Lógica de auto-play (corregida)
-- ============================================================

local function pressKey(arrowIdx)
    if keyState[arrowIdx] then return end -- ya presionada físicamente
    keyState[arrowIdx] = true
    VirtualInput:SendKeyEvent(true, KEY_BINDS[arrowIdx], false, game)
end

local function releaseKey(arrowIdx)
    if not keyState[arrowIdx] then return end -- ya soltada
    keyState[arrowIdx] = false
    VirtualInput:SendKeyEvent(false, KEY_BINDS[arrowIdx], false, game)
end

local function handleHold(arrowIdx, note, holdContainer, delay)
    holdsProcessed = holdsProcessed + 1

    task.spawn(function()
        -- Delay por accuracy rating
        if delay and delay > 0 then task.wait(delay) end

        -- Verificar que seguimos corriendo
        if not isRunning then return end

        local endPart = getHoldEnd(holdContainer)

        -- Si no hay End, tratar como tap
        if not endPart then
            pressKey(arrowIdx)
            task.wait(tapDuration)
            releaseKey(arrowIdx)
            return
        end

        -- Cachear receptorY al inicio (evita traversal repetido)
        local cachedReceptorY = getReceptorY(arrowIdx)

        -- Presionar tecla UNA sola vez
        pressKey(arrowIdx)

        local startTime = os.clock()

        -- Mantener presionado hasta que End llegue al receptor
        while isRunning and (os.clock() - startTime) < maxHoldTime do
            -- Verificar que el hold sigue existiendo
            if not holdContainer.Parent then break end
            if not endPart.Parent then break end

            -- Verificar posición del End vs receptor
            local valid, endPos = isValidPosition(endPart)
            if valid then
                -- Re-cachear receptorY periódicamente (cada ~500ms) por si la UI se mueve
                if (os.clock() - startTime) % 0.5 < holdSendInterval then
                    local freshY = getReceptorY(arrowIdx)
                    if freshY then cachedReceptorY = freshY end
                end

                if cachedReceptorY then
                    local dist = math.abs(endPos.Y - cachedReceptorY)
                    if dist <= hitPixels then break end
                end
            end

            task.wait(holdSendInterval)
        end

        -- Soltar tecla
        releaseKey(arrowIdx)
    end)
end

local function handleTap(arrowIdx, delay)
    tapsProcessed = tapsProcessed + 1

    task.spawn(function()
        -- Delay por accuracy rating
        if delay and delay > 0 then task.wait(delay) end

        -- Verificar que seguimos corriendo
        if not isRunning then return end

        -- Si la tecla ya está presionada (por un hold activo), no hacer nada
        -- El hold ya está cubriendo la tecla
        if keyState[arrowIdx] then return end

        pressKey(arrowIdx)
        task.wait(tapDuration)
        releaseKey(arrowIdx)
    end)
end

local function markNoteProcessed(noteObject)
    processedNotes[noteObject] = true

    -- Conectar AncestryChanged ANTES de cualquier yield
    -- para evitar ventana de inconsistencia
    local conn
    conn = noteObject.AncestryChanged:Connect(function(_, parent)
        if not parent then
            processedNotes[noteObject] = nil
            if conn then conn:Disconnect() end
        end
    end)

    -- Safety: desconectar después de 30s si no se destruyó
    task.delay(30, function()
        if conn then conn:Disconnect() end
        processedNotes[noteObject] = nil
    end)
end

local function updateStatsLabel()
    if statsLabelRef then
        statsLabelRef:Edit({
            text = string.format("Notes: %d | Taps: %d | Holds: %d", notesProcessed, tapsProcessed, holdsProcessed)
        })
    end
end

-- ============================================================
-- Loop principal (usa RenderStepped para posiciones actualizadas)
-- ============================================================

local function startLoop()
    if mainLoop then mainLoop:Disconnect() end

    mainLoop = RunService.RenderStepped:Connect(function()
        if not isRunning then return end

        local KeySync = getKeySyncContainer()
        if not (KeySync and KeySync.Visible) then return end

        sweepProcessedNotes()

        for i = 1, 4 do
            local folder = KeySync:FindFirstChild("Arrow" .. i)
            if not folder then continue end

            local receptor = folder:FindFirstChild("Arrow")
            local notesContainer = folder:FindFirstChild("Notes")
            if not (receptor and notesContainer) then continue end

            local valid, receptorPos = isValidPosition(receptor)
            if not valid then continue end
            local targetY = receptorPos.Y

            for _, noteObject in ipairs(notesContainer:GetChildren()) do
                -- Filtros básicos
                if not noteObject:IsA("GuiObject") then continue end
                if not noteObject.Visible then continue end
                if noteObject.Name == "Arrow" then continue end
                if noteObject.Name:sub(1, 5) == "Hold_" then continue end
                if processedNotes[noteObject] then continue end

                -- Validar posición de la nota
                local noteValid, notePos = isValidPosition(noteObject)
                if not noteValid then continue end

                -- Verificar distancia al receptor
                local dist = math.abs(notePos.Y - targetY)
                if dist > hitPixels then continue end

                -- === NOTA EN RANGO DE HIT ===
                local rating = getAccuracyRating()

                -- Marcar como procesada ANTES de cualquier acción
                markNoteProcessed(noteObject)
                notesProcessed = notesProcessed + 1

                if rating == "Miss" then
                    -- Miss intencional: no presionar
                    -- (solo ocurre si accuracyEnabled y Miss tiene peso)
                else
                    local holdContainer = findHoldContainer(notesContainer, noteObject.Name)
                    local delay = RATING_DELAYS[rating] or 0

                    if holdContainer then
                        handleHold(i, noteObject, holdContainer, delay)
                    else
                        handleTap(i, delay)
                    end
                end

                updateStatsLabel()
            end
        end
    end)
end

local function setRunning(state)
    isRunning = state

    if isRunning then
        startLoop()
        if toggleBtnRef then toggleBtnRef:Edit({ text = "■ Stop AutoPlay" }) end
        if statusLabelRef then
            statusLabelRef:Edit({ text = "Status: Running", color = Color3.fromRGB(34, 197, 94) })
        end
    else
        if mainLoop then mainLoop:Disconnect(); mainLoop = nil end

        -- Soltar todas las teclas activas al detener
        for i = 1, 4 do
            releaseKey(i)
        end

        if toggleBtnRef then toggleBtnRef:Edit({ text = "▶ Start AutoPlay" }) end
        if statusLabelRef then
            statusLabelRef:Edit({ text = "Status: Stopped", color = Color3.fromRGB(239, 68, 68) })
        end
    end
end

-- ============================================================
-- Interfaz APTX
-- ============================================================

APTX:Config("Basically FNF", true, false)

-- -------------------------------------------------------
-- Sección: Controls
-- -------------------------------------------------------
local controlsSection = APTX:Section("Controls", "play", true)

statusLabelRef = APTX:Label("Controls", "Status: Stopped")
if statusLabelRef then statusLabelRef:Edit({ color = Color3.fromRGB(239, 68, 68) }) end

APTX:Label("Controls", "━━━━━━━━━━━━━━━━━━")

toggleBtnRef = APTX:Button("Controls", "▶ Start AutoPlay", "play", function()
    setRunning(not isRunning)
end)

APTX:Label("Controls", "━━━━━━━━━━━━━━━━━━")

for i = 1, 4 do
    local lbl = APTX:Label("Controls", string.format("Arrow %d: [ %s ]", i, KEY_NAMES[i]))
    if lbl then
        lbl:Edit({ color = Color3.fromRGB(192, 192, 192) })
        keybindLabelsRef[i] = lbl
    end
end

APTX:Label("Controls", "━━━━━━━━━━━━━━━━━━")

statsLabelRef = APTX:Label("Controls", "Notes: 0 | Taps: 0 | Holds: 0")

-- -------------------------------------------------------
-- Sección: Settings
-- -------------------------------------------------------
local settingsSection = APTX:Section("Settings", "settings", false)

APTX:Label("Settings", "Detection & Timing")
APTX:Label("Settings", "──────────────")

APTX:Slider("Settings", "Hit Pixels", "crosshair", 1, 80, hitPixels, function(v)
    hitPixels = v
    Config.set("hitPixels", v)
end)

APTX:Slider("Settings", "Tap Duration (ms)", "clock", 1, 200, math.floor(tapDuration * 1000), function(v)
    tapDuration = v / 1000
    Config.set("tapDuration", tapDuration)
end)

APTX:Label("Settings", "")
APTX:Label("Settings", "Hold Settings")
APTX:Label("Settings", "──────────────")

APTX:Slider("Settings", "Hold Interval (ms)", "repeat", 1, 50, math.floor(holdSendInterval * 1000), function(v)
    holdSendInterval = v / 1000
    Config.set("holdSendInterval", holdSendInterval)
end)

APTX:Slider("Settings", "Max Hold (s)", "timer", 1, 30, maxHoldTime, function(v)
    maxHoldTime = v
    Config.set("maxHoldTime", v)
end)

-- -------------------------------------------------------
-- Sección: Accuracy
-- -------------------------------------------------------
local accuracySection = APTX:Section("Accuracy", "crosshair", false)

APTX:Label("Accuracy", "Accuracy Simulation")
APTX:Label("Accuracy", "──────────────")

APTX:Toggle("Accuracy", "Enable Accuracy", "check-circle", accuracyEnabled, function(v)
    accuracyEnabled = v
    Config.set("accuracyEnabled", v)
end)

APTX:Label("Accuracy", "")
APTX:Label("Accuracy", "Rating Probabilities (weights)")
APTX:Label("Accuracy", "──────────────")
APTX:Label("Accuracy", "No necesitan sumar 100.")
APTX:Label("Accuracy", "Miss > 0 = puede fallar notas.")

-- Sliders de accuracy (actualizan el array ordenado)
local function updateWeight(ratingName, value)
    for _, entry in ipairs(accuracyWeights) do
        if entry.rating == ratingName then
            entry.weight = value
            break
        end
    end
    Config.set("acc" .. ratingName, value)
end

APTX:Slider("Accuracy", "Perfect", "crown", 0, 100, accuracyWeights[1].weight, function(v)
    updateWeight("Perfect", v)
end)

APTX:Slider("Accuracy", "Sick", "star", 0, 100, accuracyWeights[2].weight, function(v)
    updateWeight("Sick", v)
end)

APTX:Slider("Accuracy", "Good", "star", 0, 100, accuracyWeights[3].weight, function(v)
    updateWeight("Good", v)
end)

APTX:Slider("Accuracy", "Bad", "star", 0, 100, accuracyWeights[4].weight, function(v)
    updateWeight("Bad", v)
end)

APTX:Slider("Accuracy", "Miss", "x-circle", 0, 100, accuracyWeights[5].weight, function(v)
    updateWeight("Miss", v)
end)

APTX:Label("Accuracy", "")
APTX:Label("Accuracy", "Rating Timing Offsets")
APTX:Label("Accuracy", "──────────────")
APTX:Label("Accuracy", "Perfect: 0ms (instant)")
APTX:Label("Accuracy", "Sick: ~8ms")
APTX:Label("Accuracy", "Good: ~30ms")
APTX:Label("Accuracy", "Bad: ~65ms")
APTX:Label("Accuracy", "Miss: no se presiona")

-- -------------------------------------------------------
-- Sección: Keybinds
-- -------------------------------------------------------
local keybindsSection = APTX:Section("Keybinds", "edit-3", false)

APTX:Label("Keybinds", "Presiona una tecla para")
APTX:Label("Keybinds", "re-asignar cada flecha.")
APTX:Label("Keybinds", "──────────────")

-- Tracking de conexiones activas de keybind (evita acumulación)
local activeKeybindConns = {}
local activeKeybindLabels = {}

local bindButtons = {}
for i = 1, 4 do
    local btn = APTX:Button("Keybinds",
        string.format("Arrow %d: [ %s ]", i, KEY_NAMES[i]),
        "edit-2",
        function()
            -- Desconectar listener previo si existe
            if activeKeybindConns[i] then
                activeKeybindConns[i]:Disconnect()
                activeKeybindConns[i] = nil
            end
            if activeKeybindLabels[i] then
                pcall(function() activeKeybindLabels[i]:Remove() end)
                activeKeybindLabels[i] = nil
            end

            -- Pausar mientras se reasigna
            setRunning(false)

            local promptLabel = APTX:Label("Keybinds", "> Presiona una tecla para Arrow " .. i .. "...")
            if promptLabel then
                promptLabel:Edit({ color = Color3.fromRGB(255, 200, 50) })
                activeKeybindLabels[i] = promptLabel
            end

            local inputConn
            inputConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
                if gameProcessed then return end
                if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

                inputConn:Disconnect()
                activeKeybindConns[i] = nil

                local newKey = input.KeyCode
                if newKey and newKey ~= Enum.KeyCode.Unknown then
                    KEY_BINDS[i] = newKey
                    KEY_NAMES[i] = newKey.Name

                    btn:Edit({ text = string.format("Arrow %d: [ %s ]", i, KEY_NAMES[i]) })

                    if keybindLabelsRef[i] then
                        keybindLabelsRef[i]:Edit({ text = string.format("Arrow %d: [ %s ]", i, KEY_NAMES[i]) })
                    end

                    APTX:Notify({
                        title = "Keybind Updated",
                        content = string.format("Arrow %d → [ %s ]", i, KEY_NAMES[i]),
                        type = "success",
                        duration = 2,
                    })

                    Config.set("keybind_" .. i, newKey.Name)
                end

                if activeKeybindLabels[i] then
                    pcall(function() activeKeybindLabels[i]:Remove() end)
                    activeKeybindLabels[i] = nil
                end
            end)

            activeKeybindConns[i] = inputConn

            -- Timeout de seguridad
            task.delay(10, function()
                if activeKeybindConns[i] then
                    activeKeybindConns[i]:Disconnect()
                    activeKeybindConns[i] = nil
                end
                if activeKeybindLabels[i] then
                    pcall(function() activeKeybindLabels[i]:Remove() end)
                    activeKeybindLabels[i] = nil
                end
            end)
        end
    )
    bindButtons[i] = btn
end

-- -------------------------------------------------------
-- Sección: Info
-- -------------------------------------------------------
local infoSection = APTX:Section("Info", "info", false)

APTX:Label("Info", "Basically FNF - AutoPlayer v2.0")
APTX:Label("Info", "")
APTX:Label("Info", "Powered by APTX UI System")
APTX:Label("Info", "━━━━━━━━━━━━━━━━━━")
APTX:Label("Info", "• Keybinds configurables + persistentes")
APTX:Label("Info", "• Soporte Tap y Hold")
APTX:Label("Info", "• Accuracy simulation opcional")
APTX:Label("Info", "• 0 notas perdidas (salvo Miss weight)")

-- Notificación de inicio
task.delay(1, function()
    APTX:Notify({
        title = "AutoPlayer Ready",
        content = "Presiona Start. Accuracy desactivado = 0 fallos.",
        type = "info",
        duration = 4,
        ["topbar-icon"] = "play",
    })
end)

-- ============================================================
-- API pública
-- ============================================================

local API = {
    Start = function()
        if not isRunning then setRunning(true) end
    end,
    Stop = function()
        if isRunning then setRunning(false) end
    end,
    IsRunning = function()
        return isRunning
    end,
    Toggle = function()
        setRunning(not isRunning)
    end,
    GetStats = function()
        return {
            notesProcessed = notesProcessed,
            tapsProcessed  = tapsProcessed,
            holdsProcessed = holdsProcessed,
            isRunning      = isRunning,
        }
    end,
    ResetStats = function()
        notesProcessed = 0
        tapsProcessed  = 0
        holdsProcessed = 0
        updateStatsLabel()
    end,
    GetConfig = function()
        return {
            hitPixels        = hitPixels,
            tapDuration      = tapDuration,
            holdSendInterval = holdSendInterval,
            maxHoldTime      = maxHoldTime,
            accuracyEnabled  = accuracyEnabled,
        }
    end,
    SetKeybind = function(arrowIdx, keyCode)
        if arrowIdx < 1 or arrowIdx > 4 then return false end
        KEY_BINDS[arrowIdx] = keyCode
        KEY_NAMES[arrowIdx] = keyCode.Name
        if bindButtons[arrowIdx] then
            bindButtons[arrowIdx]:Edit({ text = string.format("Arrow %d: [ %s ]", arrowIdx, KEY_NAMES[arrowIdx]) })
        end
        if keybindLabelsRef[arrowIdx] then
            keybindLabelsRef[arrowIdx]:Edit({ text = string.format("Arrow %d: [ %s ]", arrowIdx, KEY_NAMES[arrowIdx]) })
        end
        Config.set("keybind_" .. arrowIdx, keyCode.Name)
        return true
    end,
    Destroy = function()
        setRunning(false)
        -- Limpiar conexiones de keybind pendientes
        for i = 1, 4 do
            if activeKeybindConns[i] then
                activeKeybindConns[i]:Disconnect()
                activeKeybindConns[i] = nil
            end
        end
        processedNotes = {}
        _G.__BasicallyFNF_AutoPlayer = nil
        APTX:Destroy()
    end,
}

_G.__BasicallyFNF_AutoPlayer = API
return API