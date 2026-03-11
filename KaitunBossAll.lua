--[[
    Kaitun Boss ( All ) - Blox Fruits
    v5 - clean rewrite
]]

-- ══════════════════════════════════════════
--   SERVICES
-- ══════════════════════════════════════════
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local TeleportService   = game:GetService("TeleportService")
local HttpService       = game:GetService("HttpService")
local RunService        = game:GetService("RunService")

local Plr     = Players.LocalPlayer
local PlaceId = game.PlaceId
local JobId   = game.JobId

-- ══════════════════════════════════════════
--   WORLD DETECTION
-- ══════════════════════════════════════════
local World1, World2, World3 = false, false, false
if PlaceId == 2753915549 or PlaceId == 85211729168715 then
    World1 = true
elseif PlaceId == 4442272183 or PlaceId == 79091703265657 then
    World2 = true
elseif PlaceId == 7449423635 or PlaceId == 100117331123089 then
    World3 = true
end

-- ══════════════════════════════════════════
--   ALL BOSS DATA  (name, island, sea)
-- ══════════════════════════════════════════
local AllBossData = {
    -- SEA 1
    { name = "The Gorilla King",     island = "Jungle",            sea = 1 },
    { name = "Bobby",                island = "Pirate Village",    sea = 1 },
    { name = "Yeti",                 island = "Snow Island",       sea = 1 },
    { name = "Mob Leader",           island = "Mob Island",        sea = 1 },
    { name = "Vice Admiral",         island = "Marine Fortress",   sea = 1 },
    { name = "Warden",               island = "Prison",            sea = 1 },
    { name = "Chief Warden",         island = "Prison",            sea = 1 },
    { name = "Swan",                 island = "Colosseum",         sea = 1 },
    { name = "Magma Admiral",        island = "Magma Village",     sea = 1 },
    { name = "Fishman Lord",         island = "Underwater City",   sea = 1 },
    { name = "Wysper",               island = "Sky Island",        sea = 1 },
    { name = "Thunder God",          island = "Egghead",           sea = 1 },
    { name = "Cyborg",               island = "Fountain City",     sea = 1 },
    { name = "Saber Expert",         island = "Upper Skylands",    sea = 1 },
    -- SEA 2
    { name = "Diamond",              island = "Kingdom of Rose",   sea = 2 },
    { name = "Jeremy",               island = "Kingdom of Rose",   sea = 2 },
    { name = "Fajita",               island = "Usoapp Island",     sea = 2 },
    { name = "Don Swan",             island = "Kingdom of Rose",   sea = 2 },
    { name = "Smoke Admiral",        island = "Dressrosa",         sea = 2 },
    { name = "Cursed Captain",       island = "Cursed Ship",       sea = 2 },
    { name = "Darkbeard",            island = "Haunted Castle",    sea = 2 },
    { name = "Order",                island = "Forgotten Island",  sea = 2 },
    { name = "Awakened Ice Admiral", island = "Ice Castle",        sea = 2 },
    { name = "Tide Keeper",          island = "Sea of Treats",     sea = 2 },
    -- SEA 3
    { name = "Tyrant of the Skies",  island = "Floating Turtle",   sea = 3 },
    { name = "Stone",                island = "Hydra Island",      sea = 3 },
    { name = "Island Empress",       island = "Floating Turtle",   sea = 3 },
    { name = "Kilo Admiral",         island = "Tiki Outpost",      sea = 3 },
    { name = "Captain Elephant",     island = "Floating Turtle",   sea = 3 },
    { name = "Beautiful Pirate",     island = "Hydra Island",      sea = 3 },
    { name = "rip_indra True Form",  island = "Castle on the Sea", sea = 3 },
    { name = "Longma",               island = "Dragon's Lair",     sea = 3 },
    { name = "Soul Reaper",          island = "Haunted Castle 2",  sea = 3 },
    { name = "Cake Queen",           island = "Sea of Treats",     sea = 3 },
    { name = "Leviathan",            island = "Sea",               sea = 3 },
}

local function GetSeaBossList()
    local sea = World1 and 1 or (World2 and 2 or 3)
    local list = {}
    for _, b in ipairs(AllBossData) do
        if b.sea == sea then table.insert(list, b) end
    end
    return list
end

-- ══════════════════════════════════════════
--   PERSISTENT SETTINGS  (writefile/readfile)
--   Lưu vào file trên thiết bị → sống qua hop server
-- ══════════════════════════════════════════
local SETTINGS_FILE = "KaitunBossSettings.json"

local function LoadSettings()
    local ok, raw = pcall(readfile, SETTINGS_FILE)
    if ok and raw and raw ~= "" then
        local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok2 and type(data) == "table" then return data end
    end
    return nil
end

local function SaveSettings(data)
    pcall(function() writefile(SETTINGS_FILE, HttpService:JSONEncode(data)) end)
end

local saved = LoadSettings()
local Settings = {
    selectedBosses = {},
    uiName         = "Kaitun Boss Farm",
}
if saved then
    Settings.uiName = saved.uiName or Settings.uiName
    if type(saved.selectedBosses) == "table" then
        Settings.selectedBosses = saved.selectedBosses
    end
