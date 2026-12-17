--=========================================================
--  CHEF v5.0  |  DELTA  |  ПОЛНЫЙ, ОДИН СКРИПТ
--=========================================================

local PG  = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local RS  = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LG  = game:GetService("Lighting")
local LP  = game.Players.LocalPlayer
local Cam = workspace.CurrentCamera

-- удаляем всё старое
for _, n in {"ChefV41","ChefV5","ChefMenu","TestGui","Test"} do
    local o = PG:FindFirstChild(n); if o then o:Destroy() end
end

print("[CHEF5] запущен")

--=========== ХЕЛПЕРЫ ===========
local function chr() return LP.Character end
local function hum() local c=chr(); return c and c:FindFirstChildOfClass("Humanoid") end
local function root() local c=chr(); return c and c:FindFirstChild("HumanoidRootPart") end

--=========== НАСТРОЙКИ ===========
local CFG = { speed=50, jump=100, flyspd=50, fov=70, click=0.05 }

--=========== СОСТОЯНИЕ ===========
local C = {}   -- соединения
local flags = {}

local function stop(key)
    if C[key] then pcall(function() C[key]:Disconnect() end); C[key]=nil end
    flags[key] = false
end

--=========== ФУНКЦИИ ===========
local F = {}

F.Speed = {
    on = function()
        flags.Speed = true
        C.Speed = RS.RenderStepped:Connect(function()
            local h = hum(); if h then h.WalkSpeed = CFG.speed end
        end)
    end,
    off = function() stop("Speed"); local h=hum(); if h then h.WalkSpeed=16 end end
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
    off = function() stop("Jump"); local h=hum()
        if h then if h.UseJumpPower then h.JumpPower=50 else h.JumpHeight=7.2 end end end
}

