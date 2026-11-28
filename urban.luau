-- ============================================================
-- LISHSCRIPT v2 | SLIDER + MOBILE BYPASS
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local LP = Players.LocalPlayer
local Cam = Workspace.CurrentCamera

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Cam = Workspace.CurrentCamera
end)

-- STATE & CONFIG
local S = {
    AimAssist = false, AimStrength = 50, AimPart = "Head", 
    ShowFOV = false, FOVSize = 150, 
    ESPBox = false, ESPHealth = false, ESPName = false, ESPDist = false,
    ESPMaxDist = 1000, ESPColor = Color3.fromRGB(255, 255, 255),
    PotatoMode = false
}

local UI_BG = Color3.fromRGB(24, 25, 28)
local UI_PANEL = Color3.fromRGB(32, 34, 38)
local UI_DEEP = Color3.fromRGB(16, 17, 20)
local UI_TEXT = Color3.fromRGB(210, 210, 210)
local UI_SUBTEXT = Color3.fromRGB(120, 125, 135)
local UI_ACCENT = Color3.fromRGB(0, 255, 100)

local function GetRoot(c) return c and c:FindFirstChild("HumanoidRootPart") end
local function GetHum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function Alive(c) local h=GetHum(c) return h~=nil and h.Health>0 end

local myRoot = nil
RunService.Heartbeat:Connect(function()
    myRoot = LP.Character and GetRoot(LP.Character)
end)

local PlayerSet = {}
local function WatchPlayer(p)
    if p.Character then PlayerSet[p.Character] = true end
    p.CharacterAdded:Connect(function(c) PlayerSet[c] = true end)
    p.CharacterRemoving:Connect(function(c) PlayerSet[c] = nil end)
end
for _, p in pairs(Players:GetPlayers()) do WatchPlayer(p) end
Players.PlayerAdded:Connect(WatchPlayer)

local function IsInSafeZone(char)
    if not char then return false end
    if char:FindFirstChildOfClass("ForceField") then return true end
    local ok, isSafe = pcall(function() return char:GetAttribute("InSafeZone") end)
    return ok and isSafe or false
end

local function HasClearLOS(from, to, ignoreList)
    if not from or not to then return false end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = ignoreList or {}
    local ok, result = pcall(function() return Workspace:Raycast(from, to - from, rp) end)
    if not ok or not result then return true end
    if not result.Instance.CanCollide then return true end
    return false
end

pcall(function()
    local old = LP.PlayerGui:FindFirstChild("LISHSCRIPT_MOBILE")
    if old then old:Destroy() end
    local oldCore = game:GetService("CoreGui"):FindFirstChild("LISHSCRIPT_MOBILE")
    if oldCore then oldCore:Destroy() end
end)

-- GUI SETUP
local Gui = Instance.new("ScreenGui")
Gui.Name = "LISHSCRIPT_MOBILE"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 999
pcall(function() Gui.Parent = game:GetService("CoreGui") end)
if not Gui.Parent then Gui.Parent = LP:WaitForChild("PlayerGui") end

local F = Instance.new("Frame")
F.Size = UDim2.new(0.9, 0, 0.75, 0) 
F.Position = UDim2.new(0.5, 0, 0.5, 0)
F.AnchorPoint = Vector2.new(0.5, 0.5)
F.BackgroundColor3 = UI_BG
F.BackgroundTransparency = 0.05
F.BorderSizePixel = 0
F.ZIndex = 10
F.Parent = Gui
Instance.new("UICorner", F).CornerRadius = UDim.new(0, 12)

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 45)
TopBar.BackgroundColor3 = UI_PANEL
TopBar.BorderSizePixel = 0
TopBar.ZIndex = 11
TopBar.Parent = F
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = "LishScript v2"
title.TextColor3 = UI_TEXT
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 12
title.Parent = TopBar

local hideBtn = Instance.new("TextButton")
hideBtn.Size = UDim2.new(0, 35, 0, 35)
hideBtn.Position = UDim2.new(1, -45, 0.5, -17.5)
hideBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
hideBtn.Text = "X"
hideBtn.TextColor3 = Color3.fromRGB(255,255,255)
hideBtn.Font = Enum.Font.GothamBold
hideBtn.ZIndex = 12
hideBtn.Parent = TopBar
Instance.new("UICorner", hideBtn).CornerRadius = UDim.new(0, 6)

local TabContainer = Instance.new("Frame")
TabContainer.Size = UDim2.new(1, 0, 0, 35)
TabContainer.Position = UDim2.new(0, 0, 0, 45)
TabContainer.BackgroundColor3 = UI_DEEP
TabContainer.BorderSizePixel = 0
TabContainer.ZIndex = 11
TabContainer.Parent = F

