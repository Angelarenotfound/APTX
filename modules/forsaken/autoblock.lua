local SCRIPT_VERSION = 44

if shared then
	if shared.__APTXAutoBlock and type(shared.__APTXAutoBlockCleanup) == "function" then
		pcall(shared.__APTXAutoBlockCleanup)
	end
	shared.__APTXAutoBlock = nil
	shared.__APTXAutoBlockVersion = nil
	shared.__APTXAutoBlockCleanup = nil
end

if shared then
	if shared.__AutoBlockVersion == SCRIPT_VERSION and shared.__AutoBlock then
		return shared.__AutoBlock
	end
	if type(shared.__AutoBlockCleanup) == "function" then
		pcall(shared.__AutoBlockCleanup)
	end
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
while not localPlayer do
	task.wait()
	localPlayer = Players.LocalPlayer
end

local AutoBlock = {}

local function getGameModule()
	local env = (type(getgenv) == "function" and getgenv()) or nil
	local g = env and env.APTXGame
	if not g and type(shared) == "table" then
		g = shared.__APTXGame
	end
	if not g and type(_G) == "table" then
		g = _G.APTXGame
	end
	if type(g) == "table" and type(g.OnRoundReady) == "table" and type(g.OnEnd) == "table" then
		return g
	end
	return nil
end

local Game = getGameModule()

local REQUIRED_CHARACTER_NAME = "Guest1337"
local REQUIRED_BLOCK_BUTTON_NAME = "Block"
local BLOCK_PATH = "PlayerGui.MainUI.AbilityContainer.Block"
local BLOCK_RETRY_INTERVAL = 0.1
local GUEST_POLL_INTERVAL = 0.25

local rawAnimationIds = {
	"18885909645",
	"70371667919898",
	"70785407091644",
	"77375846492436",
	"80640560792047",
	"81299297965542",
	"82113744478546",
	"83829782357897",
	"84549159308650",
	"88451353906104",
	"90620531468240",
	"91509234639766",
	"92231737384093",
	"92567970681901",
	"94895464960972",
	"97167027849946",
	"98456918873918",
	"99135633258223",
	"99824350842479",
	"103806241180745",
	"105458270463374",
	"106538427162796",
	"106860049270347",
	"108196996477620",
	"109230267448394",
	"109572851772132",
	"109667959938617",
	"110978267403871",
	"112366541922769",
	"114126519127454",
	"114266653674439",
	"116050994905421",
	"118298475669935",
	"120950360130737",
	"121293883585738",
	"121858217776572",
	"122709416391891",
	"123172382755876",
	"124705663396411",
	"125403313786645",
	"126171487400618",
	"126681776859538",
	"126830014841198",
	"126896426760253",
	"127245564598429",
	"128557115409603",
	"129976080405072",
	"130845741894386",
	"130958529065375",
	"139113610178750",
	"139835501033932",
}

local animationIdSet = {}
for _, rawId in ipairs(rawAnimationIds) do
	local id = tostring(rawId):match("%d+")
	if id then
		animationIdSet[id] = true
	end
end

local config = {
	distance = 20,
	verboseLogging = false,
	blockEvents = true,
	verifyBlockAfterFire = true,
	lookAtKiller = true,
	lookAtDuration = 0.3,
	animationIds = animationIdSet
}

local enabled = true
local scriptActive = true

local cachedBlockButton = nil
local cachedCooldownInst = nil
local cachedBlockSignal = nil
local blockReady = true
local blockCacheConns = {}
local cooldownConns = {}

local blockRetryToken = 0

local guestActive = false
local guestPollToken = 0
local guestCharacterCached = nil

local ownModelCache = nil
local ownRootCache = nil

local MAX_ANIMATOR_CONNS = 2
local animatorConns = {}
local animatorDestroyConns = {}
local animatorConnCount = 0
local animatorRefillPending = false
local animatorWatcherConn = nil

local lookState = {
	token = 0,
	conn = nil,
	targetCharacter = nil,
	humanoid = nil,
	previousAutoRotate = nil,
}

local renderEvent
pcall(function() renderEvent = RunService.PreRender end)
if not renderEvent then
	pcall(function() renderEvent = RunService.RenderStepped end)
end
if not renderEvent then
	pcall(function() renderEvent = RunService.Heartbeat end)
end

local logStartTime = time()
local warnedOnce = {}

local function log(tag, message, ...)
	if not config.verboseLogging then
		return
	end
	if select("#", ...) > 0 then
		message = string.format(message, ...)
	end
	print(string.format("[AutoBlock][%6.2fs][%s] %s", time() - logStartTime, tag, message))
end

