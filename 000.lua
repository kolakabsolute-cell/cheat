-- ============================================================
--  MOBILE CHEF v2.0 (Исправленная, совместимая)
--  Работает: Delta, Hydrogen, Codex, Fluxus, KRNL Mobile
--  Без хуков | Без ESP | Без Aim
-- ============================================================

local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local WS = workspace

local LP = Players.LocalPlayer
local Cam = WS.CurrentCamera

-- ============ STATE ============
local S = {
    SpeedOn = false, Speed = 50,
    JumpOn = false, JumpPow = 100,
    InfJump = false,
    FlyOn = false, FlySpd = 50,
    NoClip = false,
    FullBright = false,
    NoFog = false,
    FOVOn = false, FOV = 70,
    GodMode = false,
    AutoClick = false, ClickRate = 0.1,
}

-- ============ HELPERS ============
local function getChar() return LP.Character end
local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

-- ============ FLY ============
local flyGyro, flyVel = nil, nil

local function flyOn()
    local root = getRoot()
    if not root then return end
    S.FlyOn = true

    flyGyro = Instance.new("BodyGyro")
    flyGyro.MaxTorque = Vector3.new(9e9,9e9,9e9)
    flyGyro.P = 9e4
    flyGyro.CFrame = root.CFrame
    flyGyro.Parent = root

    flyVel = Instance.new("BodyVelocity")
    flyVel.MaxForce = Vector3.new(9e9,9e9,9e9)
    flyVel.Velocity = Vector3.new(0,0,0)
    flyVel.Parent = root

    local hum = getHum()
    if hum then hum.PlatformStand = true end
end

local function flyOff()
    S.FlyOn = false
    if flyGyro then flyGyro:Destroy() flyGyro = nil end
    if flyVel then flyVel:Destroy() flyVel = nil end
    local hum = getHum()
    if hum then hum.PlatformStand = false end
end

-- ============ NOCLIP ============
local ncConn = nil
local function ncStart()
    if ncConn then return end
    S.NoClip = true
    ncConn = RS.Stepped:Connect(function()
        local c = getChar()
        if c then
            for _, p in c:GetDescendants() do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end)
end
local function ncStop()
    S.NoClip = false
    if ncConn then ncConn:Disconnect() ncConn = nil end
    local c = getChar()
    if c then
        for _, p in c:GetDescendants() do
            if p:IsA("BasePart") then p.CanCollide = true end
        end
    end
end

-- ============ FULLBRIGHT ============
local oldBright = Lighting.Brightness
local oldAmbient = Lighting.Ambient
local oldFogEnd = 100000
local effects = {}

