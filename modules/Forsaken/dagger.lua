-- ============================================================
-- MÓDULO: DAGGER (TP Behind Killer)
-- ROUND LIFECYCLE: botón, keybind e indicador de rango solo
-- existen durante la ronda (Game.OnRoundReady / Game.OnEnd).
-- La reaparición del botón se vigila a nivel PlayerGui
-- (DescendantAdded), que sobrevive a recreaciones del container —
-- esto además corrige el leak de conexiones por respawn.
-- ============================================================
local SCRIPT_VERSION = 3

local sharedTable = (type(shared) == "table" and shared)
	or (type(_G) == "table" and _G)
	or nil

-- Instancia única entre re-ejecuciones del script
if sharedTable then
	if sharedTable.__APTXDaggerVersion == SCRIPT_VERSION and sharedTable.__APTXDagger then
		return sharedTable.__APTXDagger
	end
	if type(sharedTable.__APTXDaggerCleanup) == "function" then
		pcall(sharedTable.__APTXDaggerCleanup)
	end
end

local DaggerModule = {}

local DaggerPlayers = game:GetService("Players")
local DaggerWorkspace = game:GetService("Workspace")
local DaggerUIS = game:GetService("UserInputService")
local DaggerTweenService = game:GetService("TweenService")
local DaggerRunService = game:GetService("RunService")
local DaggerLocalPlayer = DaggerPlayers.LocalPlayer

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

local DaggerConfig = {
	Range = 15,
	BehindDist = 2.1,
	Cooldown = 1.5,
	HoldDuration = 0.5,
	TweenDuration = 0.08,
	SmartMovement = true,
	ArcHeight = 1.8,
	Debug = false,
	ShowRange = false,
	Enabled = true,
	Keybind = Enum.KeyCode.Q,
	AlternativeKey = Enum.KeyCode.ButtonL2
}

local DaggerState = {
	LastTP = 0,
	isTPActive = false,
	RangeIndicators = {},
	TargetKiller = nil,
	ButtonConnected = false,
	ButtonConnection = nil,
	roundConns = {},
	roundToken = 0,
	roundActive = false
}

local function DaggerDebug(...)
	if DaggerConfig.Debug then
		print("[DAGGER]", ...)
	end
end

local function GetHRP(char)
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart")
end

-- Caché de los killers vivos: evita re-escanear la carpeta Killers en
-- los bucles por frame (hold del TP e indicador de rango). Se
-- guardan como máximo dos, que es el modo soportado por Forsaken.
local MAX_KILLERS = 2
local cachedKillers = {}
local cachedKillerFolderSignature = nil

local function InvalidateKillerCache()
	cachedKillers = {}
	cachedKillerFolderSignature = nil
end

local function IsAliveKiller(killer)
	if not killer or not killer.Parent then
		return false
	end

	local hum = killer:FindFirstChildWhichIsA("Humanoid")
	return hum ~= nil and hum.Parent ~= nil and hum.Health ~= nil and hum.Health > 0
end

local function GetKillerFolderSignature(killersFolder)
	local signature = 0
	for _, child in ipairs(killersFolder:GetChildren()) do
		if child:IsA("Model") then
			signature = signature + 1
		end
	end
	return signature
end