F.InfJump = {
    on = function()
        flags.InfJump = true
        C.InfJump = UIS.JumpRequest:Connect(function()
            local h, r = hum(), root()
            if h and r and h:GetState() == Enum.HumanoidStateType.Freefall then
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
    off = function() stop("Fly"); local h=hum(); if h then h.PlatformStand=false end end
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
        if c then for _, p in c:GetDescendants() do
            if p:IsA("BasePart") then p.CanCollide = true end
        end end
    end
}

local savedL = nil
F.Fullbright = {
    on = function()
        flags.Fullbright = true
        savedL = { Lighting.Brightness, Lighting.ClockTime, Lighting.Ambient,
                   Lighting.OutdoorAmbient, Lighting.GlobalShadows, Lighting.FogEnd }
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.Ambient = Color3.fromRGB(175,175,175)
        Lighting.OutdoorAmbient = Color3.fromRGB(175,175,175)
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        for _, e in Lighting:GetChildren() do
            if e:IsA("PostEffect") then pcall(function() e.Enabled = false end) end
        end
    end,
    off = function()
        flags.Fullbright = false
        if savedL then
            Lighting.Brightness   = savedL[1]
            Lighting.ClockTime    = savedL[2]
            Lighting.Ambient      = savedL[3]
            Lighting.OutdoorAmbient = savedL[4]
            Lighting.GlobalShadows = savedL[5]
            Lighting.FogEnd       = savedL[6]
            savedL = nil
        end
        for _, e in Lighting:GetChildren() do
            if e:IsA("PostEffect") then pcall(function() e.Enabled = true end) end
        end
    end
}

F.NoFog = {
    on = function() flags.NoFog = true; LG.FogEnd = 9e9 end,
    off = function() flags.NoFog = false; LG.FogEnd = 100000 end
}

F.FOV = {
    on = function()
        flags.FOV = true
        C.FOV = RS.RenderStepped:Connect(function() Cam.FieldOfView = CFG.fov end)
    end,
    off = function() stop("FOV"); Cam.FieldOfView = 70 end
}

F.GodMode = {
    on = function()
        flags.GodMode = true
        C.GodMode = RS.Heartbeat:Connect(function()
            local h = hum()
            if h and h.Health > 0 and h.Health < h.MaxHealth then h.Health = h.MaxHealth end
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
        local t = 0
        C.AutoClick = RS.Heartbeat:Connect(function(dt)
            t = t + dt
            if t >= CFG.click then
                t = 0
                pcall(function()
                    VIM:SendMouseButtonEvent(0,0,0,true,game,0)
                    VIM:SendMouseButtonEvent(0,0,0,false,game,0)
                end)
            end
        end)
    end,
    off = function() stop("AutoClick") end
}

--=========== GUI ===========
local SG = Instance.new("ScreenGui")
SG.Name = "ChefV5"
SG.ResetOnSpawn = false
SG.DisplayOrder = 999
SG.Parent = PG
SG.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

print("[CHEF5] ScreenGui создан. Parent = " .. tostring(SG.Parent))

-- ---- КНОПКА ВКЛ/ВЫКЛ (всегда видна) ----
local TB = Instance.new("TextButton")
TB.Size = UDim2.new(0, 56, 0, 56)
TB.Position = UDim2.new(0, 8, 0, 60)
TB.BackgroundColor3 = Color3.fromRGB(120, 85, 255)
TB.Text = "CHEF"
TB.TextColor3 = Color3.new(1,1,1)
TB.TextSize = 13
TB.Font = Enum.Font.GothamBold
TB.Active = true
TB.AutoButtonColor = false
TB.Parent = SG
Instance.new("UICorner", TB).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", TB).Color = Color3.fromRGB(200,180,255)

-- ---- ОКНО МЕНЮ ----
local WIN = Instance.new("Frame")
WIN.Size = UDim2.new(0, 210, 0, 360)
WIN.Position = UDim2.new(0, 8, 0, 124)
WIN.BackgroundColor3 = Color3.fromRGB(12, 12, 20)
WIN.BackgroundTransparency = 0.03
WIN.Active = true
WIN.Visible = true
WIN.Parent = SG
Instance.new("UICorner", WIN).CornerRadius = UDim.new(0, 10)
Instance.new("UIStroke", WIN).Color = Color3.fromRGB(120,85,255)

-- шапка
local HDR = Instance.new("Frame", WIN)
HDR.Size = UDim2.new(1,0,0,30)
HDR.BackgroundColor3 = Color3.fromRGB(22,22,38)
HDR.BorderSizePixel = 0
Instance.new("UICorner", HDR).CornerRadius = UDim2.new(0,10,0,10)

local TL = Instance.new("TextLabel", HDR)
TL.Size = UDim2.new(1,-40,1,0)
TL.Position = UDim2.new(0,8,0,0)
TL.BackgroundTransparency = 1
TL.Text = "CHEF v5"
TL.TextColor3 = Color3.fromRGB(170,140,255)
TL.TextSize = 13
TL.Font = Enum.Font.GothamBold
TL.TextXAlignment = Enum.TextXAlignment.Left

-- список
local SC = Instance.new("ScrollingFrame", WIN)
SC.Size = UDim2.new(1,-8,1,-36)
SC.Position = UDim2.new(0,4,0,34)
SC.BackgroundTransparency = 1
SC.ScrollBarThickness = 3
SC.ScrollBarImageColor3 = Color3.fromRGB(120,85,255)
SC.CanvasSize = UDim2.new(0,0,0,0)
SC.AutomaticCanvasSize = Enum.AutomaticSize.Y
SC.ScrollingDirection = Enum.ScrollingDirection.Y

local LL = Instance.new("UIListLayout", SC)
LL.Padding = UDim.new(0, 3)
LL.SortOrder = Enum.SortOrder.LayoutOrder
local PD = Instance.new("UIPadding", SC)
PD.PaddingLeft = UDim.new(0,4) PD.PaddingRight = UDim.new(0,4)
PD.PaddingBottom = UDim.new(0,6)

--=========== ПЕРЕТАСКИВАНИЕ КНОПКИ ===========
local drag, ds, sp, moved = false, nil, nil, false
TB.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        drag=true; ds=i.Position; sp=TB.Position; moved=false
    end
end)
TB.InputChanged:Connect(function(i)
    if not drag then return end
    if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then
        local d = i.Position - ds
        if math.abs(d.X)>7 or math.abs(d.Y)>7 then moved=true end
        TB.Position = UDim2.new(sp.X.Scale, sp.X.Offset+d.X, sp.Y.Scale, sp.Y.Offset+d.Y)
    end
end)

--=========== ПЕРЕТАСКИВАНИЕ ОКНА (за шапку) ===========
local drag2, ds2, sp2 = false, nil, nil
HDR.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        drag2=true; ds2=i.Position; sp2=WIN.Position
    end
end)
UIS.InputChanged:Connect(function(i)
    if not drag2 then return end
    if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then
        local d = i.Position - ds2
        WIN.Position = UDim2.new(sp2.X.Scale, sp2.X.Offset+d.X, sp2.Y.Scale, sp2.Y.Offset+d.Y)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        drag2=false
    end
end)