local Pages = {}
local TabBtns = {}

local function SwitchTab(idx)
    for i, page in ipairs(Pages) do
        page.Visible = (i == idx)
        if i == idx then
            TweenService:Create(TabBtns[i], TweenInfo.new(0.2), {TextColor3 = UI_TEXT, BackgroundColor3 = UI_PANEL}):Play()
        else
            TweenService:Create(TabBtns[i], TweenInfo.new(0.2), {TextColor3 = UI_SUBTEXT, BackgroundColor3 = UI_DEEP}):Play()
        end
    end
end

local tabs = {"AIM", "ESP", "SETTINGS"}
for i, name in ipairs(tabs) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1/3, 0, 1, 0)
    btn.Position = UDim2.new((i-1)/3, 0, 0, 0)
    btn.BackgroundColor3 = (i==1) and UI_PANEL or UI_DEEP
    btn.Text = name
    btn.TextColor3 = (i==1) and UI_TEXT or UI_SUBTEXT
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.BorderSizePixel = 0
    btn.ZIndex = 12
    btn.Parent = TabContainer
    btn.MouseButton1Click:Connect(function() SwitchTab(i) end)
    TabBtns[i] = btn
    
    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, -20, 1, -95)
    page.Position = UDim2.new(0, 10, 0, 90)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 3
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.ZIndex = 11
    page.Visible = (i==1)
    page.Parent = F
    Pages[i] = page
end

local yPos = {0, 0, 0}

-- ===== SLIDER FUNCTION =====
local function CreateSlider(pageIdx, text, min, max, stateKey)
    local y = yPos[pageIdx]
    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 0, 65)
    bg.Position = UDim2.new(0, 0, 0, y)
    bg.BackgroundColor3 = UI_PANEL
    bg.BorderSizePixel = 0
    bg.ZIndex = 12
    bg.Parent = Pages[pageIdx]
    Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 8)
    
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 15, 0, 5)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = UI_TEXT
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 13
    lbl.Parent = bg

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(0, 50, 0, 20)
    valLbl.Position = UDim2.new(1, -65, 0, 5)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = tostring(S[stateKey]) .. "%"
    valLbl.TextColor3 = UI_ACCENT
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 13
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.ZIndex = 13
    valLbl.Parent = bg

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -30, 0, 6)
    track.Position = UDim2.new(0, 15, 0, 40)
    track.BackgroundColor3 = UI_DEEP
    track.BorderSizePixel = 0
    track.ZIndex = 13
    track.Parent = bg
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    local initialPct = (S[stateKey] - min) / (max - min)
    fill.Size = UDim2.new(initialPct, 0, 1, 0)
    fill.BackgroundColor3 = UI_ACCENT
    fill.BorderSizePixel = 0
    fill.ZIndex = 14
    fill.Parent = track
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(initialPct, 0, 0.5, 0)
    knob.BackgroundColor3 = UI_TEXT
    knob.BorderSizePixel = 0
    knob.ZIndex = 15
    knob.Parent = track
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 1, 0)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.ZIndex = 16
    hit.Parent = bg

    local dragging = false
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local mx = input.Position.X - hit.AbsolutePosition.X
            local pct = math.clamp(mx / hit.AbsoluteSize.X, 0, 1)
            local v = min + (pct * (max - min))
            v = math.floor(v)
            
            S[stateKey] = v
            valLbl.Text = tostring(v) .. "%"
            fill.Size = UDim2.new(pct, 0, 1, 0)
            knob.Position = UDim2.new(pct, 0, 0.5, 0)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    
    yPos[pageIdx] = yPos[pageIdx] + 75
end