local function logBlock(tag, message, ...)
	if not config.blockEvents then
		return
	end
	if select("#", ...) > 0 then
		message = string.format(message, ...)
	end
	print(string.format("[AutoBlock][%6.2fs][%s] %s", time() - logStartTime, tag, message))
end

local function logError(key, tag, message, ...)
	if select("#", ...) > 0 then
		message = string.format(message, ...)
	end
	local full = string.format("[AutoBlock][%6.2fs][%s][ERROR] %s", time() - logStartTime, tag, message)
	if warnedOnce[key] then
		if config.verboseLogging then
			warn(full)
		end
		return
	end
	warnedOnce[key] = true
	warn(full)
end

local function isAlive(instance)
	return typeof(instance) == "Instance" and instance.Parent ~= nil
end

local function normalizeText(value)
	if type(value) ~= "string" then
		return ""
	end
	return value:lower():gsub("[%s%-_]+", "")
end

local function toBoolean(value)
	if type(value) == "boolean" then
		return value
	end
	if type(value) == "number" then
		return value ~= 0
	end
	if type(value) == "string" then
		local normalized = normalizeText(value)
		if normalized == "true" or normalized == "1" or normalized == "on" or normalized == "yes" or normalized == "si" or normalized == "sí" or normalized == "activo" then
			return true
		end
		if normalized == "false" or normalized == "0" or normalized == "off" or normalized == "no" or normalized == "inactivo" then
			return false
		end
	end
	return nil
end

local function toNumber(value)
	local number = tonumber(value)
	if number and number == number and number ~= math.huge and number ~= -math.huge then
		return number
	end
	return nil
end

local keyAliases = {
	state = "state",
	enabled = "state",
	activo = "state",
	distance = "distance",
	distancia = "distance",
	range = "distance",
	verboselogging = "verboseLogging",
	log = "verboseLogging",
	blockevents = "blockEvents",
	eventosbloqueo = "blockEvents",
	verifyblockafterfire = "verifyBlockAfterFire",
	verificarbloqueo = "verifyBlockAfterFire",
	lookatkiller = "lookAtKiller",
	mirarkiller = "lookAtKiller",
	lookatduration = "lookAtDuration",
	duracionmirada = "lookAtDuration",
	miradaduracion = "lookAtDuration"
}

local function normalizeKey(key)
	if type(key) ~= "string" then
		return nil
	end
	local normalized = normalizeText(key)
	return keyAliases[normalized] or normalized
end

local function resolvePlayerGuiPath(path)
	if type(path) ~= "string" or path == "" then
		return nil
	end
	local inst = localPlayer
	for name in path:gmatch("[^%.]+") do
		if not inst then
			return nil
		end
		local ok, nextInst = pcall(function()
			return inst:FindFirstChild(name)
		end)
		if not ok then
			return nil
		end
		inst = nextInst
	end
	return inst
end

local function asButton(inst)
	if typeof(inst) ~= "Instance" or not inst.Parent then
		return nil
	end
	local ok, isBtn = pcall(function()
		return inst:IsA("GuiButton")
	end)
	if ok and isBtn then
		return inst
	end
	local okInner, inner = pcall(function()
		return inst:FindFirstChildWhichIsA("GuiButton", true)
	end)
	if okInner and inner and inner.Parent then
		return inner
	end
	return nil
end

local function findBlockButton(silent)
	if not silent then
		log("BLOCK", "Buscando botón Block en ruta exacta: %s", BLOCK_PATH)
	end

	local ok, resolved = pcall(resolvePlayerGuiPath, BLOCK_PATH)
	if ok then
		local button = asButton(resolved)
		if button then
			return button
		end
	end

	local okContainer, container = pcall(resolvePlayerGuiPath, "PlayerGui.MainUI.AbilityContainer")
	if okContainer and container and typeof(container) == "Instance" then
		local okFind, found = pcall(function()
			return container:FindFirstChild(REQUIRED_BLOCK_BUTTON_NAME, true)
		end)
		if okFind then
			local button = asButton(found)
			if button then
				return button
			end
		end
	end

	logError("button_not_found", "BLOCK", "Botón Block NO encontrado en %s ni en AbilityContainer", BLOCK_PATH)
	return nil
end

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
	if inst:IsA("NumberValue") or inst:IsA("IntValue") or inst:IsA("FloatValue") then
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

local function clearCooldownConns()
	for _, conn in ipairs(cooldownConns) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(cooldownConns)
end

local function updateBlockReady()
	if not cachedCooldownInst or not cachedCooldownInst.Parent then
		blockReady = true
		return
	end
	local ok, value = pcall(parseCooldownInstance, cachedCooldownInst)
	if not ok or type(value) ~= "number" then
		blockReady = true
		return
	end
	blockReady = value <= 0
end

