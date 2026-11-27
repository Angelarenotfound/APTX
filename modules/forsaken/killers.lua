-- ============================================================
-- MÓDULO: KILLERS (M1 Follow-up)
-- ROUND LIFECYCLE: los inputs (mouse/gamepad/botón Slash) solo
-- existen durante la ronda. En lobby: cero conexiones de input.
-- ============================================================
local SCRIPT_VERSION = 3

local sharedTable = (type(shared) == "table" and shared)
	or (type(_G) == "table" and _G)
	or nil

-- Instancia única entre re-ejecuciones del script
if sharedTable then
	if sharedTable.__APTXKillersVersion == SCRIPT_VERSION and sharedTable.__APTXKillers then
		return sharedTable.__APTXKillers
	end
	if type(sharedTable.__APTXKillersCleanup) == "function" then
		pcall(sharedTable.__APTXKillersCleanup)
	end
end

local Killers = {}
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

local config = {
	Distance = 20,
	Duration = 1,
	Cooldown = 2,
	Platform = "pc",
	Enabled = false
}

local player = Players.LocalPlayer
local character = nil
local humanoid = nil
local isFollowing = false
local followConnection = nil
local currentTarget = nil
local buttonConnection = nil
local buttonObject = nil
local uiConnections = {}
local lastExecuteTime = 0

local roundToken = 0
local roundActive = false

local function getAbilityContainer()
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then
		return nil
	end
	local mainUI = pg:FindFirstChild("MainUI")
	if not mainUI then
		return nil
	end
	return mainUI:FindFirstChild("AbilityContainer")
end

local function IsKillerPlayer(otherPlayer, otherChar)
	local playersFolder = Workspace:FindFirstChild("Players")
	if not playersFolder then
		return false
	end

	local killersFolder = playersFolder:FindFirstChild("Killers")
	if not killersFolder then
		return false
	end

	if otherChar then
		local ok, isDescendant = pcall(function()
			return otherChar:IsDescendantOf(killersFolder)
		end)
		if ok and isDescendant then
			return true
		end
	end

	for _, killer in ipairs(killersFolder:GetChildren()) do
		if killer == otherPlayer or killer == otherChar then
			return true
		end

		local ok, username = pcall(function()
			return killer:GetAttribute("Username")
		end)
		if ok and username ~= nil and tostring(username) == otherPlayer.Name then
			return true
		end
	end

	return false
end

local function getNearestPlayer()
	if not character then return nil end
	local nearest = nil
	local shortestDist = config.Distance + 10
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not rootPart then return nil end

	for _, otherPlayer in pairs(Players:GetPlayers()) do
		if otherPlayer ~= player then
			local otherChar = otherPlayer.Character
			if otherChar and not IsKillerPlayer(otherPlayer, otherChar) then
				local targetRoot = otherChar:FindFirstChild("HumanoidRootPart")
				local targetHumanoid = otherChar:FindFirstChild("Humanoid")
				if targetRoot and targetHumanoid and targetHumanoid.Health > 0 then
					local dist = (rootPart.Position - targetRoot.Position).Magnitude
					if dist < shortestDist then
						shortestDist = dist
						nearest = otherChar
					end
				end
			end
		end
	end
	return nearest
end

local function stopFollowing()
	if followConnection then
		followConnection:Disconnect()
		followConnection = nil
	end
	if humanoid and humanoid.Parent then
		humanoid.AutoRotate = true
	end
	isFollowing = false
	currentTarget = nil
end

local function startFollowing(target, duration)
	if isFollowing then return end
	if not target or not character or not humanoid then return end

	isFollowing = true
	currentTarget = target
	humanoid.AutoRotate = false

	local startTime = tick()
	followConnection = RunService.Heartbeat:Connect(function()
		if not isFollowing or not character or not humanoid then
			stopFollowing()
			return
		end

		local elapsed = tick() - startTime
		if elapsed >= duration then
			stopFollowing()
			return
		end

		local targetRoot = target:FindFirstChild("HumanoidRootPart")
		local rootPart = character:FindFirstChild("HumanoidRootPart")
		local targetHumanoid = target:FindFirstChild("Humanoid")

		if not targetRoot or not rootPart or not target.Parent or not character.Parent or (targetHumanoid and targetHumanoid.Health <= 0) then
			stopFollowing()
			return
		end

		local direction = (targetRoot.Position - rootPart.Position)
		if direction.Magnitude > 0.1 then
			local angle = math.atan2(direction.X, direction.Z)
			local correctedAngle = angle + math.pi
			rootPart.CFrame = CFrame.new(rootPart.Position) * CFrame.Angles(0, correctedAngle, 0)
		end
	end)
end

local function executeFollowUp()
	if isFollowing then return end
	if not config.Enabled then return end

	local now = tick()
	if now - lastExecuteTime < config.Cooldown then
		return
	end

	local target = getNearestPlayer()
	if target then
		lastExecuteTime = now
		startFollowing(target, config.Duration)
	end