end

local seaBossList = GetSeaBossList()
for _, b in ipairs(seaBossList) do
    if Settings.selectedBosses[b.name] == nil then
        Settings.selectedBosses[b.name] = true
    end
end

local function OnSettingChanged() SaveSettings(Settings) end

-- ══════════════════════════════════════════
--   STATE
-- ══════════════════════════════════════════
_G.KaitunRunning = true
_G.AutoAttack    = true
_G.UIVisible     = true

local killedBosses  = {}
local currentBoss   = "Scanning..."
local currentIsland = ""
local currentDist   = 0

-- ══════════════════════════════════════════
--   SCREEN BLUR
-- ══════════════════════════════════════════
local blur = Instance.new("BlurEffect")
blur.Size   = 16
blur.Parent = game:GetService("Lighting")

-- ══════════════════════════════════════════
--   MAIN HUD
--   - Chữ "Kaitun Boss (All)" ở trên cao (10% màn)
--   - Boss / Distance / Island ở giữa (50% màn)
-- ══════════════════════════════════════════
local screenGui = Instance.new("ScreenGui")
screenGui.Name           = "KaitunHUD"
screenGui.ResetOnSpawn   = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent         = Plr.PlayerGui

-- Title frame — 10% từ trên
local hudTitleFrame = Instance.new("Frame")
hudTitleFrame.Size                   = UDim2.new(0, 360, 0, 54)
hudTitleFrame.AnchorPoint            = Vector2.new(0.5, 0)
hudTitleFrame.Position               = UDim2.new(0.5, 0, 0.08, 0)
hudTitleFrame.BackgroundTransparency = 1
hudTitleFrame.Parent                 = screenGui

local titleLabel = Instance.new("TextLabel")
titleLabel.Size                   = UDim2.new(1, 0, 1, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text                   = "Kaitun Boss ( All )"
titleLabel.Font                   = Enum.Font.GothamBold
titleLabel.TextSize               = 34
titleLabel.TextColor3             = Color3.fromRGB(135, 206, 250)
titleLabel.TextStrokeTransparency = 0
titleLabel.TextStrokeColor3       = Color3.fromRGB(255, 255, 255)
titleLabel.TextXAlignment         = Enum.TextXAlignment.Center
titleLabel.Parent                 = hudTitleFrame

-- Info frame — 50% màn (giữa)
local hudFrame = Instance.new("Frame")
hudFrame.Size                   = UDim2.new(0, 360, 0, 90)
hudFrame.AnchorPoint            = Vector2.new(0.5, 0)
hudFrame.Position               = UDim2.new(0.5, 0, 0.50, 0)
hudFrame.BackgroundTransparency = 1
hudFrame.Parent                 = screenGui

local function makeInfoLabel(yPos)
    local lb = Instance.new("TextLabel")
    lb.Size                   = UDim2.new(1, 0, 0, 26)
    lb.Position               = UDim2.new(0, 0, 0, yPos)
    lb.BackgroundTransparency = 1
    lb.Font                   = Enum.Font.GothamBold
    lb.TextSize               = 19
    lb.TextColor3             = Color3.fromRGB(255, 255, 255)
    lb.TextXAlignment         = Enum.TextXAlignment.Center
    lb.Parent                 = hudFrame
    return lb
end

local bossLabel   = makeInfoLabel(0)
local distLabel   = makeInfoLabel(30)
local islandLabel = makeInfoLabel(60)
bossLabel.Text    = "Boss: None"
distLabel.Text    = "Distance: 0"
islandLabel.Text  = "Island: —"

-- Toggle button (góc trái)
local toggleBtn = Instance.new("ImageButton")
toggleBtn.Size                   = UDim2.new(0, 44, 0, 44)
toggleBtn.Position               = UDim2.new(0, 8, 0, 48)
toggleBtn.BackgroundTransparency = 0.3
toggleBtn.BackgroundColor3       = Color3.fromRGB(30, 30, 30)
toggleBtn.Image                  = "rbxassetid://16060333448"
toggleBtn.Parent                 = screenGui
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 8)

RunService.Heartbeat:Connect(function()
    if _G.UIVisible then
        bossLabel.Text   = "Boss: "     .. tostring(currentBoss)
        distLabel.Text   = "Distance: " .. tostring(math.floor(currentDist))
        islandLabel.Text = "Island: "   .. (currentIsland ~= "" and currentIsland or "—")
    end
end)

-- ══════════════════════════════════════════
--   BOSS SELECTOR UI  (top-right panel)
-- ══════════════════════════════════════════
local selectorGui = Instance.new("ScreenGui")
selectorGui.Name           = "KaitunSelector"
selectorGui.ResetOnSpawn   = false
selectorGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
selectorGui.Parent         = Plr.PlayerGui

