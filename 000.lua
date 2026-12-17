--=========================================================
--   CHEF v5.3  |  DELTA  |  FULLY FIXED
--   Исправлено:
--   ✅ пустое меню
--   ✅ ошибка UDim2 -> UDim для UICorner
--   ✅ безопасное создание элементов
--   ✅ работает поверх игры на телефоне
--   ✅ без хуков, без ESP, без Aim
--=========================================================

local LP  = game:GetService("Players").LocalPlayer
local PG  = LP:WaitForChild("PlayerGui")
local RS  = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS  = game:GetService("TweenService")
local LG  = game:GetService("Lighting")
local Cam = workspace.CurrentCamera

print("[CHEF] запуск...")

--=== удалить старые GUI ===
for _, n in {"ChefV53","ChefV52","ChefV5","ChefV41","ChefV4","ChefMenu","Test","TestGui"} do
    local o = PG:FindFirstChild(n)
    if o then o:Destroy() end
end

--=== безопасное создание объектов ===
local function new(class, parent)
    local obj = Instance.new(class)
    if parent then
        obj.Parent = parent
    end
    return obj
end

local function round(obj, radiusType, radiusNum)
    local c = new("UICorner", obj)
    c.CornerRadius = UDim.new(radiusType or 0, radiusNum or 6)
    return c
end

local function stroke(obj, color, thickness, transparency)
    pcall(function()
        local s = new("UIStroke", obj)
        s.Color = color or Color3.fromRGB(130,95,255)
        s.Thickness = thickness or 1
        s.Transparency = transparency or 0
    end)
end

--=== хелперы игрока ===
local function chr()
    return LP.Character
end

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
local CFG = {
    speed  = 50,
    jump   = 100,
    flyspd = 50,
    fov    = 70,
    click  = 0.05,
}

--=== состояние ===
local C = {}
local flags = {}

local function stop(key)
    if C[key] then
        pcall(function()
            C[key]:Disconnect()
        end)
        C[key] = nil
    end
    flags[key] = false
end

--=========================================================
--   ЧИТЫ
--=========================================================

local F = {}

-- СКОРОСТЬ
F.Speed = {
    on = function()
        flags.Speed = true
        C.Speed = RS.RenderStepped:Connect(function()
            local h = hum()
            if h then
                h.WalkSpeed = CFG.speed
            end
        end)
    end,
    off = function()
        stop("Speed")
        local h = hum()
        if h then
            h.WalkSpeed = 16
        end
    end
}

-- ПРЫЖОК
F.Jump = {
    on = function()
        flags.Jump = true
        C.Jump = RS.RenderStepped:Connect(function()
            local h = hum()
            if h then
                if h.UseJumpPower then
                    h.JumpPower = CFG.jump
                else
                    h.JumpHeight = CFG.jump / 2
                end
            end
        end)
    end,
    off = function()
        stop("Jump")
        local h = hum()
        if h then
            if h.UseJumpPower then
                h.JumpPower = 50
            else
                h.JumpHeight = 7.2
            end
        end
    end
}

-- БЕСКОНЕЧНЫЙ ПРЫЖОК
F.InfJump = {
    on = function()
        flags.InfJump = true
        C.InfJump = UIS.JumpRequest:Connect(function()
            local h = hum()
            local r = root()
            if h and r and h:GetState() == Enum.HumanoidStateType.Freefall then
                local v = r.AssemblyLinearVelocity
                r.AssemblyLinearVelocity = Vector3.new(v.X, CFG.jump, v.Z)
            end
        end)
    end,
    off = function()
        stop("InfJump")
    end
}

-- ПОЛЁТ
F.Fly = {
    on = function()
        flags.Fly = true

        local h = hum()
        if h then
            h.PlatformStand = true
        end

        C.Fly = RS.Heartbeat:Connect(function(dt)
            local h = hum()
            local r = root()
            if not h or not r then return end

            local move = h.MoveDirection
            local target = Vector3.new(0, 0, 0)

            if move.Magnitude > 0.01 then
                target =
                    Cam.CFrame.RightVector * move.X * CFG.flyspd +
                    Cam.CFrame.LookVector * move.Z * CFG.flyspd
            end

            local gravityComp = Vector3.new(0, workspace.Gravity * dt, 0)
            local current = r.AssemblyLinearVelocity

            r.AssemblyLinearVelocity = current:Lerp(target + gravityComp, 0.25)
        end)
    end,
    off = function()
        stop("Fly")
        local h = hum()
        if h then
            h.PlatformStand = false
        end
    end
}