local function brightOn()
    S.FullBright = true
    Lighting.Brightness = 2
    Lighting.ClockTime = 14
    Lighting.Ambient = Color3.fromRGB(175,175,175)
    Lighting.OutdoorAmbient = Color3.fromRGB(175,175,175)
    Lighting.GlobalShadows = false

    for _, e in Lighting:GetChildren() do
        if e:IsA("PostEffect") then
            effects[#effects+1] = {e, e.Enabled}
            e.Enabled = false
        end
    end
end

local function brightOff()
    S.FullBright = false
    Lighting.Brightness = oldBright
    Lighting.Ambient = oldAmbient
    Lighting.GlobalShadows = true
    for _, d in effects do
        if d[1] and d[1].Parent then d[1].Enabled = d[2] end
    end
    effects = {}
end

-- ============ GOD MODE ============
local godConn = nil
local function godOn()
    if godConn then return end
    S.GodMode = true
    godConn = RS.Heartbeat:Connect(function()
        local h = getHum()
        if h and h.Health > 0 and h.Health < h.MaxHealth then
            h.Health = h.MaxHealth
        end
    end)
end
local function godOff()
    S.GodMode = false
    if godConn then godConn:Disconnect() godConn = nil end
end

-- ============ ANTI-KB ============
local akConn = nil
local function akOn()
    if akConn then return end
    akConn = RS.Stepped:Connect(function()
        local r = getRoot()
        if r then
            local v = r.Velocity
            r.Velocity = Vector3.new(v.X, math.max(v.Y, -1), v.Z)
        end
    end)
end
local function akOff()
    if akConn then akConn:Disconnect() akConn = nil end
end

-- ============ AUTOCLICK ============
local acConn = nil
local acTime = 0
local function acOn()
    if acConn then return end
    S.AutoClick = true
    acConn = RS.Heartbeat:Connect(function(dt)
        if not S.AutoClick then return end
        acTime = acTime + dt
        if acTime >= S.ClickRate then
            acTime = 0
            pcall(function()
                local vm = game:GetService("VirtualInputManager")
                vm:SendMouseButtonEvent(0,0,0,true,game,0)
                vm:SendMouseButtonEvent(0,0,0,false,game,0)
            end)
        end
    end)
end
local function acOff()
    S.AutoClick = false
    if acConn then acConn:Disconnect() acConn = nil end
end

-- ============ INF JUMP ============
UIS.JumpRequest:Connect(function()
    if not S.InfJump then return end
    local h = getHum()
    local r = getRoot()
    if h and r and h:GetState() == Enum.HumanoidStateType.Freefall then
        r.Velocity = Vector3.new(r.Velocity.X, S.JumpPow, r.Velocity.Z)
    end
end)

-- ============ MAIN LOOP ============
RS.RenderStepped:Connect(function()
    local h = getHum()
    if not h then return end
    if S.SpeedOn then h.WalkSpeed = S.Speed end
    if S.JumpOn then h.JumpPower = S.JumpPow end
    if S.FOVOn then Cam.FieldOfView = S.FOV end
    if S.FlyOn and flyGyro and flyVel then
        flyGyro.CFrame = Cam.CFrame
        local dir = h.MoveDirection
        if dir.Magnitude > 0 then
            flyVel.Velocity = Cam.CFrame:VectorToWorldSpace(Vector3.new(dir.X, 0, dir.Z) * S.FlySpd)
        else
            flyVel.Velocity = Vector3.new(0,0,0)
        end
    end
end)

-- Respawn handler
LP.CharacterAdded:Connect(function()
    task.wait(1)
    if S.SpeedOn then
        local h = getHum(); if h then h.WalkSpeed = S.Speed end
    end
    if S.JumpOn then
        local h = getHum(); if h then h.JumpPower = S.JumpPow end
    end
    if S.FlyOn then flyOn() end
end)

-- ============================================================
--  GUI
-- ============================================================
local sg = Instance.new("ScreenGui")
sg.Name = "MobileChef"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = LP:WaitForChild("PlayerGui")

-- Main
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 260, 0, 400)
main.Position = UDim2.new(0.5, -130, 0.5, -200)
main.BackgroundColor3 = Color3.fromRGB(15,15,25)
main.BackgroundTransparency = 0.05
main.Active = true
main.Draggable = true
main.Parent = sg

Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)

local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(120, 80, 255)
stroke.Thickness = 1.5

-- Title
local title = Instance.new("Frame", main)
title.Size = UDim2.new(1, 0, 0, 36)
title.BackgroundColor3 = Color3.fromRGB(25,25,40)
title.BorderSizePixel = 0
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 10)

local tl = Instance.new("TextLabel", title)
tl.Size = UDim2.new(1, -70, 1, 0)
tl.Position = UDim2.new(0,10,0,0)
tl.BackgroundTransparency = 1
tl.Text = "⚡ CHEF"
tl.TextColor3 = Color3.fromRGB(160,130,255)
tl.TextSize = 16
tl.Font = Enum.Font.GothamBold
tl.TextXAlignment = Enum.TextXAlignment.Left

