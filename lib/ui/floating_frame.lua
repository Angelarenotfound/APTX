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
local makeDraggable = Primitives.makeDraggable
local TI_MED = Constants.TI_MED

function APTX:FloatingFrame(title, width, height, opts)
    opts = opts or {}

    local ok, ffRef = pcall(function()
        local player = Players.LocalPlayer
        if not player then
            Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
            player = Players.LocalPlayer
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "FFrame_" .. tostring(#APTX._floatingFrames + 1)
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.DisplayOrder = 200 + #APTX._floatingFrames
        gui.Parent = player:WaitForChild("PlayerGui")

        local w = width or 420
        local h = height or 300
        local headerH = 32
        local x = opts.x or (80 + (#APTX._floatingFrames * 30))
        local y = opts.y or (80 + (#APTX._floatingFrames * 30))

        local frame = newF({
            Name = "FloatingFrame",
            Size = UDim2.new(0, w, 0, h),
            Position = UDim2.new(0, x, 0, y),
            BackgroundColor3 = Theme.FloatingBg,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            ZIndex = 10,
        }, gui)
        newC(frame, 10)
        newS(frame, Theme.FloatingBorder, 1)

        local shadow = newF({
            Size = UDim2.new(1, 12, 1, 12),
            Position = UDim2.new(0, -6, 0, -6),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.86,
            BorderSizePixel = 0,
            ZIndex = 1,
        }, gui)
        newC(shadow, 12)

        local header = newF({
            Name = "FFHeader",
            Size = UDim2.new(1, 0, 0, headerH),
            BackgroundColor3 = Color3.fromRGB(14, 14, 18),
            BorderSizePixel = 0,
            ZIndex = 12,
        }, frame)

        local titleLbl = newL({
            Size = UDim2.new(1, -80, 1, 0),
            Position = UDim2.new(0, 10, 0, 0),
            BackgroundTransparency = 1,
            Text = title,
            TextColor3 = Theme.TextPrimary,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 13,
        }, header)

        local btnFrame = newF({
            Size = UDim2.new(0, 72, 1, 0),
            Position = UDim2.new(1, -76, 0, 0),
            BackgroundTransparency = 1,
            ZIndex = 13,
        }, header)

        local btnLayout = Instance.new("UIListLayout")
        btnLayout.FillDirection = Enum.FillDirection.Horizontal
        btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
        btnLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        btnLayout.Padding = UDim.new(0, 4)
        btnLayout.Parent = btnFrame

        local pinBtn = newB({
            Size = UDim2.new(0, 22, 0, 22),
            BackgroundTransparency = 1,
            Text = "P",
            TextColor3 = Theme.TextSecondary,
            TextSize = 12,
            Font = Enum.Font.GothamBold,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 14,
        }, btnFrame)

        local closeBtn = newB({
            Size = UDim2.new(0, 22, 0, 22),
            BackgroundTransparency = 1,
            Text = "✕",
            TextColor3 = Theme.TextSecondary,
            TextSize = 14,
            Font = Enum.Font.Gotham,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 14,
        }, btnFrame)

        local content = newF({
            Name = "FFContent",
            Size = UDim2.new(1, -4, 1, -(headerH + 4)),
            Position = UDim2.new(0, 2, 0, headerH + 2),
            BackgroundTransparency = 1,
            ZIndex = 12,
        }, frame)

        local ff = {
            _gui = gui,
            _frame = frame,
            _content = content,
            _cons = {},
            _alive = true,
            _pinned = false,
            _visible = true,
        }

        local cleaned = false
        local function cleanup()
            if cleaned then
                return
            end
            cleaned = true
            for _, c in ipairs(ff._cons) do
                pcall(function() c:Disconnect() end)
            end
            ff._cons = {}
            for i = #APTX._floatingFrames, 1, -1 do
                if APTX._floatingFrames[i] == ff then
                    table.remove(APTX._floatingFrames, i)
                    break
                end
            end
        end

        function ff:Destroy()
            self._alive = false
            cleanup()
            if gui and gui.Parent then
                gui:Destroy()
            end
        end

        function ff:SetTitle(t)
            titleLbl.Text = t or title
        end

        function ff:Show()
            frame.Visible = true
            shadow.Visible = true
            self._visible = true
        end

        function ff:Hide()
            frame.Visible = false
            shadow.Visible = false
            self._visible = false
        end

        function ff:BringToFront()
            gui.DisplayOrder = 300 + #APTX._floatingFrames
        end

        table.insert(ff._cons, frame:GetPropertyChangedSignal("Position"):Connect(function()
            shadow.Position = UDim2.new(0, frame.Position.X.Offset - 6, 0, frame.Position.Y.Offset - 6)
        end))

        local dragConns = makeDraggable(header, frame)
        for _, c in ipairs(dragConns) do
            table.insert(ff._cons, c)
        end

        table.insert(ff._cons, frame.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                ff:BringToFront()
            end
        end))

        pinBtn.MouseButton1Click:Connect(function()
            ff._pinned = not ff._pinned
            pinBtn.TextColor3 = ff._pinned and Theme.AccentTint or Theme.TextSecondary
            if ff._pinned then
                gui.DisplayOrder = 950
            else
                ff:BringToFront()
            end
        end)

        closeBtn.MouseButton1Click:Connect(function()
            if not ff._alive then
                return
            end
            ff._alive = false
            tw(frame, {Size = UDim2.new(0, w, 0, 0), BackgroundTransparency = 1}, TI_MED)
            tw(shadow, {BackgroundTransparency = 1}, TI_MED)
            task.delay(0.25, function()
                cleanup()
                if gui and gui.Parent then
                    gui:Destroy()
                end
            end)
        end)

        local logList = Instance.new("ScrollingFrame")
        logList.Name = "FFLogList"
        logList.Size = UDim2.new(1, -4, 1, -30)
        logList.BackgroundTransparency = 1
        logList.BorderSizePixel = 0
        logList.ScrollBarThickness = 2
        logList.ScrollBarImageColor3 = Theme.BorderHover
        logList.AutomaticCanvasSize = Enum.AutomaticSize.Y
        logList.Parent = content

        local logLayout = Instance.new("UIListLayout")
        logLayout.SortOrder = Enum.SortOrder.LayoutOrder
        logLayout.Padding = UDim.new(0, 1)
        logLayout.Parent = logList

        local bottomBar = newF({
            Size = UDim2.new(1, -4, 0, 26),
            Position = UDim2.new(0, 2, 1, -28),
            BackgroundTransparency = 1,
            ZIndex = 13,
        }, content)

        local statusLabel = newL({
            Size = UDim2.new(0, 120, 1, 0),
            BackgroundTransparency = 1,
            Text = "",
            TextColor3 = Theme.TextDisabled,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 14,
        }, bottomBar)

        local autoScroll = true
        local autoScrollBtn = newB({
            Size = UDim2.new(0, 50, 1, 0),
            Position = UDim2.new(1, -104, 0, 0),
            BackgroundTransparency = 1,
            Text = "AUTO",
            TextColor3 = Theme.AccentTint,
            TextSize = 9,
            Font = Enum.Font.GothamBold,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 14,
        }, bottomBar)

        local clearBtn = newB({
            Size = UDim2.new(0, 50, 1, 0),
            Position = UDim2.new(1, -52, 0, 0),
            BackgroundTransparency = 1,
            Text = "CLEAR",
            TextColor3 = Theme.TextSecondary,
            TextSize = 9,
            Font = Enum.Font.GothamBold,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            ZIndex = 14,
        }, bottomBar)

        autoScrollBtn.MouseButton1Click:Connect(function()
            autoScroll = not autoScroll
            autoScrollBtn.TextColor3 = autoScroll and Theme.AccentTint or Theme.TextDisabled
        end)

        clearBtn.MouseButton1Click:Connect(function()
            for _, child in ipairs(logList:GetChildren()) do
                if child:IsA("Frame") then
                    child:Destroy()
                end
            end
        end)

        function ff:AddLog(text, color, icon)
            if not self._alive then
                return
            end

            local line = newF({
                Size = UDim2.new(1, -4, 0, 18),
                BackgroundTransparency = 1,
                ZIndex = 13,
            }, logList)

            if icon then
                newL({
                    Size = UDim2.new(0, 16, 1, 0),
                    Position = UDim2.new(0, 2, 0, 0),
                    BackgroundTransparency = 1,
                    Text = icon,
                    TextColor3 = color or Theme.TextSecondary,
                    TextSize = 10,
                    Font = Enum.Font.Gotham,
                    ZIndex = 14,
                }, line)
            end

            newL({
                Size = UDim2.new(1, icon and -22 or -6, 1, 0),
                Position = UDim2.new(0, icon and 20 or 4, 0, 0),
                BackgroundTransparency = 1,
                Text = tostring(text),
                TextColor3 = color or Theme.LogDefault,
                TextSize = 11,
                Font = Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 14,
            }, line)

            local count = 0
            for _, child in ipairs(logList:GetChildren()) do
                if child:IsA("Frame") then
                    count = count + 1
                end
            end
            if count > 500 then
                for _, child in ipairs(logList:GetChildren()) do
                    if child:IsA("Frame") then
                        child:Destroy()
                        break
                    end
                end
            end

            if autoScroll then
                task.delay(0.02, function()
                    if logList and logList.Parent then
                        logList.CanvasPosition = Vector2.new(0, math.huge)
                    end
                end)
            end
        end

        function ff:SetStatus(text, color)
            statusLabel.Text = text or ""
            statusLabel.TextColor3 = color or Theme.TextDisabled
        end

        function ff:Clear()
            for _, child in ipairs(logList:GetChildren()) do
                if child:IsA("Frame") then
                    child:Destroy()
                end
            end
        end

        table.insert(APTX._floatingFrames, ff)
        return ff
    end)

    if not ok then
        errLog("FloatingFrame", ffRef)
        return nil
    end

    return ffRef
end

return {}