-- НОКЛИП
F.Noclip = {
    on = function()
        flags.Noclip = true

        C.Noclip = RS.Stepped:Connect(function()
            local c = chr()
            if not c then return end

            for _, p in c:GetDescendants() do
                if p:IsA("BasePart") and p.CanCollide then
                    p.CanCollide = false
                end
            end
        end)
    end,
    off = function()
        stop("Noclip")

        local c = chr()
        if c then
            for _, p in c:GetDescendants() do
                if p:IsA("BasePart") then
                    p.CanCollide = true
                end
            end
        end
    end
}

-- ЯРКОСТЬ
local savedLight = nil

F.Fullbright = {
    on = function()
        flags.Fullbright = true

        savedLight = {
            Brightness = LG.Brightness,
            ClockTime = LG.ClockTime,
            Ambient = LG.Ambient,
            OutdoorAmbient = LG.OutdoorAmbient,
            GlobalShadows = LG.GlobalShadows,
            FogEnd = LG.FogEnd,
        }

        LG.Brightness = 2
        LG.ClockTime = 14
        LG.Ambient = Color3.fromRGB(175, 175, 175)
        LG.OutdoorAmbient = Color3.fromRGB(175, 175, 175)
        LG.GlobalShadows = false
        LG.FogEnd = 9e9

        for _, e in LG:GetChildren() do
            if e:IsA("PostEffect") then
                pcall(function()
                    e.Enabled = false
                end)
            end
        end
    end,

    off = function()
        flags.Fullbright = false

        if savedLight then
            LG.Brightness = savedLight.Brightness
            LG.ClockTime = savedLight.ClockTime
            LG.Ambient = savedLight.Ambient
            LG.OutdoorAmbient = savedLight.OutdoorAmbient
            LG.GlobalShadows = savedLight.GlobalShadows
            LG.FogEnd = savedLight.FogEnd
            savedLight = nil
        end

        for _, e in LG:GetChildren() do
            if e:IsA("PostEffect") then
                pcall(function()
                    e.Enabled = true
                end)
            end
        end
    end
}

-- БЕЗ ТУМАНА
local savedFogEnd = nil

F.NoFog = {
    on = function()
        flags.NoFog = true
        if savedFogEnd == nil then
            savedFogEnd = LG.FogEnd
        end
        LG.FogEnd = 9e9
    end,

    off = function()
        flags.NoFog = false
        if savedFogEnd ~= nil then
            LG.FogEnd = savedFogEnd
            savedFogEnd = nil
        end
    end
}

-- FOV
F.FOV = {
    on = function()
        flags.FOV = true

        C.FOV = RS.RenderStepped:Connect(function()
            Cam.FieldOfView = CFG.fov
        end)
    end,

    off = function()
        stop("FOV")
        Cam.FieldOfView = 70
    end
}

-- ГОДРЕЖИМ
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

    off = function()
        stop("GodMode")
    end
}

-- АНТИ-ОТБРОС
F.AntiKB = {
    on = function()
        flags.AntiKB = true

        C.AntiKB = RS.Heartbeat:Connect(function()
            local r = root()
            if not r then return end

            local v = r.AssemblyLinearVelocity

            if v.Y > 80 or v.Y < -150 then
                r.AssemblyLinearVelocity = Vector3.new(
                    v.X,
                    math.clamp(v.Y, -150, 80),
                    v.Z
                )
            end
        end)
    end,

    off = function()
        stop("AntiKB")
    end
}

-- АВТОКЛИК
F.AutoClick = {
    on = function()
        flags.AutoClick = true

        local ok, VIM = pcall(function()
            return game:GetService("VirtualInputManager")
        end)

        if not ok then
            VIM = nil
        end

        local t = 0

        C.AutoClick = RS.Heartbeat:Connect(function(dt)
            t = t + dt

            if t >= CFG.click then
                t = 0

                if VIM then
                    pcall(function()
                        VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
                        VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
                    end)
                end
            end
        end)
    end,

    off = function()
        stop("AutoClick")
    end
}

--=========================================================
--   GUI
--=========================================================

local SG = new("ScreenGui", PG)
SG.Name = "ChefV53"
SG.ResetOnSpawn = false
SG.DisplayOrder = 999
pcall(function()
    SG.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
end)