local function watchCooldown()
	clearCooldownConns()
	if not cachedCooldownInst then
		blockReady = true
		return
	end
	pcall(updateBlockReady)
	pcall(function()
		table.insert(cooldownConns, cachedCooldownInst:GetPropertyChangedSignal("Value"):Connect(updateBlockReady))
	end)
	pcall(function()
		table.insert(cooldownConns, cachedCooldownInst.Changed:Connect(updateBlockReady))
	end)
	pcall(function()
		table.insert(cooldownConns, cachedCooldownInst.Destroying:Connect(function()
			cachedCooldownInst = nil
			blockReady = true
		end))
	end)
end

local function clearBlockCache()
	cachedBlockButton = nil
	cachedCooldownInst = nil
	cachedBlockSignal = nil
	blockReady = true
	clearCooldownConns()
	for _, conn in ipairs(blockCacheConns) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(blockCacheConns)
end

local function getBlockButtonCached(silent)
	if cachedBlockButton and cachedBlockButton.Parent then
		return cachedBlockButton
	end

	clearBlockCache()

	local button = findBlockButton(silent)
	if not button then
		return nil
	end

	cachedBlockButton = button
	cachedCooldownInst = button:FindFirstChild("Cooldown") or button:FindFirstChild("CooldownTime")

	local signal = button.MouseButton1Down
	if typeof(signal) ~= "RBXScriptSignal" then
		signal = button.MouseButton1Click
	end
	if typeof(signal) == "RBXScriptSignal" then
		cachedBlockSignal = signal
	else
		cachedBlockSignal = nil
	end

	watchCooldown()

	pcall(function()
		table.insert(blockCacheConns, button.Destroying:Connect(clearBlockCache))
	end)
	pcall(function()
		table.insert(blockCacheConns, button.AncestryChanged:Connect(function(_, parent)
			if not parent then
				clearBlockCache()
			end
		end))
	end)
	pcall(function()
		table.insert(blockCacheConns, button.ChildAdded:Connect(function(child)
			if child.Name == "Cooldown" or child.Name == "CooldownTime" then
				cachedCooldownInst = child
				watchCooldown()
			end
		end))
	end)
	pcall(function()
		table.insert(blockCacheConns, button.ChildRemoved:Connect(function(child)
			if child == cachedCooldownInst then
				cachedCooldownInst = button:FindFirstChild("Cooldown") or button:FindFirstChild("CooldownTime")
				watchCooldown()
			end
		end))
	end)

	log("BLOCK", "Botón cacheado: %s", button:GetFullName())
	return button
end

local function stopBlockRetry()
	blockRetryToken = blockRetryToken + 1
end

local function ensureBlockButtonAsync()
	blockRetryToken = blockRetryToken + 1
	local token = blockRetryToken

	task.spawn(function()
		while scriptActive and guestActive and token == blockRetryToken do
			local ok, button = pcall(getBlockButtonCached, true)
			if ok and button then
				return
			end
			task.wait(BLOCK_RETRY_INTERVAL)
		end
	end)
end

function AutoBlock.GetCooldown(button)
	if typeof(button) ~= "string" or button == "" then
		return 0
	end

	if button == REQUIRED_BLOCK_BUTTON_NAME and cachedCooldownInst and cachedCooldownInst.Parent then
		local ok, value = pcall(parseCooldownInstance, cachedCooldownInst)
		if ok and type(value) == "number" then
			return value
		end
	end

	local ok, buttonInstance = pcall(function()
		return resolvePlayerGuiPath("PlayerGui.MainUI.AbilityContainer." .. button)
	end)
	if not ok or not buttonInstance or typeof(buttonInstance) ~= "Instance" then
		return 0
	end

	local cooldown = buttonInstance:FindFirstChild("Cooldown")
		or buttonInstance:FindFirstChild("CooldownTime")
	if not cooldown then
		return 0
	end

	return parseCooldownInstance(cooldown)
end

local function isBlockReady()
	return blockReady
end

