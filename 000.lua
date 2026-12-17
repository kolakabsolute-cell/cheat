--=========================================================
--   CHEF v5.2  |  DELTA  |  ПОЛНЫЙ, БЕЗОПАСНЫЙ
--   Fix: пустое меню (Instance.new с 2 аргументами)
--=========================================================

local LP  = game:GetService("Players").LocalPlayer
local PG  = LP:WaitForChild("PlayerGui")
local RS  = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS  = game:GetService("TweenService")
local LG  = game:GetService("Lighting")
local Cam = workspace.CurrentCamera

print("[CHEF] запуск...")

--=== чистка старых GUI ===
for _, n in {"ChefV5","ChefV52","ChefV41","ChefV4","ChefMenu","Test","TestGui"} do
    local o = PG:FindFirstChild(n)
    if o then o:Destroy() end
end

--=== хелперы ===
local function chr()  return LP.Character end
local function hum()
    local c = chr()
    if not c then return nil end
    return c:FindFirstChildOfClass("Humanoid")
end
local function root()
    local c = chr()
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart")
end

--=== настройки ===
local CFG = { speed=50, jump=100, flyspd=50, fov=70, click=0.05 }

--=== состояние ===
local C = {}
local flags = {}
local function stop(k)
    if C[k] then pcall(function() C[k]:Disconnect() end); C[k]=nil end
    flags[k] = false
end

--=========================================================
--   ЧИТЫ
--=========================================================
local F = {}

F.Speed = {
    on = function()
        flags.Speed = true
        C.Speed = RS.RenderStepped:Connect(function()
            local h = hum(); if h then h.WalkSpeed = CFG.speed end
        end)
    end,
    off = function()
        stop("Speed"); local h=hum(); if h then h.WalkSpeed = 16 end
    end
}

F.Jump = {
    on = function()
        flags.Jump = true
        C.Jump = RS.RenderStepped:Connect(function()
            local h = hum()
            if h then
                if h.UseJumpPower then h.JumpPower = CFG.jump
                else h.JumpHeight = CFG.jump / 2 end
            end
        end)
    end,
    off = function()
        stop("Jump"); local h=hum()
        if h then
            if h.UseJumpPower then h.JumpPower = 50 else h.JumpHeight = 7.2 end
        end
    end
}

F.InfJump = {
    on = function()
        flags.InfJump = true
        C.InfJump = UIS.JumpRequest:Connect(function()
            local h, r = hum(), root()
            if h and r and h:GetState()==Enum.HumanoidStateType.Freefall then
                local v = r.AssemblyLinearVelocity
                r.AssemblyLinearVelocity = Vector3.new(v.X, CFG.jump, v.Z)
            end
        end)
    end,
    off = function() stop("InfJump") end
}

F.Fly = {
    on = function()
        flags.Fly = true
        local h = hum(); if h then h.PlatformStand = true end
        C.Fly = RS.Heartbeat:Connect(function(dt)
            local h, r = hum(), root()
            if not h or not r then return end
            local m = h.MoveDirection
            local t = Vector3.new(0,0,0)
            if m.Magnitude > 0.01 then
                t = Cam.CFrame.RightVector * m.X * CFG.flyspd
                  + Cam.CFrame.LookVector * m.Z * CFG.flyspd
            end
            local g = Vector3.new(0, workspace.Gravity * dt, 0)
            r.AssemblyLinearVelocity = r.AssemblyLinearVelocity:Lerp(t + g, 0.25)
        end)
    end,
    off = function()
        stop("Fly"); local h=hum(); if h then h.PlatformStand = false end
    end
}

F.Noclip = {
    on = function()
        flags.Noclip = true
        C.Noclip = RS.Stepped:Connect(function()
            local c = chr(); if not c then return end
            for _, p in c:GetDescendants() do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end)
    end,
    off = function()
        stop("Noclip")
        local c = chr()
        if c then
            for _, p in c:GetDescendants() do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end
    end
}