local function ScanKillers(killersFolder)
	local killers = {}
	local signature = GetKillerFolderSignature(killersFolder)

	for _, killer in ipairs(killersFolder:GetChildren()) do
		if killer:IsA("Model") and #killers < MAX_KILLERS then
			local hrp = killer:FindFirstChild("HumanoidRootPart")
			local hum = killer:FindFirstChildWhichIsA("Humanoid")
			if hrp and hum and hum.Health and hum.Health > 0 then
			killers[#killers + 1] = killer
			end
		end
	end

	cachedKillers = killers
	cachedKillerFolderSignature = signature
	return killers
end

local function GetKillers()
	local pf = DaggerWorkspace:FindFirstChild("Players")
	if not pf then
		InvalidateKillerCache()
		return {}
	end

	local kf = pf:FindFirstChild("Killers")
	if not kf then
		InvalidateKillerCache()
		return {}
	end

	local signature = GetKillerFolderSignature(kf)
	local validKillers = {}

	for _, killer in ipairs(cachedKillers) do
		if IsAliveKiller(killer) then
			validKillers[#validKillers + 1] = killer
		end
	end

	local expectedKillerCount = math.min(MAX_KILLERS, signature)
	if #validKillers == #cachedKillers
		and #validKillers >= expectedKillerCount
		and signature == cachedKillerFolderSignature then
		cachedKillers = validKillers
		return validKillers
	end

	return ScanKillers(kf)
end

local function GetAbilityContainer()
	local pg = DaggerLocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return nil end
	local mui = pg:FindFirstChild("MainUI")
	if not mui then return nil end
	return mui:FindFirstChild("AbilityContainer")
end

local function GetDagger()
	local ac = GetAbilityContainer()
	if not ac then return nil end
	return ac:FindFirstChild("Dagger")
end

local function GetCooldown()
	local btn = GetDagger()
	if not btn then return 999 end
	local cd = btn:FindFirstChild("CooldownTime") or btn:FindFirstChild("Cooldown")
	if not cd then return 0 end
	if cd:IsA("NumberValue") then
		return cd.Value
	elseif cd:IsA("StringValue") then
		return tonumber(cd.Value) or 0
	elseif cd:IsA("TextLabel") or cd:IsA("TextBox") then
		return tonumber(cd.Text) or 0
	end
	return 0
end

local function IsKillerBehind(hrp, khrp)
	if not hrp or not khrp then return false end
	local lookVector = hrp.CFrame.LookVector
	local toKiller = (khrp.Position - hrp.Position).Unit
	local dotProduct = lookVector:Dot(toKiller)
	return dotProduct < -0.3
end

local function SmartArcMovement(hrp, khrp, targetCFrame, duration)
	local startPos = hrp.Position
	local endPos = targetCFrame.Position
	local dist = (endPos - startPos).Magnitude

	if dist < 3 then
		local steps = math.floor(duration / 0.02)
		if steps < 1 then steps = 1 end
		local stepTime = duration / steps
		for i = 1, steps do
			local alpha = i / steps
			local smoothAlpha = alpha * alpha * (3 - 2 * alpha)
			local currentPos = startPos:Lerp(endPos, smoothAlpha)
			hrp.CFrame = CFrame.new(currentPos, endPos + targetCFrame.LookVector)
			task.wait(stepTime)
		end
		hrp.CFrame = targetCFrame
		return
	end

	local midPoint = (startPos + endPos) / 2
	local direction = (endPos - startPos).Unit
	local perpendicular = Vector3.new(-direction.Z, 0, direction.X).Unit
	local toKiller = (khrp.Position - startPos).Unit
	local side = 1
	if perpendicular:Dot(toKiller) < 0 then
		side = -1
	end

	local arcHeight = math.min(DaggerConfig.ArcHeight, dist * 0.4)
	local arcPoint = midPoint + perpendicular * arcHeight * side + Vector3.new(0, 0.3, 0)

	local steps = math.floor(duration / 0.015)
	if steps < 1 then steps = 1 end
	local stepTime = duration / steps

	for i = 1, steps do
		local alpha = i / steps
		local smoothAlpha = alpha * alpha * (3 - 2 * alpha)
		local p1 = startPos:Lerp(arcPoint, smoothAlpha)
		local p2 = arcPoint:Lerp(endPos, smoothAlpha)
		local currentPos = p1:Lerp(p2, smoothAlpha)
		local lookTarget = khrp.Position
		hrp.CFrame = CFrame.new(currentPos, lookTarget)
		task.wait(stepTime)
	end

	hrp.CFrame = targetCFrame
end

local function DirectMovement(hrp, targetCFrame, duration)
	local startPos = hrp.Position
	local endPos = targetCFrame.Position
	local steps = math.floor(duration / 0.015)
	if steps < 1 then steps = 1 end
	local stepTime = duration / steps
	for i = 1, steps do
		local alpha = i / steps
		local smoothAlpha = alpha * alpha * (3 - 2 * alpha)
		local currentPos = startPos:Lerp(endPos, smoothAlpha)
		local currentCFrame = CFrame.new(currentPos, targetCFrame.Position + targetCFrame.LookVector)
		hrp.CFrame = currentCFrame
		task.wait(stepTime)
	end
	hrp.CFrame = targetCFrame
end

local function CreateDashEffect(startPos, endPos)
	local part = Instance.new("Part")
	part.Size = Vector3.new(0.8, 0.8, 0.8)
	part.CFrame = CFrame.new(startPos, endPos)
	part.Anchored = true
	part.CanCollide = false
	part.Material = Enum.Material.Neon
	part.BrickColor = BrickColor.new("Bright blue")
	part.Transparency = 0.5
	part.Parent = DaggerWorkspace

	local trail = Instance.new("Trail")
	trail.Parent = part
	trail.Lifetime = 0.15
	trail.MinLength = 0.3
	trail.Color = ColorSequence.new(Color3.fromRGB(0, 150, 255))
	trail.Transparency = NumberSequence.new(0.7)

	local tween = DaggerTweenService:Create(part, TweenInfo.new(0.2), {
		Transparency = 1,
		Size = Vector3.new(0.1, 0.1, 0.1)
	})
	tween:Play()
	tween.Completed:Connect(function()
		part:Destroy()
	end)
end

local function DestroyRangeIndicator(killer)
	local indicator = DaggerState.RangeIndicators[killer]
	if indicator then
		indicator:Destroy()
		DaggerState.RangeIndicators[killer] = nil
	end
end

local function DestroyRangeIndicators()
	local staleKillers = {}

	for killer in pairs(DaggerState.RangeIndicators) do
		staleKillers[#staleKillers + 1] = killer
	end

	for _, killer in ipairs(staleKillers) do
		DestroyRangeIndicator(killer)
	end
end

local function CreateRangeIndicator()
	local circle = Instance.new("Part")
	circle.Size = Vector3.new(DaggerConfig.Range * 2, 0.1, DaggerConfig.Range * 2)
	circle.Shape = Enum.PartType.Cylinder
	circle.Anchored = true
	circle.CanCollide = false
	circle.Material = Enum.Material.Neon
	circle.BrickColor = BrickColor.new("Bright green")
	circle.Transparency = 0.7
	circle.TopSurface = Enum.SurfaceType.Smooth
	circle.BottomSurface = Enum.SurfaceType.Smooth

	local mesh = Instance.new("CylinderMesh")
	mesh.Parent = circle

	local attachment = Instance.new("Attachment")
	attachment.Parent = circle

	local highlight = Instance.new("Highlight")
	highlight.Parent = circle
	highlight.FillColor = Color3.fromRGB(0, 255, 100)
	highlight.OutlineColor = Color3.fromRGB(0, 255, 100)
	highlight.FillTransparency = 0.7
	highlight.OutlineTransparency = 0.5

	circle.Parent = DaggerWorkspace
	return circle
end

local function UpdateRangeIndicator()
	if not DaggerConfig.ShowRange then
		DestroyRangeIndicators()
		return
	end

	local killers = GetKillers()
	if #killers == 0 then
		DestroyRangeIndicators()
		return
	end

	local activeKillers = {}
	local char = DaggerLocalPlayer.Character
	local phrp = char and GetHRP(char) or nil

	for _, killer in ipairs(killers) do
		local khrp = GetHRP(killer)
		if not khrp then
			DestroyRangeIndicator(killer)
		else
			activeKillers[killer] = true

			local indicator = DaggerState.RangeIndicators[killer]
			if not indicator then
				indicator = CreateRangeIndicator()
				DaggerState.RangeIndicators[killer] = indicator
			end

			indicator.Position = khrp.Position - Vector3.new(0, 0.5, 0)
			local inRange = false
			if phrp then
				local dist = (khrp.Position - phrp.Position).Magnitude
				if dist <= DaggerConfig.Range then
					inRange = true
				end
			end

			if inRange then
				indicator.BrickColor = BrickColor.new("Bright green")
				indicator.Transparency = 0.5
			else
				indicator.BrickColor = BrickColor.new("Bright red")
				indicator.Transparency = 0.7
			end
		end
	end

	local staleKillers = {}
	for killer in pairs(DaggerState.RangeIndicators) do
		if not activeKillers[killer] then
			staleKillers[#staleKillers + 1] = killer
		end
	end

	for _, killer in ipairs(staleKillers) do
		DestroyRangeIndicator(killer)
	end
end

local function DaggerTP()
	if not DaggerConfig.Enabled then
		DaggerDebug("Dagger desactivado")
		return false
	end

	if DaggerState.isTPActive then
		DaggerDebug("TP ya activo")
		return false
	end

	local currentTime = os.clock()
	local timeSinceLast = currentTime - DaggerState.LastTP
	if timeSinceLast < DaggerConfig.Cooldown then
		DaggerDebug("En cooldown:", timeSinceLast, "s")
		return false
	end

	local daggerCD = GetCooldown()
	if daggerCD and daggerCD > 0.1 then
		DaggerDebug("Daga en cooldown")
		return false
	end

	local char = DaggerLocalPlayer.Character
	if not char then
		DaggerDebug("Personaje no disponible")
		return false
	end

	local phrp = GetHRP(char)
	if not phrp then
		DaggerDebug("HRP no encontrado")
		return false
	end

	local killers = GetKillers()
	if #killers == 0 then
		DaggerDebug("Killer no encontrado")
		return false
	end

	local killer = nil
	local selectedDist = nil
	local closestDist = nil
	for _, candidate in ipairs(killers) do
		local candidateRoot = GetHRP(candidate)
		if candidateRoot then
			local candidateDist = (candidateRoot.Position - phrp.Position).Magnitude
			if closestDist == nil or candidateDist < closestDist then
				closestDist = candidateDist
			end

			if candidateDist <= DaggerConfig.Range
				and (selectedDist == nil or candidateDist < selectedDist) then
				killer = candidate
				selectedDist = candidateDist
			end
		end
	end

	if not killer then
		DaggerDebug("Fuera de rango:", closestDist or "?", ">", DaggerConfig.Range)
		return false
	end

	local khrp = GetHRP(killer)
	if not khrp then
		DaggerDebug("HRP del killer no encontrado")
		return false
	end

	local lv = khrp.CFrame.LookVector.Unit
	local bp = khrp.Position - (lv * DaggerConfig.BehindDist)
	local tp = Vector3.new(bp.X, phrp.Position.Y, bp.Z)
	local targetCFrame = CFrame.new(tp, tp + lv)

	DaggerState.isTPActive = true
	DaggerState.TargetKiller = killer
	local startPos = phrp.Position
	local success = false

	local killerBehind = IsKillerBehind(phrp, khrp)

	if DaggerConfig.SmartMovement and killerBehind then
		success = pcall(function()
			SmartArcMovement(phrp, khrp, targetCFrame, DaggerConfig.TweenDuration)
		end)
	else
		success = pcall(function()
			DirectMovement(phrp, targetCFrame, DaggerConfig.TweenDuration)
		end)
	end

	if success then
		DaggerState.LastTP = currentTime
		DaggerDebug("TP exitoso")

		task.spawn(function()
			CreateDashEffect(startPos, tp)
		end)

		local startTime = tick()
		while tick() - startTime < DaggerConfig.HoldDuration do
			if not IsAliveKiller(killer) then
				break
			end

			local khrp = GetHRP(killer)
			if khrp then
				local lv = khrp.CFrame.LookVector.Unit
				local bp = khrp.Position - (lv * DaggerConfig.BehindDist)
				local tp = Vector3.new(bp.X, phrp.Position.Y, bp.Z)
				phrp.CFrame = CFrame.new(tp, tp + lv)
			end
			task.wait()
		end

		DaggerState.isTPActive = false
		DaggerState.TargetKiller = nil
		return true
	else
		DaggerState.isTPActive = false
		DaggerState.TargetKiller = nil
		DaggerDebug("TP falló")
		return false
	end
end

-- ============================================================
-- INDICADOR DE RANGO — bucle por frame SOLO bajo demanda.
-- Con ShowRange apagado no existe NINGUNA conexión por frame:
-- el Heartbeat se conecta al activar Ratio() y se desconecta al
-- apagarlo o al terminar la ronda.
-- ============================================================
local rangeConn = nil

local function stopRangeLoop()
	if rangeConn then
		pcall(function()
			rangeConn:Disconnect()
		end)
		rangeConn = nil
	end
	DestroyRangeIndicators()
end

local function startRangeLoop()
	stopRangeLoop()

	if not DaggerConfig.ShowRange or not DaggerState.roundActive then
		return
	end

	rangeConn = DaggerRunService.Heartbeat:Connect(function()
		UpdateRangeIndicator()
	end)
end

-- ============================================================
-- ROUND LIFECYCLE
-- ============================================================
local function TrackRound(conn)
	if conn then
		DaggerState.roundConns[#DaggerState.roundConns + 1] = conn
	end
	return conn
end

local function DisconnectRoundConns()
	for _, conn in ipairs(DaggerState.roundConns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(DaggerState.roundConns)
end

local function teardownRound()
	DaggerState.roundToken = DaggerState.roundToken + 1
	DaggerState.roundActive = false

	DisconnectRoundConns()
	stopRangeLoop()
	InvalidateKillerCache()

	DaggerState.ButtonConnected = false
	DaggerState.ButtonConnection = nil
	DaggerState.isTPActive = false
end

local function ConnectButtonListener()
	local button = GetDagger()
	if not button then
		DaggerDebug("Botón Dagger no encontrado para conectar listener")
		return false
	end

	if DaggerState.ButtonConnection then
		pcall(function()
			DaggerState.ButtonConnection:Disconnect()
		end)
		DaggerState.ButtonConnection = nil
		DaggerState.ButtonConnected = false
	end

	local connection = button.MouseButton1Click:Connect(function()
		DaggerDebug("Botón Dagger clickeado")
		local cd = GetCooldown()
		if cd and cd > 0.1 then
			DaggerDebug("Botón en cooldown:", cd)
			return
		end
		task.spawn(DaggerTP)
	end)

	TrackRound(connection)
	DaggerState.ButtonConnection = connection
	DaggerState.ButtonConnected = true

	-- Si el botón se destruye (respawn), limpiar las referencias.
	-- La reconexión la maneja el watcher de PlayerGui.
	TrackRound(button.Destroying:Connect(function()
		if DaggerState.ButtonConnection == connection then
			DaggerState.ButtonConnection = nil
			DaggerState.ButtonConnected = false
		end
	end))

	DaggerDebug("Listener del botón Dagger conectado exitosamente")
	return true
end

local function IsDaggerButton(inst)
	if not inst or inst.Name ~= "Dagger" then return false end
	local ac = inst.Parent
	if not ac or ac.Name ~= "AbilityContainer" then return false end
	local mui = ac.Parent
	if not mui or mui.Name ~= "MainUI" then return false end
	local pg = DaggerLocalPlayer:FindFirstChild("PlayerGui")
	return pg ~= nil and mui.Parent == pg
end

local function setupRound()
	teardownRound()

	if not DaggerConfig.Enabled then
		return
	end

	DaggerState.roundToken = DaggerState.roundToken + 1
	local token = DaggerState.roundToken

	-- Resolver el botón sin bloquear; reintentos cancelables.
	-- OnRoundReady ya esperó 10s, esto cubre GUIs lentas.
	task.spawn(function()
		for _ = 1, 5 do
			if token ~= DaggerState.roundToken then return end
			local ac = GetAbilityContainer()
			if ac then
				if token ~= DaggerState.roundToken then return end
				DaggerState.roundActive = true
				ConnectButtonListener()
				startRangeLoop()
				return
			end
			task.wait(2)
		end
	end)

	-- Reaparición del botón: watcher a nivel PlayerGui (sobrevive a
	-- que el juego reconstruya MainUI/AbilityContainer por spawn).
	local pg = DaggerLocalPlayer:FindFirstChild("PlayerGui")
	if pg then
		TrackRound(pg.DescendantAdded:Connect(function(inst)
			if IsDaggerButton(inst) then
				task.wait(0.1)
				if token == DaggerState.roundToken then
					ConnectButtonListener()
				end
			end
		end))
	end

	-- Keybind de la ronda (solo existe durante la ronda)
	TrackRound(DaggerUIS.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if not DaggerConfig.Enabled then return end
		if input.KeyCode == DaggerConfig.Keybind or input.KeyCode == DaggerConfig.AlternativeKey then
			task.spawn(DaggerTP)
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
			if DaggerConfig.Enabled then
				setupRound()
			end
		end)
		gameConns[#gameConns + 1] = Game.OnEnd:Connect(teardownRound)
	end
end

bindGameSignals()

-- Carga: solo reset de estado (sin GUI, sin listeners)
local loadConns = {}

loadConns[#loadConns + 1] = DaggerLocalPlayer.CharacterAdded:Connect(function()
	DaggerState.isTPActive = false
	DestroyRangeIndicators()
end)

-- ============================================================
-- API PÚBLICA
-- ============================================================
function DaggerModule.State(enabled)
	bindGameSignals()
	DaggerConfig.Enabled = enabled == true
	DaggerDebug("Estado:", DaggerConfig.Enabled and "Activado" or "Desactivado")

	if DaggerConfig.Enabled then
		if (not Game or Game.IsRoundReady) and not DaggerState.roundActive then
			setupRound()
		end
	else
		teardownRound()
	end

	return DaggerConfig.Enabled
end

function DaggerModule.Range(value)
	if value then
		DaggerConfig.Range = tonumber(value) or 15
		DaggerDebug("Rango:", DaggerConfig.Range)
	end
	return DaggerConfig.Range
end

function DaggerModule.BehindDist(value)
	if value then
		DaggerConfig.BehindDist = tonumber(value) or 2.1
		DaggerDebug("Distancia detrás:", DaggerConfig.BehindDist)
	end
	return DaggerConfig.BehindDist
end

function DaggerModule.Cooldown(value)
	if value then
		DaggerConfig.Cooldown = tonumber(value) or 1.5
		DaggerDebug("Cooldown:", DaggerConfig.Cooldown)
	end
	return DaggerConfig.Cooldown
end

function DaggerModule.Hold(value)
	if value then
		DaggerConfig.HoldDuration = tonumber(value) or 0.5
		DaggerDebug("Duración de mantenimiento:", DaggerConfig.HoldDuration)
	end
	return DaggerConfig.HoldDuration
end

function DaggerModule.Speed(value)
	if value then
		DaggerConfig.TweenDuration = tonumber(value) or 0.08
		DaggerDebug("Velocidad:", DaggerConfig.TweenDuration)
	end
	return DaggerConfig.TweenDuration
end

function DaggerModule.Smart(enabled)
	if enabled ~= nil then
		DaggerConfig.SmartMovement = enabled == true
		DaggerDebug("Movimiento inteligente:", DaggerConfig.SmartMovement and "Activado" or "Desactivado")
	end
	return DaggerConfig.SmartMovement
end

function DaggerModule.ArcHeight(value)
	if value then
		DaggerConfig.ArcHeight = tonumber(value) or 1.8
		DaggerDebug("Altura del arco:", DaggerConfig.ArcHeight)
	end
	return DaggerConfig.ArcHeight
end

function DaggerModule.Debug(enabled)
	if enabled ~= nil then
		DaggerConfig.Debug = enabled == true
		DaggerDebug("Debug:", DaggerConfig.Debug and "Activado" or "Desactivado")
	end
	return DaggerConfig.Debug
end

function DaggerModule.Ratio(enabled)
	if enabled ~= nil then
		DaggerConfig.ShowRange = enabled == true
		DaggerDebug("Indicador de rango:", DaggerConfig.ShowRange and "Activado" or "Desactivado")

		-- Bucle por frame bajo demanda: existe SOLO si está activado
		if DaggerConfig.ShowRange then
			startRangeLoop()
		else
			stopRangeLoop()
		end
	end
	return DaggerConfig.ShowRange
end

function DaggerModule.Keybind(key)
	if key then
		if type(key) == "string" then
			key = Enum.KeyCode[key]
		end
		if key then
			DaggerConfig.Keybind = key
			DaggerDebug("Tecla principal:", DaggerConfig.Keybind.Name)
		end
	end
	return DaggerConfig.Keybind
end

function DaggerModule.AltKey(key)
	if key then
		if type(key) == "string" then
			key = Enum.KeyCode[key]
		end
		if key then
			DaggerConfig.AlternativeKey = key
			DaggerDebug("Tecla alternativa:", DaggerConfig.AlternativeKey.Name)
		end
	end
	return DaggerConfig.AlternativeKey
end

function DaggerModule.GetStatus()
	print("=== DAGGER STATUS ===")
	print("Estado:", DaggerConfig.Enabled and "Activado" or "Desactivado")
	print("Rango:", DaggerConfig.Range)
	print("Distancia detrás:", DaggerConfig.BehindDist)
	print("Cooldown:", DaggerConfig.Cooldown)
	print("Duración de mantenimiento:", DaggerConfig.HoldDuration)
	print("Velocidad:", DaggerConfig.TweenDuration, "s")
	print("Movimiento inteligente:", DaggerConfig.SmartMovement and "Activado" or "Desactivado")
	print("Altura del arco:", DaggerConfig.ArcHeight)
	print("Indicador de rango:", DaggerConfig.ShowRange and "Activado" or "Desactivado")
	print("Debug:", DaggerConfig.Debug and "Activado" or "Desactivado")
	print("Tecla principal:", DaggerConfig.Keybind.Name)
	print("Tecla alternativa:", DaggerConfig.AlternativeKey.Name)
	print("TP Activo:", DaggerState.isTPActive)
	print("Ronda activa:", DaggerState.roundActive)
	print("Listener del botón:", DaggerState.ButtonConnected and "Conectado" or "Desconectado")
	local killerNames = {}
	for _, killer in ipairs(GetKillers()) do
		killerNames[#killerNames + 1] = killer.Name
	end
	print("Killers:", #killerNames > 0 and table.concat(killerNames, ", ") or "No encontrado")
	print("======================")
end

function DaggerModule.TP()
	return DaggerTP()
end

function DaggerModule.ReconnectButton()
	return ConnectButtonListener()
end

local function cleanupAll()
	DaggerConfig.Enabled = false
	teardownRound()
	disconnectGameConns()
	for _, conn in ipairs(loadConns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(loadConns)

	if sharedTable then
		sharedTable.__APTXDagger = nil
		sharedTable.__APTXDaggerVersion = nil
		sharedTable.__APTXDaggerCleanup = nil
	end
end

if sharedTable then
	sharedTable.__APTXDagger = DaggerModule
	sharedTable.__APTXDaggerVersion = SCRIPT_VERSION
	sharedTable.__APTXDaggerCleanup = cleanupAll
end

DaggerDebug("=== DAGGER LOADED (round lifecycle) ===")

return DaggerModule
