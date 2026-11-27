-- ============================================================
-- MÓDULO: AIMBOT (Forsaken)
-- ROUND LIFECYCLE: el binding del botón de habilidad, el keybind
-- y el círculo FOV solo existen durante la ronda. Sin Heartbeat
-- de seguridad: la reaparición del botón ya es event-driven
-- (PlayerGui.DescendantAdded + Destroying).
-- ============================================================
local SCRIPT_VERSION = 3

local sharedTable = (type(shared) == "table" and shared)
	or (type(_G) == "table" and _G)
	or nil

-- Instancia única entre re-ejecuciones del script
if sharedTable then
	if sharedTable.__APTXAimbotVersion == SCRIPT_VERSION and sharedTable.__APTXAimbot then
		return sharedTable.__APTXAimbot
	end
	if type(sharedTable.__APTXAimbotCleanup) == "function" then
		pcall(sharedTable.__APTXAimbotCleanup)
	end
end

local Aimbot = {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local function getGameModule()
	local env = (type(getgenv) == "function" and getgenv()) or nil
	local g = env and env.APTXGame
	if not g and type(shared) == "table" then
		g = shared.__APTXGame
	end
	if not g and type(_G) == "table" then
		g = _G.APTXGame
	end
	if type(g) == "table"
		and type(g.OnRoundReady) == "table"
		and type(g.OnEnd) == "table"
	then
		return g
	end
	return nil
end

local Game = getGameModule()

local player = Players.LocalPlayer
local character = nil
local humanoid = nil
local defaultKeybind = Enum.KeyCode.ButtonL1

local state = {
    enabled = false,
    showFov = true,
}

local defaultProfile = {
    enabled = true,
    mode = "CharacterLock",
    button = nil,
    keybind = Enum.KeyCode.ButtonL1,

    aim = {
        fovRadius = 150,
        targetPart = "UpperTorso",
        requireLineOfSight = false,
        duration = 1,
        maxDistance = 1000,
    },

    camlock = {
        smoothnessEnabled = true,
        smoothness = 0.15,
        maxDegreesPerSecond = 720,
    },

    characterLock = {
        smoothnessEnabled = false,
        smoothness = 0.2,
        maxDegreesPerSecond = 720,
    },

    prediction = {
        enabled = false,
        intensity = 1,
        leadTime = 0.2,
        maxOffset = 6,
        smoothing = 0.25,
        useVertical = false,
        teleportResetDistance = 45,
    },

    stop = {
        stopOnClose = false,
        closeDistance = 10,
    },

    targeting = {
        preferCurrentTarget = true,
        currentTargetBias = 0.35,
    },
}

local globalOverrides = {}
local profileStore = {}

local runtime = {
    aiming = false,
    mode = nil,
    profile = nil,
    targetModel = nil,
    targetKey = nil,
    targetFolder = nil,
    startedAt = 0,
    duration = 1,
    previousAutoRotate = nil,
    autoRotateHumanoid = nil,
    aimConnection = nil,
    stopRequested = false,
    stopToken = nil,

    prediction = {
        lastPosition = nil,
        lastTime = 0,
        offset = Vector3.new(),
    },
}

local lastWarnTimes = {}
local cachedCharName = nil
local cachedCharFolder = nil
local cachedCharModel = nil
local cachedCharTime = 0

local fovGui = nil
local fovCircle = nil

-- === Estado de binding del botón ===
local buttonBinding = {
    targetButtonName = nil,
    targetCharacterName = nil,
    boundButton = nil,
    boundDestroyConn = nil,
    guiAddedConn = nil,
    watchedPlayerGui = nil,

    -- Conexión activa (Activated / InputBegan)
    shootConnection = nil,
}

-- ============================================================================
-- UTILIDADES DE TABLAS
-- ============================================================================

local function deepCopy(t)
    if typeof(t) ~= "table" then
        return t
    end

    local copy = {}

    for key, value in pairs(t) do
        copy[key] = deepCopy(value)
    end

    return copy
end

local function deepMerge(base, override)
    if typeof(override) ~= "table" then
        return base
    end

    for key, value in pairs(override) do
        if typeof(value) == "table" then
            if typeof(base[key]) == "table" then
                deepMerge(base[key], value)
            else
                base[key] = deepCopy(value)
            end
        else
            base[key] = value
        end
    end

    return base
end

-- ============================================================================
-- NORMALIZACIÓN / CLAMP DEL PERFIL
-- ============================================================================

local function normalizeMode(mode)
    if typeof(mode) ~= "string" then
        return nil
    end

    local lower = mode:lower()

    if lower == "characterlock" or lower == "character" then
        return "CharacterLock"
    end

    if lower == "camlock" or lower == "cam"
        or lower == "camlockclose" or lower == "closelock" or lower == "closecam" then
        return "CamLock"
    end

    return nil
end

local function clampNumber(value, fallback, minValue, maxValue)
    local num = tonumber(value)

    if num == nil then
        num = fallback
    end

    if minValue then
        num = math.max(minValue, num)
    end

    if maxValue then
        num = math.min(maxValue, num)
    end

    return num
end

local function clampProfile(profile)
    profile.mode = normalizeMode(profile.mode) or "CharacterLock"

    if typeof(profile.keybind) ~= "EnumItem" then
        profile.keybind = defaultKeybind
    end

    if typeof(profile.button) ~= "string" or profile.button == "" then
        profile.button = nil
    end

    profile.enabled = profile.enabled == true

    profile.aim = profile.aim or {}
    profile.aim.fovRadius = clampNumber(profile.aim.fovRadius, 150, 1, 2000)

    if typeof(profile.aim.targetPart) ~= "string" or profile.aim.targetPart == "" then
        profile.aim.targetPart = "UpperTorso"
    end

    profile.aim.requireLineOfSight = profile.aim.requireLineOfSight == true
    profile.aim.duration = clampNumber(profile.aim.duration, 1, 0.05, 60)
    profile.aim.maxDistance = clampNumber(profile.aim.maxDistance, 1000, 1, 5000)

    profile.camlock = profile.camlock or {}
    profile.camlock.smoothnessEnabled = profile.camlock.smoothnessEnabled ~= false
    profile.camlock.smoothness = clampNumber(profile.camlock.smoothness, 0.15, 0, 1)

    local camMaxTurn = tonumber(profile.camlock.maxDegreesPerSecond)
    profile.camlock.maxDegreesPerSecond = camMaxTurn and math.clamp(camMaxTurn, 1, 3600) or nil

    profile.characterLock = profile.characterLock or {}
    profile.characterLock.smoothnessEnabled = profile.characterLock.smoothnessEnabled == true
    profile.characterLock.smoothness = clampNumber(profile.characterLock.smoothness, 0.2, 0, 1)

    local charMaxTurn = tonumber(profile.characterLock.maxDegreesPerSecond)
    profile.characterLock.maxDegreesPerSecond = charMaxTurn and math.clamp(charMaxTurn, 1, 3600) or nil

    profile.prediction = profile.prediction or {}
    profile.prediction.enabled = profile.prediction.enabled == true
    profile.prediction.intensity = clampNumber(profile.prediction.intensity, 1, 0, 10)
    profile.prediction.leadTime = clampNumber(profile.prediction.leadTime, 0.2, 0, 2)
    profile.prediction.maxOffset = clampNumber(profile.prediction.maxOffset, 6, 0, 50)
    profile.prediction.smoothing = clampNumber(profile.prediction.smoothing, 0.25, 0, 1)
    profile.prediction.useVertical = profile.prediction.useVertical == true
    profile.prediction.teleportResetDistance = clampNumber(profile.prediction.teleportResetDistance, 45, 1, 500)

    profile.stop = profile.stop or {}
    profile.stop.stopOnClose = profile.stop.stopOnClose == true
    profile.stop.closeDistance = clampNumber(profile.stop.closeDistance, 10, 0, 500)

    profile.targeting = profile.targeting or {}
    profile.targeting.preferCurrentTarget = profile.targeting.preferCurrentTarget ~= false
    profile.targeting.currentTargetBias = clampNumber(profile.targeting.currentTargetBias, 0.35, 0, 0.95)

    return profile
end

-- ============================================================================
-- REGISTRO DE PERFILES POR PERSONAJE
-- ============================================================================

local function register(raw)
    if not raw or not raw.character or not raw.button then
        return
    end

    local overrides = {
        aim = {},
        camlock = {},
        characterLock = {},
        prediction = {},
        stop = {},
        targeting = {},
    }

    if raw.duration ~= nil then
        overrides.aim.duration = tonumber(raw.duration)
    end

    if raw.prediction ~= nil then
        overrides.prediction.enabled = raw.prediction == true
    end

    if raw.stopOnClose ~= nil then
        overrides.stop.stopOnClose = raw.stopOnClose == true
    end

    for _, key in ipairs({"aim", "camlock", "characterLock", "prediction", "stop", "targeting"}) do
        if typeof(raw[key]) == "table" then
            deepMerge(overrides[key], raw[key])
        end
    end

    profileStore[raw.character] = {
        meta = {
            character = raw.character,
            button = raw.button,
            keybind = raw.keybind or defaultKeybind,
            enabled = raw.enabled ~= false,
            mode = normalizeMode(raw.mode) or "CharacterLock",
        },
        overrides = overrides,
    }
end

register({
    character = "Chance",
    button = "Shot",
    keybind = Enum.KeyCode.ButtonL1,
    mode = "CharacterLock",
})

register({
    character = "Sixer",
    button = "DemonicPursuit",
    keybind = Enum.KeyCode.ButtonL2,
    mode = "CamLock",
    stopOnClose = true,
})

register({
    character = "Noli",
    button = "VoidRush",
    keybind = Enum.KeyCode.ButtonL2,
    mode = "CamLock",
    stopOnClose = true,
})

register({
    character = "Azure",
    button = "Grab",
    keybind = Enum.KeyCode.ButtonR1,
    mode = "CamLock",
    prediction = true,
    stopOnClose = true,
})

register({
    character = "JohnDoe",
    button = "CorruptEnergy",
    keybind = Enum.KeyCode.ButtonL2,
    mode = "CamLock",
    stopOnClose = true,
})

register({
    character = "c00lkidd",
    button = "WalkspeedOverride",
    keybind = Enum.KeyCode.ButtonL1,
    mode = "CamLock",
    stopOnClose = true,
})

register({
    character = "Guest1337",
    button = "Punch",
    keybind = Enum.KeyCode.ButtonR1,
    duration = 0.4,
    mode = "CharacterLock",
})

-- ============================================================================
-- RESOLUCIÓN DE PERFILES
-- ============================================================================

local function getEffectiveProfile(characterName)
    local entry = profileStore[characterName]

    if not entry then
        return nil
    end

    local profile = deepCopy(defaultProfile)
    deepMerge(profile, globalOverrides)
    deepMerge(profile, entry.overrides)

    profile.character = characterName
    profile.button = entry.meta.button
    profile.keybind = entry.meta.keybind
    profile.enabled = entry.meta.enabled
    profile.mode = entry.meta.mode

    return clampProfile(profile)
end

-- ============================================================================
-- WARN RATE-LIMITED
-- ============================================================================

local function warnFail(key, message)
    local now = os.clock()

    if not lastWarnTimes[key] or now - lastWarnTimes[key] >= 1 then
        lastWarnTimes[key] = now
        warn(message)
    end
end

-- ============================================================================
-- FOV CIRCLE
-- ============================================================================

local function getGlobalFovRadius()
    local profile = deepCopy(defaultProfile)
    deepMerge(profile, globalOverrides)
    clampProfile(profile)
    return profile.aim.fovRadius
end

local lastFovRadius = nil

local function updateFOVCircle()
    if not fovCircle then
        return
    end

    local radius = getGlobalFovRadius()
    if radius == lastFovRadius then
        return
    end

    lastFovRadius = radius
    fovCircle.Size = UDim2.fromOffset(radius * 2, radius * 2)
end

local function setFOVVisible(value)
    state.showFov = value == true

    if fovGui then
        fovGui.Enabled = state.showFov
    end
end

local function createFOVGui()
    if fovGui then
        return
    end

    local playerGui = player:WaitForChild("PlayerGui")

    fovGui = Instance.new("ScreenGui")
    fovGui.Name = "AimbotFOV"
    fovGui.ResetOnSpawn = false
    fovGui.IgnoreGuiInset = true
    fovGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    fovGui.Enabled = state.showFov
    fovGui.Parent = playerGui

    fovCircle = Instance.new("Frame")
    fovCircle.Name = "FOVCircle"
    fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    fovCircle.Position = UDim2.fromScale(0.5, 0.5)
    fovCircle.BackgroundTransparency = 1
    fovCircle.BorderSizePixel = 0
    fovCircle.ZIndex = 1

    local circleStroke = Instance.new("UIStroke")
    circleStroke.Thickness = 2
    circleStroke.Transparency = 0.15
    circleStroke.Color = Color3.fromRGB(255, 255, 255)
    circleStroke.Parent = fovCircle

    local circleCorner = Instance.new("UICorner")
    circleCorner.CornerRadius = UDim.new(1, 0)
    circleCorner.Parent = fovCircle

    fovCircle.Parent = fovGui

    updateFOVCircle()
end

-- ============================================================================
-- COOLDOWN DEL BOTÓN DE HABILIDAD
-- ============================================================================

local function parseCooldownNumber(value)
    if typeof(value) == "number" then
        return value
    end

    if typeof(value) ~= "string" then
        return 0
    end

    local num = value:match("%d+%.?%d*")
    return tonumber(num) or 0
end

local function parseCooldownInstance(inst)
    if not inst then
        return 0
    end

    if inst:IsA("NumberValue") then
        return inst.Value
    end

    if inst:IsA("StringValue") then
        return parseCooldownNumber(inst.Value)
    end

    if inst:IsA("TextLabel") or inst:IsA("TextBox") or inst:IsA("TextButton") then
        return parseCooldownNumber(inst.Text)
    end

    return 0
end

local function resolvePath(path)
    local inst = player

    for name in path:gmatch("[^%.]+") do
        if not inst then
            return nil
        end

        inst = inst:FindFirstChild(name)
    end

    return inst
end

local function getCooldownForProfile(profile)
    if not profile or not profile.button then
        return 0
    end

    local button = resolvePath("PlayerGui.MainUI.AbilityContainer." .. profile.button)

    if not button or typeof(button) ~= "Instance" then
        warnFail("cooldown_button_" .. tostring(profile.character),
            "[Aimbot] Ability button missing: " .. tostring(profile.button))
        return 0
    end

    local cooldown = button:FindFirstChild("Cooldown") or button:FindFirstChild("CooldownTime")

    if not cooldown then
        return 0
    end

    return parseCooldownInstance(cooldown)
end

-- ============================================================================
-- INFO DEL PERSONAJE LOCAL
-- ============================================================================

local function getLocalCharInfo(force)
    local now = os.clock()

    if not force and now - cachedCharTime < 0.25 then
        return cachedCharName, cachedCharFolder
    end

    cachedCharName = nil
    cachedCharFolder = nil
    cachedCharModel = nil
    cachedCharTime = now

    local playersFolder = Workspace:FindFirstChild("Players")

    if not playersFolder then
        return nil, nil
    end

    local folders = {
        "Survivors",
        "Killers",
    }

    for _, folderName in ipairs(folders) do
        local folder = playersFolder:FindFirstChild(folderName)

        if folder then
            for _, child in ipairs(folder:GetChildren()) do
                local success, username = pcall(function()
                    return child:GetAttribute("Username")
                end)

                if success and username == player.Name then
                    cachedCharName = child.Name
                    cachedCharFolder = folderName

                    if child:IsA("Model") then
                        cachedCharModel = child
                    elseif child:IsA("Player") then
                        cachedCharModel = child.Character
                    end

                    return cachedCharName, cachedCharFolder
                end
            end
        end
    end

    return nil, nil
end

local function getLocalCharacterModel()
    getLocalCharInfo(false)

    if cachedCharModel and cachedCharModel.Parent then
        return cachedCharModel
    end

    return player.Character
end

local function getLocalHumanoid()
    local model = getLocalCharacterModel()
    return model and model:FindFirstChildOfClass("Humanoid") or nil
end

local function GetChar()
    return getLocalCharInfo(false)
end

local function getActiveProfile()
    local charName = GetChar()

    if not charName then
        return nil
    end

    return getEffectiveProfile(charName)
end

local function isLocalKiller()
    local _, localFolderName = getLocalCharInfo(false)
    return localFolderName == "Killers"
end

-- ============================================================================
-- TARGETING
-- ============================================================================

local function getTargets()
    local list = {}
    local _, localFolderName = getLocalCharInfo(false)
    local targetFolderName = "Killers"

    if localFolderName == "Killers" then
        targetFolderName = "Survivors"
    end

    local playersFolder = Workspace:FindFirstChild("Players")

    if not playersFolder then
        return list
    end

    local targetFolder = playersFolder:FindFirstChild(targetFolderName)

    if not targetFolder then
        return list
    end

    for _, child in ipairs(targetFolder:GetChildren()) do
        if child:IsA("Model") then
            local success, username = pcall(function()
                return child:GetAttribute("Username")
            end)

            if not (success and username == player.Name) then
                table.insert(list, child)
            end
        elseif child:IsA("Player") and child ~= player and child.Character then
            table.insert(list, child.Character)
        end
    end

    return list
end

-- Candidatos de killers para el modo de 2 killers. Se conservan como
-- máximo dos modelos, que es el único modo adicional soportado.
local MAX_AIMBOT_KILLERS = 2

local function getKillerCandidates()
    local list = {}
    local playersFolder = Workspace:FindFirstChild("Players")

    if not playersFolder then
        return list
    end

    local killersFolder = playersFolder:FindFirstChild("Killers")

    if not killersFolder then
        return list
    end

    for _, child in ipairs(killersFolder:GetChildren()) do
        if #list >= MAX_AIMBOT_KILLERS then
            break
        end

        local model = nil
        if child:IsA("Model") then
            model = child
        elseif child:IsA("Player") and child.Character then
            model = child.Character
        end

        if model then
            local hum = model:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health > 0 then
                list[#list + 1] = model
            end
        end
    end

    return list
end

local function getRootPart(target)
    if not target then
        return nil
    end

    local root = target:FindFirstChild("HumanoidRootPart")
        or target:FindFirstChild("Torso")
        or target:FindFirstChild("UpperTorso")

    if root and root:IsA("BasePart") then
        return root
    end

    return nil
end

local function getAimPartFor(target, profile)
    if not target then
        return nil
    end

    local targetPart = profile and profile.aim.targetPart or "UpperTorso"

    local preferred = target:FindFirstChild(targetPart)

    if preferred and preferred:IsA("BasePart") then
        return preferred
    end

    local upperTorso = target:FindFirstChild("UpperTorso")

    if upperTorso and upperTorso:IsA("BasePart") then
        return upperTorso
    end

    local torso = target:FindFirstChild("Torso")

    if torso and torso:IsA("BasePart") then
        return torso
    end

    local root = target:FindFirstChild("HumanoidRootPart")

    if root and root:IsA("BasePart") then
        return root
    end

    return nil
end

local function isValidTarget(target, profile)
    if not target or not target.Parent then
        return false
    end

    local hum = target:FindFirstChildOfClass("Humanoid")

    if hum and hum.Health <= 0 then
        return false
    end

    return getAimPartFor(target, profile) ~= nil
end

local function getLocalRootPart()
    local localCharacter = getLocalCharacterModel()

    if not localCharacter then
        return nil
    end

    local root = localCharacter:FindFirstChild("HumanoidRootPart")
        or localCharacter:FindFirstChild("Torso")

    if root and root:IsA("BasePart") then
        return root
    end

    return nil
end

local function getLocalPosition()
    local root = getLocalRootPart()

    if root then
        return root.Position
    end

    local camera = Workspace.CurrentCamera

    if camera then
        return camera.CFrame.Position
    end

    return nil
end

local function getNearestKiller(profile)
    local origin = getLocalPosition()

    if not origin then
        return nil
    end

    local nearest = nil
    local nearestDistance = nil

    for _, killer in ipairs(getKillerCandidates()) do
        if isValidTarget(killer, profile) then
            local targetPart = getRootPart(killer) or getAimPartFor(killer, profile)

            if targetPart then
                local distance = (targetPart.Position - origin).Magnitude

                if nearestDistance == nil or distance < nearestDistance then
                    nearest = killer
                    nearestDistance = distance
                end
            end
        end
    end

    return nearest
end

local function hasLineOfSight(part, profile)
    if not part or not part.Parent then
        return false
    end

    if not profile or not profile.aim.requireLineOfSight then
        return true
    end

    local camera = Workspace.CurrentCamera

    if not camera then
        return true
    end

    local origin = camera.CFrame.Position
    local direction = part.Position - origin

    if direction.Magnitude < 0.001 then
        return true
    end

    local filter = {}
    local localCharacter = getLocalCharacterModel()

    if localCharacter then
        table.insert(filter, localCharacter)
    end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = filter

    local result = Workspace:Raycast(origin, direction, params)

    if not result then
        return true
    end

    return result.Instance:IsDescendantOf(part.Parent)
end

local function getTargetIdentity(target)
    if not target then
        return nil
    end

    local success, username = pcall(function()
        return target:GetAttribute("Username")
    end)

    if success and username ~= nil and tostring(username) ~= "" then
        return tostring(username)
    end

    return target.Name
end

local function getTargetInFOV(profile)
    local camera = Workspace.CurrentCamera

    if not camera or not profile then
        return nil
    end

    local viewport = camera.ViewportSize
    local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
    local origin = getLocalPosition() or camera.CFrame.Position
    local _, localFolderName = getLocalCharInfo(false)
    local preferNearest = localFolderName == "Survivors"

    local bestTarget = nil
    local bestScore = math.huge

    for _, target in ipairs(getTargets()) do
        if isValidTarget(target, profile) then
            local part = getAimPartFor(target, profile)

            if part then
                local screenPosition, visible = camera:WorldToViewportPoint(part.Position)

                if visible and screenPosition.Z > 0 then
                    local screenPoint = Vector2.new(screenPosition.X, screenPosition.Y)
                    local screenDistance = (screenPoint - center).Magnitude

                    if screenDistance <= profile.aim.fovRadius then
                        if hasLineOfSight(part, profile) then
                            local distance = (part.Position - origin).Magnitude

                            if distance <= profile.aim.maxDistance then
                                local score = preferNearest and distance
                                    or (screenDistance + distance * 0.25)

                                if not preferNearest
                                    and profile.targeting.preferCurrentTarget
                                    and runtime.aiming
                                    and runtime.targetKey == getTargetIdentity(target) then
                                    score = score * (1 - profile.targeting.currentTargetBias)
                                end

                                if score < bestScore then
                                    bestScore = score
                                    bestTarget = target
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return bestTarget
end

local function getTargetFolderForLocal()
    local _, localFolderName = getLocalCharInfo(false)

    if localFolderName == "Killers" then
        return "Survivors"
    end

    return "Killers"
end

local function resolveTargetByIdentity(folderName, identity)
    if not folderName or not identity then
        return nil
    end

    local playersFolder = Workspace:FindFirstChild("Players")

    if not playersFolder then
        return nil
    end

    local folder = playersFolder:FindFirstChild(folderName)

    if not folder then
        return nil
    end

    for _, child in ipairs(folder:GetChildren()) do
        local model = nil

        if child:IsA("Model") then
            model = child
        elseif child:IsA("Player") and child.Character then
            model = child.Character
        end

        if model then
            local success, username = pcall(function()
                return model:GetAttribute("Username")
            end)

            if (success and username == identity)
                or model.Name == identity
                or child.Name == identity then
                return model
            end
        end
    end

    return nil
end

local function isWithinCloseDistance(part, profile)
    local localPosition = getLocalPosition()

    if not localPosition or not part then
        return false
    end

    local closeDistance = profile and profile.stop.closeDistance or 10
    return (part.Position - localPosition).Magnitude <= closeDistance
end

-- ============================================================================
-- MATEMÁTICAS DE SUAVIZADO
-- ============================================================================

local function frameAlpha(smoothness, dt)
    smoothness = tonumber(smoothness) or 0
    dt = tonumber(dt) or 0

    if dt <= 0 then
        return 1
    end

    if smoothness <= 0 then
        smoothness = 0.01
    end

    if smoothness >= 1 then
        return 1
    end

    return 1 - math.pow(1 - smoothness, dt * 60)
end

local function angleDifference(fromYaw, toYaw)
    local diff = (toYaw - fromYaw) % (math.pi * 2)

    if diff > math.pi then
        diff = diff - (math.pi * 2)
    end

    return diff
end

-- ============================================================================
-- PREDICCIÓN
-- ============================================================================

local function resetPrediction(basePart)
    runtime.prediction.offset = Vector3.new()
    runtime.prediction.lastPosition = basePart and basePart.Position or nil
    runtime.prediction.lastTime = os.clock()
end

local function updatePrediction(basePart, aimPart, profile, dt)
    if not basePart or not aimPart then
        return nil
    end

    local pred = profile.prediction
    local now = os.clock()

    if not pred.enabled then
        runtime.prediction.offset = Vector3.new()
        runtime.prediction.lastPosition = basePart.Position
        runtime.prediction.lastTime = now
        return aimPart.Position
    end

    local measuredVelocity = Vector3.new()

    if runtime.prediction.lastPosition and now > runtime.prediction.lastTime then
        local elapsed = now - runtime.prediction.lastTime

        if elapsed > 0.0005 then
            local delta = basePart.Position - runtime.prediction.lastPosition

            if delta.Magnitude > pred.teleportResetDistance then
                runtime.prediction.offset = Vector3.new()
                measuredVelocity = Vector3.new()
            else
                measuredVelocity = delta / elapsed
            end
        end
    end

    local velocity = basePart.AssemblyLinearVelocity

    if velocity.Magnitude < 0.05 then
        velocity = measuredVelocity
    end

    if velocity.Magnitude ~= velocity.Magnitude or velocity.Magnitude == math.huge then
        velocity = Vector3.new()
    end

    if not pred.useVertical then
        velocity = Vector3.new(velocity.X, 0, velocity.Z)
    end

    local desiredOffset = velocity * (pred.leadTime * pred.intensity)

    if desiredOffset.Magnitude > pred.maxOffset then
        desiredOffset = desiredOffset.Unit * pred.maxOffset
    end

    local alpha = frameAlpha(pred.smoothing, dt)
    runtime.prediction.offset = runtime.prediction.offset:Lerp(desiredOffset, alpha)

    runtime.prediction.lastPosition = basePart.Position
    runtime.prediction.lastTime = now

    return aimPart.Position + runtime.prediction.offset
end

-- ============================================================================
-- ROTACIÓN DEL ROOT (CHARACTERLOCK)
-- ============================================================================

local function rotateRootToPosition(rootPart, position, profile, dt)
    if not rootPart or not position then
        return
    end

    local direction = position - rootPart.Position

    if direction.Magnitude <= 0.1 then
        return
    end

    local desiredYaw = math.atan2(-direction.X, -direction.Z)
    local lookVector = rootPart.CFrame.LookVector
    local currentYaw = math.atan2(-lookVector.X, -lookVector.Z)
    local diff = angleDifference(currentYaw, desiredYaw)

    local alpha = 1

    if profile.characterLock.smoothnessEnabled then
        alpha = frameAlpha(profile.characterLock.smoothness, dt)
    end

    local maxDegrees = profile.characterLock.maxDegreesPerSecond

    if maxDegrees and maxDegrees > 0 and math.abs(diff) > 0.0001 then
        local maxAngle = math.rad(maxDegrees) * dt
        alpha = math.min(alpha, math.clamp(maxAngle / math.abs(diff), 0, 1))
    end

    local yaw = currentYaw + diff * alpha
    rootPart.CFrame = CFrame.new(rootPart.Position) * CFrame.Angles(0, yaw, 0)
end

-- ============================================================================
-- STOP / RUNTIME LIFECYCLE
-- ============================================================================

local function stopAimbot()
    if runtime.aimConnection then
        runtime.aimConnection:Disconnect()
        runtime.aimConnection = nil
    end

    pcall(function()
        RunService:UnbindFromRenderStep("AimbotCamLock")
    end)

    if runtime.previousAutoRotate ~= nil
        and runtime.autoRotateHumanoid
        and runtime.autoRotateHumanoid.Parent then
        runtime.autoRotateHumanoid.AutoRotate = runtime.previousAutoRotate
    end

    runtime.aiming = false
    runtime.mode = nil
    runtime.profile = nil
    runtime.targetModel = nil
    runtime.targetKey = nil
    runtime.targetFolder = nil
    runtime.startedAt = 0
    runtime.duration = 1
    runtime.previousAutoRotate = nil
    runtime.autoRotateHumanoid = nil
    runtime.stopRequested = false
    runtime.stopToken = nil

    runtime.prediction.offset = Vector3.new()
    runtime.prediction.lastPosition = nil
    runtime.prediction.lastTime = 0
end

local function requestStop()
    if runtime.stopRequested then
        return
    end

    local token = runtime.stopToken

    if not token then
        return
    end

    runtime.stopRequested = true

    task.defer(function()
        if runtime.stopToken == token then
            stopAimbot()
        else
            runtime.stopRequested = false
        end
    end)
end

local function getRuntimeTarget()
    local profile = runtime.profile

    if not profile then
        return nil
    end

    local model = runtime.targetModel

    if model and model.Parent and isValidTarget(model, profile) then
        return model
    end

    model = resolveTargetByIdentity(runtime.targetFolder, runtime.targetKey)

    if model and isValidTarget(model, profile) then
        return model
    end

    return nil
end

-- ============================================================================
-- MODOS DE AIMBOT
-- ============================================================================

local function startSurvivorCharacterLock(profile)
    local localModel = getLocalCharacterModel()
    local localHumanoid = localModel and localModel:FindFirstChildOfClass("Humanoid")

    if not localModel or not localHumanoid then
        warnFail("local_character", "[Aimbot] Missing local character or humanoid")
        return
    end

    if localHumanoid.Health <= 0 then
        warnFail("local_dead", "[Aimbot] Local humanoid is dead")
        return
    end

    local killer = getNearestKiller(profile)

    if not killer or not isValidTarget(killer, profile) then
        warnFail("nearest_killer", "[Aimbot] No valid killer found for survivor lock")
        return
    end

    if runtime.aiming then
        stopAimbot()
    end

    runtime.aiming = true
    runtime.mode = "CharacterLock"
    runtime.profile = profile
    runtime.targetModel = killer
    runtime.targetKey = getTargetIdentity(killer)
    runtime.targetFolder = "Killers"
    runtime.startedAt = os.clock()
    runtime.duration = profile.aim.duration
    runtime.previousAutoRotate = localHumanoid.AutoRotate
    runtime.autoRotateHumanoid = localHumanoid
    runtime.stopRequested = false
    runtime.stopToken = {}

    localHumanoid.AutoRotate = false
    resetPrediction(getRootPart(killer) or getAimPartFor(killer, profile))

    runtime.aimConnection = RunService.Heartbeat:Connect(function(dt)
        if not runtime.aiming
            or runtime.mode ~= "CharacterLock"
            or not state.enabled
            or not runtime.profile
            or not runtime.profile.enabled then
            requestStop()
            return
        end

        local currentHumanoid = getLocalHumanoid()

        if not currentHumanoid or currentHumanoid.Health <= 0 then
            requestStop()
            return
        end

        if os.clock() - runtime.startedAt >= runtime.duration then
            requestStop()
            return
        end

        local currentKiller = getNearestKiller(runtime.profile)

        if not currentKiller or not isValidTarget(currentKiller, runtime.profile) then
            requestStop()
            return
        end

        local targetRoot = getRootPart(currentKiller)
        local aimPart = getAimPartFor(currentKiller, runtime.profile) or targetRoot

        if not aimPart then
            requestStop()
            return
        end

        if currentKiller ~= runtime.targetModel then
            runtime.targetModel = currentKiller
            runtime.targetKey = getTargetIdentity(currentKiller)
            runtime.targetFolder = "Killers"
            resetPrediction(targetRoot or aimPart)
        end

        local aimPosition = updatePrediction(targetRoot or aimPart, aimPart, runtime.profile, dt)

        if not aimPosition then
            return
        end

        local rootPart = getLocalRootPart()

        if not rootPart then
            return
        end

        rotateRootToPosition(rootPart, aimPosition, runtime.profile, dt)
    end)
end

local function startTargetCharacterLock(profile, target)
    local identity = getTargetIdentity(target)

    if not identity then
        warnFail("target_identity", "[Aimbot] Could not resolve target identity")
        return
    end

    local localModel = getLocalCharacterModel()
    local localHumanoid = localModel and localModel:FindFirstChildOfClass("Humanoid")

    if not localModel or not localHumanoid then
        warnFail("local_character", "[Aimbot] Missing local character or humanoid")
        return
    end

    if localHumanoid.Health <= 0 then
        warnFail("local_dead", "[Aimbot] Local humanoid is dead")
        return
    end

    local basePart = getRootPart(target) or getAimPartFor(target, profile)

    if profile.stop.stopOnClose and basePart and isWithinCloseDistance(basePart, profile) then
        return
    end

    if runtime.aiming then
        stopAimbot()
    end

    runtime.aiming = true
    runtime.mode = "CharacterLock"
    runtime.profile = profile
    runtime.targetModel = target
    runtime.targetKey = identity
    runtime.targetFolder = getTargetFolderForLocal()
    runtime.startedAt = os.clock()
    runtime.duration = profile.aim.duration
    runtime.previousAutoRotate = localHumanoid.AutoRotate
    runtime.autoRotateHumanoid = localHumanoid
    runtime.stopRequested = false
    runtime.stopToken = {}

    localHumanoid.AutoRotate = false
    resetPrediction(basePart)

    runtime.aimConnection = RunService.Heartbeat:Connect(function(dt)
        if not runtime.aiming
            or runtime.mode ~= "CharacterLock"
            or not state.enabled
            or not runtime.profile
            or not runtime.profile.enabled then
            requestStop()
            return
        end

        local currentHumanoid = getLocalHumanoid()

        if not currentHumanoid or currentHumanoid.Health <= 0 then
            requestStop()
            return
        end

        if os.clock() - runtime.startedAt >= runtime.duration then
            requestStop()
            return
        end

        local targetModel = getRuntimeTarget()

        if not targetModel then
            requestStop()
            return
        end

        local targetRoot = getRootPart(targetModel)
        local aimPart = getAimPartFor(targetModel, runtime.profile) or targetRoot

        if not aimPart then
            requestStop()
            return
        end

        if targetModel ~= runtime.targetModel then
            runtime.targetModel = targetModel
            resetPrediction(targetRoot or aimPart)
        end

        if runtime.profile.stop.stopOnClose
            and isWithinCloseDistance(targetRoot or aimPart, runtime.profile) then
            requestStop()
            return
        end

        local aimPosition = updatePrediction(targetRoot or aimPart, aimPart, runtime.profile, dt)

        if not aimPosition then
            return
        end

        local rootPart = getLocalRootPart()

        if not rootPart then
            return
        end

        rotateRootToPosition(rootPart, aimPosition, runtime.profile, dt)
    end)
end

local function startCamLock(profile, target)
    local identity = getTargetIdentity(target)

    if not identity then
        warnFail("target_identity", "[Aimbot] Could not resolve target identity")
        return
    end

    local basePart = getRootPart(target) or getAimPartFor(target, profile)

    if profile.stop.stopOnClose and basePart and isWithinCloseDistance(basePart, profile) then
        return
    end

    if runtime.aiming then
        stopAimbot()
    end

    runtime.aiming = true
    runtime.mode = "CamLock"
    runtime.profile = profile
    runtime.targetModel = target
    runtime.targetKey = identity
    runtime.targetFolder = getTargetFolderForLocal()
    runtime.startedAt = os.clock()
    runtime.duration = profile.aim.duration
    runtime.stopRequested = false
    runtime.stopToken = {}

    resetPrediction(basePart)

    RunService:BindToRenderStep("AimbotCamLock", Enum.RenderPriority.Camera.Value + 1, function(dt)
        if not runtime.aiming
            or runtime.mode ~= "CamLock"
            or not state.enabled
            or not runtime.profile
            or not runtime.profile.enabled then
            requestStop()
            return
        end

        if os.clock() - runtime.startedAt >= runtime.duration then
            requestStop()
            return
        end

        local targetModel = getRuntimeTarget()

        if not targetModel then
            requestStop()
            return
        end

        local targetRoot = getRootPart(targetModel)
        local aimPart = getAimPartFor(targetModel, runtime.profile) or targetRoot

        if not aimPart then
            requestStop()
            return
        end

        if targetModel ~= runtime.targetModel then
            runtime.targetModel = targetModel
            resetPrediction(targetRoot or aimPart)
        end

        if runtime.profile.stop.stopOnClose
            and isWithinCloseDistance(targetRoot or aimPart, runtime.profile) then
            requestStop()
            return
        end

        local aimPosition = updatePrediction(targetRoot or aimPart, aimPart, runtime.profile, dt)

        if not aimPosition then
            return
        end

        local camera = Workspace.CurrentCamera

        if not camera then
            return
        end

        local cameraPosition = camera.CFrame.Position
        local offset = aimPosition - cameraPosition

        if offset.Magnitude <= 0.001 then
            return
        end

        local currentDirection = camera.CFrame.LookVector
        local targetDirection = offset.Unit

        local alpha = 1

        if runtime.profile.camlock.smoothnessEnabled then
            alpha = frameAlpha(runtime.profile.camlock.smoothness, dt)
        end

        local maxDegrees = runtime.profile.camlock.maxDegreesPerSecond

        if maxDegrees and maxDegrees > 0 then
            local angle = math.acos(math.clamp(currentDirection:Dot(targetDirection), -1, 1))

            if angle > 0.0001 then
                local maxAngle = math.rad(maxDegrees) * dt
                alpha = math.min(alpha, math.clamp(maxAngle / angle, 0, 1))
            end
        end

        local newDirection = currentDirection:Lerp(targetDirection, alpha)

        if newDirection.Magnitude <= 0.001 then
            newDirection = currentDirection
        end

        camera.CFrame = CFrame.lookAt(
            cameraPosition,
            cameraPosition + newDirection.Unit,
            camera.CFrame.UpVector
        )
    end)
end

local function executeProfile(profile)
    if not state.enabled then
        return
    end

    if not profile or not profile.enabled then
        return
    end

    if getCooldownForProfile(profile) > 0 then
        return
    end

    if runtime.aiming then
        stopAimbot()
    end

    local mode = profile.mode or "CharacterLock"

    if mode == "CamLock" then
        local target = getTargetInFOV(profile)

        if not target then
            warnFail("no_target_" .. tostring(profile.character),
                "[Aimbot] No target in FOV for " .. tostring(profile.character))
            return
        end

        startCamLock(profile, target)
    else
        if isLocalKiller() then
            local target = getTargetInFOV(profile)

            if not target then
                warnFail("no_target_" .. tostring(profile.character),
                    "[Aimbot] No target in FOV for " .. tostring(profile.character))
                return
            end

            startTargetCharacterLock(profile, target)
        else
            startSurvivorCharacterLock(profile)
        end
    end
end

local function executeAimbot()
    local profile = getActiveProfile()

    if not profile then
        getLocalCharInfo(true)
        profile = getActiveProfile()
    end

    if not profile then
        warnFail("active_profile", "[Aimbot] No active profile for current character")
        return
    end

    executeProfile(profile)
end

-- ============================================================================
-- BINDING DEL BOTÓN DE HABILIDAD (event-driven)
-- ============================================================================

-- Forward declarations (evitan dependencia circular)
local attachButton
local tryBindCurrentButton

local function unbindButton()
    if buttonBinding.shootConnection then
        buttonBinding.shootConnection:Disconnect()
        buttonBinding.shootConnection = nil
    end

    if buttonBinding.boundDestroyConn then
        buttonBinding.boundDestroyConn:Disconnect()
        buttonBinding.boundDestroyConn = nil
    end

    buttonBinding.boundButton = nil
end

-- Limpieza TOTAL del binding (incluye el watcher de PlayerGui).
-- Solo para fin de ronda: unbindButton se llama también tras cada
-- bind exitoso y ahí el watcher debe sobrevivir.
local function unbindButtonFull()
    unbindButton()

    if buttonBinding.guiAddedConn then
        buttonBinding.guiAddedConn:Disconnect()
        buttonBinding.guiAddedConn = nil
    end

    buttonBinding.watchedPlayerGui = nil
end

local function fireAimbotFromButton(characterName)
    local currentProfile = getEffectiveProfile(characterName)

    if currentProfile then
        executeProfile(currentProfile)
    end
end

tryBindCurrentButton = function()
    local name = buttonBinding.targetButtonName

    if not name then
        return
    end

    local button = resolvePath("PlayerGui.MainUI.AbilityContainer." .. name)

    if button and button ~= buttonBinding.boundButton then
        attachButton(button, buttonBinding.targetCharacterName)
    end
end

attachButton = function(button, characterName)
    unbindButton()

    buttonBinding.boundButton = button

    if button:IsA("GuiButton") then
        buttonBinding.shootConnection = button.Activated:Connect(function()
            fireAimbotFromButton(characterName)
        end)
    elseif button:IsA("GuiObject") then
        buttonBinding.shootConnection = button.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                fireAimbotFromButton(characterName)
            end
        end)
    else
        warnFail("button_type_" .. tostring(characterName),
            "[Aimbot] Unsupported ability button type: " .. tostring(button))
        return
    end

    -- Cuando el botón sea destruido → limpiar y esperar reaparición
    buttonBinding.boundDestroyConn = button.Destroying:Connect(function()
        local wantedName = buttonBinding.targetButtonName
        local wantedChar = buttonBinding.targetCharacterName

        unbindButton()

        -- El botón podría recrearse en el mismo frame
        task.defer(function()
            if buttonBinding.targetButtonName == wantedName
                and buttonBinding.targetCharacterName == wantedChar then
                tryBindCurrentButton()
            end
        end)
    end)
end

local function isTargetButton(inst)
    if not inst or inst.Name ~= buttonBinding.targetButtonName then
        return false
    end

    local container = inst.Parent

    if not container or container.Name ~= "AbilityContainer" then
        return false
    end

    local mainUI = container.Parent

    if not mainUI or mainUI.Name ~= "MainUI" then
        return false
    end

    local playerGui = player:FindFirstChild("PlayerGui")
    return playerGui ~= nil and mainUI.Parent == playerGui
end

local function ensurePlayerGuiWatcher()
    local playerGui = player:FindFirstChild("PlayerGui")

    if not playerGui then
        return
    end

    if buttonBinding.watchedPlayerGui == playerGui
        and buttonBinding.guiAddedConn
        and buttonBinding.guiAddedConn.Connected then
        return
    end

    if buttonBinding.guiAddedConn then
        buttonBinding.guiAddedConn:Disconnect()
    end

    buttonBinding.watchedPlayerGui = playerGui

    buttonBinding.guiAddedConn = playerGui.DescendantAdded:Connect(function(inst)
        if isTargetButton(inst) then
            attachButton(inst, buttonBinding.targetCharacterName)
        end
    end)
end

local function bindActiveButton()
    local profile = getActiveProfile()

    -- Sin perfil o sin botón → limpiar todo
    if not profile or not profile.button then
        unbindButton()
        buttonBinding.targetButtonName = nil
        buttonBinding.targetCharacterName = nil
        return
    end

    local name = profile.button
    local char = profile.character

    -- Ya bindeado, sano y al mismo target → no-op
    if buttonBinding.targetButtonName == name
        and buttonBinding.targetCharacterName == char
        and buttonBinding.boundButton
        and buttonBinding.boundButton.Parent
        and buttonBinding.shootConnection
        and buttonBinding.shootConnection.Connected then
        return
    end

    local changed = (buttonBinding.targetButtonName ~= name)
        or (buttonBinding.targetCharacterName ~= char)

    buttonBinding.targetButtonName = name
    buttonBinding.targetCharacterName = char

    if changed then
        unbindButton()
    end

    ensurePlayerGuiWatcher()
    tryBindCurrentButton()
end

-- ============================================================================
-- ROUND LIFECYCLE — todo lo que toca la GUI/habilidades del juego
-- vive solo entre OnRoundReady y OnEnd. El viejo Heartbeat de
-- seguridad (0.25s) desaparece: la reaparición del botón ya está
-- cubierta por el watcher de PlayerGui + el handler de Destroying.
-- ============================================================================

local roundState = {
    active = false,
    conns = {},
    token = 0,
}

local function trackRoundConn(conn)
    if conn then
        roundState.conns[#roundState.conns + 1] = conn
    end
    return conn
end

local function teardownRound()
    roundState.token = roundState.token + 1
    roundState.active = false

    for _, conn in ipairs(roundState.conns) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(roundState.conns)

    stopAimbot()
    unbindButtonFull()
    buttonBinding.targetButtonName = nil
    buttonBinding.targetCharacterName = nil
    if fovGui then
        fovGui.Enabled = false
    end
end

local function setupRound()
    teardownRound()

    if not state.enabled then
        return
    end

    roundState.token = roundState.token + 1
    roundState.active = true

    -- Referencia fresca del personaje de la ronda
    getLocalCharInfo(true)

    -- Círculo FOV: visible solo durante la ronda
    createFOVGui()
    if fovGui then
        fovGui.Enabled = state.showFov
    end
    updateFOVCircle()

    -- Bind del botón de habilidad (event-driven, sin polling)
    bindActiveButton()

    -- Keybind de disparo (solo existe durante la ronda)
    trackRoundConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end

        local profile = getActiveProfile()

        if not profile then
            getLocalCharInfo(true)
            profile = getActiveProfile()
        end

        if not profile or not profile.enabled then
            return
        end

        if profile.keybind and input.KeyCode == profile.keybind then
            executeProfile(profile)
        end
    end))
