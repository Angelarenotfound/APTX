local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Services = require("core.services")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Responsive = require("ui.responsive")
local Search = require("ui.search")
local Players = Services.Players
local UserInputService = Services.UserInputService
local disconnectAllFor = Primitives.disconnectAllFor
local makeDraggable = Primitives.makeDraggable
local newF = Primitives.newF
local newC = Primitives.newC
local newS = Primitives.newS
local initResponsive = Responsive.initResponsive
local closeSearch = Search.closeSearch
local TOP_BAR_H = Constants.TOP_BAR_H

function APTX:CreateGUI()
    local success, err = pcall(function()
        disconnectAllFor({_connections = APTX._connections})
        APTX._connections = {}

        local player = Players.LocalPlayer
        if not player then
            Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
            player = Players.LocalPlayer
        end

        local playerGui = player:WaitForChild("PlayerGui")
        if playerGui:FindFirstChild("APTXGui") then
            playerGui.APTXGui:Destroy()
        end

        APTX.GUI = Instance.new("ScreenGui")
        APTX.GUI.Name = "APTXGui"
        APTX.GUI.IgnoreGuiInset = true
        APTX.GUI.ResetOnSpawn = false
        APTX.GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        APTX.GUI.Parent = playerGui

        initResponsive()

        local isMobile = APTX.GUI.AbsoluteSize.X < 768
        local mfW = isMobile and math.min(580, APTX.GUI.AbsoluteSize.X - 16) or 580
        local mfH = isMobile and math.min(400, APTX.GUI.AbsoluteSize.Y - 16) or 400

        APTX.MainFrame = newF({
            Name = "MainFrame",
            Size = UDim2.new(0, mfW, 0, mfH),
            Position = UDim2.new(0.5, -mfW / 2, 0.5, -mfH / 2),
            BackgroundColor3 = Theme.Background,
            BorderSizePixel = 0,
        }, APTX.GUI)
        newC(APTX.MainFrame, 12)
        newS(APTX.MainFrame, Theme.Border, 1)

        local glow = newF({
            Name = "AmbientGlow",
            Size = UDim2.new(1, 0, 0, 220),
            BackgroundColor3 = Theme.Glow,
            BorderSizePixel = 0,
        }, APTX.MainFrame)

        local glowGrad = Instance.new("UIGradient")
        glowGrad.Rotation = 90
        glowGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.90),
            NumberSequenceKeypoint.new(0.55, 0.985),
            NumberSequenceKeypoint.new(1, 1),
        })
        glowGrad.Parent = glow

        APTX:CreateTopBar()

        local container = newF({
            Name = "Container",
            Size = UDim2.new(1, 0, 1, -TOP_BAR_H),
            Position = UDim2.new(0, 0, 0, TOP_BAR_H),
            BackgroundTransparency = 1,
        }, APTX.MainFrame)

        APTX:CreateSidebar(container)
        APTX:CreateContentArea(container)

        if APTX.Draggable then
            local dragConns = makeDraggable(APTX.TopBar, APTX.MainFrame)
            for _, conn in ipairs(dragConns) do
                table.insert(APTX._connections, conn)
            end
        end

        table.insert(APTX._connections, UserInputService.InputBegan:Connect(function(input, processed)
            if not processed and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
                if APTX._search and APTX._search.open then
                    closeSearch()
                end
            end
        end))
    end)

    if not success then
        errLog("CreateGUI", err)
    end
end

return {}
