local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Search = require("ui.search")
local tw = Primitives.tw
local newF = Primitives.newF
local newC = Primitives.newC
local newS = Primitives.newS
local newB = Primitives.newB
local newI = Primitives.newI
local newL = Primitives.newL
local setIconColor = Primitives.setIconColor
local openSearch = Search.openSearch
local closeSearch = Search.closeSearch
local runSearch = Search.runSearch
local TOP_BAR_H = Constants.TOP_BAR_H
local PAD_SM = Constants.PAD_SM
local CORNER_R = Constants.CORNER_R
local BTN_H = Constants.BTN_H
local TI_HOVER = Constants.TI_HOVER

function APTX:CreateTopBar()
    local success, err = pcall(function()
        local topBar = newF({
            Name = "TopBar",
            Size = UDim2.new(1, 0, 0, TOP_BAR_H),
            BackgroundColor3 = Theme.TopBar,
            BorderSizePixel = 0,
            ZIndex = 12,
        }, APTX.MainFrame)
        newC(topBar, CORNER_R)

        newF({
            Size = UDim2.new(1, 0, 0, PAD_SM),
            Position = UDim2.new(0, 0, 1, -PAD_SM),
            BackgroundColor3 = Theme.TopBar,
            BorderSizePixel = 0,
        }, topBar)
        newS(topBar, Theme.Border, 1)

        local titleContainer = newF({
            Size = UDim2.new(0, 240, 1, 0),
            Position = UDim2.new(0, PAD_SM, 0, 0),
            BackgroundTransparency = 1,
        }, topBar)

        newL({
            Size = UDim2.new(1, 0, 0, 20),
            Position = UDim2.new(0, 0, 0, 4),
            BackgroundTransparency = 1,
            Text = APTX.Title,
            TextColor3 = Theme.BrandHi,
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, titleContainer)

        newL({
            Size = UDim2.new(1, 0, 0, 14),
            Position = UDim2.new(0, 0, 0, 24),
            BackgroundTransparency = 1,
            Text = "// APTX UI",
            TextColor3 = Theme.BrandLo,
            Font = Enum.Font.Code,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, titleContainer)

        local btnFrame = newF({
            Name = "WindowControls",
            Size = UDim2.new(0, 96, 0, BTN_H),
            Position = UDim2.new(1, -108, 0.5, -BTN_H / 2),
            BackgroundTransparency = 1,
        }, topBar)

        local bl = Instance.new("UIListLayout")
        bl.FillDirection = Enum.FillDirection.Horizontal
        bl.HorizontalAlignment = Enum.HorizontalAlignment.Right
        bl.VerticalAlignment = Enum.VerticalAlignment.Center
        bl.Padding = UDim.new(0, 4)
        bl.Parent = btnFrame

        local CTRL_BG = Color3.fromRGB(28, 28, 33)
        local CTRL_REST = Color3.fromRGB(124, 124, 134)

        local searchBtn = newB({
            Size = UDim2.new(0, BTN_H, 0, BTN_H),
            BackgroundColor3 = CTRL_BG,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = 1,
        }, btnFrame)
        newC(searchBtn, 14)

        local sHolder = newF({
            Size = UDim2.new(0, 14, 0, 14),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            BackgroundTransparency = 1,
        }, searchBtn)

        local sCircle = newF({
            Size = UDim2.new(0, 9, 0, 9),
            Position = UDim2.new(0, 1, 0, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, sHolder)
        newC(sCircle, 5)
        local sStroke = newS(sCircle, CTRL_REST, 1.5)

        local sHandle = newF({
            Size = UDim2.new(0, 5, 0, 1.5),
            Position = UDim2.new(0, 9, 0, 10),
            Rotation = 45,
            BackgroundColor3 = CTRL_REST,
            BorderSizePixel = 0,
        }, sHolder)

        searchBtn.MouseEnter:Connect(function()
            tw(searchBtn, {BackgroundColor3 = Theme.AccentTint}, TI_HOVER)
            sStroke.Color = Color3.new(1, 1, 1)
            sHandle.BackgroundColor3 = Color3.new(1, 1, 1)
        end)
        searchBtn.MouseLeave:Connect(function()
            tw(searchBtn, {BackgroundColor3 = CTRL_BG}, TI_HOVER)
            sStroke.Color = CTRL_REST
            sHandle.BackgroundColor3 = CTRL_REST
        end)

        local maxBtn = newB({
            Size = UDim2.new(0, BTN_H, 0, BTN_H),
            BackgroundColor3 = CTRL_BG,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = 2,
        }, btnFrame)
        newC(maxBtn, 14)

        local maxIcon = newI("maximize", 14, maxBtn)
        maxIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        maxIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        setIconColor(maxIcon, CTRL_REST)

        local isMaximized = false
        local origSize = APTX.MainFrame.Size
        local origPos = APTX.MainFrame.Position

        maxBtn.MouseEnter:Connect(function()
            tw(maxBtn, {BackgroundColor3 = Theme.Success}, TI_HOVER)
            setIconColor(maxIcon, Color3.new(1, 1, 1))
        end)
        maxBtn.MouseLeave:Connect(function()
            tw(maxBtn, {BackgroundColor3 = CTRL_BG}, TI_HOVER)
            setIconColor(maxIcon, CTRL_REST)
        end)

        maxBtn.MouseButton1Click:Connect(function()
            isMaximized = not isMaximized
            if isMaximized then
                origSize = APTX.MainFrame.Size
                origPos = APTX.MainFrame.Position
                APTX.MainFrame.Size = UDim2.new(0.9, 0, 0.9, 0)
                APTX.MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
                APTX.MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
            else
                APTX.MainFrame.Size = origSize
                APTX.MainFrame.Position = origPos
                APTX.MainFrame.AnchorPoint = Vector2.new(0, 0)
            end
        end)

        local closeBtn = newB({
            Size = UDim2.new(0, BTN_H, 0, BTN_H),
            BackgroundColor3 = CTRL_BG,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = 3,
        }, btnFrame)
        newC(closeBtn, 14)

        local closeIcon = newI("x", 14, closeBtn)
        closeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        closeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        setIconColor(closeIcon, CTRL_REST)

        closeBtn.MouseEnter:Connect(function()
            tw(closeBtn, {BackgroundColor3 = Theme.Error}, TI_HOVER)
            setIconColor(closeIcon, Color3.new(1, 1, 1))
        end)
        closeBtn.MouseLeave:Connect(function()
            tw(closeBtn, {BackgroundColor3 = CTRL_BG}, TI_HOVER)
            setIconColor(closeIcon, CTRL_REST)
        end)

        closeBtn.MouseButton1Click:Connect(function()
            APTX:Hide()
        end)

        searchBtn.MouseButton1Click:Connect(function()
            if APTX._search and APTX._search.open then
                closeSearch()
            else
                openSearch()
            end
        end)

        local searchBox = Instance.new("TextBox")
        searchBox.Name = "SearchBox"
        searchBox.Size = UDim2.new(1, -120, 0, 28)
        searchBox.Position = UDim2.new(0, PAD_SM, 0, 8)
        searchBox.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
        searchBox.BorderSizePixel = 0
        searchBox.PlaceholderText = "Search components..."
        searchBox.PlaceholderColor3 = Theme.TextDisabled
        searchBox.Text = ""
        searchBox.TextColor3 = Theme.TextPrimary
        searchBox.Font = Enum.Font.Gotham
        searchBox.TextSize = 12
        searchBox.TextXAlignment = Enum.TextXAlignment.Left
        searchBox.ClearTextOnFocus = false
        searchBox.Visible = false
        searchBox.ZIndex = 14
        searchBox.Parent = topBar
        newC(searchBox, 6)
        newS(searchBox, Theme.Border, 1)

        local boxPad = Instance.new("UIPadding")
        boxPad.PaddingLeft = UDim.new(0, 8)
        boxPad.Parent = searchBox

        local resultsFrame = newF({
            Name = "SearchResults",
            Size = UDim2.new(1, -8, 0, 0),
            Position = UDim2.new(0, 4, 0, TOP_BAR_H + 2),
            BackgroundColor3 = Theme.Surface,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = false,
            ZIndex = 40,
        }, APTX.MainFrame)
        newC(resultsFrame, 10)
        newS(resultsFrame, Theme.Border, 1)

        local resultsScroll = Instance.new("ScrollingFrame")
        resultsScroll.Size = UDim2.new(1, 0, 1, 0)
        resultsScroll.BackgroundTransparency = 1
        resultsScroll.BorderSizePixel = 0
        resultsScroll.ScrollBarThickness = 3
        resultsScroll.ScrollBarImageColor3 = Theme.BorderHover
        resultsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        resultsScroll.ZIndex = 41
        resultsScroll.Parent = resultsFrame

        local resultsLayout = Instance.new("UIListLayout")
        resultsLayout.SortOrder = Enum.SortOrder.LayoutOrder
        resultsLayout.Padding = UDim.new(0, 2)
        resultsLayout.Parent = resultsScroll

        local resultsPad = Instance.new("UIPadding")
        resultsPad.PaddingTop = UDim.new(0, 4)
        resultsPad.PaddingBottom = UDim.new(0, 4)
        resultsPad.PaddingLeft = UDim.new(0, 4)
        resultsPad.PaddingRight = UDim.new(0, 4)
        resultsPad.Parent = resultsScroll

        APTX._search = {
            open = false,
            box = searchBox,
            frame = resultsFrame,
            scroll = resultsScroll,
            titleContainer = titleContainer,
        }

        searchBox:GetPropertyChangedSignal("Text"):Connect(function()
            pcall(runSearch, searchBox.Text)
        end)

        APTX.TopBar = topBar
    end)

    if not success then
        errLog("CreateTopBar", err)
    end
end

return {}