end

-- Re-suscribe las señales de game.lua si la instancia cambió
-- (game.lua puede re-ejecutarse con versión nueva mientras este
-- módulo sigue cacheado por su propio singleton).
local gameConns = {}
-- Centinela de binding: false = nunca suscrito. Distinto de nil
-- para que la PRIMERA llamada siempre suscriba (bug anterior:
-- comparaba contra Game, que ya estaba asignado en la carga,
-- y nunca conectaba OnRoundReady/OnEnd).
local boundGame = false

local function disconnectGameConns()
	for _, conn in ipairs(gameConns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(gameConns)
end

local function bindGameSignals()
	local g = getGameModule()
	if g == boundGame then
		return
	end

	disconnectGameConns()
	boundGame = g
	Game = g

	if Game then
		gameConns[#gameConns + 1] = Game.OnRoundReady:Connect(function()
			if state.enabled then
				setupRound()
			end
		end)
		gameConns[#gameConns + 1] = Game.OnEnd:Connect(teardownRound)
	end
end

bindGameSignals()

-- ============================================================================
-- API PÚBLICA
-- ============================================================================

function Aimbot.State(newState)
	bindGameSignals()

    state.enabled = newState == true

    if state.enabled then
        task.spawn(function()
            character = player.Character or player.CharacterAdded:Wait()

            if not state.enabled then
                return
            end

            humanoid = character:WaitForChild("Humanoid")

            -- Activado a mitad de ronda → setup inmediato.
            -- En lobby → el OnRoundReady de la próxima ronda lo hace.
            if (not Game) or Game.IsRoundReady then
                setupRound()
            end
        end)
    else
        stopAimbot()
        teardownRound()
    end
end

function Aimbot.Set(configName, value)
    if configName == "Enabled" then
        Aimbot.State(value)
    elseif configName == "FOV" or configName == "FOVRadius" then
        globalOverrides.aim = globalOverrides.aim or {}
        globalOverrides.aim.fovRadius = tonumber(value) or 150
        updateFOVCircle()
    elseif configName == "Smoothness" then
        globalOverrides.camlock = globalOverrides.camlock or {}
        globalOverrides.camlock.smoothness = tonumber(value) or 0.15
    elseif configName == "Duration" then
        globalOverrides.aim = globalOverrides.aim or {}
        globalOverrides.aim.duration = tonumber(value) or 1
    elseif configName == "CloseDistance" then
        globalOverrides.stop = globalOverrides.stop or {}
        globalOverrides.stop.closeDistance = math.max(0, tonumber(value) or 10)
    elseif configName == "ShowFOV" then
        setFOVVisible(value)
    elseif configName == "TargetPart" then
        if typeof(value) == "string" and value ~= "" then
            globalOverrides.aim = globalOverrides.aim or {}
            globalOverrides.aim.targetPart = value
        end
    elseif configName == "RequireLineOfSight" then
        globalOverrides.aim = globalOverrides.aim or {}
        globalOverrides.aim.requireLineOfSight = value == true
    end
end

function Aimbot.GetConfig()
    local profile = deepCopy(defaultProfile)
    deepMerge(profile, globalOverrides)
    clampProfile(profile)

    return {
        Enabled = state.enabled,
        FOVRadius = profile.aim.fovRadius,
        Smoothness = profile.camlock.smoothness,
        TargetPart = profile.aim.targetPart,
        RequireLineOfSight = profile.aim.requireLineOfSight,
        Duration = profile.aim.duration,
        CloseDistance = profile.stop.closeDistance,
        ShowFOV = state.showFov,
    }
end

function Aimbot.Execute()
    executeAimbot()
end

function Aimbot.Stop()
    stopAimbot()
end

function Aimbot.GetProfiles()
    local list = {}

    for characterName in pairs(profileStore) do
        local profile = getEffectiveProfile(characterName)

        if profile then
            table.insert(list, {
                character = characterName,
                enabled = profile.enabled,
                duration = profile.aim.duration,
                mode = profile.mode,
                prediction = profile.prediction.enabled,
                stopOnClose = profile.stop.stopOnClose,
                button = profile.button,
                keybind = profile.keybind,
            })
        end
    end

    return list
end

function Aimbot.GetProfile(characterName)
    return getEffectiveProfile(characterName)
end

function Aimbot.GetActiveProfile()
    return getActiveProfile()
end

function Aimbot.SetCharacterConfig(characterName, partial)
    local entry = profileStore[characterName]

    if not entry or typeof(partial) ~= "table" then
        return
    end

    if partial.enabled ~= nil then
        entry.meta.enabled = partial.enabled == true
    end

    if partial.button ~= nil then
        if typeof(partial.button) == "string" and partial.button ~= "" then
            entry.meta.button = partial.button
        else
            entry.meta.button = nil
        end
    end

    if partial.keybind ~= nil then
        entry.meta.keybind = partial.keybind
    end

    if partial.mode ~= nil then
        local mode = normalizeMode(partial.mode)

        if mode then
            entry.meta.mode = mode
        end
    end

    if partial.duration ~= nil then
        entry.overrides.aim = entry.overrides.aim or {}
        entry.overrides.aim.duration = tonumber(partial.duration)
    end

    if typeof(partial.prediction) == "boolean" then
        entry.overrides.prediction = entry.overrides.prediction or {}
        entry.overrides.prediction.enabled = partial.prediction
    end

    if typeof(partial.stopOnClose) == "boolean" then
        entry.overrides.stop = entry.overrides.stop or {}
        entry.overrides.stop.stopOnClose = partial.stopOnClose
    end

    for _, key in ipairs({"aim", "camlock", "characterLock", "prediction", "stop", "targeting"}) do
        if typeof(partial[key]) == "table" then
            entry.overrides[key] = entry.overrides[key] or {}
            deepMerge(entry.overrides[key], partial[key])
        end
    end

    bindActiveButton()
end

function Aimbot.GetCharacterConfig(characterName)
    return getEffectiveProfile(characterName)
end

function Aimbot.SetCharacterEnabled(characterName, enabledState)
    local entry = profileStore[characterName]

    if not entry then
        return
    end

    entry.meta.enabled = enabledState == true

    if not entry.meta.enabled
        and runtime.profile
        and runtime.profile.character == characterName then
        stopAimbot()
    end
end

function Aimbot.SetCharacterDuration(characterName, duration)
    Aimbot.SetCharacterConfig(characterName, {
        duration = duration,
    })
end

function Aimbot.SetCharacterMode(characterName, mode)
    Aimbot.SetCharacterConfig(characterName, {
        mode = mode,
    })
end

function Aimbot.SetCharacterPrediction(characterName, enabledState)
    Aimbot.SetCharacterConfig(characterName, {
        prediction = enabledState == true,
    })
end

function Aimbot.SetCharacterStopOnClose(characterName, enabledState)
    Aimbot.SetCharacterConfig(characterName, {
        stopOnClose = enabledState == true,
    })
end

function Aimbot.GetCharacterEnabled(characterName)
    local entry = profileStore[characterName]
    return entry and entry.meta.enabled or false
end

function Aimbot.GetCharacterDuration(characterName)
    local profile = getEffectiveProfile(characterName)

    if not profile then
        return nil
    end

    return profile.aim.duration
end

function Aimbot.GetCharacterMode(characterName)
    local profile = getEffectiveProfile(characterName)
    return profile and profile.mode or nil
end

-- ============================================================================
-- EVENTOS GLOBALES — solo referencias de personaje en la carga.
-- El bind de botones, el keybind y el FOV viven en setupRound().
-- ============================================================================

local loadConns = {}

loadConns[#loadConns + 1] = player.CharacterAdded:Connect(function(newChar)
    character = newChar
    cachedCharTime = 0
    requestStop()

    task.spawn(function()
        newChar:WaitForChild("Humanoid", 10)
        humanoid = newChar:FindFirstChildOfClass("Humanoid")
    end)

    -- Re-bindear solo si estamos en ronda (en lobby no existe GUI
    -- de habilidades; el OnRoundReady de la próxima ronda lo hace)
    if roundState.active then
        bindActiveButton()
    end
end)

character = player.Character

if character then
    humanoid = character:FindFirstChildOfClass("Humanoid")
end

local function cleanupAll()
    state.enabled = false
    teardownRound()
    disconnectGameConns()

    for _, conn in ipairs(loadConns) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    table.clear(loadConns)

    if sharedTable then
        sharedTable.__APTXAimbot = nil
        sharedTable.__APTXAimbotVersion = nil
        sharedTable.__APTXAimbotCleanup = nil
    end
end

if sharedTable then
    sharedTable.__APTXAimbot = Aimbot
    sharedTable.__APTXAimbotVersion = SCRIPT_VERSION
    sharedTable.__APTXAimbotCleanup = cleanupAll
end

return Aimbot