--=========== ТАП ПО КНОПКЕ ===========
TB.MouseButton1Click:Connect(function()
    if moved then return end
    WIN.Visible = not WIN.Visible
    TB.BackgroundColor3 = WIN.Visible and Color3.fromRGB(160,130,255) or Color3.fromRGB(90,60,200)
end)

--=========== ЭЛЕМЕНТЫ ===========
local function sec(txt)
    local f = Instance.new("Frame", SC)
    f.Size = UDim2.new(1,0,0,20); f.BackgroundColor3 = Color3.fromRGB(26,26,44)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0,5)
    local l = Instance.new("TextLabel", f)
    l.Size = UDim2.new(1,-10,1,0); l.Position = UDim2.new(0,7,0,0)
    l.BackgroundTransparency = 1; l.Text = txt
    l.TextColor3 = Color3.fromRGB(160,140,255); l.TextSize = 11
    l.Font = Enum.Font.GothamBold; l.TextXAlignment = Enum.TextXAlignment.Left
end

local function tog(name, key)
    local f = Instance.new("Frame", SC)
    f.Size = UDim2.new(1,0,0,28); f.BackgroundColor3 = Color3.fromRGB(18,18,30)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0,5)

    local l = Instance.new("TextLabel", f)
    l.Size = UDim2.new(1,-46,1,0); l.Position = UDim2.new(0,8,0,0)
    l.BackgroundTransparency = 1; l.Text = name
    l.TextColor3 = Color3.fromRGB(200,200,220); l.TextSize = 12
    l.Font = Enum.Font.Gotham; l.TextXAlignment = Enum.TextXAlignment.Left

    local bg = Instance.new("Frame", f)
    bg.Size = UDim2.new(0,32,0,16); bg.Position = UDim2.new(1,-40,0.5,-8)
    bg.BackgroundColor3 = Color3.fromRGB(45,45,65); bg.BorderSizePixel = 0
    Instance.new("UICorner", bg).CornerRadius = UDim.new(1,0)

    local dt = Instance.new("Frame", bg)
    dt.Size = UDim2.new(0,12,0,12); dt.Position = UDim2.new(0,2,0.5,-6)
    dt.BackgroundColor3 = Color3.new(1,1,1); dt.BorderSizePixel = 0
    Instance.new("UICorner", dt).CornerRadius = UDim.new(1,0)

    local b = Instance.new("TextButton", f)
    b.Size = UDim2.new(1,0,1,0); b.BackgroundTransparency = 1; b.Text = ""; b.Active = true

    b.MouseButton1Click:Connect(function()
        local on = not flags[key]
        if on then
            local ok, err = pcall(F[key].on)
            if not ok then print("[CHEF5] ОШИБКА в "..key..": "..tostring(err)) end
        else
            pcall(F[key].off)
        end
        bg.BackgroundColor3 = flags[key] and Color3.fromRGB(120,85,255) or Color3.fromRGB(45,45,65)
        dt.Position = flags[key] and UDim2.new(1,-14,0.5,-6) or UDim2.new(0,2,0.5,-6)
        l.TextColor3 = flags[key] and Color3.fromRGB(160,140,255) or Color3.fromRGB(200,200,220)
    end)
end

