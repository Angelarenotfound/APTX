local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return
    end
    local args = table.pack(...)
    task.spawn(function()
        local ok, err = pcall(fn, table.unpack(args, 1, args.n))
        if not ok then
            errLog("callback", err)
        end
    end)
end

local function parseOpts(callback)
    if type(callback) == "table" then
        return callback.callback, callback
    end
    return callback, {}
end

local function disconnectAllFor(comp)
    if not comp then
        return
    end
    if comp._connections then
        for _, c in ipairs(comp._connections) do
            pcall(function() c:Disconnect() end)
        end
        comp._connections = {}
    end
    if comp._tooltipCons then
        for _, c in ipairs(comp._tooltipCons) do
            pcall(function() c:Disconnect() end)
        end
        comp._tooltipCons = nil
    end
end

local function uniqueKey(text)
    local key = text
    local n = 2
    while APTX._usedKeys[key] do
        key = text .. " (" .. n .. ")"
        n = n + 1
    end
    APTX._usedKeys[key] = true
    return key
end

return {
    clamp = clamp,
    safeCall = safeCall,
    parseOpts = parseOpts,
    disconnectAllFor = disconnectAllFor,
    uniqueKey = uniqueKey,
}