local panelBG = Instance.new("Frame")
panelBG.Size                   = UDim2.new(0, 220, 0, 400)
panelBG.Position               = UDim2.new(1, -228, 0, 60)
panelBG.BackgroundColor3       = Color3.fromRGB(12, 12, 22)
panelBG.BackgroundTransparency = 0.1
panelBG.BorderSizePixel        = 0
panelBG.Parent                 = selectorGui
Instance.new("UICorner", panelBG).CornerRadius = UDim.new(0, 10)

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Size             = UDim2.new(1, 0, 0, 36)
titleBar.BackgroundColor3 = Color3.fromRGB(25, 90, 190)
titleBar.BorderSizePixel  = 0
titleBar.Parent           = panelBG
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 10)
local tbFix = Instance.new("Frame")   -- fix rounded bottom corners
tbFix.Size             = UDim2.new(1, 0, 0, 12)
tbFix.Position         = UDim2.new(0, 0, 1, -12)
tbFix.BackgroundColor3 = Color3.fromRGB(25, 90, 190)
tbFix.BorderSizePixel  = 0
tbFix.Parent           = titleBar

local panelTitleLbl = Instance.new("TextLabel")
panelTitleLbl.Size                   = UDim2.new(1, -60, 1, 0)
panelTitleLbl.Position               = UDim2.new(0, 8, 0, 0)
panelTitleLbl.BackgroundTransparency = 1
panelTitleLbl.Text                   = Settings.uiName
panelTitleLbl.Font                   = Enum.Font.GothamBold
panelTitleLbl.TextSize               = 13
panelTitleLbl.TextColor3             = Color3.fromRGB(255, 255, 255)
panelTitleLbl.TextXAlignment         = Enum.TextXAlignment.Left
panelTitleLbl.TextTruncate           = Enum.TextTruncate.AtEnd
panelTitleLbl.Parent                 = titleBar

-- Edit name button
local editBtn = Instance.new("TextButton")
editBtn.Size             = UDim2.new(0, 26, 0, 26)
editBtn.Position         = UDim2.new(1, -56, 0.5, -13)
editBtn.BackgroundColor3 = Color3.fromRGB(60, 140, 255)
editBtn.BorderSizePixel  = 0
editBtn.Text             = "✏"
editBtn.Font             = Enum.Font.GothamBold
editBtn.TextSize         = 12
editBtn.TextColor3       = Color3.fromRGB(255, 255, 255)
editBtn.Parent           = titleBar
Instance.new("UICorner", editBtn).CornerRadius = UDim.new(0, 5)

-- Collapse button
local collapseBtn = Instance.new("TextButton")
collapseBtn.Size             = UDim2.new(0, 26, 0, 26)
collapseBtn.Position         = UDim2.new(1, -28, 0.5, -13)
collapseBtn.BackgroundColor3 = Color3.fromRGB(200, 80, 40)
collapseBtn.BorderSizePixel  = 0
collapseBtn.Text             = "−"
collapseBtn.Font             = Enum.Font.GothamBold
collapseBtn.TextSize         = 16
collapseBtn.TextColor3       = Color3.fromRGB(255, 255, 255)
collapseBtn.Parent           = titleBar
Instance.new("UICorner", collapseBtn).CornerRadius = UDim.new(0, 5)

local panelContent = Instance.new("Frame")
panelContent.Size                   = UDim2.new(1, 0, 1, -36)
panelContent.Position               = UDim2.new(0, 0, 0, 36)
panelContent.BackgroundTransparency = 1
panelContent.Parent                 = panelBG

local panelExpanded = true
collapseBtn.MouseButton1Click:Connect(function()
    panelExpanded        = not panelExpanded
    panelContent.Visible = panelExpanded
    panelBG.Size         = panelExpanded and UDim2.new(0, 220, 0, 400) or UDim2.new(0, 220, 0, 36)
    collapseBtn.Text     = panelExpanded and "−" or "+"
end)

-- Name edit box
local nameBox = Instance.new("TextBox")
nameBox.Size               = UDim2.new(1, -16, 0, 26)
nameBox.Position           = UDim2.new(0, 8, 0, 4)
nameBox.BackgroundColor3   = Color3.fromRGB(30, 30, 50)
nameBox.BorderSizePixel    = 0
nameBox.Text               = Settings.uiName
nameBox.Font               = Enum.Font.Gotham
nameBox.TextSize           = 12
nameBox.TextColor3         = Color3.fromRGB(255, 255, 255)
nameBox.PlaceholderText    = "Panel name..."
nameBox.Visible            = false
nameBox.Parent             = panelContent
Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 5)

editBtn.MouseButton1Click:Connect(function() nameBox.Visible = not nameBox.Visible end)
nameBox.FocusLost:Connect(function()
    if nameBox.Text ~= "" then
        Settings.uiName    = nameBox.Text
        panelTitleLbl.Text = nameBox.Text
        OnSettingChanged()
    end
    nameBox.Visible = false
end)

-- Select All / None buttons
local btnRow = Instance.new("Frame")
btnRow.Size                   = UDim2.new(1, -12, 0, 26)
btnRow.Position               = UDim2.new(0, 6, 0, 34)
btnRow.BackgroundTransparency = 1
btnRow.Parent                 = panelContent