-- Minimize btn
local minBtn = Instance.new("TextButton", title)
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -65, 0, 3)
minBtn.BackgroundColor3 = Color3.fromRGB(50,50,75)
minBtn.Text = "—"
minBtn.TextColor3 = Color3.new(1,1,1)
minBtn.TextSize = 16
minBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

-- Close btn
local clsBtn = Instance.new("TextButton", title)
clsBtn.Size = UDim2.new(0, 30, 0, 30)
clsBtn.Position = UDim2.new(1, -33, 0, 3)
clsBtn.BackgroundColor3 = Color3.fromRGB(170,40,40)
clsBtn.Text = "✕"
clsBtn.TextColor3 = Color3.new(1,1,1)
clsBtn.TextSize = 14
clsBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", clsBtn).CornerRadius = UDim.new(0, 6)

-- Scroll
local scroll = Instance.new("ScrollingFrame", main)
scroll.Size = UDim2.new(1, -8, 1, -44)
scroll.Position = UDim2.new(0, 4, 0, 40)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness = 3
scroll.ScrollBarImageColor3 = Color3.fromRGB(120,80,255)
scroll.CanvasSize = UDim2.new(0,0,0,0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollingDirection = Enum.ScrollingDirection.Y

local ll = Instance.new("UIListLayout", scroll)
ll.Padding = UDim.new(0, 4)
ll.SortOrder = Enum.SortOrder.LayoutOrder
local pad = Instance.new("UIPadding", scroll)
pad.PaddingLeft = UDim.new(0, 4)
pad.PaddingRight = UDim.new(0, 4)
pad.PaddingBottom = UDim.new(0, 8)

-- ============ UI CREATORS ============
local function mkSection(txt)
    local f = Instance.new("Frame", scroll)
    f.Size = UDim2.new(1, 0, 0, 28)
    f.BackgroundColor3 = Color3.fromRGB(30,30,50)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
    local l = Instance.new("TextLabel", f)
    l.Size = UDim2.new(1, -16, 1, 0)
    l.Position = UDim2.new(0, 10, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = Color3.fromRGB(170,150,255)
    l.TextSize = 13
    l.Font = Enum.Font.GothamBold
    l.TextXAlignment = Enum.TextXAlignment.Left
    return f
end

local function mkToggle(name, default, cb)
    local f = Instance.new("Frame", scroll)
    f.Size = UDim2.new(1, 0, 0, 34)
    f.BackgroundColor3 = Color3.fromRGB(22,22,38)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)

    local l = Instance.new("TextLabel", f)
    l.Size = UDim2.new(1, -60, 1, 0)
    l.Position = UDim2.new(0, 10, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = name
    l.TextColor3 = Color3.fromRGB(200,200,220)
    l.TextSize = 12
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left

    -- switch bg
    local bg = Instance.new("Frame", f)
    bg.Size = UDim2.new(0, 38, 0, 20)
    bg.Position = UDim2.new(1, -48, 0.5, -10)
    bg.BackgroundColor3 = default and Color3.fromRGB(120,80,255) or Color3.fromRGB(50,50,70)
    bg.BorderSizePixel = 0
    Instance.new("UICorner", bg).CornerRadius = UDim.new(1, 0)

    -- switch dot
    local dot = Instance.new("Frame", bg)
    dot.Size = UDim2.new(0, 16, 0, 16)
    dot.Position = default and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    dot.BackgroundColor3 = Color3.new(1,1,1)
    dot.BorderSizePixel = 0
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

    -- clickable
    local btn = Instance.new("TextButton", f)
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""

    local on = default or false
    btn.MouseButton1Click:Connect(function()
        on = not on
        TS:Create(bg, TweenInfo.new(0.15), {BackgroundColor3 = on and Color3.fromRGB(120,80,255) or Color3.fromRGB(50,50,70)}):Play()
        TS:Create(dot, TweenInfo.new(0.15), {Position = on and UDim2.new(1,-18,0.5,-8) or UDim2.new(0,2,0.5,-8)}):Play()
        cb(on)
    end)
end

local function mkSlider(name, minV, maxV, def, cb)
    local f = Instance.new("Frame", scroll)
    f.Size = UDim2.new(1, 0, 0, 48)
    f.BackgroundColor3 = Color3.fromRGB(22,22,38)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)

    local l = Instance.new("TextLabel", f)
    l.Size = UDim2.new(0.65, -10, 0, 18)
    l.Position = UDim2.new(0, 10, 0, 4)
    l.BackgroundTransparency = 1
    l.Text = name
    l.TextColor3 = Color3.fromRGB(200,200,220)
    l.TextSize = 11
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left

    local vl = Instance.new("TextLabel", f)
    vl.Size = UDim2.new(0.3, -10, 0, 18)
    vl.Position = UDim2.new(0.7, 0, 0, 4)
    vl.BackgroundTransparency = 1
    vl.Text = tostring(def)
    vl.TextColor3 = Color3.fromRGB(150,130,255)
    vl.TextSize = 12
    vl.Font = Enum.Font.GothamBold
    vl.TextXAlignment = Enum.TextXAlignment.Right

    local track = Instance.new("Frame", f)
    track.Size = UDim2.new(1, -20, 0, 5)
    track.Position = UDim2.new(0, 10, 0, 32)
    track.BackgroundColor3 = Color3.fromRGB(45,45,65)
    track.BorderSizePixel = 0
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local pct = (def - minV) / (maxV - minV)
    local fill = Instance.new("Frame", track)
    fill.Size = UDim2.new(pct, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(120,80,255)
    fill.BorderSizePixel = 0
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", track)
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new(pct, -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.new(1,1,1)
    knob.BorderSizePixel = 0
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local cur = def
    local function upd(x)
        local ax = track.AbsolutePosition.X
        local aw = track.AbsoluteSize.X
        local r = math.clamp((x - ax) / aw, 0, 1)
        cur = math.floor(minV + (maxV - minV) * r)
        vl.Text = tostring(cur)
        fill.Size = UDim2.new(r, 0, 1, 0)
        knob.Position = UDim2.new(r, -7, 0.5, -7)
        cb(cur)
    end

    local tb = Instance.new("TextButton", track)
    tb.Size = UDim2.new(1, 16, 0, 26)
    tb.Position = UDim2.new(0, -8, 0, -10)
    tb.BackgroundTransparency = 1
    tb.Text = ""

    local drag = false
    tb.MouseButton1Down:Connect(function(x) drag = true; upd(x) end)
    tb.MouseButton1Up:Connect(function() drag = false end)
    UIS.InputChanged:Connect(function(inp)
        if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            upd(inp.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end)
end

local function mkBtn(name, cb)
    local f = Instance.new("Frame", scroll)
    f.Size = UDim2.new(1, 0, 0, 32)
    f.BackgroundColor3 = Color3.fromRGB(40,30,70)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
    local b = Instance.new("TextButton", f)
    b.Size = UDim2.new(1, 0, 1, 0)
    b.BackgroundTransparency = 1
    b.Text = name
    b.TextColor3 = Color3.fromRGB(190,170,255)
    b.TextSize = 12
    b.Font = Enum.Font.GothamBold
    b.MouseButton1Click:Connect(function()
        TS:Create(f, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(120,80,255)}):Play()
        task.wait(0.12)
        TS:Create(f, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(40,30,70)}):Play()
        cb()
    end)
end

-- ============ BUILD MENU ============
mkSection("🏃 Movement")
mkToggle("Speed", false, function(v) S.SpeedOn = v local h = getHum() if h then h.WalkSpeed = v and S.Speed or 16 end end)
mkSlider("Speed Value", 16, 500, 50, function(v) S.Speed = v if S.SpeedOn then local h = getHum() if h then h.WalkSpeed = v end end end)
mkToggle("Jump", false, function(v) S.JumpOn = v local h = getHum() if h then h.JumpPower = v and S.JumpPow or 50 end end)
mkSlider("Jump Power", 0, 500, 100, function(v) S.JumpPow = v if S.JumpOn then local h = getHum() if h then h.JumpPower = v end end end)
mkToggle("Inf Jump", false, function(v) S.InfJump = v end)
mkToggle("Fly", false, function(v) v and flyOn() or flyOff() end)
mkSlider("Fly Speed", 10, 500, 50, function(v) S.FlySpd = v end)
mkToggle("Noclip", false, function(v) v and ncStart() or ncStop() end)

mkSection("👁 Visual")
mkToggle("Fullbright", false, function(v) v and brightOn() or brightOff() end)
mkToggle("No Fog", false, function(v)
    S.NoFog = v
    local f = Lighting:FindFirstChild("Fog")
    if f then f.FogEnd = v and 9e9 or oldFogEnd end
end)
mkToggle("Custom FOV", false, function(v)
    S.FOVOn = v
    Cam.FieldOfView = v and S.FOV or 70
end)
mkSlider("FOV Value", 30, 120, 70, function(v) S.FOV = v if S.FOVOn then Cam.FieldOfView = v end end)

mkSection("👤 Player")
mkToggle("God Mode", false, function(v) v and godOn() or godOff() end)
mkToggle("Anti Knockback", false, function(v) v and akOn() or akOff() end)

mkSection("⚙️ Other")
mkToggle("Auto Clicker", false, function(v) v and acOn() or acOff() end)
mkSlider("Click Rate (×100)", 5, 100, 10, function(v) S.ClickRate = v/100 end)
mkBtn("Teleport Up (Y+200)", function()
    local r = getRoot(); if r then r.CFrame = r.CFrame + Vector3.new(0,200,0) end
end)
mkBtn("Respawn", function()
    local c = getChar(); if c then c:BreakJoints() end
end)
mkBtn("Disable ALL", function()
    S.SpeedOn = false; S.JumpOn = false; S.InfJump = false; S.GodMode = false
    flyOff(); ncStop(); brightOff(); godOff(); akOff(); acOff()
    S.FOVOn = false; Cam.FieldOfView = 70
    local h = getHum()
    if h then h.WalkSpeed = 16; h.JumpPower = 50 end
    local f = Lighting:FindFirstChild("Fog")
    if f then f.FogEnd = oldFogEnd end
end)

-- ============ MINIMIZE / CLOSE ============
local mini = false
minBtn.MouseButton1Click:Connect(function()
    mini = not mini
    TS:Create(main, TweenInfo.new(0.25), {Size = mini and UDim2.new(0,260,0,36) or UDim2.new(0,260,0,400)}):Play()
    scroll.Visible = not mini
end)

clsBtn.MouseButton1Click:Connect(function()
    -- Показываем кнопку возврата
    local tb = Instance.new("TextButton", sg)
    tb.Size = UDim2.new(0, 40, 0, 40)
    tb.Position = UDim2.new(0, 5, 0, 5)
    tb.BackgroundColor3 = Color3.fromRGB(120,80,255)
    tb.Text = "C"
    tb.TextColor3 = Color3.new(1,1,1)
    tb.TextSize = 18
    tb.Font = Enum.Font.GothamBold
    tb.Active = true
    Instance.new("UICorner", tb).CornerRadius = UDim.new(1, 0)

    local tb2 = Instance.new("TextButton", tb)
    tb2.Size = UDim2.new(1,0,1,0)
    tb2.BackgroundTransparency = 1
    tb2.Text = ""
    tb2.MouseButton1Click:Connect(function()
        main.Visible = true
        tb:Destroy()
    end)

    -- прячем main
    main.Size = UDim2.new(0, 0, 0, 0)
    task.wait(0.2)
    main.Visible = false
end)

print("[CHEF v2] Loaded! Tap menu to use.")
