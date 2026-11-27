local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Constants = require("core.constants")
local Utils = require("core.utils")
local Primitives = require("ui.primitives")
local Responsive = require("ui.responsive")
local Search = require("ui.search")
local disconnectAllFor = Utils.disconnectAllFor
local tw = Primitives.tw
local topInset = Responsive.topInset
local closeSearch = Search.closeSearch
local TI_BOUNCE = Constants.TI_BOUNCE

function APTX:Recording(state)
    APTX._recording = state == true
    pcall(function()
        local btn = APTX.HideButton
        if not btn then
            return
        end
        local t = APTX._recording and 1 or 0
        for _, d in ipairs(btn:GetDescendants()) do
            if d:IsA("ImageLabel") then
                d.ImageTransparency = t
            elseif d:IsA("TextLabel") then
                d.TextTransparency = t
            end
        end
    end)
    return APTX
end

function APTX:SetVisible(state)
    if not APTX.MainFrame then
        return
    end

    state = state == true
    if state == APTX.IsVisible then
        return
    end

    APTX.IsVisible = state

    if state then
        if APTX._search and APTX._search.open then
            closeSearch()
        end
        if APTX.HideButton then
            APTX.HideButton.Visible = false
        end
        local restorePos = APTX._lastVisiblePos or UDim2.new(0.5, -(APTX.MainFrame.Size.X.Offset / 2), 0.5, -(APTX.MainFrame.Size.Y.Offset / 2))
        tw(APTX.MainFrame, {Position = restorePos}, TI_BOUNCE)
    else
        if APTX._search and APTX._search.open then
            closeSearch()
        end
        APTX._lastVisiblePos = APTX.MainFrame.Position
        tw(APTX.MainFrame, {
            Position = UDim2.new(0.5, -(APTX.MainFrame.Size.X.Offset / 2), 1.5, 0),
        }, TI_BOUNCE)

        task.delay(TI_BOUNCE.Time, function()
            if not APTX.IsVisible then
                if not APTX.HideButton or not APTX.HideButton.Parent then
                    APTX:CreateHideButton()
                end
                if APTX.HideButton then
                    APTX.HideButton.Position = UDim2.new(0.5, 0, 0, topInset())
                    APTX.HideButton.Visible = true
                end
            end
        end)
    end
end

function APTX:Show()
    APTX:SetVisible(true)
end

function APTX:Hide()
    APTX:SetVisible(false)
end

function APTX:Close()
    APTX:SetVisible(false)
end

function APTX:ToggleVisibility()
    APTX:SetVisible(not APTX.IsVisible)
end

function APTX:Destroy()
    local success, err = pcall(function()
        for _, group in pairs(APTX._containers) do
            if group._compRef then
                disconnectAllFor(group._compRef)
            end
        end
        APTX._containers = {}

        for _, section in ipairs(APTX.Sections) do
            if section._compRef then
                disconnectAllFor(section._compRef)
            end
        end

        disconnectAllFor({_connections = APTX._connections})
        APTX._connections = {}

        for _, ff in ipairs(APTX._floatingFrames) do
            pcall(function()
                ff:Destroy()
            end)
        end
        APTX._floatingFrames = {}

        for i = #APTX._notifStack, 1, -1 do
            local n = APTX._notifStack[i]
            if n and n._gui and n._gui.Parent then
                n._gui:Destroy()
            end
        end
        APTX._notifStack = {}

        APTX.Sections = {}
        APTX.CurrentSection = nil
        APTX._searchRegistry = {}
        APTX._search = nil
        APTX._usedKeys = {}

        if APTX.GUI then
            APTX.GUI:Destroy()
            APTX.GUI = nil
        end
    end)

    if not success then
        errLog("Destroy", err)
    end
end

return {}