print("[CHEF] ScreenGui создан")

-- Кнопка меню
local TB = new("TextButton", SG)
TB.Size = UDim2.new(0, 56, 0, 56)
TB.Position = UDim2.new(0, 8, 0, 60)
TB.BackgroundColor3 = Color3.fromRGB(120, 85, 255)
TB.Text = "CHEF"
TB.TextColor3 = Color3.new(1, 1, 1)
TB.TextSize = 13
TB.Font = Enum.Font.GothamBold
TB.Active = true
TB.AutoButtonColor = false
round(TB, 1, 0)
stroke(TB, Color3.fromRGB(220, 210, 255), 2)

-- Окно
local WIN = new("Frame", SG)
WIN.Size = UDim2.new(0, 220, 0, 410)
WIN.Position = UDim2.new(0, 72, 0, 60)
WIN.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
WIN.Active = true
WIN.Visible = true
round(WIN, 0, 10)
stroke(WIN, Color3.fromRGB(130, 95, 255), 2)

-- Шапка
local HDR = new("Frame", WIN)
HDR.Size = UDim2.new(1, 0, 0, 30)
HDR.BackgroundColor3 = Color3.fromRGB(30, 26, 52)
HDR.BorderSizePixel = 0
round(HDR, 0, 10)

local TITLE = new("TextLabel", HDR)
TITLE.Size = UDim2.new(1, -20, 1, 0)
TITLE.Position = UDim2.new(0, 10, 0, 0)
TITLE.BackgroundTransparency = 1
TITLE.Text = "CHEF v5.3"
TITLE.TextColor3 = Color3.fromRGB(200, 180, 255)
TITLE.TextSize = 14
TITLE.Font = Enum.Font.GothamBold
TITLE.TextXAlignment = Enum.TextXAlignment.Left

-- Список
local SC = new("ScrollingFrame", WIN)
SC.Size = UDim2.new(1, -10, 1, -38)
SC.Position = UDim2.new(0, 5, 0, 34)
SC.BackgroundTransparency = 1
SC.ScrollBarThickness = 3
SC.ScrollBarImageColor3 = Color3.fromRGB(130, 95, 255)
SC.CanvasSize = UDim2.new(0, 0, 0, 0)
SC.ScrollingDirection = Enum.ScrollingDirection.Y
pcall(function()
    SC.AutomaticCanvasSize = Enum.AutomaticSize.None
end)

local LL = new("UIListLayout", SC)
LL.Padding = UDim.new(0, 4)
LL.SortOrder = Enum.SortOrder.LayoutOrder

local PD = new("UIPadding", SC)
PD.PaddingLeft = UDim.new(0, 2)
PD.PaddingRight = UDim.new(0, 2)
PD.PaddingBottom = UDim.new(0, 8)

-- ручной размер списка
task.spawn(function()
    while SG and SG.Parent do
        pcall(function()
            local height = LL.AbsoluteContentSize.Y + 16
            SC.CanvasSize = UDim2.new(0, 0, 0, math.floor(height))
        end)
        task.wait(0.2)
    end
end)

--=========================================================
--   ПЕРЕТАСКИВАНИЕ
--=========================================================

local dragBtn, btnStart, btnPos, btnMoved = false, nil, nil, false
local dragWin, winStart, winPos = false, nil, nil

TB.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or
       input.UserInputType == Enum.UserInputType.Touch then
        dragBtn = true
        btnStart = input.Position
        btnPos = TB.Position
        btnMoved = false
    end
end)

HDR.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or
       input.UserInputType == Enum.UserInputType.Touch then
        dragWin = true
        winStart = input.Position
        winPos = WIN.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or
       input.UserInputType == Enum.UserInputType.Touch then

        if dragBtn then
            local delta = input.Position - btnStart

            if math.abs(delta.X) > 7 or math.abs(delta.Y) > 7 then
                btnMoved = true
            end

            TB.Position = UDim2.new(
                btnPos.X.Scale,
                btnPos.X.Offset + delta.X,
                btnPos.Y.Scale,
                btnPos.Y.Offset + delta.Y
            )
        elseif dragWin then
            local delta = input.Position - winStart

            WIN.Position = UDim2.new(
                winPos.X.Scale,
                winPos.X.Offset + delta.X,
                winPos.Y.Scale,
                winPos.Y.Offset + delta.Y
            )
        end
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or
       input.UserInputType == Enum.UserInputType.Touch then
        dragBtn = false
        dragWin = false
    end
