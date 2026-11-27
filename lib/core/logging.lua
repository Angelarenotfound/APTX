local APTX = require("core.state").APTX

local function log(...)
    if APTX.DevMode then
        print("[APTX]", ...)
    end
end

local function errLog(ctx, err)
    local msg = "[APTX][ERROR][" .. tostring(ctx) .. "] " .. tostring(err)
    warn(msg)
    print(msg)
    table.insert(APTX._errors, {ctx = ctx, err = tostring(err), time = os.clock()})
end

function APTX:GetErrors()
    return APTX._errors
end

return {
    log = log,
    errLog = errLog,
}