local function sld(name, minV, maxV, def, setter)
    local f = Instance.new("Frame", SC)
    f.Size = UDim2.new(1,0,0,34); f.BackgroundColor3 = Color3.fromRGB(18,18,30)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0,5)

    local l = Instance.new("TextLabel", f)
    l.Size = UDim2.new(0.62,-8,0,14); l.Position = UDim2.new(0,8,0,4)
    l.BackgroundTransparency = 1; l.Text = name
    l.TextColor3 = Color3.fromRGB(200,200,220); l.TextSize = 10
    l.Font = Enum.Font.Gotham; l.TextXAlignment = Enum.TextXAlignment.Left

    local vl = Instance.new("TextLabel", f)
    vl.Size = UDim2.new(0.3,-8,0,14); vl.Position = UDim2.new(0.7,0,0,4)
    vl.BackgroundTransparency = 1; vl.Text = tostring(def)
    vl.TextColor3 = Color3.fromRGB(150,125,255); vl.TextSize = 11
    vl.Font = Enum.Font.GothamBold; vl.TextXAlignment = Enum.TextXAlignment.Right

    local tr = Instance.new("Frame", f)
    tr.Size = UDim2.new(1,-16,0,5); tr.Position = UDim2.new(0,8,0,22)
    tr.BackgroundColor3 = Color3.fromRGB(38,38,58); tr.BorderSizePixel = 0
    Instance.new("UICorner", tr).CornerRadius = UDim.new(1,0)

    local pc = (def-minV)/(maxV-minV)
    local fl = Instance.new("Frame", tr)
    fl.Size = UDim2.new(pc,0,1,0); fl.BackgroundColor3 = Color3.fromRGB(120,85,255)
    fl.BorderSizePixel = 0
    Instance.new("UICorner", fl).CornerRadius = UDim.new(1,0)

    local kn = Instance.new("Frame", tr)
    kn.Size = UDim2.new(0,12,0,12); kn.Position = UDim2.new(pc,-6,0.5,-6)
    kn.BackgroundColor3 = Color3.new(1,1,1); kn.BorderSizePixel = 0; kn.ZIndex = 2
    Instance.new("UICorner", kn).CornerRadius = UDim.new(1,0)

    local function upd(x)
        local ax, aw = tr.AbsolutePosition.X, tr.AbsoluteSize.X
        if aw <= 0 then return end
        local r = math.clamp((x-ax)/aw, 0, 1)
        local v = math.floor(minV + (maxV-minV)*r)
        vl.Text = tostring(v)
        fl.Size = UDim2.new(r,0,1,0)
        kn.Position = UDim2.new(r,-6,0.5,-6)
        setter(v)
    end

    local b = Instance.new("TextButton", tr)
    b.Size = UDim2.new(1,16,0,26); b.Position = UDim2.new(0,-8,0,-10)
    b.BackgroundTransparency = 1; b.Text = ""; b.Active = true

    local d = false
    b.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            d = true; upd(i.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if not d then return end
        if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then
            upd(i.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then d=false end
    end)
end

local function act(name, func)
    local f = Instance.new("Frame", SC)
    f.Size = UDim2.new(1,0,0,26); f.BackgroundColor3 = Color3.fromRGB(38,28,68)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0,5)
    local b = Instance.new("TextButton", f)
    b.Size = UDim2.new(1,0,1,0); b.BackgroundTransparency = 1
    b.Text = name; b.TextColor3 = Color3.fromRGB(190,170,255)
    b.TextSize = 11; b.Font = Enum.Font.GothamBold; b.Active = true
    b.MouseButton1Click:Connect(func)
end

--=========== СОБИРАЕМ МЕНЮ ===========
sec("ДВИЖЕНИЕ")
tog("Скорость", "Speed")
sld("Скорость", 16, 500, 50, function(v) CFG.speed = v end)
tog("Прыжок", "Jump")
sld("Сила прыжка", 0, 500, 100, function(v) CFG.jump = v end)
tog("Бескон. прыжок", "InfJump")
tog("Полёт", "Fly")
sld("Скор. полёта", 10, 500, 50, function(v) CFG.flyspd = v end)
tog("Ноклип", "Noclip")