local savedL = nil
F.Fullbright = {
    on = function()
        flags.Fullbright = true
        savedL = {LG.Brightness, LG.ClockTime, LG.Ambient,
                  LG.OutdoorAmbient, LG.GlobalShadows, LG.FogEnd}
        LG.Brightness = 2
        LG.ClockTime = 14
        LG.Ambient = Color3.fromRGB(175,175,175)
        LG.OutdoorAmbient = Color3.fromRGB(175,175,175)
        LG.GlobalShadows = false
        LG.FogEnd = 9e9
        for _, e in LG:GetChildren() do
            if e:IsA("PostEffect") then pcall(function() e.Enabled = false end) end
        end
    end,
    off = function()
        flags.Fullbright = false
        if savedL then
            LG.Brightness     = savedL[1]
            LG.ClockTime      = savedL[2]
            LG.Ambient        = savedL[3]
            LG.OutdoorAmbient = savedL[4]
            LG.GlobalShadows  = savedL[5]
            LG.FogEnd         = savedL[6]
            savedL = nil
        end
        for _, e in LG:GetChildren() do
            if e:IsA("PostEffect") then pcall(function() e.Enabled = true end) end
        end
    end
}

F.NoFog = {
    on  = function() flags.NoFog = true; LG.FogEnd = 9e9 end,
    off = function() flags.NoFog = false; LG.FogEnd = 100000 end
}

F.FOV = {
    on = function()
        flags.FOV = true
        C.FOV = RS.RenderStepped:Connect(function()
            Cam.FieldOfView = CFG.fov
        end)
    end,
    off = function() stop("FOV"); Cam.FieldOfView = 70 end
}

F.GodMode = {
    on = function()
        flags.GodMode = true
        C.GodMode = RS.Heartbeat:Connect(function()
            local h = hum()
            if h and h.Health > 0 and h.Health < h.MaxHealth then
                h.Health = h.MaxHealth
            end
        end)
    end,
    off = function() stop("GodMode") end
}

F.AntiKB = {
    on = function()
        flags.AntiKB = true
        C.AntiKB = RS.Heartbeat:Connect(function()
            local r = root(); if not r then return end
            local v = r.AssemblyLinearVelocity
            if v.Y > 80 or v.Y < -150 then
                r.AssemblyLinearVelocity = Vector3.new(v.X, math.clamp(v.Y,-150,80), v.Z)
            end
        end)
    end,
    off = function() stop("AntiKB") end
}

F.AutoClick = {
    on = function()
        flags.AutoClick = true
        local ok, VIM = pcall(function() return game:GetService("VirtualInputManager") end)
        if not ok then VIM = nil end
        local t = 0
        C.AutoClick = RS.Heartbeat:Connect(function(dt)
            t = t + dt
            if t >= CFG.click then
                t = 0
                if VIM then
                    pcall(function()
                        VIM:SendMouseButtonEvent(0,0,0,true,game,0)
                        VIM:SendMouseButtonEvent(0,0,0,false,game,0)
                    end)
                end
            end
        end)
    end,
    off = function() stop("AutoClick") end
}

--=========================================================
--   GUI  (везде явный .Parent =)
--=========================================================
local SG = Instance.new("ScreenGui")
SG.Name = "ChefV52"
SG.ResetOnSpawn = false
SG.DisplayOrder = 999
SG.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
SG.Parent = PG
print("[CHEF] ScreenGui готов")

-- КНОПКА
local TB = Instance.new("TextButton")
TB.Size = UDim2.new(0, 54, 0, 54)
TB.Position = UDim2.new(0, 8, 0, 60)
TB.BackgroundColor3 = Color3.fromRGB(120, 85, 255)
TB.Text = "CHEF"
TB.TextColor3 = Color3.new(1,1,1)
TB.TextSize = 13
TB.Font = Enum.Font.GothamBold
TB.Active = true
TB.AutoButtonColor = false
TB.Parent = SG
local TBc = Instance.new("UICorner")
TBc.CornerRadius = UDim.new(1, 0)
TBc.Parent = TB

-- ОКНО
local WIN = Instance.new("Frame")
WIN.Size = UDim2.new(0, 215, 0, 400)
WIN.Position = UDim2.new(0, 70, 0, 60)
WIN.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
WIN.Active = true
WIN.Visible = true
WIN.Parent = SG
local Wc = Instance.new("UICorner")
Wc.CornerRadius = UDim.new(0, 10)
Wc.Parent = WIN
local Ws = Instance.new("UIStroke")
Ws.Color = Color3.fromRGB(130, 95, 255)
Ws.Thickness = 2
Ws.Parent = WIN