local function CreateToggle(pageIdx, text, stateKey)
    local y = yPos[pageIdx]
    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 0, 45)
    bg.Position = UDim2.new(0, 0, 0, y)
    bg.BackgroundColor3 = UI_PANEL
    bg.BorderSizePixel = 0
    bg.ZIndex = 12
    bg.Parent = Pages[pageIdx]
    Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 8)
    
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 1, 0)
    lbl.Position = UDim2.new(0, 15, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = UI_SUBTEXT
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 13
    lbl.Parent = bg

    local ind = Instance.new("Frame")
    ind.Size = UDim2.new(0, 4, 0, 20)
    ind.Position = UDim2.new(0, 0, 0.5, -10)
    ind.BackgroundColor3 = UI_SUBTEXT
    ind.BorderSizePixel = 0
    ind.ZIndex = 13
    ind.Parent = bg
    Instance.new("UICorner", ind).CornerRadius = UDim.new(0, 4)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.ZIndex = 14
    btn.Parent = bg

    local function updateUI()
        if S[stateKey] then
            lbl.TextColor3 = UI_TEXT
            ind.BackgroundColor3 = UI_ACCENT
            bg.BackgroundColor3 = Color3.fromRGB(40, 44, 48)
        else
            lbl.TextColor3 = UI_SUBTEXT
            ind.BackgroundColor3 = UI_SUBTEXT
            bg.BackgroundColor3 = UI_PANEL
        end
    end

    btn.MouseButton1Click:Connect(function()
        S[stateKey] = not S[stateKey]
        updateUI()
    end)
    updateUI()
    yPos[pageIdx] = yPos[pageIdx] + 55
end

local function CreateSelector(pageIdx, text, stateKey, options)
    local y = yPos[pageIdx]
    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 0, 45)
    bg.Position = UDim2.new(0, 0, 0, y)
    bg.BackgroundColor3 = UI_PANEL
    bg.BorderSizePixel = 0
    bg.ZIndex = 12
    bg.Parent = Pages[pageIdx]
    Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 8)
    
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.5, -10, 1, 0)
    lbl.Position = UDim2.new(0, 15, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = UI_TEXT
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 13
    lbl.Parent = bg

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.5, -15, 0, 30)
    btn.Position = UDim2.new(0.5, 0, 0.5, -15)
    btn.BackgroundColor3 = UI_DEEP
    btn.Text = tostring(S[stateKey])
    btn.TextColor3 = UI_ACCENT
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.ZIndex = 14
    btn.Parent = bg
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local optIndex = 1
    for i, v in ipairs(options) do if v == S[stateKey] then optIndex = i break end end

    btn.MouseButton1Click:Connect(function()
        optIndex = optIndex + 1
        if optIndex > #options then optIndex = 1 end
        S[stateKey] = options[optIndex]
        btn.Text = tostring(S[stateKey])
    end)
    yPos[pageIdx] = yPos[pageIdx] + 55
end

-- ===== TAB 1: AIM =====
CreateToggle(1, "Aim Assist", "AimAssist")
CreateSlider(1, "Aim Strength", 0, 100, "AimStrength")
CreateSlider(1, "FOV Radius", 50, 500, "FOVSize")
CreateToggle(1, "Show FOV", "ShowFOV")
CreateSelector(1, "Target Part", "AimPart", {"Head", "Torso", "Neck", "Random"})

-- ===== TAB 2: ESP =====
CreateToggle(2, "ESP Box", "ESPBox")
CreateToggle(2, "ESP Health", "ESPHealth")
CreateToggle(2, "ESP Name", "ESPName")
CreateToggle(2, "ESP Distance", "ESPDist")
CreateSelector(2, "ESP Color", "ESPColor", {Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 50, 50), Color3.fromRGB(50, 255, 50), Color3.fromRGB(50, 50, 255)})

-- ===== TAB 3: SETTINGS =====
CreateToggle(3, "Potato Graphics", "PotatoMode")

local FloatBtn = Instance.new("TextButton")
FloatBtn.Size = UDim2.new(0, 50, 0, 50)
FloatBtn.Position = UDim2.new(1, -70, 0.5, 0)
FloatBtn.BackgroundColor3 = UI_PANEL
FloatBtn.Text = "L"
FloatBtn.TextColor3 = UI_ACCENT
FloatBtn.Font = Enum.Font.GothamBold
FloatBtn.TextSize = 18
FloatBtn.BorderSizePixel = 0
FloatBtn.Active = true
FloatBtn.Draggable = true
FloatBtn.ZIndex = 100
FloatBtn.Parent = Gui
Instance.new("UICorner", FloatBtn).CornerRadius = UDim.new(1, 0)

hideBtn.MouseButton1Click:Connect(function() F.Visible = false FloatBtn.Visible = true end)
FloatBtn.MouseButton1Click:Connect(function() F.Visible = true FloatBtn.Visible = false end)

local fovFrame = Instance.new("Frame")
fovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
fovFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
fovFrame.BackgroundTransparency = 1
fovFrame.Visible = false
fovFrame.ZIndex = 5
fovFrame.Parent = Gui
Instance.new("UICorner", fovFrame).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", fovFrame)
fovStroke.Color = UI_TEXT
fovStroke.Thickness = 1

local originalLighting = {}
local function TogglePotatoMode()
    if S.PotatoMode then
        originalLighting.GlobalShadows = Lighting.GlobalShadows
        originalLighting.FogEnd = Lighting.FogEnd
        originalLighting.Brightness = Lighting.Brightness
        
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1000
        Lighting.Brightness = 2
        
        for _, v in pairs(Workspace:GetDescendants()) do
            if v:IsA("BasePart") and v.Material ~= Enum.Material.SmoothPlastic then
                pcall(function() v.Material = Enum.Material.SmoothPlastic end)
            end
        end
    else
        if originalLighting.GlobalShadows ~= nil then
            Lighting.GlobalShadows = originalLighting.GlobalShadows
            Lighting.FogEnd = originalLighting.FogEnd
            Lighting.Brightness = originalLighting.Brightness
        end
    end
