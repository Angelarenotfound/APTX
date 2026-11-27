-- ============================================================
-- MÓDULO: VEE (Auto Trick)
-- ROUND LIFECYCLE: los monitores de Highlight solo existen durante
-- la ronda. Sin polling: la carpeta Behavior se resuelve por
-- eventos (DescendantAdded) y cada Highlight ya se monitorea con
-- Changed/AttributeChanged/AncestryChanged — nada de re-chequeos
-- por frame.
-- ============================================================
local SCRIPT_VERSION = 2

local sharedTable = (type(shared) == "table" and shared)
	or (type(_G) == "table" and _G)
	or nil

-- Instancia única entre re-ejecuciones del script
if sharedTable then
	if sharedTable.__APTXVeeVersion == SCRIPT_VERSION and sharedTable.__APTXVee then
		return sharedTable.__APTXVee
	end
	if type(sharedTable.__APTXVeeCleanup) == "function" then
		pcall(sharedTable.__APTXVeeCleanup)
	end
end

local VeeModule = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer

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

local CONFIG = {
	Platform = "PC",
	SprintKey = Enum.KeyCode.Space,
	ConsoleButton = Enum.KeyCode.ButtonX,
	MinSprintInterval = 0.03,
	HoldTime = 0.035,
	WaitForTimeout = 1
}

local state = {
	enabled = false,
	monitors = {},
	active = {},
	runId = 0,
	lastSprint = 0,
	sending = false
}

local function connect(signal, fn)
	local ok, conn = pcall(function()
		return signal:Connect(fn)
	end)
	if ok and conn then return conn end
	return nil
end

local function waitFor(parent, name, timeout)
	local found = parent:FindFirstChild(name)
	if found then return found end
	local ok, result = pcall(function()
		return parent:WaitForChild(name, timeout or CONFIG.WaitForTimeout)
	end)
	if ok then return result end
	return nil
end

local function getSprintingButton(timeout)
	local gui = player:FindFirstChild("PlayerGui")
	if not gui then gui = waitFor(player, "PlayerGui", timeout) end
	if not gui then return nil end
	local main = waitFor(gui, "MainUI", timeout)
	if not main then return nil end
	return waitFor(main, "SprintingButton", timeout)
end

local function adorneeIsPlayerCharacter(h)
	local ok, adornee = pcall(function() return h.Adornee end)
	if not ok or not adornee then return false end
	local char = player.Character
	if not char then return false end
	if adornee == char then return true end
	local okDesc, isDesc = pcall(function() return adornee:IsDescendantOf(char) end)
	if okDesc and isDesc then return true end
	local okModel, model = pcall(function()
		if adornee:IsA("Model") then return adornee end
		return adornee:FindFirstAncestorOfClass("Model")
	end)
	if okModel and model == char then return true end
	return false
end

local function isHighlightActive(h)
	if typeof(h) ~= "Instance" or not h.Parent then return false end
	local okGame, inGame = pcall(function() return h:IsDescendantOf(game) end)
	if not okGame or not inGame then return false end
	local okEnabled, enabled = pcall(function() return h.Enabled end)
	if not okEnabled or not enabled then return false end
	if not adorneeIsPlayerCharacter(h) then return false end
	local okFill, fill = pcall(function() return h.FillTransparency end)
	local okOutline, outline = pcall(function() return h.OutlineTransparency end)
	local fillValue = (okFill and typeof(fill) == "number") and fill or 0
	local outlineValue = (okOutline and typeof(outline) == "number") and outline or 0
	return fillValue < 1 or outlineValue < 1
end

local function invokeSignal(signal)
	if type(getconnections) ~= "function" then return false end
	local ok, conns = pcall(getconnections, signal)
	if not ok or type(conns) ~= "table" then return false end
	local fired = false
	for _, conn in ipairs(conns) do
		local fn = nil
		if type(conn) == "table" then
			fn = rawget(conn, "Function") or rawget(conn, "function")
		elseif type(conn) == "function" then
			fn = conn
		end
		if type(fn) == "function" then
			if pcall(fn) then fired = true end
		end
	end
	return fired
end

