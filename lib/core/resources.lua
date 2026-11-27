local Icons = (function()
    local ok, mod = pcall(function()
        return loadstring(game:HttpGet("https://cdn.xerion.cloud/files/APTX/modules/icons.lua"))()
    end)
    return (ok and type(mod) == "table") and mod or {}
end)()

local ConfigMod = nil
do
    local ok, mod = pcall(function()
        return loadstring(game:HttpGet("https://cdn.xerion.cloud/files/APTX/modules/config.lua"))()
    end)
    if ok and type(mod) == "table" and type(mod.Init) == "function" then
        ConfigMod = mod
    end
end

return {
    Icons = Icons,
    ConfigMod = ConfigMod,
}