-- ШАПКА
local HDR = Instance.new("Frame")
HDR.Size = UDim2.new(1, 0, 0, 30)
HDR.BackgroundColor3 = Color3.fromRGB(30, 26, 52)
HDR.BorderSizePixel = 0
HDR.Parent = WIN
local Hc = Instance.new("UICorner")
Hc.CornerRadius = UDim.new(0, 10)
Hc.Parent = HDR
local HL = Instance.new("TextLabel")
HL.Size = UDim2.new(1, -20, 1, 0)
HL.Position = UDim2.new(0, 10, 0, 0)
HL.BackgroundTransparency = 1
HL.Text = "CHEF v5"
HL.TextColor3 = Color3.fromRGB(190, 165, 255)
HL.TextSize = 14
HL.Font = Enum.Font.GothamBold
HL.TextXAlignment = Enum.TextXAlignment.Left
HL.Parent = HDR

-- СПИСОК
local SC = Instance.new("ScrollingFrame")
SC.Size = UDim2.new(1, -10, 1, -38)
SC.Position = UDim2.new(0, 5, 0, 34)
SC.BackgroundTransparency = 1
SC.ScrollBarThickness = 3
SC.ScrollBarImageColor3 = Color3.fromRGB(130, 95, 255)
SC.CanvasSize = UDim2.new(0, 0, 0, 0)
SC.AutomaticCanvasSize = Enum.AutomaticSize.None
SC.ScrollingDirection = Enum.ScrollingDirection.Y
SC.Parent = WIN

local LL = Instance.new("UIListLayout")
LL.Padding = UDim.new(0, 4)
LL.SortOrder = Enum.SortOrder.LayoutOrder
LL.Parent = SC

local PDP = Instance.new("UIPadding")
PDP.PaddingLeft  = UDim.new(0, 2)
PDP.PaddingRight = UDim.new(0, 2)
PDP.PaddingBottom = UDim.new(0, 8)
PDP.Parent = SC

-- ручной пересчёт высоты списка (надёжнее AutomaticCanvasSize)
task.spawn(function()
    while SG.Parent do
        pcall(function()
            local h = LL.AbsoluteContentSize.Y + 14
            if SC.CanvasSize.Y.Offset ~= math.floor(h) then
                SC.CanvasSize = UDim2.new(0, 0, 0, math.floor(h))
            end
        end)
        task.wait(0.2)
    end
end)

--=========================================================
--   ПЕРЕТАСКИВАНИЕ
--=========================================================
local dBtn, bS, bP, bMoved = false, nil, nil, false
local dWin, wS, wP = false, nil, nil

TB.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1
    or i.UserInputType==Enum.UserInputType.Touch then
        dBtn = true; bS = i.Position; bP = TB.Position; bMoved = false
    end
end)
HDR.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1
    or i.UserInputType==Enum.UserInputType.Touch then
        dWin = true; wS = i.Position; wP = WIN.Position
    end
end)
UIS.InputChanged:Connect(function(i)
    local ty = i.UserInputType
    if ty==Enum.UserInputType.MouseMovement or ty==Enum.UserInputType.Touch then
        if dBtn then
            local d = i.Position - bS
            if math.abs(d.X)>7 or math.abs(d.Y)>7 then bMoved = true end
            TB.Position = UDim2.new(bP.X.Scale, bP.X.Offset+d.X, bP.Y.Scale, bP.Y.Offset+d.Y)
        elseif dWin then
            local d = i.Position - wS
            WIN.Position = UDim2.new(wP.X.Scale, wP.X.Offset+d.X, wP.Y.Scale, wP.Y.Offset+d.Y)
        end
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1
    or i.UserInputType==Enum.UserInputType.Touch then
        dBtn = false; dWin = false
    end
end)
TB.MouseButton1Click:Connect(function()
    if bMoved then return end
    WIN.Visible = not WIN.Visible
    TB.BackgroundColor3 = WIN.Visible and Color3.fromRGB(165,140,255) or Color3.fromRGB(90,60,200)
end)

