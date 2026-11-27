local APTX = require("core.state").APTX
local CompRegistry = require("core.state").CompRegistry
local Logging = require("core.logging")

local errLog = Logging.errLog
local Theme = require("core.theme")
local Resources = require("core.resources")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")
local Utils = require("core.utils")
local Base = require("components.base")
local Icons = Resources.Icons
local tw = Primitives.tw
local newF = Primitives.newF
local newB = Primitives.newB
local newC = Primitives.newC
local newI = Primitives.newI
local newL = Primitives.newL
local setIconColor = Primitives.setIconColor
local uniqueKey = Utils.uniqueKey
local disconnectAllFor = Utils.disconnectAllFor
local makeNilProxy = Primitives.makeNilProxy
local animEntry = Base.animEntry
local createSectionContainer = Base.createSectionContainer
local TI_HOVER = Constants.TI_HOVER
local TI_MED = Constants.TI_MED

function APTX:Section(text, icon, default)
    local ok, result = pcall(function()
        local key = uniqueKey(text)

        local section = {
            Name = key,
            DisplayName = text,
            Icon = icon,
            IsSubSection = false,
            SubSections = {},
            _subCount = 0,
        }

        APTX._sectionOrder = APTX._sectionOrder + 1
        section.Button = newB({
            Name = key,
            Size = UDim2.new(1, -4, 0, 38),
            BackgroundTransparency = 1,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = APTX._sectionOrder * 1000,
        }, APTX.SectionList)
        newC(section.Button, 8)

        newF({
            Name = "AccentBar",
            Size = UDim2.new(0, 3, 1, 0),
            BackgroundColor3 = Theme.AccentTint,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, section.Button)

        local row = newF({
            Size = UDim2.new(1, -8, 1, 0),
            Position = UDim2.new(0, 8, 0, 0),
            BackgroundTransparency = 1,
        }, section.Button)

        local iconLabel
        if icon then
            iconLabel = newI(icon, 16, row)
            iconLabel.Position = UDim2.new(0, 0, 0.5, -8)
            setIconColor(iconLabel, Theme.TextSecondary)
        end

        newL({
            Name = "Label",
            Size = UDim2.new(1, icon and -24 or 0, 1, 0),
            Position = UDim2.new(0, icon and 24 or 0, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        section.Container, section._compRef = createSectionContainer(key)
        local comp = section._compRef

        table.insert(comp._connections, section.Button.MouseButton1Click:Connect(function()
            APTX:SelectSection(key)
        end))

        table.insert(comp._connections, section.Button.MouseEnter:Connect(function()
            if APTX.CurrentSection ~= key then
                tw(section.Button, {BackgroundColor3 = Theme.CardHover, BackgroundTransparency = 0.7}, TI_HOVER)
                local lbl = section.Button:FindFirstChild("Label", true)
                if lbl then
                    lbl.TextColor3 = Theme.TextPrimary
                end
                if iconLabel then
                    setIconColor(iconLabel, Theme.TextPrimary)
                end
            end
        end))

        table.insert(comp._connections, section.Button.MouseLeave:Connect(function()
            if APTX.CurrentSection ~= key then
                tw(section.Button, {BackgroundTransparency = 1}, TI_HOVER)
                local lbl = section.Button:FindFirstChild("Label", true)
                if lbl then
                    lbl.TextColor3 = Theme.TextSecondary
                end
                if iconLabel then
                    setIconColor(iconLabel, Theme.TextSecondary)
                end
            end
        end))

        table.insert(APTX.Sections, section)

        function comp:Remove()
            pcall(function()
                for i = #APTX.Sections, 1, -1 do
                    local s = APTX.Sections[i]
                    if s.IsSubSection and s.ParentKey == key and s._compRef then
                        pcall(function() s._compRef:Remove() end)
                    end
                end

                disconnectAllFor(comp)

                if section.Button then
                    section.Button:Destroy()
                end
                if section.Container then
                    section.Container:Destroy()
                end

                for i = #APTX.Sections, 1, -1 do
                    if APTX.Sections[i] == section then
                        table.remove(APTX.Sections, i)
                        break
                    end
                end

                APTX._usedKeys[key] = nil

                if APTX.CurrentSection == key then
                    APTX.CurrentSection = nil
                end
            end)
        end

        function comp:Clear()
            pcall(function()
                local toRemove = {}
                for _, child in ipairs(section.Container:GetChildren()) do
                    if not child:IsA("UIListLayout")
                        and not child:IsA("UIPadding")
                        and child.Name ~= "_EmptyPlaceholder" then
                        table.insert(toRemove, child)
                    end
                end
                for _, child in ipairs(toRemove) do
                    local childComp = CompRegistry[child]
                    if childComp and childComp.Remove then
                        pcall(function() childComp:Remove() end)
                    else
                        child:Destroy()
                    end
                end
            end)
        end

        if default == true or #APTX.Sections == 1 then
            APTX:SelectSection(key)
        end

        return comp
    end)

    if not ok then
        errLog("Section:" .. tostring(text), result)
        return makeNilProxy("Section")
    end

    return result
end

function APTX:SubSection(parentName, text, icon, default)
    local ok, result = pcall(function()
        local parent = APTX:GetSection(parentName)
        if not parent or parent.IsSubSection then
            error("Parent section not found: " .. tostring(parentName))
        end

        local key = uniqueKey(text)

        local section = {
            Name = key,
            DisplayName = text,
            Icon = icon,
            IsSubSection = true,
            ParentKey = parent.Name,
            ParentDisplayName = parent.DisplayName,
        }

        parent._subCount = parent._subCount + 1
        section.Button = newB({
            Name = key,
            Size = UDim2.new(1, -4, 0, 32),
            BackgroundTransparency = 1,
            Text = "",
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Visible = false,
            LayoutOrder = parent.Button.LayoutOrder + parent._subCount,
        }, APTX.SectionList)
        newC(section.Button, 8)

        newF({
            Name = "AccentBar",
            Size = UDim2.new(0, 3, 1, 0),
            Position = UDim2.new(0, 10, 0, 0),
            BackgroundColor3 = Theme.AccentTint,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, section.Button)

        local row = newF({
            Size = UDim2.new(1, -18, 1, 0),
            Position = UDim2.new(0, 18, 0, 0),
            BackgroundTransparency = 1,
        }, section.Button)

        local iconLabel
        if icon then
            iconLabel = newI(icon, 14, row)
            iconLabel.Position = UDim2.new(0, 0, 0.5, -7)
            setIconColor(iconLabel, Theme.TextSecondary)
        end

        newL({
            Name = "Label",
            Size = UDim2.new(1, icon and -22 or 0, 1, 0),
            Position = UDim2.new(0, icon and 22 or 0, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.TextSecondary,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        section.Container, section._compRef = createSectionContainer(key)
        local comp = section._compRef

        table.insert(comp._connections, section.Button.MouseButton1Click:Connect(function()
            APTX:SelectSection(key)
        end))

        parent.SubSections = parent.SubSections or {}
        table.insert(parent.SubSections, section)
        table.insert(APTX.Sections, section)

        function comp:Remove()
            pcall(function()
                disconnectAllFor(comp)

                if section.Button then
                    section.Button:Destroy()
                end
                if section.Container then
                    section.Container:Destroy()
                end

                for i = #APTX.Sections, 1, -1 do
                    if APTX.Sections[i] == section then
                        table.remove(APTX.Sections, i)
                        break
                    end
                end

                parent._subCount = math.max(0, parent._subCount - 1)
                APTX._usedKeys[key] = nil

                if APTX.CurrentSection == key then
                    APTX:SelectSection(parent.Name)
                end
            end)
        end

        if default == true then
            APTX:SelectSection(key)
        end

        return comp
    end)

    if not ok then
        errLog("SubSection:" .. tostring(text), result)
        return makeNilProxy("SubSection")
    end

    return result
end

function APTX:GetSection(name)
    if type(name) == "table" and name.Container then
        return name
    end

    for _, section in ipairs(APTX.Sections) do
        if section.Name == name then
            return section
        end
    end

    for _, section in ipairs(APTX.Sections) do
        if section.DisplayName == name then
            return section
        end
    end

    return APTX._containers[name]
end

function APTX:SelectSection(name)
    pcall(function()
        local target = APTX:GetSection(name)
        if not target or not target.Container then
            return
        end

        local activeParentKey = target.IsSubSection and target.ParentKey or target.Name

        for _, section in ipairs(APTX.Sections) do
            if section.IsSubSection then
                section.Button.Visible = (section.ParentKey == activeParentKey)
            end

            if section.Name == target.Name then
                section.Container.Visible = true
                section.Container.CanvasPosition = Vector2.new(0, 0)
                if not section._entered then
                    section._entered = true
                    animEntry(section.Container)
                end
            else
                section.Container.Visible = false
            end
        end

        for _, section in ipairs(APTX.Sections) do
            local isActive = section.IsSubSection and (section.Name == target.Name) or (section.Name == activeParentKey)

            local bar = section.Button:FindFirstChild("AccentBar")
            local lbl = section.Button:FindFirstChild("Label", true)
            local iconImg = section.Button:FindFirstChild("Icon", true)

            if isActive then
                section.Button.BackgroundColor3 = Theme.SidebarActive
                section.Button.BackgroundTransparency = 0
                if bar then
                    tw(bar, {BackgroundTransparency = 0}, TI_MED)
                end
                if lbl then
                    lbl.TextColor3 = Theme.BrandHi
                end
                if iconImg then
                    setIconColor(iconImg, Theme.BrandMid)
                end
            else
                section.Button.BackgroundTransparency = 1
                if bar then
                    tw(bar, {BackgroundTransparency = 1}, TI_MED)
                end
                if lbl then
                    lbl.TextColor3 = Theme.TextSecondary
                end
                if iconImg then
                    setIconColor(iconImg, Theme.TextSecondary)
                end
            end
        end

        if APTX.HeaderTitle then
            APTX.HeaderTitle.Text = target.DisplayName or target.Name
        end

        if APTX.HeaderCaption then
            APTX.HeaderCaption.Text = target.IsSubSection
                and ("// " .. string.upper(target.ParentDisplayName or target.ParentKey) .. " / " .. string.upper(target.DisplayName or target.Name))
                or ("// " .. string.upper(target.DisplayName or target.Name))
        end

        if APTX.HeaderIcon then
            local asset = target.Icon and Icons[target.Icon]
            if type(asset) == "string" and asset ~= "" then
                APTX.HeaderIcon.Visible = true
                if APTX.HeaderIcon:IsA("ImageLabel") then
                    APTX.HeaderIcon.Image = asset
                end
                setIconColor(APTX.HeaderIcon, Theme.BrandMid)
            else
                APTX.HeaderIcon.Visible = false
            end
        end

        if APTX.SectionList and target.Button then
            local btnAbsY = target.Button.AbsolutePosition.Y
            local scrollAbsY = APTX.SectionList.AbsolutePosition.Y
            local scrollH = APTX.SectionList.AbsoluteSize.Y
            local btnH = target.Button.AbsoluteSize.Y

            if btnAbsY < scrollAbsY or btnAbsY + btnH > scrollAbsY + scrollH then
                local btnContentY = (btnAbsY - scrollAbsY) + APTX.SectionList.CanvasPosition.Y
                APTX.SectionList.CanvasPosition = Vector2.new(0, math.max(0, btnContentY - scrollH / 2 + btnH / 2))
            end
        end

        APTX.CurrentSection = target.Name
    end)
end

local function sectionMeta(section)
    local secName = section.IsGroup and (section._parentSectionKey or section.Name) or section.Name
    local grp = section.IsGroup and section or nil
    local inset = section.IsGroup and 32 or 16
    return secName, grp, inset
end

return {
    sectionMeta = sectionMeta,
}