end

local ESPFolder = Instance.new("Folder", Gui)
local ESPObjects = {}

local function CreateESP(char)
    if ESPObjects[char] then return ESPObjects[char] end
    local bbg = Instance.new("BillboardGui")
    bbg.Adornee = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    bbg.Size = UDim2.new(0, 200, 0, 60)
    bbg.StudsOffset = Vector3.new(0, 2.5, 0)
    bbg.AlwaysOnTop = true
    bbg.Parent = ESPFolder
    
    local nameLbl = Instance.new("TextLabel", bbg)
    nameLbl.Size = UDim2.new(1, 0, 0.35, 0)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = char.Name
    nameLbl.TextStrokeTransparency = 0
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 14
    
    local healthLbl = Instance.new("TextLabel", bbg)
    healthLbl.Size = UDim2.new(1, 0, 0.35, 0)
    healthLbl.Position = UDim2.new(0, 0, 0.35, 0)
    healthLbl.BackgroundTransparency = 1
    healthLbl.TextStrokeTransparency = 0
    healthLbl.Font = Enum.Font.GothamBold
    healthLbl.TextSize = 12

    local distLbl = Instance.new("TextLabel", bbg)
    distLbl.Size = UDim2.new(1, 0, 0.3, 0)
    distLbl.Position = UDim2.new(0, 0, 0.7, 0)
    distLbl.BackgroundTransparency = 1
    distLbl.TextStrokeTransparency = 0
    distLbl.Font = Enum.Font.GothamMedium
    distLbl.TextSize = 11

    local box = Instance.new("Frame", bbg)
    box.Size = UDim2.new(1, 0, 1, 0)
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 2
    box.Visible = false
    
    local data = {bbg=bbg, name=nameLbl, health=healthLbl, dist=distLbl, box=box}
    ESPObjects[char] = data
    return data
end

RunService.RenderStepped:Connect(function()
    if not Cam then return end
    
    fovFrame.Visible = S.ShowFOV
    fovFrame.Size = UDim2.new(0, S.FOVSize * 2, 0, S.FOVSize * 2)
    if S.PotatoMode and tick() % 5 < 0.1 then TogglePotatoMode() end
    
    for char, data in pairs(ESPObjects) do
        if not char.Parent or not Alive(char) or char == LP.Character or IsInSafeZone(char) then
            data.bbg:Destroy()
            ESPObjects[char] = nil
        end
    end
    
    for char in pairs(PlayerSet) do
        if char.Parent and Alive(char) and char ~= LP.Character and not IsInSafeZone(char) then
            local root = GetRoot(char)
            if root and myRoot then
                local dist = (myRoot.Position - root.Position).Magnitude
                if dist <= S.ESPMaxDist then
                    local data = CreateESP(char)
                    data.name.Visible = S.ESPName
                    data.health.Visible = S.ESPHealth
                    data.dist.Visible = S.ESPDist
                    data.box.Visible = S.ESPBox
                    
                    if S.ESPHealth then
                        local hum = GetHum(char)
                        if hum then data.health.Text = math.floor(hum.Health) .. " HP" end
                    end
                    if S.ESPDist then data.dist.Text = "[" .. math.floor(dist) .. "m]" end
                    
                    data.name.TextColor3 = S.ESPColor
                    data.health.TextColor3 = S.ESPColor
                    data.dist.TextColor3 = S.ESPColor
                    data.box.BorderColor3 = S.ESPColor
                    
                    data.bbg.Adornee = char:FindFirstChild("Head") or root
                elseif ESPObjects[char] then
                    ESPObjects[char].bbg.Enabled = false
                end
            end
        end
    end
end)

RunService.RenderStepped:Connect(function()
    if not S.AimAssist or not myRoot or not Cam then return end
    
    local closest = nil
    local shortestDist = S.FOVSize
    local center = Cam.ViewportSize / 2
    
    for char in pairs(PlayerSet) do
        if char.Parent and Alive(char) and char ~= LP.Character and not IsInSafeZone(char) then
            local partName = S.AimPart
            if partName == "Random" then
                local parts = {"Head", "UpperTorso", "LowerTorso"}
                partName = parts[math.random(1, #parts)]
            end
            local targetPart = char:FindFirstChild(partName)
            
            local root = GetRoot(char)
            if targetPart and root then
                local dist = (myRoot.Position - root.Position).Magnitude
                if dist <= S.ESPMaxDist then
                    local screenPos, onScreen = Cam:WorldToViewportPoint(targetPart.Position)
                    if onScreen then
           