--=========================================================
--   ЭЛЕМЕНТЫ
--=========================================================
local function sec(txt)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 22)
    f.BackgroundColor3 = Color3.fromRGB(45, 35, 85)
    f.BorderSizePixel = 0
    f.Parent = SC
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5); c.Parent = f
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -12, 1, 0)
    l.Position = UDim2.new(0, 7, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = Color3.fromRGB(200, 185, 255)
    l.TextSize = 12
    l.Font = Enum.Font.GothamBold
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f
    return f
end

local toggleRefs = {}

local function tog(name, key)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 30)
    f.BackgroundColor3 = Color3.fromRGB(24, 24, 40)
    f.BorderSizePixel = 0
    f.Parent = SC
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5); c.Parent = f

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -52, 1, 0)
    l.Position = UDim2.new(0, 9, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = name
    l.TextColor3 = Color3.fromRGB(225, 225, 240)
    l.TextSize = 13
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(0, 34, 0, 18)
    bg.Position = UDim2.new(1, -42, 0.5, -9)
    bg.BackgroundColor3 = Color3.fromRGB(55, 55, 80)
    bg.BorderSizePixel = 0
    bg.Parent = f
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(1, 0); bc.Parent = bg

    local dt = Instance.new("Frame")
    dt.Size = UDim2.new(0, 14, 0, 14)
    dt.Position = UDim2.new(0, 2, 0.5, -7)
    dt.BackgroundColor3 = Color3.new(1,1,1)
    dt.BorderSizePixel = 0
    dt.Parent = bg
    local dc = Instance.new("UICorner")
    dc.CornerRadius = UDim.new(1, 0); dc.Parent = dt

    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 1, 0)
    b.BackgroundTransparency = 1
    b.Text = ""
    b.Active = true
    b.Parent = f

    toggleRefs[key] = {bg = bg, dot = dt, label = l}

    b.MouseButton1Click:Connect(function()
        if not flags[key] then
            local ok, err = pcall(F[key].on)
            if not ok then print("[CHEF] ошибка "..key..": "..tostring(err)) end
        else
            pcall(F[key].off)
        end
        local on = flags[key] == true
        bg.BackgroundColor3 = on and Color3.fromRGB(130,95,255) or Color3.fromRGB(55,55,80)
        dt.Position = on and UDim2.new(1,-16,0.5,-7) or UDim2.new(0,2,0.5,-7)
        l.TextColor3 = on and Color3.fromRGB(200,185,255) or Color3.fromRGB(225,225,240)
    end)
    return f
end

