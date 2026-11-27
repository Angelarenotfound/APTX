local APTX = require("core.state").APTX
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Responsive = require("ui.responsive")
local newB = Primitives.newB
local newI = Primitives.newI
local setIconColor = Primitives.setIconColor
local topInset = Responsive.topInset

function APTX:CreateHideButton()
    local success, err = pcall(function()
        if APTX.HideButton and APTX.HideButton.Parent then
            APTX.HideButton:Destroy()
        end

        local hideBtn = newB({
            Name = "HideButton",
            Size = UDim2.new(0, 44, 0, 44),
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, topInset()),
            ZIndex = 50,
            BackgroundTransparency = 1,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Visible = false,
        }, APTX.GUI)

        local inverseScale = Instance.new("UIScale")
        inverseScale.Name = "InverseScale"
        inverseScale.Parent = hideBtn

        local function updateInverseScale()
            if APTX._scale and APTX._scale ~= 0 then
                inverseScale.Scale = 1 / APTX._scale
            end
            hideBtn.Position = UDim2.new(0.5, 0, 0, topInset())
        end

        table.insert(APTX._connections, APTX.GUI:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateInverseScale))
        updateInverseScale()

        local hideIcon = newI("chevron-down", 26, hideBtn)
        hideIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        hideIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        setIconColor(hideIcon, Color3.fromRGB(210, 210, 216))

        hideBtn.MouseEnter:Connect(function()
            setIconColor(hideIcon, Theme.BrandHi)
        end)
        hideBtn.MouseLeave:Connect(function()
            setIconColor(hideIcon, Color3.fromRGB(210, 210, 216))
        end)
        hideBtn.MouseButton1Click:Connect(function()
            APTX:Show()
        end)

        APTX.HideButton = hideBtn
    end)

    if not success then
        errLog("CreateHideButton", err)
    end
end

return {}