local function pressBlock()
	local button = getBlockButtonCached()
	if not button then
		logError("press_no_button", "PRESS", "No hay botón Block disponible")
		return false
	end

	local signal = cachedBlockSignal
	if typeof(signal) ~= "RBXScriptSignal" then
		logError("press_no_signal", "PRESS", "El botón no tiene MouseButton1Down ni MouseButton1Click")
		return false
	end

	local beforeCD = 0
	if cachedCooldownInst and cachedCooldownInst.Parent then
		local ok, value = pcall(parseCooldownInstance, cachedCooldownInst)
		if ok and type(value) == "number" then
			beforeCD = value
		end
	end

	local fireFn = firesignal
	if type(fireFn) ~= "function" then
		fireFn = fire_signal
	end
	if type(fireFn) ~= "function" then
		logError("press_no_executor", "PRESS", "Executor no tiene firesignal ni fire_signal")
		return false
	end

	local ok, err = pcall(fireFn, signal)
	if not ok then
		logError("press_fire_fail", "PRESS", "firesignal falló: %s", tostring(err))
		return false
	end

	logBlock("PRESS", "firesignal ejecutado")

	if config.verifyBlockAfterFire and cachedCooldownInst then
		task.delay(0.15, function()
			if not scriptActive then
				return
			end
			local inst = cachedCooldownInst
			if not inst or not inst.Parent then
				return
			end
			local ok2, afterCD = pcall(parseCooldownInstance, inst)
			if not ok2 or type(afterCD) ~= "number" then
				return
			end
			if afterCD > beforeCD then
				logBlock("VERIFY", "Cooldown subió %.2f→%.2f (el juego SÍ procesó el click)", beforeCD, afterCD)
			else
				logError("verify_no_cd", "VERIFY", "Cooldown sin cambio (%.2f→%.2f)", beforeCD, afterCD)
			end
		end)
	end

	return true
end

local function findRoot(model)
	if not model or typeof(model) ~= "Instance" then
		return nil
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		return root
	end
	return model:FindFirstChildWhichIsA("BasePart")
end

local function GetChar()
	local playersFolder = Workspace:FindFirstChild("Players")
	if not playersFolder then
		return nil
	end

	for _, folderName in ipairs({ "Survivors", "Killers" }) do
		local folder = playersFolder:FindFirstChild(folderName)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				local success, username = pcall(function()
					return child:GetAttribute("Username")
				end)
				if success and username == localPlayer.Name then
					return child.Name
				end
			end
		end
	end

	return nil
end

local function resolveOwnModel()
	local playersFolder = Workspace:FindFirstChild("Players")
	if not playersFolder then
		return localPlayer.Character
	end

	for _, folderName in ipairs({ "Survivors", "Killers" }) do
		local folder = playersFolder:FindFirstChild(folderName)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				if child:IsA("Model") then
					local success, username = pcall(function()
						return child:GetAttribute("Username")
					end)
					if success and username == localPlayer.Name then
						return child
					end
				end
			end
		end
	end

	return localPlayer.Character
end

local function refreshOwnCache(force)
	if not force and ownModelCache and ownModelCache.Parent then
		if ownRootCache and ownRootCache.Parent then
			return ownModelCache
		end
		local root = findRoot(ownModelCache)
		if root then
			ownRootCache = root
			return ownModelCache
		end
	end
	local model = resolveOwnModel()
	ownModelCache = model
	ownRootCache = findRoot(model)
	return model
end

local function getOwnModelCached()
	return refreshOwnCache(false)
end

local function getOwnRootCached()
	if ownRootCache and ownRootCache.Parent then
		return ownRootCache
	end
	refreshOwnCache(true)
	return ownRootCache
end

local function invalidateOwnCache()
	ownModelCache = nil
	ownRootCache = nil
end

local function isGuestCharacter()
	if guestCharacterCached == true then
		return true
	end
	local ok, name = pcall(GetChar)
	local result = ok and name == REQUIRED_CHARACTER_NAME
	if result then
		guestCharacterCached = true
	end
	return result
end

local function isInRange(targetCharacter)
	local myRoot = getOwnRootCached()
	if not myRoot or not myRoot.Parent then
		return false
	end
	local targetRoot = findRoot(targetCharacter)
	if not targetRoot or not targetRoot.Parent then
		return false
	end
	local ok, dist = pcall(function()
		return (targetRoot.Position - myRoot.Position).Magnitude
	end)
	if not ok or type(dist) ~= "number" then
		return false
	end
	return dist <= config.distance
end

local function getKillersFolder()
	local playersFolder = Workspace:FindFirstChild("Players")
	if not playersFolder then
		return nil
	end
	return playersFolder:FindFirstChild("Killers")
end

local MAX_AUTO_BLOCK_KILLERS = 2

local function isAliveCharacter(character)
	if not character or typeof(character) ~= "Instance" or not character.Parent then
		return false
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Parent ~= nil and hum.Health ~= nil and hum.Health > 0
end