local function sld(name, minV, maxV, def, setter)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 36)
    f.BackgroundColor3 = Color3.fromRGB(24, 24, 40)
    f.BorderSizePixel = 0
    f.Parent = SC
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5); c.Parent = f

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0.6, -8, 0, 14)
    l.Position = UDim2.new(0, 9, 0, 4)
    l.BackgroundTransparency = 1
    l.Text = name
    l.TextColor3 = Color3.fromRGB(225, 225, 240)
    l.TextSize = 11
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f

    local vl = Instance.new("TextLabel")
    vl.Size = UDim2.new(0.3, -9, 0, 14)
    vl.Position = UDim2.new(0.7, 0, 0, 4)
    vl.BackgroundTransparency = 1
    vl.Text = tostring(def)
    vl.TextColor3 = Color3.fromRGB(180, 155, 255)
    vl.TextSize = 12
    vl.Font = Enum.Font.GothamBold
    vl.TextXAlignment = Enum.TextXAlignment.Right
    vl.Parent = f

    local tr = Instance.new("Frame")
    tr.Size = UDim2.new(1, -18, 0, 6)
    tr.Position = UDim2.new(0, 9, 0, 23)
    tr.BackgroundColor3 = Color3.fromRGB(50, 50, 75)
    tr.BorderSizePixel = 0
    tr.Parent = f
    local tc = Instance.new("UICorner")
    tc.CornerRadius = UDim.new(1, 0); tc.Parent = tr

    local pc = (def - minV) / (maxV - minV)
    local fl = Instance.new("Frame")
    fl.Size = UDim2.new(pc, 0, 1, 0)
    fl.BackgroundColor3 = Color3.fromRGB(130, 95, 255)
    fl.BorderSizePixel = 0
    fl.Parent = tr
    local fc = Instance.new("UICorner")
    fc.CornerRadius = UDim.new(1, 0); fc.Parent = fl

    local kn = Instance.new("Frame")
    kn.Size = UDim2.new(0, 14, 0, 14)
    kn.Position = UDim2.new(pc, -7, 0.5, -7)
    kn.BackgroundColor3 = Color3.new(1,1,1)
    kn.BorderSizePixel = 0
    kn.ZIndex = 3
    kn.Parent = tr
    local kc = Instance.new("UICorner")
    kc.CornerRadius = UDim.new(1, 0); kc.Parent = kn

    local function upd(x)
        local ax = tr.AbsolutePosition.X
        local aw = tr.AbsoluteSize.X
        if aw <= 0 then return end
        local r = math.clamp((x - ax) / aw, 0, 1)
        local v = math.floor(minV + (maxV - minV) * r)
        vl.Text = tostring(v)
        fl.Size = UDim2.new(r, 0, 1, 0)
        kn.Position = UDim2.new(r, -7, 0.5, -7)
        setter(v)
    end

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 20, 0, 32)
    hit.Position = UDim2.new(0, -10, 0, -13)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Active = true
    hit.ZIndex = 5
    hit.Parent = tr

    local dg = false
    hit.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then
            dg = true; upd(i.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if not dg then return end
        if i.UserInputType==Enum.UserInputType.MouseMovement
        or i.UserInputType==Enum.UserInputType.Touch then
            upd(i.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then dg = false end
    end)

    setter(def)
    return f
end

local function act(name, func)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 28)
    f.BackgroundColor3 = Color3.fromRGB(55, 40, 100)
    f.BorderSizePixel = 0
    f.Parent = SC
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5); c.Parent = f
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 1, 0)
    b.BackgroundTransparency = 1
    b.Text = name
    b.TextColor3 = Color3.fromRGB(215, 200, 255)
    b.TextSize = 12
    b.Font = Enum.Font.GothamBold
    b.Active = true
    b.Parent = f
    b.MouseButton1Click:Connect(function()
        f.BackgroundColor3 = Color3.fromRGB(130, 95, 255)
        task.delay(0.15, function() f.BackgroundColor3 = Color3.fromRGB(55, 40, 100) end)
        local ok, err = pcall(func)
        if not ok then print("[CHEF] ошибка кнопки: "..tostring(err)) end
    end)
    return f
end

--=========================================================
--   СБОРКА МЕНЮ
--=========================================================
local built = 0

local function safeStep(label, fn)
    local ok, err = pcall(fn)
    if ok then built = built + 1
    else print("[CHEF] шаг '"..label.."' упал: "..tostring(err)) end
end

safeStep("sec1", function() sec("ДВИЖЕНИЕ") end)
safeStep("Speed", function() tog("Скорость", "Speed") end)
safeStep("SpeedVal", function() sld("Скорость", 16, 500, 50, function(v) CFG.speed = v end) end)
safeStep("Jump", function() tog("Прыжок", "Jump") end)
safeStep("JumpVal", function() sld("Сила прыжка", 0, 500, 100, function(v) CFG.jump = v end) end)
safeStep("InfJump", function() tog("Бескон. прыжок", "InfJump") end)
safeStep("Fly", function() tog("Полёт", "Fly") end)
safeStep("FlyVal", function() sld("Скор. полёта", 10, 500, 50, function(v) CFG.flyspd = v end) end)
safeStep("Noclip", function() tog("Ноклип", "Noclip") end)

safeStep("sec2", function() sec("ВИЗУАЛ") end)
safeStep("Bright", function() tog("Яркость", "Fullbright") end)
safeStep("NoFog", function() tog("Без тумана", "NoFog") end)
safeStep("FOV", function() tog("Свой FOV", "FOV") end)
safeStep("FOVVal", function() sld("FOV", 30, 120, 70, function(v) CFG.fov = v end) end)

safeStep("sec3", function() sec("ИГРОК") end)
safeStep("God", function() tog("Годрежим", "GodMode") end)
safeStep("AKB", function() tog("Анти-отброс", "AntiKB") end)

