-- ============================================================
-- MÓDULO: GAME — Round lifecycle (Forsaken)
--
-- Detecta InGame / InLobby de forma 100% event-driven (sin ciclos)
-- y expone las señales del ciclo de vida de cada ronda:
--
--   Game.OnStart       → la ronda acaba de iniciar
--   Game.OnEnd         → la ronda terminó
--   Game.OnRoundReady  → OnStart + SETUP_DELAY (la GUI y las
--                        habilidades del juego ya cargaron)
--   Game.IsRunning     → true mientras dura la ronda
--   Game.IsRoundReady  → true entre OnRoundReady y OnEnd
--
-- CONTRATO DE LOS MÓDULOS:
--   * Al cargar: solo config + suscripciones a estas señales.
--     Nada de listeners de juego, nada de ciclos.
--   * OnRoundReady → conectar botones/listeners (setup de ronda).
--   * OnEnd → desconectar y limpiar TODO (teardown de ronda).
--   * Si el usuario activa un módulo a mitad de ronda, el módulo
--     consulta Game.IsRoundReady y hace setup inmediatamente.
--
-- El delay de gracia vive AQUÍ, una sola vez: si la ronda termina
-- antes de que venza, el token cancela el disparo pendiente.
-- ============================================================

local SCRIPT_VERSION = 1

local function getSharedTable()
	if type(shared) == "table" then
		return shared
	end
	if type(_G) == "table" then
		return _G
	end
	return nil
end

local sharedTable = getSharedTable()

-- Instancia única entre re-ejecuciones del script
if sharedTable then
	if sharedTable.__APTXGameVersion == SCRIPT_VERSION and sharedTable.__APTXGame then
		return sharedTable.__APTXGame
	end
	if type(sharedTable.__APTXGameCleanup) == "function" then
		pcall(sharedTable.__APTXGameCleanup)
	end

	-- Si vamos a reemplazar una instancia de OTRA versión, notificar
	-- a sus suscriptores (módulos cacheados) de que la ronda murió,
	-- para que hagan teardown limpio antes de que sus señales queden
	-- huérfanas. Los módulos re-suscriben vía su propio bindGameSignals
	-- la próxima vez que el orquestador llama a State().
	local oldGame = sharedTable.__APTXGame
	if type(oldGame) == "table"
		and type(oldGame.OnEnd) == "table"
		and type(oldGame.IsRunning) == "boolean"
	then
		pcall(function()
			if oldGame.IsRunning then
				oldGame.OnEnd:Fire()
			end
		end)
	end
end

local Game = {}

local SETUP_DELAY = 10

-- Ejecución con la ronda YA iniciada: si al cargar el script la
-- ronda ya está en curso (detección inicial del estado actual, sin
-- esperar ningún evento de inicio), la GUI/habilidades del juego ya
-- existen — no hace falta la ventana de gracia completa. La primera
-- resolución de update() usa una gracia corta; las transiciones
-- reales de ronda (inicios posteriores) siguen usando SETUP_DELAY.
local INITIAL_GRACE = 2
local initialResolution = true

local function createSignal()
	local connections = {}

	local signal = {}

	function signal:Connect(callback)
		assert(type(callback) == "function", "Game signal callback must be a function")

		local connection = {
			Connected = true,
			_callback = callback,
		}

		function connection:Disconnect()
			if not self.Connected then
				return
			end

			self.Connected = false

			for i, item in ipairs(connections) do
				if item == connection then
					table.remove(connections, i)
					break
				end
			end
		end

		table.insert(connections, connection)

		return connection
	end

	function signal:Fire(...)
		-- Luau no hereda '...' en closures: capturar los argumentos
		-- explícitamente antes del xpcall.
		local argCount = select("#", ...)
		local args = {}
		for i = 1, argCount do
			args[i] = select(i, ...)
		end

		-- Snapshot: los callbacks pueden desconectarse durante el Fire
		local snapshot = {}
		local count = 0

		for i, connection in ipairs(connections) do
			count = count + 1
			snapshot[count] = connection
		end

		for i = 1, count do
			local connection = snapshot[i]
			if connection.Connected then
				local success, err = xpcall(function()
					connection._callback(table.unpack(args, 1, argCount))
				end, debug.traceback)

				if not success then
					warn("[Game] Listener error:\n" .. err)
				end
			end
		end
	end

	return signal
