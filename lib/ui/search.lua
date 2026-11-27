local APTX = require("core.state").APTX
local Theme = require("core.theme")
local Constants = require("core.constants")
local Primitives = require("ui.primitives")

local tw = Primitives.tw
local newB = Primitives.newB
local newC = Primitives.newC
local newI = Primitives.newI
local newL = Primitives.newL
local setIconColor = Primitives.setIconColor
local TI_MED = Constants.TI_MED
local TI_FAST = Constants.TI_FAST
-- Search

local function registerSearch(entry)
    table.insert(APTX._searchRegistry, entry)
end

local function clearSearchResults()
    local S = APTX._search
    if not S then
        return
    end
    for _, child in ipairs(S.scroll:GetChildren()) do
        if child:IsA("GuiObject") and child.Name == "ResultRow" then
            child:Destroy()
        end
    end
end

local function closeSearch()
    local S = APTX._search
    if not S then
        return
    end
    S.open = false
    S.titleContainer.Visible = true
    S.box.Visible = false
    S.frame.Visible = false
    S.box.Text = ""
    clearSearchResults()
end

local function gotoResult(e)
    closeSearch()

    if e.sectionName then
        APTX:SelectSection(e.sectionName)
    end

    if e.group and e.group.Open then
        pcall(function()
            e.group:Open()
        end)
    end

    if e.stroke and e.stroke.Parent then
        tw(e.stroke, {Color = Theme.AccentTint, Transparency = 0}, TI_FAST)
        task.delay(0.9, function()
            if e.stroke and e.stroke.Parent then
                tw(e.stroke, {Color = Theme.Border}, TI_MED)
            end
        end)
    end
end

local function addSearchRow(e)
    local S = APTX._search
    local row = newB({
        Name = "ResultRow",
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = Theme.Card,
        BackgroundTransparency = 0.4,
        Text = "",
        BorderSizePixel = 0,
        AutoButtonColor = false,
    }, S.scroll)
    newC(row, 8)

    if e.icon then
        local i = newI(e.icon, 14, row)
        i.Position = UDim2.new(0, 10, 0.5, -7)
        setIconColor(i, Theme.TextSecondary)
    end

    newL({
        Size = UDim2.new(0, 150, 0, 16),
        Position = UDim2.new(0, e.icon and 30 or 10, 0, 5),
        BackgroundTransparency = 1,
        Text = e.name or "",
        TextColor3 = Theme.TextPrimary,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)

    newL({
        Size = UDim2.new(0, 120, 0, 12),
        Position = UDim2.new(1, -130, 0, 7),
        BackgroundTransparency = 1,
        Text = "// " .. (e.sectionName or ""),
        TextColor3 = Theme.BrandLo,
        Font = Enum.Font.Code,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)

    newL({
        Size = UDim2.new(1, -20, 0, 12),
        Position = UDim2.new(0, e.icon and 30 or 10, 0, 22),
        BackgroundTransparency = 1,
        Text = e.desc or "",
        TextColor3 = Theme.TextSecondary,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)

    row.MouseEnter:Connect(function()
        row.BackgroundTransparency = 0
    end)
    row.MouseLeave:Connect(function()
        row.BackgroundTransparency = 0.4
    end)
    row.MouseButton1Click:Connect(function()
        gotoResult(e)
    end)
end

local function runSearch(q)
    local S = APTX._search
    if not S then
        return
    end

    clearSearchResults()

    local ql = (q or ""):lower()
    local count = 0

    for _, e in ipairs(APTX._searchRegistry) do
        if count >= 30 then
            break
        end
        local hay = ((e.name or "") .. " " .. (e.desc or "") .. " " .. (e.sectionName or "")):lower()
        if ql == "" or hay:find(ql, 1, true) then
            pcall(addSearchRow, e)
            count = count + 1
        end
    end

    S.frame.Size = UDim2.new(1, -8, 0, math.min(count * 42 + 8, 260))
    S.frame.Visible = S.open and count > 0
end

local function openSearch()
    local S = APTX._search
    if not S then
        return
    end
    S.open = true
    S.titleContainer.Visible = false
    S.box.Visible = true
    S.box.Text = ""
    runSearch("")
    task.defer(function()
        if S.box and S.box.Parent then
            S.box:CaptureFocus()
        end
    end)
end

return {
    registerSearch = registerSearch,
    clearSearchResults = clearSearchResults,
    closeSearch = closeSearch,
    gotoResult = gotoResult,
    addSearchRow = addSearchRow,
    runSearch = runSearch,
    openSearch = openSearch,
}