sec("ВИЗУАЛ")
tog("Яркость", "Fullbright")
tog("Без тумана", "NoFog")
tog("Свой FOV", "FOV")
sld("FOV", 30, 120, 70, function(v) CFG.fov = v end)

sec("ИГРОК")
tog("Годрежим", "GodMode")
tog("Анти-отброс", "AntiKB")

sec("ДРУГОЕ")
tog("Автоклик", "AutoClick")
sld("Скорость клика", 1, 50, 5, function(v) CFG.click = v/100 end)

act("ТЕСТ GUI (зелёный блок)", function()
    local t = Instance.new("Frame")
    t.Size = UDim2.new(0,120,0,120)
    t.Position = UDim2.new(0.5,-60,0.4,-60)
    t.BackgroundColor3 = Color3.fromRGB(40,220,80)
    t.Active = true
    t.Parent = SG
    Instance.new("UICorner", t).CornerRadius = UDim.new(0,10)
    local lb = Instance.new("TextLabel", t)
    lb.Size = UDim2.new(1,0,1,0); lb.BackgroundTransparency = 1
    lb.Text = "GUI РАБОТАЕТ"; lb.TextColor3 = Color3.new(0,0,0)
    lb.TextSize = 14; lb.Font = Enum.Font.GothamBold
    task.delay(4, function() t:Destroy() end)
end)

act("ТЕЛЕПОРТ ВВЕРХ +200", function()
    local r = root(); if r then r.CFrame = r.CFrame + Vector3.new(0,200,0) end
end)

act("РЕСПАВН", function()
    local c = chr(); if c then c:BreakJoints() end
end)

act("ВЫКЛЮЧИТЬ ВСЁ", function()
    for _, k in {"Speed","Jump","InfJump","Fly","Noclip","Fullbright","NoFog","FOV","GodMode","AntiKB","AutoClick"} do
        pcall(function() if F[k] then F[k].off() end end)
    end
    -- сбросим和外ние тогглы
    for _, ch in SC:GetChildren() do
        for _, x in ch:GetChildren() do
            if x:IsA("Frame") and x.Size.X.Offset == 32 then
                x.BackgroundColor3 = Color3.fromRGB(45,45,65)
                for _, y in x:GetChildren() do
                    if y:IsA("Frame") then y.Position = UDim2.new(0,2,0.5,-6) end
                end
            end
        end
    end
    local h = hum()
    if h then h.WalkSpeed = 16; if h.UseJumpPower then h.JumpPower = 50 end end
    print("[CHEF5] всё выключено")
end)

act("ДИАГНОСТИКА (в консоль)", function()
    print("====== CHEF5 ДИАГНОСТИКА ======")
    print("PlayerGui: " .. tostring(PG))
    print("ScreenGui parent: " .. tostring(SG.Parent))
    print("ScreenGui в PlayerGui? " .. tostring(PG:FindFirstChild("ChefV5") ~= nil))
    print("WIN.Visible: " .. tostring(WIN.Visible))
    print("WIN.Position: " .. tostring(WIN.Position))
    print("WIN.Size: " .. tostring(WIN.Size))
    print("WIN AbsolutePosition: " .. tostring(WIN.AbsolutePosition))
    print("WIN AbsoluteSize: " .. tostring(WIN.AbsoluteSize))
    print("Camera: " .. tostring(Cam))
    print("Humanoid: " .. tostring(hum()))
    print("Включено: ")
    for k,v in pairs(flags) do if v then print("  - "..k) end end
    print("================================")
end)

--=========== РЕСПАВН ===========
LP.CharacterAdded:Connect(function()
    task.wait(1.5)
    local h = hum()
    if h then
        if flags.Speed then h.WalkSpeed = CFG.speed end
        if flags.Jump then
            if h.UseJumpPower then h.JumpPower = CFG.jump else h.JumpHeight = CFG.jump/2 end
        end
    end
end)

print("[CHEF5] Меню должно быть ВКЛЮЧЕНО (справа от кнопки CHEF)")
print("[CHEF5] Если не видно -> нажми кнопку 'ДИАГНОСТИКА' и скинь вывод")