local function getAliveKillerCharacters()
	local killers = {}
	local killersFolder = getKillersFolder()
	if not killersFolder then
		return killers
	end
	for _, child in ipairs(killersFolder:GetChildren()) do
		if #killers >= MAX_AUTO_BLOCK_KILLERS then
			break
		end
		local character = nil
		if child:IsA("Model") then
			character = child
		elseif child:IsA("Player") and child.Character then
			character = child.Character
		end
		if isAliveCharacter(character) then
			killers[#killers + 1] = character
		end
	end
	return killers
end

local function getNearestKillerInRange()
	local myRoot = getOwnRootCached()
	if not myRoot or not myRoot.Parent then
		return nil
	end
	local nearest = nil
	local nearestDistance = nil
	for _, killer in ipairs(getAliveKillerCharacters()) do
		local targetRoot = findRoot(killer)
		if targetRoot and targetRoot.Parent then
			local ok, distance = pcall(function()
				return (targetRoot.Position - myRoot.Position).Magnitude
			end)
			if ok and type(distance) == "number" and distance <= config.distance then
				if nearestDistance == nil or distance < nearestDistance then
					nearest = killer
					nearestDistance = distance
				end
			end
		end
	end
	return nearest
end

local function isUnderKillers(instance)
	if not instance or typeof(instance) ~= "Instance" then
		return false
	end
	local killers = getKillersFolder()
	if not killers then
		return false
	end
	local ok, result = pcall(function()
		return instance:IsDescendantOf(killers)
	end)
	return ok and result == true
end

local function getAnimationId(track)
	if typeof(track) ~= "Instance" then
		return nil
	end
	local ok, animation = pcall(function()
		return track.Animation
	end)
	if not ok or not animation then
		return nil
	end
	local ok2, animationId = pcall(function()
		return tostring(animation.AnimationId):match("%d+")
	end)
	if ok2 and animationId then
		return animationId
	end
	return nil
end

local function getCharacterFromAnimator(animator)
	if not animator or not animator:IsA("Animator") then
		return nil
	end
	local parent = animator.Parent
	if not parent then
		return nil
	end
	if parent:IsA("Humanoid") or parent:IsA("AnimationController") then
		local character = parent.Parent
		if character and character:IsA("Model") then
			return character
		end
		return nil
	end
	local okModel, model = pcall(function()
		return animator:FindFirstAncestorOfClass("Model")
	end)
	if okModel and model and model:IsA("Model") then
		return model
	end
	return nil
end

local function restoreLookAutoRotate()
	local humanoid = lookState.humanoid
	local previousAutoRotate = lookState.previousAutoRotate
	if humanoid and humanoid.Parent then
		pcall(function()
			humanoid.AutoRotate = previousAutoRotate == nil and true or previousAutoRotate
		end)
	end
	lookState.targetCharacter = nil
	lookState.humanoid = nil
	lookState.previousAutoRotate = nil
end

local function stopLookAt()
	lookState.token = lookState.token + 1
	if lookState.conn then
		pcall(function() lookState.conn:Disconnect() end)
		lookState.conn = nil
	end
	restoreLookAutoRotate()
end

local function lookAtKiller(targetCharacter)
	if not config.lookAtKiller then
		return
	end
	if not targetCharacter or typeof(targetCharacter) ~= "Instance" then
		return
	end

	local myCharacter = localPlayer.Character
	if not myCharacter then
		return
	end
	local myRoot = myCharacter:FindFirstChild("HumanoidRootPart")
	if not myRoot then
		return
	end
	local humanoid = myCharacter:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local targetRoot = findRoot(targetCharacter)
	if not targetRoot or not targetRoot.Parent then
		return
	end

	local previousAutoRotate = humanoid.AutoRotate
	if lookState.humanoid == humanoid and lookState.previousAutoRotate ~= nil then
		previousAutoRotate = lookState.previousAutoRotate
	end

	stopLookAt()

	lookState.token = lookState.token + 1
	local token = lookState.token
	lookState.targetCharacter = targetCharacter
	lookState.humanoid = humanoid
	lookState.previousAutoRotate = previousAutoRotate

	pcall(function() humanoid.AutoRotate = false end)

	local function faceTarget(activeRoot)
		if not myRoot.Parent or not activeRoot or not activeRoot.Parent then
			return false
		end
		local myPos = myRoot.Position
		local targetPos = activeRoot.Position
		local flatTarget = Vector3.new(targetPos.X, myPos.Y, targetPos.Z)
		local delta = flatTarget - myPos
		if delta.Magnitude > 0.01 then
			myRoot.CFrame = CFrame.new(myPos, flatTarget)
		end
		return true
	end

	faceTarget(targetRoot)

	local thisConn
	thisConn = renderEvent:Connect(function()
		if token ~= lookState.token then
			if thisConn then
				pcall(function() thisConn:Disconnect() end)
			end
			return
		end
		if not myRoot.Parent then
			stopLookAt()
			return
		end

		local activeCharacter = lookState.targetCharacter
		local activeRoot = findRoot(activeCharacter)

		local needsFallback = not activeCharacter
			or not isAliveCharacter(activeCharacter)
			or not activeRoot
			or not activeRoot.Parent

		if not needsFallback then
			local ok, distance = pcall(function()
				return (activeRoot.Position - myRoot.Position).Magnitude
			end)
			needsFallback = not ok or type(distance) ~= "number" or distance > config.distance
		end

		if needsFallback then
			activeCharacter = getNearestKillerInRange()
			activeRoot = findRoot(activeCharacter)
			lookState.targetCharacter = activeCharacter
		end

		if not activeCharacter or not activeRoot or not activeRoot.Parent then
			stopLookAt()
			return
		end

		faceTarget(activeRoot)
	end)
	lookState.conn = thisConn

	task.delay(config.lookAtDuration, function()
		if token ~= lookState.token then
			return
		end
		if thisConn then
			pcall(function() thisConn:Disconnect() end)
		end
		if lookState.conn == thisConn then
			lookState.conn = nil
		end
		restoreLookAutoRotate()
	end)
end

local function onAnimationPlayed(track, animator)
	if not scriptActive or not enabled or not guestActive then
		return
	end

	local animationId = getAnimationId(track)
	if not animationId or config.animationIds[animationId] ~= true then
		return
	end

	if not isGuestCharacter() then
		return
	end
	if not isAlive(animator) then
		return
	end

	local character = getCharacterFromAnimator(animator)
	if not character or not isAlive(character) then
		return
	end
	if character == localPlayer.Character then
		return
	end
	if character == getOwnModelCached() then
		return
	end
	if not isInRange(character) then
		return
	end
	if not isUnderKillers(character) then
		return
	end

	if not isBlockReady() then
		logBlock("HIT", "Killer=%s anim=%s → SKIP (block en cooldown)", character.Name, animationId)
		return
	end

	logBlock("HIT", "Killer=%s anim=%s → intentando bloqueo", character.Name, animationId)

	lookAtKiller(character)

	local pressed = pressBlock()

	if pressed then
		logBlock("BLOCK", "Bloqueo enviado (killer=%s anim=%s)", character.Name, animationId)
	else
		logError("block_failed", "BLOCK", "Bloqueo FALLIDO (killer=%s anim=%s)", character.Name, animationId)
	end
end

local refillAnimators

local function removeAnimatorConnections(animator)
	local freed = false
	local conn = animatorConns[animator]
	if conn then
		pcall(function() conn:Disconnect() end)
		animatorConns[animator] = nil
		animatorConnCount = animatorConnCount - 1
		freed = true
	end
	local destroyConn = animatorDestroyConns[animator]
	if destroyConn then
		pcall(function() destroyConn:Disconnect() end)
		animatorDestroyConns[animator] = nil
	end
	if freed and scriptActive and guestActive and animatorConnCount < MAX_ANIMATOR_CONNS then
		refillAnimators()
	end
end

local function onAnimatorAdded(animator)
	if animatorConns[animator] then
		return
	end
	if animatorConnCount >= MAX_ANIMATOR_CONNS then
		return
	end
	if not isAlive(animator) then
		return
	end
	if not animator:IsA("Animator") then
		return
	end

	local character = getCharacterFromAnimator(animator)
	if character then
		for other in pairs(animatorConns) do
			if getCharacterFromAnimator(other) == character then
				return
			end
		end
	end

	local conn
	local ok = pcall(function()
		conn = animator.AnimationPlayed:Connect(function(track)
			local cbOk, err = pcall(onAnimationPlayed, track, animator)
			if not cbOk then
				logError("anim_cb_error", "ANIM", "onAnimationPlayed error: %s", tostring(err))
			end
		end)
	end)
	if not ok or not conn then
		logError("animator_connect_fail", "ANIM", "No se pudo conectar a AnimationPlayed de %s", tostring(animator))
		return
	end

	animatorConns[animator] = conn
	animatorConnCount = animatorConnCount + 1
	log("ANIM", "Conectado: %s", animator:GetFullName())

	pcall(function()
		animatorDestroyConns[animator] = animator.Destroying:Connect(function()
			removeAnimatorConnections(animator)
		end)
	end)
end

local function scanForAnimators(root)
	if not root or typeof(root) ~= "Instance" then
		return
	end
	if root:IsA("Animator") then
		onAnimatorAdded(root)
	end
	local ok, descendants = pcall(function()
		return root:GetDescendants()
	end)
	if not ok or not descendants then
		return
	end
	for _, instance in ipairs(descendants) do
		if instance:IsA("Animator") then
			onAnimatorAdded(instance)
		end
	end
end

function refillAnimators()
	if animatorRefillPending then
		return
	end
	animatorRefillPending = true
	task.defer(function()
		animatorRefillPending = false
		if not scriptActive or not guestActive then
			return
		end
		if animatorConnCount >= MAX_ANIMATOR_CONNS then
			return
		end
		local killers = getKillersFolder()
		if killers then
			scanForAnimators(killers)
		end
	end)
end

local function setupAnimatorWatcher()
	if animatorWatcherConn then
		return
	end
	local killers = getKillersFolder()
	if killers then
		scanForAnimators(killers)
	end
	animatorWatcherConn = Workspace.DescendantAdded:Connect(function(instance)
		local ok, err = pcall(function()
			if instance:IsA("Animator") then
				if isUnderKillers(instance) then
					onAnimatorAdded(instance)
				end
			elseif instance:IsA("Model") then
				if isUnderKillers(instance) then
					scanForAnimators(instance)
				end
			end
		end)
		if not ok then
			logError("descendant_cb", "ANIM", "DescendantAdded error: %s", tostring(err))
		end
	end)
end

local function cleanupAnimatorWatcher()
	if animatorWatcherConn then
		pcall(function() animatorWatcherConn:Disconnect() end)
		animatorWatcherConn = nil
	end
	local animators = {}
	for animator in pairs(animatorConns) do
		table.insert(animators, animator)
	end
	for _, animator in ipairs(animators) do
		removeAnimatorConnections(animator)
	end
end

local function cancelGuestPoll()
	guestPollToken = guestPollToken + 1
end

local function stopGuest()
	cancelGuestPoll()
	if not guestActive then
		return
	end
	guestActive = false
	stopBlockRetry()
	cleanupAnimatorWatcher()
	clearBlockCache()
	invalidateOwnCache()
	stopLookAt()
	log("GUEST", "AutoBlock desactivado (no es %s)", REQUIRED_CHARACTER_NAME)
end

local function startGuest()
	if guestActive then
		return
	end
	guestActive = true
	invalidateOwnCache()
	setupAnimatorWatcher()
	ensureBlockButtonAsync()
	log("GUEST", "AutoBlock activado (%s detectado)", REQUIRED_CHARACTER_NAME)
end

local function pollGuest()
	cancelGuestPoll()

	if guestActive then
		return
	end

	local token = guestPollToken

	task.spawn(function()
		while scriptActive and token == guestPollToken do
			guestCharacterCached = nil
			if isGuestCharacter() then
				if scriptActive and token == guestPollToken then
					startGuest()
				end
				return
			end
			task.wait(GUEST_POLL_INTERVAL)
		end
	end)
end

local function applyConfig(canonical, value)
	if canonical == "state" then
		local boolean = toBoolean(value)
		if boolean ~= nil then
			enabled = boolean
			logBlock("CONFIG", "state = %s", tostring(enabled))
		end
	elseif canonical == "distance" then
		local number = toNumber(value)
		if number and number >= 0 then
			config.distance = number
			log("CONFIG", "distance = %.1f", number)
		end
	elseif canonical == "verboseLogging" then
		local boolean = toBoolean(value)
		if boolean ~= nil then
			config.verboseLogging = boolean
			if boolean then
				print(string.format("[AutoBlock][%6.2fs][CONFIG] verboseLogging activado", time() - logStartTime))
			end
		end
	elseif canonical == "blockEvents" then
		local boolean = toBoolean(value)
		if boolean ~= nil then
			config.blockEvents = boolean
			log("CONFIG", "blockEvents = %s", tostring(boolean))
		end
	elseif canonical == "verifyBlockAfterFire" then
		local boolean = toBoolean(value)
		if boolean ~= nil then
			config.verifyBlockAfterFire = boolean
			log("CONFIG", "verifyBlockAfterFire = %s", tostring(boolean))
		end
	elseif canonical == "lookAtKiller" then
		local boolean = toBoolean(value)
		if boolean ~= nil then
			config.lookAtKiller = boolean
			log("CONFIG", "lookAtKiller = %s", tostring(boolean))
		end
	elseif canonical == "lookAtDuration" then
		local number = toNumber(value)
		if number and number >= 0 then
			config.lookAtDuration = number
			log("CONFIG", "lookAtDuration = %.2f", number)
		end
	end
end

function AutoBlock.set(key, value)
	local canonical = normalizeKey(key)
	if not canonical then
		return false
	end
	local ok = pcall(applyConfig, canonical, value)
	return ok
end

function AutoBlock.State(value)
	if value == nil then
		return enabled
	end
	AutoBlock.set("state", value)
	return enabled
end

function AutoBlock.GetChar()
	local ok, name = pcall(GetChar)
	if ok then
		return name
	end
	return nil
end

function AutoBlock.Diagnose()
	print("========================================")
	print("  AutoBlock Diagnose")
	print("========================================")
	print(string.format("Version: %d", SCRIPT_VERSION))
	print(string.format("Enabled: %s | scriptActive: %s | guestActive: %s",
		tostring(enabled), tostring(scriptActive), tostring(guestActive)))
	print(string.format("Config: distance=%.1f, verboseLogging=%s, blockEvents=%s",
		config.distance, tostring(config.verboseLogging), tostring(config.blockEvents)))

	local okChar, charName = pcall(AutoBlock.GetChar)
	print(string.format("Character detectado: %s (requerido: %s)",
		okChar and tostring(charName) or "ERROR", REQUIRED_CHARACTER_NAME))

	if not guestActive then
		print("AutoBlock INACTIVO (personaje no es " .. REQUIRED_CHARACTER_NAME .. ")")
		print("========================================")
		return
	end

	local okCd, cdValue = pcall(AutoBlock.GetCooldown, REQUIRED_BLOCK_BUTTON_NAME)
	print(string.format("Cooldown Block: %s", okCd and string.format("%.2fs", cdValue) or "ERROR"))
	print(string.format("blockReady: %s", tostring(blockReady)))

	local okBtn, button = pcall(getBlockButtonCached)
	if not okBtn or not button then
		print("Botón Block: NO ENCONTRADO")
		print("========================================")
		return
	end

	print(string.format("Botón Block: %s", button:GetFullName()))
	print(string.format("  Visible: %s | Active: %s | Interactable: %s",
		tostring(button.Visible), tostring(button.Active), tostring(button.Interactable)))
	print(string.format("  Cooldown inst: %s", cachedCooldownInst and cachedCooldownInst:GetFullName() or "NIL"))

	if typeof(cachedBlockSignal) == "RBXScriptSignal" then
		print("  Signal: OK")
	else
		print("  Signal: FALTANTE")
	end

	print(string.format("Animators conectados: %d/%d", animatorConnCount, MAX_ANIMATOR_CONNS))

	local killers = getKillersFolder()
	if killers then
		print(string.format("Killers en carpeta: %d", #killers:GetChildren()))
	else
		print("Killers: carpeta NO encontrada")
	end

	print("========================================")
end

local gameConns = {}
local boundGame = false

local function disconnectGameConns()
	for _, conn in ipairs(gameConns) do
		pcall(function() conn:Disconnect() end)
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
			local ok, err = pcall(function()
				guestCharacterCached = nil
				if guestActive then
					local killers = getKillersFolder()
					if killers then
						scanForAnimators(killers)
					end
					ensureBlockButtonAsync()
				else
					pollGuest()
				end
			end)
			if not ok then
				logError("round_ready_cb", "GAME", "OnRoundReady error: %s", tostring(err))
			end
		end)
		gameConns[#gameConns + 1] = Game.OnEnd:Connect(function()
			local ok, err = pcall(function()
				stopGuest()
				guestCharacterCached = nil
				clearBlockCache()
				invalidateOwnCache()
			end)
			if not ok then
				logError("round_end_cb", "GAME", "OnEnd error: %s", tostring(err))
			end
		end)
	end
end

local function startGameWatcher()
	task.spawn(function()
		while scriptActive do
			if not boundGame then
				pcall(bindGameSignals)
			end
			task.wait(1)
		end
	end)
end

local loadConns = {}

pcall(function()
	loadConns[#loadConns + 1] = localPlayer.CharacterAdded:Connect(function()
		local ok, err = pcall(function()
			pcall(bindGameSignals)
			guestCharacterCached = nil
			stopLookAt()
			invalidateOwnCache()
			if guestActive then
				setupAnimatorWatcher()
				ensureBlockButtonAsync()
			else
				pollGuest()
			end
		end)
		if not ok then
			logError("char_added_cb", "CHAR", "CharacterAdded error: %s", tostring(err))
		end
	end)
	loadConns[#loadConns + 1] = localPlayer.CharacterRemoving:Connect(function()
		local ok, err = pcall(function()
			stopGuest()
			guestCharacterCached = nil
		end)
		if not ok then
			logError("char_remove_cb", "CHAR", "CharacterRemoving error: %s", tostring(err))
		end
	end)
end)

local function cleanupAll()
	scriptActive = false
	enabled = false
	stopGuest()
	guestCharacterCached = nil
	invalidateOwnCache()
	disconnectGameConns()

	for _, conn in ipairs(loadConns) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(loadConns)

	if shared then
		shared.__AutoBlock = nil
		shared.__AutoBlockVersion = nil
		shared.__AutoBlockCleanup = nil
	end
end

bindGameSignals()
startGameWatcher()

pollGuest()

if shared then
	shared.__AutoBlock = AutoBlock
	shared.__AutoBlockVersion = SCRIPT_VERSION
	shared.__AutoBlockCleanup = cleanupAll
end

print(string.format("[AutoBlock] v%d cargado", SCRIPT_VERSION))
print("[AutoBlock] Esperando a que el personaje sea " .. REQUIRED_CHARACTER_NAME)
print("[AutoBlock] Diagnóstico: ejecuta shared.__AutoBlock.Diagnose() para ver el estado")

return AutoBlock