local function virtualClick(pos)
	local downOk = pcall(function()
		VirtualInputManager:SendMouseButton1Down(pos.X, pos.Y, nil)
	end)
	if not downOk then
		downOk = pcall(function()
			VirtualInputManager:SendMouseButton1Down(pos, nil)
		end)
	end
	if not downOk then return false end
	task.wait(CONFIG.HoldTime)
	pcall(function()
		VirtualInputManager:SendMouseButton1Up(pos.X, pos.Y, nil)
	end)
	pcall(function()
		VirtualInputManager:SendMouseButton1Up(pos, nil)
	end)
	return true
end

local function virtualTouch(pos)
	local v3 = Vector3.new(pos.X, pos.Y, 0)
	local downOk = pcall(function()
		VirtualInputManager:SendTouchEvent(true, 0, v3)
	end)
	if not downOk then
		downOk = pcall(function()
			VirtualInputManager:SendTouchEvent(true, 0, Vector2.new(pos.X, pos.Y))
		end)
	end
	if not downOk then return false end
	task.wait(CONFIG.HoldTime)
	pcall(function()
		VirtualInputManager:SendTouchEvent(false, 0, v3)
	end)
	pcall(function()
		VirtualInputManager:SendTouchEvent(false, 0, Vector2.new(pos.X, pos.Y))
	end)
	return true
end

local function sendMobileSprint()
	local btn = getSprintingButton(0.35)
	if not btn or not btn:IsA("GuiButton") then return false end
	local okVisible, visible = pcall(function() return btn.Visible end)
	if okVisible and not visible then return false end
	if invokeSignal(btn.MouseButton1Down) then return true end
	if invokeSignal(btn.Activated) then return true end
	if invokeSignal(btn.MouseButton1Click) then return true end
	local okPos, pos = pcall(function()
		return btn.AbsolutePosition + btn.AbsoluteSize * 0.5
	end)
	if okPos and pos then
		if virtualClick(pos) then return true end
		if virtualTouch(pos) then return true end
	end
	return false
end

local function sendKeySprint()
	local keyCode = CONFIG.Platform == "Console" and CONFIG.ConsoleButton or CONFIG.SprintKey
	local downOk = pcall(function()
		VirtualInputManager:SendKeyEvent(true, keyCode, false, nil)
	end)
	if not downOk then return false end
	task.wait(CONFIG.HoldTime)
	pcall(function()
		VirtualInputManager:SendKeyEvent(false, keyCode, false, nil)
	end)
	return true
end

local function sendSprintInput()
	if CONFIG.Platform == "Mobile" then
		return sendMobileSprint()
	end
	return sendKeySprint()
end

local triggerSprint

triggerSprint = function()
	if not state.enabled then return end
	if state.sending then return end
	local now = os.clock()
	if now - state.lastSprint < CONFIG.MinSprintInterval then return end
	state.sending = true
	task.spawn(function()
		local ok, success = pcall(sendSprintInput)
		state.sending = false
		if ok and success then
			state.lastSprint = os.clock()
		end
	end)
end

local function updateHighlight(h)
	if not state.enabled then return end
	local cleanup = state.monitors[h]
	if not cleanup then return end
	if typeof(h) ~= "Instance" or not h.Parent then
		cleanup()
		return
	end
	local current = isHighlightActive(h)
	local previous = state.active[h]
	if current ~= previous then
		state.active[h] = current
		if current then triggerSprint() end
	end
end

local function monitorHighlight(h)
	if typeof(h) ~= "Instance" or not h:IsA("Highlight") then return end
	if state.monitors[h] then return end

	local connections = {}
	local destroyed = false

	local function cleanup()
		if destroyed then return end
		destroyed = true
		for _, conn in ipairs(connections) do
			pcall(function()
				if conn.Connected then conn:Disconnect() end
			end)
		end
		table.clear(connections)
		state.monitors[h] = nil
		state.active[h] = nil
	end

	local function addConnection(conn)
		if conn then table.insert(connections, conn) end
	end

	local function update()
		if not destroyed then updateHighlight(h) end
	end

	addConnection(connect(h.Changed, update))
	addConnection(connect(h.AttributeChanged, update))
	addConnection(connect(h.AncestryChanged, function(_, parent)
		if destroyed then return end
		if parent then update() else cleanup() end
	end))
	addConnection(connect(h.Destroying, cleanup))
	addConnection(connect(player.CharacterAdded, update))
	addConnection(connect(player.CharacterRemoving, update))

	state.monitors[h] = cleanup
	state.active[h] = false
	task.spawn(update)
