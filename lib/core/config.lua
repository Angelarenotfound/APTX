local APTX = require("core.state").APTX
local Resources = require("core.resources")
local Logging = require("core.logging")

local ConfigMod = Resources.ConfigMod
local errLog = Logging.errLog
-- Config
local _fsOk = (
    type(writefile) == "function" and type(readfile) == "function"
    and type(isfolder) == "function" and type(isfile) == "function"
    and type(makefolder) == "function"
)

local function useRemote()
    return ConfigMod ~= nil and _fsOk
end

local function cfgPath(key)
    if type(key) == "table" then
        return key
    end
    return {key}
end

local function cfgDeepGet(t, ks)
    for _, k in ipairs(ks) do
        if type(t) ~= "table" or t[k] == nil then
            return nil
        end
        t = t[k]
    end
    return t
end

local function cfgDeepSet(t, ks, v)
    for i = 1, #ks - 1 do
        local k = ks[i]
        if type(t[k]) ~= "table" then
            t[k] = {}
        end
        t = t[k]
    end
    t[ks[#ks]] = v
end

local function cfgDeepRemove(t, ks)
    for i = 1, #ks - 1 do
        local k = ks[i]
        if type(t[k]) ~= "table" then
            return
        end
        t = t[k]
    end
    t[ks[#ks]] = nil
end

local _mem = {}
local _cfgInited = false
local APTXConfig = {}

function APTXConfig.Init(opts)
    opts = opts or {}
    if useRemote() then
        local ok, err = pcall(ConfigMod.Init, opts)
        if not ok then
            errLog("Config.Init", err)
        end
    end
    _cfgInited = true
end

function APTXConfig.get(key)
    if useRemote() then
        return ConfigMod.get(key)
    end
    return cfgDeepGet(_mem, cfgPath(key))
end

function APTXConfig.set(key, value)
    if useRemote() then
        if not _cfgInited then
            APTXConfig.Init({folder = "APTX", file = "config.json"})
        end
        ConfigMod.set(key, value)
        return
    end
    cfgDeepSet(_mem, cfgPath(key), value)
end

function APTXConfig.has(key)
    return APTXConfig.get(key) ~= nil
end

function APTXConfig.getOrDefault(key, default)
    local v = APTXConfig.get(key)
    return v ~= nil and v or default
end

function APTXConfig.remove(key)
    if useRemote() then
        return ConfigMod.remove(key)
    end
    cfgDeepRemove(_mem, cfgPath(key))
end

function APTXConfig.reset()
    if useRemote() then
        return ConfigMod.reset()
    end
    _mem = {}
end

function APTXConfig.flush()
    if useRemote() then
        return ConfigMod.flush()
    end
end

function APTXConfig.toggle(key)
    if useRemote() then
        return ConfigMod.toggle(key)
    end
    local v = APTXConfig.get(key)
    APTXConfig.set(key, not (type(v) == "boolean" and v or false))
end

function APTXConfig.add(key, n)
    if useRemote() then
        return ConfigMod.add(key, n)
    end
    local v = APTXConfig.get(key)
    APTXConfig.set(key, (type(v) == "number" and v or 0) + (n or 1))
end

function APTXConfig.isRemote()
    return useRemote()
end

local function bindConfig(comp, kind, configKey)
    if not configKey or configKey == "" then
        return
    end
    local saved = APTXConfig.get(configKey)
    if saved == nil then
        return
    end

    if kind == "toggle" and comp.Edit then
        comp:Edit({value = saved})
    elseif kind == "slider" and comp.SetValue then
        comp:SetValue(saved)
    elseif kind == "input" and comp.SetValue then
        comp:SetValue(saved)
    elseif kind == "menu" and comp.SetValue then
        comp:SetValue(saved, true)
    end
end

return {
    APTXConfig = APTXConfig,
    bindConfig = bindConfig,
}