local function makeSmBtn(text, xPos, color, cb)
    local b = Instance.new("TextButton")
    b.Size             = UDim2.new(0.48, 0, 1, 0)
    b.Position         = UDim2.new(xPos, 0, 0, 0)
    b.BackgroundColor3 = color
    b.BorderSizePixel  = 0
    b.Text             = text
    b.Font             = Enum.Font.GothamBold
    b.TextSize         = 12
    b.TextColor3       = Color3.fromRGB(255, 255, 255)
    b.Parent           = btnRow
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
    b.MouseButton1Click:Connect(cb)
    return b
end

-- Scroll frame for boss checkboxes
local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size                   = UDim2.new(1, -8, 1, -64)
scrollFrame.Position               = UDim2.new(0, 4, 0, 64)
scrollFrame.BackgroundTransparency = 1
scrollFrame.BorderSizePixel        = 0
scrollFrame.ScrollBarThickness     = 4
scrollFrame.ScrollBarImageColor3   = Color3.fromRGB(100, 160, 255)
scrollFrame.CanvasSize             = UDim2.new(0, 0, 0, #seaBossList * 30)
scrollFrame.Parent                 = panelContent

local uiLayout = Instance.new("UIListLayout")
uiLayout.Padding   = UDim.new(0, 2)
uiLayout.SortOrder = Enum.SortOrder.LayoutOrder
uiLayout.Parent    = scrollFrame

-- Checkbox rows
local checkRefs = {}

local function buildCheckRow(bossData, idx)
    local isOn = Settings.selectedBosses[bossData.name] ~= false

    local row = Instance.new("Frame")
    row.Size             = UDim2.new(1, -4, 0, 26)
    row.BackgroundColor3 = Color3.fromRGB(22, 22, 38)
    row.BorderSizePixel  = 0
    row.LayoutOrder      = idx
    row.Parent           = scrollFrame
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)

    local chk = Instance.new("TextButton")
    chk.Size             = UDim2.new(0, 20, 0, 20)
    chk.Position         = UDim2.new(0, 3, 0.5, -10)
    chk.BorderSizePixel  = 0
    chk.Font             = Enum.Font.GothamBold
    chk.TextSize         = 12
    chk.TextColor3       = Color3.fromRGB(255, 255, 255)
    chk.Parent           = row
    Instance.new("UICorner", chk).CornerRadius = UDim.new(0, 4)

    local lbl = Instance.new("TextLabel")
    lbl.Size                   = UDim2.new(1, -28, 1, 0)
    lbl.Position               = UDim2.new(0, 26, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font                   = Enum.Font.Gotham
    lbl.TextSize               = 11
    lbl.TextXAlignment         = Enum.TextXAlignment.Left
    lbl.TextTruncate           = Enum.TextTruncate.AtEnd
    lbl.Text                   = bossData.name
    lbl.Parent                 = row

    local function applyVisual(on)
        chk.BackgroundColor3 = on and Color3.fromRGB(35, 190, 75) or Color3.fromRGB(55, 55, 75)
        chk.Text             = on and "✓" or ""
        lbl.TextColor3       = on and Color3.fromRGB(220, 230, 255) or Color3.fromRGB(110, 110, 130)
    end
    applyVisual(isOn)

    chk.MouseButton1Click:Connect(function()
        local newVal = not (Settings.selectedBosses[bossData.name] ~= false)
        Settings.selectedBosses[bossData.name] = newVal
        applyVisual(newVal)
        OnSettingChanged()
    end)

    checkRefs[bossData.name] = applyVisual
end

for i, b in ipairs(seaBossList) do buildCheckRow(b, i) end

makeSmBtn("✓ All", 0, Color3.fromRGB(35, 155, 75), function()
    for _, b in ipairs(seaBossList) do
        Settings.selectedBosses[b.name] = true
        if checkRefs[b.name] then checkRefs[b.name](true) end
    end
    OnSettingChanged()
end)
makeSmBtn("✗ None", 0.52, Color3.fromRGB(175, 45, 45), function()
    for _, b in ipairs(seaBossList) do
        Settings.selectedBosses[b.name] = false
        if checkRefs[b.name] then checkRefs[b.name](false) end
    end
    OnSettingChanged()
end)

-- Toggle HUD + selector panel
toggleBtn.MouseButton1Click:Connect(function()
    _G.UIVisible          = not _G.UIVisible
    hudFrame.Visible      = _G.UIVisible
    hudTitleFrame.Visible = _G.UIVisible
    panelBG.Visible       = _G.UIVisible
end)

-- ══════════════════════════════════════════
--   HELPERS
-- ══════════════════════════════════════════
local function GetChar()  return Plr.Character end
local function GetHRP()
    local c = GetChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function GetHum()
    local c = GetChar()
    return c and c:FindFirstChild("Humanoid")
end
local function IsPlayerAlive()
    local c = GetChar()
    if not c then return false end
    local h = c:FindFirstChild("Humanoid")
    return h and h.Health > 0 and GetHRP() ~= nil
end

local function AutoHaki()
    pcall(function()
        local c = GetChar()
        if c and not c:FindFirstChild("HasBuso") then
            ReplicatedStorage.Remotes.CommF_:InvokeServer("Buso")
        end
    end)
end

local function AutoEquipMelee()
    pcall(function()
        local char = GetChar()
        if not char then return end
        local tool = char:FindFirstChildOfClass("Tool")
        if tool then
            local wt = tool:GetAttribute("WeaponType")
            if wt == "Melee" or wt == "Sword" then return end
        end
        for _, t in ipairs(Plr.Backpack:GetChildren()) do
            if t:IsA("Tool") then
                local wt = t:GetAttribute("WeaponType")
                if wt == "Melee" or wt == "Sword" then
                    char.Humanoid:EquipTool(t)
                    return
                end
            end
        end
        for _, t in ipairs(Plr.Backpack:GetChildren()) do
            if t:IsA("Tool") then char.Humanoid:EquipTool(t); return end
        end
    end)
end

local function FreezeBoss(boss)
    pcall(function()
        if boss and boss.Parent then
            local bhrp = boss:FindFirstChild("HumanoidRootPart")
            local bhum = boss:FindFirstChild("Humanoid")
            if bhrp then bhrp.CanCollide = false end
            if bhum then bhum.WalkSpeed  = 0      end
        end
    end)
end

-- ══════════════════════════════════════════
--   NOCLIP
-- ══════════════════════════════════════════
RunService.Stepped:Connect(function()
    pcall(function()
        local c = GetChar()
        if not c then return end
        for _, part in ipairs(c:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end)
end)

-- ══════════════════════════════════════════
--   FLY ENGINE
--   Part anchored di workspace + Tween Part +
--   Heartbeat pin HRP = Part.CFrame mỗi frame.
--   → bay thẳng 350 studs/s, không lên xuống.
-- ══════════════════════════════════════════
local flyPart    = nil
local flyTween   = nil
local flyPinConn = nil
local flyActive  = false

local function StopFly()
    flyActive = false
    if flyTween    then flyTween:Cancel();       flyTween   = nil end
    if flyPinConn  then flyPinConn:Disconnect(); flyPinConn = nil end
    if flyPart and flyPart.Parent then flyPart:Destroy() end
    flyPart = nil
    local hum = GetHum()
    if hum then hum.PlatformStand = false end
end

local function FlyToBlocking(targetCF, shouldStop)
    StopFly()
    local hrp = GetHRP()
    if not hrp then return false end
    local hum = GetHum()
    if hum then hum.PlatformStand = true end

    flyPart              = Instance.new("Part")
    flyPart.Name         = "KaitunFlyPart"
    flyPart.Anchored     = true
    flyPart.CanCollide   = false
    flyPart.Transparency = 1
    flyPart.Size         = Vector3.new(1, 1, 1)
    flyPart.CFrame       = hrp.CFrame
    flyPart.Parent       = workspace

    flyPinConn = RunService.Heartbeat:Connect(function()
        local h = GetHRP()
        if h and flyPart and flyPart.Parent then
            h.CFrame = flyPart.CFrame
            local hm = GetHum()
            if hm then hm.PlatformStand = true end
        end
    end)

    local dist    = (targetCF.Position - hrp.Position).Magnitude
    local t       = math.max(dist / 350, 0.05)
    local reached = false
    flyActive     = true

    flyTween = TweenService:Create(
        flyPart,
        TweenInfo.new(t, Enum.EasingStyle.Linear),
        { CFrame = targetCF }
    )
    flyTween:Play()
    flyTween.Completed:Connect(function(state)
        if state == Enum.PlaybackState.Completed then
            reached   = true
            flyActive = false
        end
    end)

    while flyActive do
        task.wait(0.05)
        local h = GetHRP()
        if h then currentDist = (targetCF.Position - h.Position).Magnitude end
        if shouldStop and shouldStop() then flyActive = false end
    end

    StopFly()
    return reached
end

-- ══════════════════════════════════════════
--   HOVER ENGINE  (same technique)
--   Part workspace + Heartbeat pin, khóa Y+30 boss.
-- ══════════════════════════════════════════
local hoverPart    = nil
local hoverPinConn = nil
local hoverActive  = false

local function StopHover()
    hoverActive = false
    if hoverPinConn then hoverPinConn:Disconnect(); hoverPinConn = nil end
    if hoverPart and hoverPart.Parent then hoverPart:Destroy() end
    hoverPart = nil
    local hum = GetHum()
    if hum then hum.PlatformStand = false end
end

local function StartHover(boss)
    StopHover()
    local hrp = GetHRP()
    if not hrp then return end
    local hum = GetHum()
    if hum then hum.PlatformStand = true end

    hoverPart              = Instance.new("Part")
    hoverPart.Name         = "KaitunHoverPart"
    hoverPart.Anchored     = true
    hoverPart.CanCollide   = false
    hoverPart.Transparency = 1
    hoverPart.Size         = Vector3.new(1, 1, 1)
    hoverPart.Parent       = workspace

    hoverActive = true

    hoverPinConn = RunService.Heartbeat:Connect(function()
        if not hoverActive then return end
        pcall(function()
            local h = GetHRP()
            if not h then return end
            local hm = GetHum()
            if hm then hm.PlatformStand = true end
            if boss and boss.Parent and boss:FindFirstChild("HumanoidRootPart") then
                local bPos = boss.HumanoidRootPart.Position
                hoverPart.CFrame = CFrame.new(bPos.X, bPos.Y + 30, bPos.Z)
                h.CFrame         = hoverPart.CFrame
            end
        end)
    end)
end

-- ══════════════════════════════════════════
--   AUTO ATTACK
-- ══════════════════════════════════════════
_G.AutoAttack = true

local v1 = next
local v2 = {
    game.ReplicatedStorage.Util,
    game.ReplicatedStorage.Common,
    game.ReplicatedStorage.Remotes,
    game.ReplicatedStorage.Assets,
    game.ReplicatedStorage.FX,
}
local v3 = nil
local u4 = nil
local u5 = nil

while true do
    local v6

    v3, v6 = v1(v2, v3)

    if v3 == nil then
        break
    end

    local v7 = next
    local v8, v9 = v6:GetChildren()

    while true do
        local v10

        v9, v10 = v7(v8, v9)

        if v9 == nil then
            break
        end
        if v10:IsA('RemoteEvent') and v10:GetAttribute('Id') then
            u5 = v10:GetAttribute('Id')
            u4 = v10
        end
    end

    v6.ChildAdded:Connect(function(p11)
        if p11:IsA('RemoteEvent') and p11:GetAttribute('Id') then
            u5 = p11:GetAttribute('Id')
            u4 = p11
        end
    end)
end

task.spawn(function()
    while task.wait(0.0001) do
        -- Só executa se o toggle estiver ativado
        if _G.AutoAttack then
            local _Character = game.Players.LocalPlayer.Character
            local v13

            if _Character then
                v13 = _Character:FindFirstChild('HumanoidRootPart')
            else
                v13 = _Character
            end

            local v14, v15, v16 = ipairs({
                workspace.Enemies,
                workspace.Characters,
            })
            local u17 = {}

            while true do
                local v18

                v16, v18 = v14(v15, v16)

                if v16 == nil then
                    break
                end

                local v19, v20, v21 = ipairs(v18 and v18:GetChildren() or {})

                while true do
                    local v22

                    v21, v22 = v19(v20, v21)

                    if v21 == nil then
                        break
                    end

                    local _HumanoidRootPart = v22:FindFirstChild('HumanoidRootPart')
                    local _Humanoid = v22:FindFirstChild('Humanoid')

                    if v22 ~= _Character and (_HumanoidRootPart and (_Humanoid and (_Humanoid.Health > 0 and (_HumanoidRootPart.Position - v13.Position).Magnitude <= 60))) then
                        local v25, v26, v27 = ipairs(v22:GetChildren())

                        while true do
                            local v28

                            v27, v28 = v25(v26, v27)

                            if v27 == nil then
                                break
                            end
                            if v28:IsA('BasePart') and (_HumanoidRootPart.Position - v13.Position).Magnitude <= 60 then
                                u17[#u17 + 1] = {v22, v28}
                            end
                        end
                    end
                end
            end

            local _Tool = _Character:FindFirstChildOfClass('Tool')

            if #u17 > 0 and (_Tool and (_Tool:GetAttribute('WeaponType') == 'Melee' or _Tool:GetAttribute('WeaponType') == 'Sword')) then
                pcall(function()
                    require(game.ReplicatedStorage.Modules.Net):RemoteEvent('RegisterHit', true)
                    game.ReplicatedStorage.Modules.Net['RE/RegisterAttack']:FireServer()

                    local _Head = u17[1][1]:FindFirstChild('Head')

                    if _Head then
                        game.ReplicatedStorage.Modules.Net['RE/RegisterHit']:FireServer(_Head, u17, {}, tostring(game.Players.LocalPlayer.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15))
                        cloneref(u4):FireServer(string.gsub('RE/RegisterHit', '.', function(p31)
                            return string.char(bit32.bxor(string.byte(p31), math.floor(workspace:GetServerTimeNow() / 10 % 10) + 1))
                        end), bit32.bxor(u5 + 909090, game.ReplicatedStorage.Modules.Net.seed:InvokeServer() * 2), _Head, u17)
                    end
                end)
            end
        end
    end
end)

-- ══════════════════════════════════════════
--   SERVER HOP
-- ══════════════════════════════════════════
local function Hop()
    pcall(function()
        local data = HttpService:JSONDecode(game:HttpGet(
            "https://games.roblox.com/v1/games/" .. PlaceId .. "/servers/Public?sortOrder=Desc&limit=100"
        ))
        local servers = {}
        for _, s in ipairs(data.data or {}) do
            if s.id ~= JobId and s.playing < s.maxPlayers and s.playing > 0 then
                table.insert(servers, { id = s.id, playing = s.playing })
            end
        end
        table.sort(servers, function(a, b) return a.playing > b.playing end)
        if #servers > 0 then
            local pick = servers[math.min(math.random(1, 3), #servers)]
            TeleportService:TeleportToPlaceInstance(PlaceId, pick.id, Plr)
        else
            TeleportService:Teleport(PlaceId, Plr)
        end
    end)
end

-- ══════════════════════════════════════════
--   ANTI AFK
-- ══════════════════════════════════════════
local VirtualUser = game:GetService("VirtualUser")
Plr.Idled:Connect(function()
    VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
    task.wait(0.1)
    VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
end)

-- ══════════════════════════════════════════
--   AUTO REJOIN
-- ══════════════════════════════════════════
Plr.OnTeleport:Connect(function(state)
    if state == Enum.TeleportState.Failed then
        task.wait(3)
        pcall(function() TeleportService:Teleport(PlaceId, Plr) end)
    end
end)

-- ══════════════════════════════════════════
--   BOSS FINDERS
--
--   Blox Fruits dùng instance streaming:
--   Boss xa player không có trong workspace.
--   Nhưng server vẫn sync vị trí boss qua
--   ReplicatedStorage (RS) hoặc một số folder
--   đặc biệt → dùng để detect + lấy tọa độ.
--
--   Flow:
--   1. FindBossAnywhere() → check WS + RS + Folders
--   2. Nếu thấy → lấy Position → bay đến
--   3. Khi đến gần, boss stream vào WS → FindBossInWS()
--   4. Kill từ WS target
-- ══════════════════════════════════════════

-- Tìm boss trong workspace (đã stream vào, đủ gần)
local function FindBossInWS(bossName)
    local enemies = workspace:FindFirstChild("Enemies")
    if enemies then
        for _, v in ipairs(enemies:GetChildren()) do
            if v.Name:find(bossName, 1, true)
                and v:FindFirstChild("Humanoid")
                and v:FindFirstChild("HumanoidRootPart")
                and v.Humanoid.Health > 0 then
                return v
            end
        end
    end
    for _, v in ipairs(workspace:GetChildren()) do
        if v.Name:find(bossName, 1, true)
            and v:FindFirstChild("Humanoid")
            and v:FindFirstChild("HumanoidRootPart")
            and v.Humanoid.Health > 0 then
            return v
        end
    end
    return nil
end

-- Tìm vị trí boss từ RS (boss xa, chưa stream vào WS)
-- RS sync model/position ngay cả khi boss ở đảo khác
local function FindBossPositionInRS(bossName)
    -- Check ReplicatedStorage root
    for _, v in ipairs(ReplicatedStorage:GetChildren()) do
        if v.Name:find(bossName, 1, true) then
            local hrp = v:FindFirstChild("HumanoidRootPart")
                     or v:FindFirstChildWhichIsA("BasePart")
            if hrp then return hrp.Position end
        end
    end
    -- Check sub-folders trong RS
    for _, folder in ipairs(ReplicatedStorage:GetChildren()) do
        if folder:IsA("Folder") or folder:IsA("Model") then
            for _, v in ipairs(folder:GetChildren()) do
                if v.Name:find(bossName, 1, true) then
                    local hrp = v:FindFirstChild("HumanoidRootPart")
                             or v:FindFirstChildWhichIsA("BasePart")
                    if hrp then return hrp.Position end
                end
            end
        end
    end
    return nil
end

-- Detect boss spawn ở bất kỳ đâu trong server
-- Trả về: wsModel (nếu gần), rsPosition (nếu xa), nil (chưa spawn)
local function FindBossAnywhere(bossName)
    -- WS trước (đã stream = gần)
    local ws = FindBossInWS(bossName)
    if ws then
        local hrp = ws:FindFirstChild("HumanoidRootPart")
        return ws, hrp and hrp.Position
    end
    -- RS (xa, chỉ có position)
    local rsPos = FindBossPositionInRS(bossName)
    if rsPos then return nil, rsPos end
    return nil, nil
end

local function GetBossIsland(bossName)
    for _, b in ipairs(AllBossData) do
        if b.name == bossName then return b.island end
    end
    return "Unknown"
end

-- ══════════════════════════════════════════
--   RESPAWN HANDLER
-- ══════════════════════════════════════════
local function WaitForRespawn()
    currentBoss = "Respawning..."
    StopFly(); StopHover()
    local c = GetChar()
    if c then
        local hum = c:FindFirstChild("Humanoid")
        if hum and hum.Health <= 0 then
            Plr.CharacterAdded:Wait()
            task.wait(2)
        end
    end
    repeat task.wait(0.3) until IsPlayerAlive()
    task.wait(1)
    AutoHaki()
    AutoEquipMelee()
end

-- ══════════════════════════════════════════
--   MAIN FARM LOOP
-- ══════════════════════════════════════════
task.spawn(function()
    repeat task.wait(0.5) until GetChar() and GetHRP()
    task.wait(2)
    AutoHaki()
    AutoEquipMelee()

    while _G.KaitunRunning do
        killedBosses = {}
        seaBossList  = GetSeaBossList()

        local serverDone = false
        while not serverDone and _G.KaitunRunning do

            for _, bossData in ipairs(seaBossList) do
                if not _G.KaitunRunning then break end
                local bossName = bossData.name

                -- Bỏ qua nếu user deselect hoặc đã kill
                if Settings.selectedBosses[bossName] == false then continue end
                if killedBosses[bossName] then continue end

                -- Detect boss: WS (gần) hoặc RS (xa)
                local target, bossPos = FindBossAnywhere(bossName)
                if not bossPos then continue end  -- boss chưa spawn server này

                currentBoss   = bossName
                currentIsland = GetBossIsland(bossName)

                -- ── PHASE 1: FLY ──────────────────────
                if not IsPlayerAlive() then WaitForRespawn() end

                -- Nếu có WS target → bay thẳng đến boss
                -- Nếu chỉ có RS position → bay đến tọa độ đó
                -- (khi đến nơi boss sẽ stream vào WS)
                local flyDest = target
                    and target:FindFirstChild("HumanoidRootPart")
                    and (target:FindFirstChild("HumanoidRootPart").CFrame * CFrame.new(0, 30, 0))
                    or CFrame.new(bossPos + Vector3.new(0, 30, 0))

                FlyToBlocking(
                    flyDest,
                    function()
                        if Settings.selectedBosses[bossName] == false then return true end
                        if not IsPlayerAlive() then return true end
                        -- Nếu có WS target: dừng khi boss chết
                        if target and target.Parent then
                            local hum = target:FindFirstChild("Humanoid")
                            if hum and hum.Health <= 0 then return true end
                        end
                        return false
                    end
                )

                -- Deselect mid-flight
                if Settings.selectedBosses[bossName] == false then
                    currentBoss = "Switching..."; task.wait(0.1); continue
                end

                -- Player chết mid-flight
                if not IsPlayerAlive() then
                    WaitForRespawn()
                end

                -- Đến nơi rồi → tìm lại trong WS (đã stream vào)
                -- Chờ tối đa 3s để boss stream
                target = FindBossInWS(bossName)
                if not target then
                    task.wait(1)
                    target = FindBossInWS(bossName)
                end
                if not target then
                    task.wait(2)
                    target = FindBossInWS(bossName)
                end
                if not target then
                    killedBosses[bossName] = true; currentBoss = "Scanning..."; task.wait(0.3); continue
                end
                if not target.Parent then
                    killedBosses[bossName] = true; currentBoss = "Scanning..."; task.wait(0.3); continue
                end

                -- ── PHASE 2: HOVER + KILL ─────────────
                AutoEquipMelee()
                AutoHaki()
                FreezeBoss(target)
                StartHover(target)

                local dConn = RunService.Heartbeat:Connect(function()
                    local h  = GetHRP()
                    local bh = target and target:FindFirstChild("HumanoidRootPart")
                    if h and bh then currentDist = (bh.Position - h.Position).Magnitude end
                end)

                local killTimer = 0
                repeat
                    task.wait(0.05)
                    killTimer = killTimer + 0.05

                    if not IsPlayerAlive() then
                        dConn:Disconnect(); StopHover(); StopFly()
                        WaitForRespawn()
                        target = FindBossInWS(bossName)
                        if not target then killedBosses[bossName] = true; break end
                        AutoEquipMelee(); AutoHaki(); FreezeBoss(target); StartHover(target)
                        dConn = RunService.Heartbeat:Connect(function()
                            local h  = GetHRP()
                            local bh = target and target:FindFirstChild("HumanoidRootPart")
                            if h and bh then currentDist = (bh.Position - h.Position).Magnitude end
                        end)
                        killTimer = 0
                    end

                    pcall(function()
                        AutoHaki()
                        AutoEquipMelee()
                        FreezeBoss(target)
                    end)

                until not _G.KaitunRunning
                    or Settings.selectedBosses[bossName] == false
                    or not target.Parent
                    or (target:FindFirstChild("Humanoid") and target.Humanoid.Health <= 0)
                    or killTimer > 120

                dConn:Disconnect()
                StopHover()

                killedBosses[bossName] = true
                currentBoss   = "Switching..."
                currentIsland = ""
                currentDist   = 0
                task.wait(0.3)
            end

            -- Đếm boss còn lại
            local rem = 0
            for _, bd in ipairs(seaBossList) do
                if Settings.selectedBosses[bd.name] ~= false
                    and not killedBosses[bd.name]
                    and FindBossInWS(bd.name) then
                    rem = rem + 1
                end
            end
            if rem == 0 then serverDone = true else task.wait(2) end
        end

        currentBoss   = "Server Hopping..."
        currentIsland = ""
        currentDist   = 0
        StopFly(); StopHover()
        task.wait(0.5)
        Hop()
        task.wait(6)
    end
end)

print("[KaitunBossAll v5] Loaded OK")