end

-- ============================================================
-- ROUND LIFECYCLE
-- ============================================================

local function disconnectRoundInputs()
	if buttonConnection then
		pcall(function()
			buttonConnection:Disconnect()
		end)
		buttonConnection = nil
	end
	for _, conn in ipairs(uiConnections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(uiConnections)
	buttonObject = nil
end

local function teardownRound()
	roundToken = roundToken + 1
	roundActive = false

	stopFollowing()
	disconnectRoundInputs()
end

local function setupInputs()
	disconnectRoundInputs()

	if config.Platform == "phone" then
		local function findSlashButton()
			local ac = getAbilityContainer()
			if not ac then
				return nil
			end
			return ac:FindFirstChild("Slash")
		end

		local function connectButton()
			if buttonConnection then
				pcall(function()
					buttonConnection:Disconnect()
				end)
				buttonConnection = nil
			end
			local button = findSlashButton()
			if button then
				buttonObject = button
				buttonConnection = button.MouseButton1Click:Connect(executeFollowUp)
			end
		end

		local function setupUIListener()
			local ac = getAbilityContainer()
			if not ac then
				return false
			end

			local childAddedConn = ac.ChildAdded:Connect(function(child)
				if child.Name == "Slash" then
					connectButton()
				end
			end)
			uiConnections[#uiConnections + 1] = childAddedConn

			local childRemovedConn = ac.ChildRemoved:Connect(function(child)
				if child.Name == "Slash" then
					if buttonConnection then
						pcall(function()
							buttonConnection:Disconnect()
						end)
						buttonConnection = nil
					end
					buttonObject = nil
				end
			end)
			uiConnections[#uiConnections + 1] = childRemovedConn

			return true
		end

		connectButton()
		if not setupUIListener() then
			-- El container aún no existe a los 15s: pocos reintentos
			-- espaciados, cancelados si la ronda termina.
			local token = roundToken
			task.spawn(function()
				for _ = 1, 3 do
					if token ~= roundToken or not roundActive then
						return
					end
					task.wait(3)
					if token ~= roundToken or not roundActive then
						return
					end
					if setupUIListener() then
						return
					end
				end
			end)
		end
	elseif config.Platform == "console" then
		buttonConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed then return end
			if input.KeyCode == Enum.KeyCode.ButtonR2 then
				executeFollowUp()
			end
		end)
	else
		buttonConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				executeFollowUp()
			end
		end)
	end
end

local function setupRound()
	teardownRound()

	if not config.Enabled then
		return
	end

	roundToken = roundToken + 1
	roundActive = true

	character = player.Character
	if character then
		humanoid = character:FindFirstChildOfClass("Humanoid")
	end

	setupInputs()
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
			if config.Enabled then
				setupRound()
			end
		end)
		gameConns[#gameConns + 1] = Game.OnEnd:Connect(teardownRound)
	end
end

function Killers.State(state)
	bindGameSignals()
	config.Enabled = state == true

	if config.Enabled then
		character = character or player.Character
		if character and not humanoid then
			humanoid = character:FindFirstChildOfClass("Humanoid")
		end
		if (not Game or Game.IsRoundReady) and not roundActive then
			setupRound()
		end
	else
		teardownRound()
	end
end

function Killers.Set(key, value)
	key = tostring(key):match("^%s*(.-)%s*$")
	if key == "Distance" then
		config.Distance = tonumber(value) or 20
	elseif key == "Duration" then
		config.Duration = tonumber(value) or 1
	elseif key == "Cooldown" then
		config.Cooldown = tonumber(value) or 2
	elseif key == "Platform" then
		if value == "pc" or value == "phone" or value == "console" then
			config.Platform = value
			if roundActive then
				disconnectRoundInputs()
				setupInputs()
			end
		end
	elseif key == "Enabled" then
		Killers.State(value)
	end
end

function Killers.GetConfig()
	return config
end

function Killers.Execute()
	executeFollowUp()
end

-- Carga: solo actualización de referencias (sin bloquear, sin inputs)
local loadConns = {}

loadConns[#loadConns + 1] = player.CharacterAdded:Connect(function(newChar)
	character = newChar
	humanoid = nil
	task.spawn(function()
		humanoid = newChar:WaitForChild("Humanoid", 10)
	end)
end)

character = player.Character
if character then
	humanoid = character:FindFirstChildOfClass("Humanoid")
end

bindGameSignals()

local function cleanupAll()
	config.Enabled = false
	teardownRound()
	disconnectGameConns()
	for _, conn in ipairs(loadConns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(loadConns)

	if sharedTable then
		sharedTable.__APTXKillers = nil
		sharedTable.__APTXKillersVersion = nil
		sharedTable.__APTXKillersCleanup = nil
	end
end

if sharedTable then
	sharedTable.__APTXKillers = Killers
	sharedTable.__APTXKillersVersion = SCRIPT_VERSION
	sharedTable.__APTXKillersCleanup = cleanupAll
end

return Killers