end

Game.OnStart = createSignal()
Game.OnEnd = createSignal()
Game.OnRoundReady = createSignal()

Game.SETUP_DELAY = SETUP_DELAY
Game.IsRunning = false
Game.IsRoundReady = false
Game.State = "Unknown"

local connections = {}
local roundReadyToken = 0

local function disconnectAll()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end

	table.clear(connections)
end

local function setState(state)
	if Game.State == state then
		return
	end

	Game.State = state

	if state == "InGame" then
		Game.IsRunning = true
		Game.IsRoundReady = false
		Game.OnStart:Fire()

		-- Ventana de gracia: la UI/habilidades tardan en aparecer al
		-- inicio de la ronda. Si la ronda muere antes del delay, el
		-- token cancela este disparo. Si el script se ejecutó con la
		-- ronda ya iniciada, la GUI ya está: gracia corta.
		local grace = initialResolution and INITIAL_GRACE or SETUP_DELAY

		roundReadyToken = roundReadyToken + 1
		local token = roundReadyToken

		task.delay(grace, function()
			if token == roundReadyToken and Game.IsRunning then
				Game.IsRoundReady = true
				Game.OnRoundReady:Fire()
			end
		end)

	elseif state == "InLobby" then
		-- OnEnd SOLO cuando de verdad terminó una ronda: entrar al
		-- lobby desde Unknown (carga del script) no es fin de ronda.
		local wasRunning = Game.IsRunning
		Game.IsRunning = false
		Game.IsRoundReady = false
		roundReadyToken = roundReadyToken + 1
		if wasRunning then
			Game.OnEnd:Fire()
		end

	elseif state == "Unknown" then
		Game.IsRunning = false
		Game.IsRoundReady = false
		roundReadyToken = roundReadyToken + 1
	end
end

local function getMap()
	return workspace:FindFirstChild("Map")
end

local function getIngame()
	local map = getMap()

	if not map then
		return nil
	end

	return map:FindFirstChild("Ingame")
end

local function update()
	local ingame = getIngame()

	if not ingame then
		if Game.IsRunning then
			setState("InLobby")
		else
			setState("Unknown")
		end

		-- La primera resolución ya pasó: a partir de aquí los cambios
		-- son transiciones reales de ronda (gracia completa).
		initialResolution = false
		return
	end

	if ingame:FindFirstChild("Map") then
		setState("InGame")
	else
		setState("InLobby")
	end

	initialResolution = false
end

local function watch()
	disconnectAll()

	local map = getMap()

	if not map then
		connections[#connections + 1] = workspace.ChildAdded:Connect(function(child)
			if child.Name == "Map" then
				task.defer(watch)
			end
		end)

		update()
		return
	end

	local ingame = map:FindFirstChild("Ingame")

	if not ingame then
		connections[#connections + 1] = map.ChildAdded:Connect(function(child)
			if child.Name == "Ingame" then
				task.defer(watch)
			end
		end)

		connections[#connections + 1] = map.AncestryChanged:Connect(function()
			task.defer(watch)
		end)

		update()
		return
	end

	connections[#connections + 1] = ingame.ChildAdded:Connect(function(child)
		if child.Name == "Map" then
			update()
		end
	end)

	connections[#connections + 1] = ingame.ChildRemoved:Connect(function(child)
		if child.Name == "Map" then
			update()
		end
	end)

	connections[#connections + 1] = ingame.AncestryChanged:Connect(function()
		task.defer(watch)
	end)

	connections[#connections + 1] = map.AncestryChanged:Connect(function()
		task.defer(watch)
	end)

	update()
end

local function cleanupWatcher()
	disconnectAll()
end

local success, err = xpcall(watch, debug.traceback)

if not success then
	Game.State = "Unknown"
	Game.IsRunning = false
	Game.IsRoundReady = false
	warn("[Game] Initialization error:\n" .. err)
end

-- Registro para que los módulos lo encuentren desde el entorno del
-- executor (getgenv) o directamente desde shared/_G como fallback.
if sharedTable then
	sharedTable.__APTXGame = Game
	sharedTable.__APTXGameVersion = SCRIPT_VERSION
	sharedTable.__APTXGameCleanup = cleanupWatcher
end

return Game