end

local function stopMonitors()
	local cleans = {}
	for _, cleanup in pairs(state.monitors) do
		table.insert(cleans, cleanup)
	end
	for _, cleanup in ipairs(cleans) do pcall(cleanup) end
	state.monitors = {}
	state.active = {}
end

-- ============================================================
-- ROUND LIFECYCLE
-- ============================================================
local roundConns = {}
local roundToken = 0
local roundActive = false

local function trackRound(conn)
	if conn then
		roundConns[#roundConns + 1] = conn
	end
	return conn
end

-- Resolución no bloqueante (FindFirstChild chain, sin WaitForChild)
local function resolveBehaviorFolder()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not assets then return nil end
	local survivors = assets:FindFirstChild("Survivors")
	if not survivors then return nil end
	local vee = survivors:FindFirstChild("Veeronica")
	if not vee then return nil end
	return vee:FindFirstChild("Behavior")
end

local setupRound

local function teardownRound()
	state.runId = state.runId + 1
	roundToken = roundToken + 1
	roundActive = false

	for _, conn in ipairs(roundConns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(roundConns)

	stopMonitors()
end

setupRound = function()
	teardownRound()

	if not state.enabled then
		return
	end

	roundToken = roundToken + 1
	local token = roundToken

	task.spawn(function()
		-- Resolver la carpeta Behavior sin bloquear; reintentos
		-- espaciados cancelados por teardown si la ronda muere.
		for _ = 1, 10 do
			if token ~= roundToken then return end

			local folder = resolveBehaviorFolder()
			if folder then
				if token ~= roundToken then return end
				roundActive = true

				trackRound(connect(folder.DescendantAdded, function(child)
					if typeof(child) == "Instance" and child:IsA("Highlight") then
						monitorHighlight(child)
					end
				end))

				local okDescendants, descendants = pcall(function()
					return folder:GetDescendants()
				end)
				if okDescendants and descendants then
					for _, desc in ipairs(descendants) do
						if desc:IsA("Highlight") then
							monitorHighlight(desc)
						end
					end
				end

				-- La carpeta se destruyó (cambio de ronda/mapa):
				-- re-resolver si seguimos habilitados.
				trackRound(connect(folder.AncestryChanged, function(_, parent)
					if not parent then
						task.defer(function()
							if state.enabled then
								setupRound()
							end
						end)
					end
				end))
				return
			end

			task.wait(1)
		end
	end)
end

function VeeModule.SetPlatform(platform)
	-- Insensible a mayúsculas: acepta "pc", "PC", "mobile", "Mobile", etc.
	local normalized = type(platform) == "string" and platform:lower() or nil
	if normalized == "pc" then
		CONFIG.Platform = "PC"
	elseif normalized == "console" then
		CONFIG.Platform = "Console"
	elseif normalized == "mobile" then
		CONFIG.Platform = "Mobile"
	else
		return false
	end
	return true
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

function VeeModule.Start()
	bindGameSignals()

	if state.enabled then return end
	state.enabled = true
	state.sending = false
	state.lastSprint = 0

	if (not Game) or Game.IsRoundReady then
		setupRound()
	end
end

function VeeModule.Stop()
	bindGameSignals()
	state.enabled = false
	teardownRound()
end

bindGameSignals()

local function cleanupAll()
	state.enabled = false
	teardownRound()
	disconnectGameConns()
	if sharedTable then
		sharedTable.__APTXVee = nil
		sharedTable.__APTXVeeVersion = nil
		sharedTable.__APTXVeeCleanup = nil
	end
end

if sharedTable then
	sharedTable.__APTXVee = VeeModule
	sharedTable.__APTXVeeVersion = SCRIPT_VERSION
	sharedTable.__APTXVeeCleanup = cleanupAll
end

return VeeModule