end)

TB.MouseButton1Click:Connect(function()
    if btnMoved then return end

    WIN.Visible = not WIN.Visible

    if WIN.Visible then
        TB.BackgroundColor3 = Color3.fromRGB(165, 140, 255)
    else
        TB.BackgroundColor3 = Color3.fromRGB(90, 60, 200)
    end
end)

--=========================================================
--   ЭЛЕМЕНТЫ МЕНЮ
--=========================================================

local built = 0
local toggleRefs = {}

local function safe(label, fn)
    local ok, err = pcall(fn)
    if ok then
        built += 1
    else
        warn("[CHEF] ошибка шага " .. label .. ": " .. tostring(err))
    end
end

local function section(text)
    local f = new("Frame", SC)
    f.Size = UDim2.new(1, 0, 0, 22)
    f.BackgroundColor3 = Color3.fromRGB(45, 35, 85)
    f.BorderSizePixel = 0
    round(f, 0, 5)

    local l = new("TextLabel", f)
    l.Size = UDim2.new(1, -12, 1, 0)
    l.Position = UDim2.new(0, 7, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.fromRGB(205, 190, 255)
    l.TextSize = 12
    l.Font = Enum.Font.GothamBold
    l.TextXAlignment = Enum.TextXAlignment.Left
end

local function toggle(name, key)
    local f = new("Frame", SC)
    f.Size = UDim2.new(1, 0, 0, 30)
    f.BackgroundColor3 = Color3.fromRGB(24, 24, 40)
    f.BorderSizePixel = 0
    round(f, 0, 5)

    local label = new("TextLabel", f)
    label.Size = UDim2.new(1, -54, 1, 0)
    label.Position = UDim2.new(0, 9, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.fromRGB(225, 225, 240)
    label.TextSize = 12
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left

    local bg = new("Frame", f)
    bg.Size = UDim2.new(0, 34, 0, 18)
    bg.Position = UDim2.new(1, -42, 0.5, -9)
    bg.BackgroundColor3 = Color3.fromRGB(55, 55, 80)
    bg.BorderSizePixel = 0
    round(bg, 1, 0)

    local dot = new("Frame", bg)
    dot.Size = UDim2.new(0, 14, 0, 14)
    dot.Position = UDim2.new(0, 2, 0.5, -7)
    dot.BackgroundColor3 = Color3.new(1, 1, 1)
    dot.BorderSizePixel = 0
    round(dot, 1, 0)

    local btn = new("TextButton", f)
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Active = true

    toggleRefs[key] = {
        bg = bg,
        dot = dot,
        label = label,
    }

    btn.MouseButton1Click:Connect(function()
        if not flags[key] then
            local ok, err = pcall(F[key].on)
            if not ok then
                warn("[CHEF] ошибка включения " .. key .. ": " .. tostring(err))
            end
        else
            pcall(F[key].off)
        end

        local on = flags[key] == true

        bg.BackgroundColor3 = on and Color3.fromRGB(130, 95, 255) or Color3.fromRGB(55, 55, 80)
        dot.Position = on and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        label.TextColor3 = on and Color3.fromRGB(205, 190, 255) or Color3.fromRGB(225, 225, 240)
    end)
end

local function slider(name, minV, maxV, def, setter)
    local f = new("Frame", SC)
    f.Size = UDim2.new(1, 0, 0, 36)
    f.BackgroundColor3 = Color3.fromRGB(24, 24, 40)
    f.BorderSizePixel = 0
    round(f, 0, 5)

    local label = new("TextLabel", f)
    label.Size = UDim2.new(0.62, -8, 0, 14)
    label.Position = UDim2.new(0, 9, 0, 4)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.fromRGB(225, 225, 240)
    label.TextSize = 10
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left

    local val = new("TextLabel", f)
    val.Size = UDim2.new(0.3, -9, 0, 14)
    val.Position = UDim2.new(0.7, 0, 0, 4)
    val.BackgroundTransparency = 1
    val.Text = tostring(def)
    val.TextColor3 = Color3.fromRGB(180, 155, 255)
    val.TextSize = 12
    val.Font = Enum.Font.GothamBold
    val.TextXAlignment = Enum.TextXAlignment.Right

    local track = new("Frame", f)
    track.Size = UDim2.new(1, -18, 0, 6)
    track.Position = UDim2.new(0, 9, 0, 23)
    track.BackgroundColor3 = Color3.fromRGB(50, 50, 75)
    track.BorderSizePixel = 0
    round(track, 1, 0)

    local percent = (def - minV) / (maxV - minV)

    local fill = new("Frame", track)
    fill.Size = UDim2.new(percent, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(130, 95, 255)
    fill.BorderSizePixel = 0
    round(fill, 1, 0)

    local knob = new("Frame", track)
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new(percent, -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    knob.ZIndex = 3
    round(knob, 1, 0)

    local function update(x)
        local ax = track.AbsolutePosition.X
        local aw = track.AbsoluteSize.X
        if aw <= 0 then return end

        local r = math.clamp((x - ax) / aw, 0, 1)
        local value = math.floor(minV + (maxV - minV) * r)

        val.Text = tostring(value)
        fill.Size = UDim2.new(r, 0, 1, 0)
        knob.Position = UDim2.new(r, -7, 0.5, -7)
        setter(value)
    end

    local hit = new("TextButton", track)
    hit.Size = UDim2.new(1, 20, 0, 32)
    hit.Position = UDim2.new(0, -10, 0, -13)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Active = true
    hit.ZIndex = 5

    local dragging = false

    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
           input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            update(input.Position.X)
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if not dragging then return end

        if input.UserInputType == Enum.UserInputType.MouseMovement or
           input.UserInputType == Enum.UserInputType.Touch then
            update(input.Position.X)
        end
    end)

    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
           input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    setter(def)
end

local function button(name, func)
    local f = new("Frame", SC)
    f.Size = UDim2.new(1, 0, 0, 28)
    f.BackgroundColor3 = Color3.fromRGB(55, 40, 100)
    f.BorderSizePixel = 0
    round(f, 0, 5)

    local b = new("TextButton", f)
    b.Size = UDim2.new(1, 0, 1, 0)
    b.BackgroundTransparency = 1
    b.Text = name
    b.TextColor3 = Color3.fromRGB(215, 200, 255)
    b.TextSize = 11
    b.Font = Enum.Font.GothamBold
    b.Active = true

    b.MouseButton1Click:Connect(function()
        f.BackgroundColor3 = Color3.fromRGB(130, 95, 255)
        task.delay(0.15, function()
            f.BackgroundColor3 = Color3.fromRGB(55, 40, 100)
        end)

        local ok, err = pcall(func)
        if not ok then
            warn("[CHEF] ошибка кнопки " .. name .. ": " .. tostring(err))
        end
    end)
end

--=========================================================
--   СОЗДАНИЕ ПУНКТОВ
--=========================================================

safe("section movement", function()
    section("ДВИЖЕНИЕ")
end)

safe("toggle speed", function()
    toggle("Скорость", "Speed")
end)

safe("slider speed", function()
    slider("Скорость", 16, 500, 50, function(v)
        CFG.speed = v
    end)
end)

safe("toggle jump", function()
    toggle("Прыжок", "Jump")
end)

safe("slider jump", function()
    slider("Сила прыжка", 0, 500, 100, function(v)
        CFG.jump = v
    end)
end)

safe("toggle infjump", function()
    toggle("Бескон. прыжок", "InfJump")
end)

safe("toggle fly", function()
    toggle("Полёт", "Fly")
end)

safe("slider fly", function()
    slider("Скор. полёта", 10, 500, 50, function(v)
        CFG.flyspd = v
    end)
end)

safe("toggle noclip", function()
    toggle("Ноклип", "Noclip")
end)

safe("section visual", function()
    section("ВИЗУАЛ")
end)

safe("toggle fullbright", function()
    toggle("Яркость", "Fullbright")
end)

safe("toggle nofog", function()
    toggle("Без тумана", "NoFog")
end)

safe("toggle fov", function()
    toggle("Свой FOV", "FOV")
end)

safe("slider fov", function()
    slider("FOV", 30, 120, 70, function(v)
        CFG.fov = v
    end)
end)

safe("section player", function()
    section("ИГРОК")
end)

safe("toggle god", function()
    toggle("Годрежим", "GodMode")
end)

safe("toggle antikb", function()
    toggle("Анти-отброс", "AntiKB")
end)

safe("section other", function()
    section("ДРУГОЕ")
end)

safe("toggle autoclick", function()
    toggle("Автоклик", "AutoClick")
end)

safe("slider click", function()
    slider("Скор. клика", 1, 50, 5, function(v)
        CFG.click = v / 100
    end)
end)

safe("section actions", function()
    section("ДЕЙСТВИЯ")
end)

safe("button test gui", function()
    button("ТЕСТ GUI", function()
        local test = new("Frame", SG)
        test.Size = UDim2.new(0, 130, 0, 130)
        test.Position = UDim2.new(0.5, -65, 0.3, -65)
        test.BackgroundColor3 = Color3.fromRGB(40, 225, 95)
        test.Active = true
        test.ZIndex = 100
        round(test, 0, 12)

        local t = new("TextLabel", test)
        t.Size = UDim2.new(1, 0, 1, 0)
        t.BackgroundTransparency = 1
        t.Text = "GUI РАБОТАЕТ"
        t.TextColor3 = Color3.new(0, 0, 0)
        t.TextSize = 14
        t.Font = Enum.Font.GothamBold

        task.delay(4, function()
            test:Destroy()
        end)
    end)
end)

safe("button tp", function()
    button("ТЕЛЕПОРТ ВВЕРХ +200", function()
        local r = root()
        if r then
            r.CFrame = r.CFrame + Vector3.new(0, 200, 0)
        end
    end)
end)

safe("button respawn", function()
    button("РЕСПАВН", function()
        local c = chr()
        if c then
            c:BreakJoints()
        end
    end)
end)

safe("button diagnose", function()
    button("ДИАГНОСТИКА", function()
        print("======== CHEF ДИАГНОСТИКА ========")
        print("Создано элементов:", built)
        print("Детей в списке:", #SC:GetChildren())
        print("Окно Visible:", WIN.Visible)
        print("Окно AbsolutePosition:", WIN.AbsolutePosition)
        print("Окно AbsoluteSize:", WIN.AbsoluteSize)
        print("CanvasSize:", SC.CanvasSize)
        print("UIListLayout высота:", LL.AbsoluteContentSize.Y)
        print("Camera:", Cam)
        print("Humanoid:", hum())
        print("Root:", root())

        print("Включено:")
        local any = false
        for k, v in pairs(flags) do
            if v then
                print(" -", k)
                any = true
            end
        end
        if not any then
            print(" - ничего")
        end

        print("==================================")
    end)
end)

safe("button disable all", function()
    button("ВЫКЛЮЧИТЬ ВСЁ", function()
        local all = {
            "Speed", "Jump", "InfJump", "Fly", "Noclip",
            "Fullbright", "NoFog", "FOV", "GodMode", "AntiKB", "AutoClick"
        }

        for _, key in all do
            pcall(function()
                if F[key] then
                    F[key].off()
                end
            end)
        end

        for key, ref in pairs(toggleRefs) do
            if ref.bg and ref.bg.Parent then
                ref.bg.BackgroundColor3 = Color3.fromRGB(55, 55, 80)
                ref.dot.Position = UDim2.new(0, 2, 0.5, -7)
                ref.label.TextColor3 = Color3.fromRGB(225, 225, 240)
            end
        end

        local h = hum()
        if h then
            h.WalkSpeed = 16
            if h.UseJumpPower then
                h.JumpPower = 50
            else
                h.JumpHeight = 7.2
            end
        end

        print("[CHEF] всё выключено")
    end)
end)

--=========================================================
--   РЕСПАВН
--=========================================================

LP.CharacterAdded:Connect(function()
    task.wait(1.5)

    local h = hum()
    if h then
        if flags.Speed then
            h.WalkSpeed = CFG.speed
        end

        if flags.Jump then
            if h.UseJumpPower then
                h.JumpPower = CFG.jump
            else
                h.JumpHeight = CFG.jump / 2
            end
        end
    end

    local restart = {"Fly", "Noclip", "GodMode", "AntiKB", "AutoClick"}

    for _, key in restart do
        if flags[key] then
            stop(key)
            task.wait(0.2)
            pcall(function()
                F[key].on()
            end)
        end
    end
end)

print("[CHEF] Загружен успешно.")
print("[CHEF] Создано элементов:", built)
print("[CHEF] Если элементов мало — скинь консоль, я посмотрю какой шаг упал.")
