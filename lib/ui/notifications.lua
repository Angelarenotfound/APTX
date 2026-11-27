local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Services = require("core.services")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Utils = require("core.utils")
local Players = Services.Players
local tw = Primitives.tw
local newF = Primitives.newF
local newC = Primitives.newC
local newS = Primitives.newS
local newL = Primitives.newL
local newB = Primitives.newB
local safeCall = Utils.safeCall
local CORNER_R = Constants.CORNER_R
local TI_MED = Constants.TI_MED
local TI_BOUNCE = Constants.TI_BOUNCE
-- Notifications
local notifCounter = 0

local function removeFromNotifStack(n)
    for i = #APTX._notifStack, 1, -1 do
        if APTX._notifStack[i] == n then
            table.remove(APTX._notifStack, i)
            break
        end
    end
end

local function repositionStack()
    pcall(function()
        local offset = 12
        for i = #APTX._notifStack, 1, -1 do
            local n = APTX._notifStack[i]
            if n and n._alive and n._card and n._card.Parent then
                tw(n._card, {
                    Position = UDim2.new(1, -(n._w + 12), 1, -(offset + n._h)),
                }, TI_BOUNCE)
                offset = offset + n._h + 8
            end
        end
    end)
end

function APTX:Notify(params)
    local ok, notif = pcall(function()
        if type(params) == "string" then
            params = {title = "Notice", content = params}
        end

        assert(type(params) == "table", "params must be table")

        local title = params.title or "Notice"
        local content = params.content or ""
        local duration = params.duration or 4
        local notifType = params.type or "neutral"
        local buttons = params.buttons

        local accentMap = {
            info = Theme.AccentTint,
            success = Theme.Success,
            error = Theme.Error,
            warning = Theme.Warning,
            neutral = Theme.Accent,
        }
        local accent = accentMap[notifType] or Theme.Accent

        local hasBtns = type(buttons) == "table" and #buttons > 0
        local w = 300
        local h = hasBtns and 112 or 86

        local player = Players.LocalPlayer
        if not player then
            Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
            player = Players.LocalPlayer
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "APTXNotifGui"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 900
        gui.Parent = player:WaitForChild("PlayerGui")

        notifCounter = notifCounter + 1

        local card = newF({
            Name = "NotifCard_" .. notifCounter,
            Size = UDim2.new(0, w, 0, h),
            Position = UDim2.new(1, w + 20, 1, -100),
            BackgroundColor3 = Color3.fromRGB(12, 12, 15),
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, gui)
        newC(card, CORNER_R)
        newS(card, Theme.Border, 1)

        newF({
            Size = UDim2.new(0, 3, 1, 0),
            BackgroundColor3 = accent,
            BorderSizePixel = 0,
        }, card)

        newL({
            Size = UDim2.new(1, -34, 0, 18),
            Position = UDim2.new(0, 12, 0, 8),
            BackgroundTransparency = 1,
            Text = title,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, card)

        newL({
            Size = UDim2.new(1, -34, 0, hasBtns and 42 or 48),
            Position = UDim2.new(0, 12, 0, 28),
            BackgroundTransparency = 1,
            Text = content,
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
        }, card)

        local closeBtn = newB({
            Size = UDim2.new(0, 20, 0, 20),
            Position = UDim2.new(1, -26, 0, 6),
            BackgroundTransparency = 1,
            Text = "✕",
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            BorderSizePixel = 0,
            AutoButtonColor = false,
        }, card)

        local entry = {
            _card = card,
            _gui = gui,
            _w = w,
            _h = h,
            _alive = true,
            _thread = nil,
        }

        local function close()
            if not entry._alive then
                return
            end
            entry._alive = false
            if entry._thread then
                pcall(task.cancel, entry._thread)
                entry._thread = nil
            end
            removeFromNotifStack(entry)
            repositionStack()
            tw(card, {
                Position = UDim2.new(1, w + 40, 1, card.Position.Y.Offset),
                BackgroundTransparency = 1,
            }, TI_MED)
            task.delay(0.25, function()
                if card and card.Parent then
                    card:Destroy()
                end
            end)
        end

        entry.Close = close

        closeBtn.MouseButton1Click:Connect(close)

        if hasBtns then
            local bf = newF({
                Size = UDim2.new(1, -24, 0, 24),
                Position = UDim2.new(0, 12, 1, -32),
                BackgroundTransparency = 1,
            }, card)

            local bl = Instance.new("UIListLayout")
            bl.FillDirection = Enum.FillDirection.Horizontal
            bl.HorizontalAlignment = Enum.HorizontalAlignment.Right
            bl.VerticalAlignment = Enum.VerticalAlignment.Center
            bl.Padding = UDim.new(0, 6)
            bl.Parent = bf

            for i = 1, math.min(#buttons, 3) do
                local b = buttons[i]
                local btn = newB({
                    Size = UDim2.new(0, 82, 0, 22),
                    BackgroundColor3 = b.color or Color3.fromRGB(45, 45, 52),
                    Text = b.label or ("Button " .. i),
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    TextColor3 = Color3.new(1, 1, 1),
                    BorderSizePixel = 0,
                    AutoButtonColor = false,
                }, bf)
                newC(btn, 6)

                btn.MouseButton1Click:Connect(function()
                    safeCall(b.callback)
                    if b.close ~= false then
                        close()
                    end
                end)
            end
        end

        if duration > 0 then
            local fill = newF({
                Size = UDim2.new(1, 0, 0, 2),
                Position = UDim2.new(0, 0, 1, -2),
                BackgroundColor3 = accent,
                BorderSizePixel = 0,
            }, card)
            tw(fill, {Size = UDim2.new(0, 0, 0, 2)}, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out))
            entry._thread = task.delay(duration, close)
        end

        table.insert(APTX._notifStack, entry)
        repositionStack()
        return entry
    end)

    if not ok then
        errLog("Notify", notif)
        return nil
    end

    return notif
end

return {}