safeStep("sec4", function() sec("ДРУГОЕ") end)
safeStep("AC", function() tog("Автоклик", "AutoClick") end)
safeStep("ACVal", function() sld("Скор. клика", 1, 50, 5, function(v) CFG.click = v/100 end) end)

safeStep("sec5", function() sec("ДЕЙСТВИЯ") end)

safeStep("testGui", function()
    act("ТЕСТ GUI (зелёный квадрат)", function()
        local t = Instance.new("Frame")
        t.Size = UDim2.new(0, 130, 0, 130)
        t.Position = UDim2.new(0.5, -65, 0.3, -65)
        t.BackgroundColor3 = Color3.fromRGB(40, 225, 95)
        t.Active = true
        t.ZIndex = 100
        t.Parent = SG
        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(0, 12); cc.Parent = t
        local lb = Instance.new("TextLabel")
        lb.Size = UDim2.new(1, 0, 1, 0)
        lb.BackgroundTransparency = 1
        lb.Text = "GUI РАБОТАЕТ"
        lb.TextColor3 = Color3.fromRGB(0,0,0)
        lb.TextSize = 15
        lb.Font = Enum.Font.GothamBold
        lb.Parent = t
        task.delay(4, function() t:Destroy() end)
    end)
end)

safeStep("tp", function()
    act("ТЕЛЕПОРТ ВВЕРХ +200", function()
        local r = root()
        if r then r.CFrame = r.CFrame + Vector3.new(0, 200, 0) end
    end)
end)

safeStep("resp", function()
    act("РЕСПАВН", function()
        local c = chr(); if c then c:BreakJoints() end
    end)
end)

safeStep("diag", function()
    act("ДИАГНОСТИКА", function()
        print("======== CHEF ДИАГНОСТИКА ========")
        print("Создано элементов: " .. built)
        print("Детей в списке: " .. #SC:GetChildren())
        print("WIN.Visible: " .. tostring(WIN.Visible))
        print("WIN экр. позиция: " .. tostring(WIN.AbsolutePosition))
        print("WIN экр. размер: " .. tostring(WIN.AbsoluteSize))
        print("CanvasSize: " .. tostring(SC.CanvasSize))
        print("ListLayout высота: " .. tostring(LL.AbsoluteContentSize.Y))
        print("Camera: " .. tostring(Cam))
        print("Humanoid: " .. tostring(hum()))
        print("Включено: ")
        local any = false
        for k, v in pairs(flags) do
            if v then print("   - " .. k); any = true end
        end
        if not any then print("   (ничего)") end
        print("==================================")
    end)
end)

safeStep("off", function()
    act("ВЫКЛЮЧИТЬ ВСЁ", function()
        for _, k in {"Speed","Jump","InfJump","Fly","Noclip","Fullbright",
                     "NoFog","FOV","GodMode","AntiKB","AutoClick"} do
            pcall(function() if F[k] then F[k].off() end end)
        end
        for key, ref in pairs(toggleRefs) do
            if ref.bg and ref.bg.Parent then
                ref.bg.BackgroundColor3 = Color3.fromRGB(55,55,80)
                ref.dot.Position = UDim2.new(0, 2, 0.5, -7)
                ref.label.TextColor3 = Color3.fromRGB(225,225,240)
            end
        end
        local h = hum()
        if h then
            h.WalkSpeed = 16
            if h.UseJumpPower then h.JumpPower = 50 end
        end
        print("[CHEF] всё выключено")
    end)
end)

print("[CHEF] Готово. Создано элементов: " .. built)

--=========================================================
--   РЕСПАВН
--=========================================================
LP.CharacterAdded:Connect(function()
    task.wait(1.5)
    local h = hum()
    if h then
        if flags.Speed then h.WalkSpeed = CFG.speed end
        if flags.Jump then
            if h.UseJumpPower then h.JumpPower = CFG.jump
            else h.JumpHeight = CFG.jump/2 end
        end
    end
    local restart = {"Fly","Noclip","GodMode","AntiKB","AutoClick"}
    for _, k in restart do
        if flags[k] then
            stop(k)
            task.wait(0.2)
            pcall(function() F[k].on() end)
        end
    end
end)

print("[CHEF] Меню слева. Кнопка CHEF прячет/показывает.")
