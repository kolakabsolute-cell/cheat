-- ============================================================
--  CHEF v4.0 — МОДУЛЬНАЯ СИСТЕМА ДЛЯ DELTA
--  Каждую функцию можно запустить отдельно
--  Если кикнуло — скинь мне название модуля
-- ============================================================

local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local VIM = game:GetService("VirtualInputManager")

local LP = Players.LocalPlayer
local Cam = workspace.CurrentCamera

-- ============ ХРАНИЛИЩЕ МОДУЛЕЙ ============
_G.ChefModules = _G.ChefModules or {}
_G.ChefStatus = _G.ChefStatus or {}
_G.ChefErrors = _G.ChefErrors or {}

-- Статус каждого модуля
local function setStatus(name, state, msg)
    _G.ChefStatus[name] = {
        active = state,
        message = msg or "",
        time = os.date("%H:%M:%S")
    }
    print(string.format("[CHEF] %s -> %s | %s", name, state and "ON" or "OFF", msg or ""))
end

local function setError(name, err)
    _G.ChefErrors[name] = {
        error = tostring(err),
        time = os.date("%H:%M:%S")
    }
end

-- ============ БЕЗОПАСНЫЙ ЗАПУСК МОДУЛЯ ============
local function safeRun(name, func)
    local ok, err = pcall(func)
    if not ok then
        setError(name, err)
        setStatus(name, false, "ERROR: " .. tostring(err))
        warn("[CHEF] Module '" .. name .. "' FAILED: " .. tostring(err))
    else
        setStatus(name, true, "OK")
    end
    return ok
end

-- ============ ПОМОЩНИКИ ============
local function getChar() return LP.Character end
local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

-- ============================================================
--  МОДУЛИ (каждый отдельно)
-- ============================================================

-- ============ 1. SPEED ============
_G.ChefModules["Speed"] = function()
    local conn
    conn = RS.RenderStepped:Connect(function()
        local h = getHum()
        if not h then return end
        local target = _G.ChefSpeed or 50
        local cur = h.WalkSpeed
        if math.abs(cur - target) > 0.5 then
            h.WalkSpeed = cur + (target - cur) * 0.3
        else
            h.WalkSpeed = target
        end
    end)
    _G.ChefSpeed = _G.ChefSpeed or 50
    return conn
end

-- ============ 2. JUMP POWER ============
_G.ChefModules["Jump"] = function()
    local conn
    conn = RS.RenderStepped:Connect(function()
        local h = getHum()
        if not h then return end
        local target = _G.ChefJump or 100
        if h.UseJumpPower then
            h.JumpPower = target
        else
            h.JumpHeight = target / 2
        end
    end)
    _G.ChefJump = _G.ChefJump or 100
    return conn
end

-- ============ 3. INFINITE JUMP ============
_G.ChefModules["InfJump"] = function()
    local conn
    conn = UIS.JumpRequest:Connect(function()
        local h = getHum()
        local r = getRoot()
        if not h or not r then return end
        if h:GetState() ~= Enum.HumanoidStateType.Freefall then return end
        local vel = r.AssemblyLinearVelocity
        r.AssemblyLinearVelocity = Vector3.new(vel.X, _G.ChefJump or 50, vel.Z)
    end)
    return conn
end

-- ============ 4. FLY ============
_G.ChefModules["Fly"] = function()
    local conn
    local hum = getHum()
    if hum then hum.PlatformStand = true end

    conn = RS.Heartbeat:Connect(function(dt)
        local h = getHum()
        local r = getRoot()
        if not h or not r then return end

        local move = h.MoveDirection
        local cf = Cam.CFrame
        local spd = _G.ChefFlySpeed or 50

        local targetVel = Vector3.new(0, 0, 0)
        if move.Magnitude > 0.01 then
            targetVel = cf.RightVector * move.X * spd + cf.LookVector * move.Z * spd
        end

        -- Компенсируем гравитацию
        local gravComp = Vector3.new(0, workspace.Gravity * dt, 0)
        local current = r.AssemblyLinearVelocity
        local smooth = current:Lerp(targetVel + gravComp, 0.25)

        r.AssemblyLinearVelocity = smooth
    end)

    -- При отключении убираем PlatformStand
    return conn
end

_G.ChefFlyStop = function(conn)
    if conn then conn:Disconnect() end
    local h = getHum()
    if h then h.PlatformStand = false end
end

-- ============ 5. NOCLIP ============
_G.ChefModules["Noclip"] = function()
    -- Сохраняем оригиналы
    local originals = {}
    local c = getChar()
    if c then
        for _, p in c:GetDescendants() do
            if p:IsA("BasePart") then
                originals[p] = p.CanCollide
            end
        end
    end
    _G.ChefNoclipOriginals = originals

    local conn
    conn = RS.Stepped:Connect(function()
        local c = getChar()
        if not c then return end
        for _, p in c:GetDescendants() do
            if p:IsA("BasePart") and p.CanCollide then
                p.CanCollide = false
            end
        end
    end)
    return conn
end

_G.ChefNoclipStop = function(conn)
    if conn then conn:Disconnect() end
    local orig = _G.ChefNoclipOriginals or {}
    for part, val in orig do
        if part and part.Parent then
            part.CanCollide = val
        end
    end
end

-- ============ 6. FULLBRIGHT ============
_G.ChefModules["Fullbright"] = function()
    local saved = {
        Brightness = Lighting.Brightness,
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        ClockTime = Lighting.ClockTime,
        GlobalShadows = Lighting.GlobalShadows,
    }
    _G.ChefBrightSaved = saved

    Lighting.Brightness = 2
    Lighting.ClockTime = 14
    Lighting.Ambient = Color3.fromRGB(175, 175, 175)
    Lighting.OutdoorAmbient = Color3.fromRGB(175, 175, 175)
    Lighting.GlobalShadows = false
    Lighting.FogEnd = 9e9

    for _, e in Lighting:GetChildren() do
        if e:IsA("PostEffect") then
            pcall(function() e.Enabled = false end)
        end
    end

    return true -- одноразовый, не соединение
end

_G.ChefBrightStop = function()
    local s = _G.ChefBrightSaved
    if not s then return end
    pcall(function()
        Lighting.Brightness = s.Brightness
        Lighting.ClockTime = s.ClockTime
        Lighting.Ambient = s.Ambient
        Lighting.OutdoorAmbient = s.OutdoorAmbient
        Lighting.GlobalShadows = s.GlobalShadows
    end)
end

-- ============ 7. NO FOG ============
_G.ChefModules["NoFog"] = function()
    _G.ChefFogSaved = Lighting.FogEnd
    Lighting.FogEnd = 9e9
    return true
end

_G.ChefFogStop = function()
    if _G.ChefFogSaved then
        Lighting.FogEnd = _G.ChefFogSaved
    end
end

-- ============ 8. FOV ============
_G.ChefModules["FOV"] = function()
    local conn
    _G.ChefFOVValue = _G.ChefFOVValue or 70
    conn = RS.RenderStepped:Connect(function()
        if Cam.FieldOfView ~= _G.ChefFOVValue then
            Cam.FieldOfView = _G.ChefFOVValue
        end
    end)
    return conn
end

_G.ChefFOVStop = function(conn)
    if conn then conn:Disconnect() end
    Cam.FieldOfView = 70
end

-- ============ 9. GOD MODE ============
_G.ChefModules["GodMode"] = function()
    local conn
    conn = RS.Heartbeat:Connect(function()
        local h = getHum()
        if h and h.Health > 0 and h.Health < h.MaxHealth then
            h.Health = h.MaxHealth
        end
    end)
    return conn
end

-- ============ 10. ANTI KNOCKBACK ============
_G.ChefModules["AntiKB"] = function()
    local conn
    conn = RS.Heartbeat:Connect(function()
        local r = getRoot()
        if not r then return end
        local v = r.AssemblyLinearVelocity
        -- Обрезаем экстремальные значения
        if v.Y > 80 or v.Y < -150 then
            r.AssemblyLinearVelocity = Vector3.new(v.X, math.clamp(v.Y, -150, 80), v.Z)
        end
    end)
    return conn
end

-- ============ 11. AUTO CLICKER ============
_G.ChefModules["AutoClick"] = function()
    local conn
    local timer = 0
    conn = RS.Heartbeat:Connect(function(dt)
        timer = timer + dt
        local rate = _G.ChefClickRate or 0.05
        if timer >= rate then
            timer = 0
            pcall(function()
                VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
                VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
            end)
        end
    end)
    return conn
end

-- ============================================================
--  GUI - ГЛАВНОЕ МЕНЮ
-- ============================================================

local sg = Instance.new("ScreenGui")
sg.Name = "ChefV4"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = LP:WaitForChild("PlayerGui")

-- Main frame
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 250, 0, 400)
main.Position = UDim2.new(0, 8, 0.5, -200)
main.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
main.BackgroundTransparency = 0.05
main.Active = true
main.Parent = sg
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(90, 60, 200)
stroke.Thickness = 1.5

-- Draggable
local dragging, dragStart, startPos
main.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = inp.Position; startPos = main.Position
    end
end)
UIS.InputChanged:Connect(function(inp)
    if not dragging then return end
    if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
        local d = inp.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- Title
local tBar = Instance.new("Frame", main)
tBar.Size = UDim2.new(1, 0, 0, 30)
tBar.BackgroundColor3 = Color3.fromRGB(18, 18, 32)
tBar.BorderSizePixel = 0
Instance.new("UICorner", tBar).CornerRadius = UDim.new(0, 8)

local tl = Instance.new("TextLabel", tBar)
tl.Size = UDim2.new(1, -60, 1, 0)
tl.Position = UDim2.new(0, 8, 0, 0)
tl.BackgroundTransparency = 1
tl.Text = "CHEF v4 | Delta"
tl.TextColor3 = Color3.fromRGB(140, 110, 255)
tl.TextSize = 13
tl.Font = Enum.Font.GothamBold
tl.TextXAlignment = Enum.TextXAlignment.Left

-- Close
local clBtn = Instance.new("TextButton", tBar)
clBtn.Size = UDim2.new(0, 24, 0, 24)
clBtn.Position = UDim2.new(1, -28, 0, 3)
clBtn.BackgroundColor3 = Color3.fromRGB(140, 30, 30)
clBtn.Text = "X"
clBtn.TextColor3 = Color3.new(1,1,1)
clBtn.TextSize = 12
clBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", clBtn).CornerRadius = UDim.new(0, 5)

-- Scroll
local scr = Instance.new("ScrollingFrame", main)
scr.Size = UDim2.new(1, -6, 1, -36)
scr.Position = UDim2.new(0, 3, 0, 34)
scr.BackgroundTransparency = 1
scr.ScrollBarThickness = 3
scr.ScrollBarImageColor3 = Color3.fromRGB(90, 60, 200)
scr.CanvasSize = UDim2.new(0,0,0,0)
scr.AutomaticCanvasSize = Enum.AutomaticSize.Y

local ll = Instance.new("UIListLayout", scr)
ll.Padding = UDim.new(0, 2)
ll.SortOrder = Enum.SortOrder.LayoutOrder
local pd = Instance.new("UIPadding", scr)
pd.PaddingLeft = UDim.new(0, 3)
pd.PaddingRight = UDim.new(0, 3)
pd.PaddingBottom = UDim.new(0, 5)

-- ============ TABS (вкладки) ============
-- Создаём 3 вкладки: ЧИТЫ | СТАТУС | ОШИБКИ
local tabBar = Instance.new("Frame", main)
tabBar.Size = UDim2.new(1, 0, 0, 0) -- скрыт пока не нужен
tabBar.BackgroundTransparency = 1

-- Вместо табов делаем просто 2 секции: CHEATS и STATUS LOG

-- ============ UI HELPERS ============
local function section(txt)
    local f = Instance.new("Frame", scr)
    f.Size = UDim2.new(1, 0, 0, 22)
    f.BackgroundColor3 = Color3.fromRGB(22, 22, 38)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 4)
    local l = Instance.new("TextLabel", f)
    l.Size = UDim2.new(1, -10, 1, 0)
    l.Position = UDim2.new(0, 6, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = Color3.fromRGB(150, 130, 255)
    l.TextSize = 10
    l.Font = Enum.Font.GothamBold
    l.TextXAlignment = Enum.TextXAlignment.Left
end

-- Хранилище коннекций модулей
local conns = {}

local function toggleMod(name, def, onFunc, offFunc)
    local f = Instance.new("Frame", scr)
    f.Size = UDim2.new(1, 0, 0, 28)
    f.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 4)

    local l = Instance.new("TextLabel", f)
    l.Size = UDim2.new(1, -48, 1, 0)
    l.Position = UDim2.new(0, 8, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = name
    l.TextColor3 = def and Color3.fromRGB(150, 130, 255) or Color3.fromRGB(180, 180, 200)
    l.TextSize = 11
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left

    local bg = Instance.new("Frame", f)
    bg.Size = UDim2.new(0, 30, 0, 14)
    bg.Position = UDim2.new(1, -38, 0.5, -7)
    bg.BackgroundColor3 = def and Color3.fromRGB(90, 60, 200) or Color3.fromRGB(35, 35, 55)
    bg.BorderSizePixel = 0
    Instance.new("UICorner", bg).CornerRadius = UDim.new(1, 0)

    local dot = Instance.new("Frame", bg)
    dot.Size = UDim2.new(0, 10, 0, 10)
    dot.Position = def and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
    dot.BackgroundColor3 = Color3.new(1,1,1)
    dot.BorderSizePixel = 0
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

    local b = Instance.new("TextButton", f)
    b.Size = UDim2.new(1, 0, 1, 0)
    b.BackgroundTransparency = 1
    b.Text = ""

    local on = def or false
    b.MouseButton1Click:Connect(function()
        on = not on
        TS:Create(bg, TweenInfo.new(0.1), {BackgroundColor3 = on and Color3.fromRGB(90,60,200) or Color3.fromRGB(35,35,55)}):Play()
        TS:Create(dot, TweenInfo.new(0.1), {Position = on and UDim2.new(1,-12,0.5,-5) or UDim2.new(0,2,0.5,-5)}):Play()
        TS:Create(l, TweenInfo.new(0.1), {TextColor3 = on and Color3.fromRGB(150,130,255) or Color3.fromRGB(180,180,200)}):Play()

        if on then
            local mod = _G.ChefModules[name]
            if mod then
                local ok = safeRun(name, function()
                    local result = mod()
                    conns[name] = result
                end)
                if ok then setStatus(name, true, "Active") end
            else
                onFunc()
                setStatus(name, true, "Active (inline)")
            end
        else
            -- Stop
            local stopFunc = _G["Chef" .. name .. "Stop"]
            if stopFunc then
                pcall(stopFunc, conns[name])
                conns[name] = nil
            elseif offFunc then
                offFunc()
            elseif conns[name] then
                pcall(function() conns[name]:Disconnect() end)
                conns[name] = nil
            end
            setStatus(name, false, "Stopped")
        end
    end)
end

local function sliderMod(name, minV, maxV, def, varName)
    local f = Instance.new("Frame", scr)
    f.Size = UDim2.new(1, 0, 0, 36)
    f.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 4)

    local l = Instance.new("TextLabel", f)
    l.Size = UDim2.new(0.6, -8, 0, 14)
    l.Position = UDim2.new(0, 8, 0, 3)
    l.BackgroundTransparency = 1
    l.Text = name
    l.TextColor3 = Color3.fromRGB(180, 180, 200)
    l.TextSize = 9
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left

    local vl = Instance.new("TextLabel", f)
    vl.Size = UDim2.new(0.3, -8, 0, 14)
    vl.Position = UDim2.new(0.7, 0, 0, 3)
    vl.BackgroundTransparency = 1
    vl.Text = tostring(def)
    vl.TextColor3 = Color3.fromRGB(130, 110, 230)
    vl.TextSize = 10
    vl.Font = Enum.Font.GothamBold
    vl.TextXAlignment = Enum.TextXAlignment.Right

    local trk = Instance.new("Frame", f)
    trk.Size = UDim2.new(1, -16, 0, 4)
    trk.Position = UDim2.new(0, 8, 0, 24)
    trk.BackgroundColor3 = Color3.fromRGB(30, 30, 48)
    trk.BorderSizePixel = 0
    Instance.new("UICorner", trk).CornerRadius = UDim.new(1, 0)

    local pct = (def - minV) / (maxV - minV)
    local fl = Instance.new("Frame", trk)
    fl.Size = UDim2.new(pct, 0, 1, 0)
    fl.BackgroundColor3 = Color3.fromRGB(90, 60, 200)
    fl.BorderSizePixel = 0
    Instance.new("UICorner", fl).CornerRadius = UDim.new(1, 0)

    local kn = Instance.new("Frame", trk)
    kn.Size = UDim2.new(0, 10, 0, 10)
    kn.Position = UDim2.new(pct, -5, 0.5, -5)
    kn.BackgroundColor3 = Color3.new(1,1,1)
    kn.BorderSizePixel = 0
    Instance.new("UICorner", kn).CornerRadius = UDim.new(1, 0)

    _G[varName] = def
    local isDrag = false

    local function upd(x)
        local ax = trk.AbsolutePosition.X
        local aw = trk.AbsoluteSize.X
        if aw <= 0 then return end
        local r = math.clamp((x - ax) / aw, 0, 1)
        local val = math.floor(minV + (maxV - minV) * r)
        _G[varName] = val
        vl.Text = tostring(val)
        fl.Size = UDim2.new(r, 0, 1, 0)
        kn.Position = UDim2.new(r, -5, 0.5, -5)
    end

    local tb = Instance.new("TextButton", trk)
    tb.Size = UDim2.new(1, 12, 0, 22)
    tb.Position = UDim2.new(0, -6, 0, -9)
    tb.BackgroundTransparency = 1
    tb.Text = ""
    tb.Active = true

    tb.MouseButton1Down:Connect(function(x) isDrag = true; upd(x) end)
    tb.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then isDrag = true; upd(inp.Position.X) end
    end)
    UIS.InputChanged:Connect(function(inp)
        if not isDrag then return end
        if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then upd(inp.Position.X) end
    end)
    UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then isDrag = false end
    end)
end

-- ============================================================
--  СТРОИМ ОСНОВНОЕ МЕНЮ
-- ============================================================

section("Movement")
toggleMod("Speed", false)
sliderMod("Speed Value", 16, 500, 50, "ChefSpeed")
toggleMod("Jump", false)
sliderMod("Jump Power", 0, 500, 100, "ChefJump")
toggleMod("InfJump", false)
toggleMod("Fly", false)
sliderMod("Fly Speed", 10, 500, 50, "ChefFlySpeed")
toggleMod("Noclip", false)

section("Visual")
toggleMod("Fullbright", false)
toggleMod("NoFog", false)
toggleMod("FOV", false)
sliderMod("FOV Value", 30, 120, 70, "ChefFOVValue")

section("Player")
toggleMod("GodMode", false)
toggleMod("AntiKB", false)

section("Other")
toggleMod("AutoClick", false)
sliderMod("Click Rate (x100)", 1, 50, 5, "ChefClickRate")

-- ============================================================
--  КНОПКА "ЛОГ СТАТУСА" — для отправки мне
-- ============================================================
section("Debug")

local logBtn = Instance.new("Frame", scr)
logBtn.Size = UDim2.new(1, 0, 0, 28)
logBtn.BackgroundColor3 = Color3.fromRGB(25, 50, 25)
logBtn.BorderSizePixel = 0
Instance.new("UICorner", logBtn).CornerRadius = UDim.new(0, 4)

local logB = Instance.new("TextButton", logBtn)
logB.Size = UDim2.new(1, 0, 1, 0)
logB.BackgroundTransparency = 1
logB.Text = "📋 Copy Status Report"
logB.TextColor3 = Color3.fromRGB(100, 220, 100)
logB.TextSize = 11
logB.Font = Enum.Font.GothamBold

local errBtn = Instance.new("Frame", scr)
errBtn.Size = UDim2.new(1, 0, 0, 28)
errBtn.BackgroundColor3 = Color3.fromRGB(50, 25, 25)
errBtn.BorderSizePixel = 0
Instance.new("UICorner", errBtn).CornerRadius = UDim.new(0, 4)

local errB = Instance.new("TextButton", errBtn)
errB.Size = UDim2.new(1, 0, 1, 0)
errB.BackgroundTransparency = 1
errB.Text = "🔴 Show Errors"
errB.TextColor3 = Color3.fromRGB(220, 100, 100)
errB.TextSize = 11
errB.Font = Enum.Font.GothamBold

-- Лог окно (появляется поверх)
local logWin = Instance.new("Frame")
logWin.Size = UDim2.new(0, 240, 0, 300)
logWin.Position = UDim2.new(0, 270, 0.5, -150)
logWin.BackgroundColor3 = Color3.fromRGB(8, 8, 15)
logWin.BackgroundTransparency = 0.05
logWin.Visible = false
logWin.Active = true
logWin.Parent = sg
Instance.new("UICorner", logWin).CornerRadius = UDim.new(0, 8)

local logStroke = Instance.new("UIStroke", logWin)
logStroke.Color = Color3.fromRGB(60, 60, 120)
logStroke.Thickness = 1

local logTitle = Instance.new("TextLabel", logWin)
logTitle.Size = UDim2.new(1, -30, 0, 24)
logTitle.Position = UDim2.new(0, 8, 0, 4)
logTitle.BackgroundTransparency = 1
logTitle.Text = "STATUS REPORT"
logTitle.TextColor3 = Color3.fromRGB(140, 120, 255)
logTitle.TextSize = 11
logTitle.Font = Enum.Font.GothamBold
logTitle.TextXAlignment = Enum.TextXAlignment.Left

local logClose = Instance.new("TextButton", logWin)
logClose.Size = UDim2.new(0, 22, 0, 22)
logClose.Position = UDim2.new(1, -26, 0, 4)
logClose.BackgroundColor3 = Color3.fromRGB(120, 30, 30)
logClose.Text = "X"
logClose.TextColor3 = Color3.new(1,1,1)
logClose.TextSize = 10
logClose.Font = Enum.Font.GothamBold
Instance.new("UICorner", logClose).CornerRadius = UDim.new(0, 4)
logClose.MouseButton1Click:Connect(function() logWin.Visible = false end)

local logScroll = Instance.new("ScrollingFrame", logWin)
logScroll.Size = UDim2.new(1, -12, 1, -34)
logScroll.Position = UDim2.new(0, 6, 0, 30)
logScroll.BackgroundTransparency = 1
logScroll.ScrollBarThickness = 2
logScroll.CanvasSize = UDim2.new(0,0,0,0)
logScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y

local logLayout = Instance.new("UIListLayout", logScroll)
logLayout.Padding = UDim.new(0, 2)
logLayout.SortOrder = Enum.SortOrder.LayoutOrder

local function addLog(text, color)
    local l = Instance.new("TextLabel", logScroll)
    l.Size = UDim2.new(1, -4, 0, 16)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = color or Color3.new(1,1,1)
    l.TextSize = 9
    l.Font = Enum.Font.Code
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextWrapped = true
end

-- Copy Status
logB.MouseButton1Click:Connect(function()
    logWin.Visible = true

    -- Чистим
    for _, child in logScroll:GetChildren() do
        if child:IsA("TextLabel") then child:Destroy() end
    end

    addLog("=== CHEF v4 STATUS ===", Color3.fromRGB(200, 200, 100))
    addLog("Time: " .. os.date("%H:%M:%S"), Color3.fromRGB(150, 150, 150))
    addLog("Game: " .. game.Name, Color3.fromRGB(150, 150, 150))
    addLog("---", Color3.fromRGB(80, 80, 80))

    -- Статус модулей
    for name, _ in pairs(_G.ChefModules) do
        local st = _G.ChefStatus[name]
        if st then
            local col = st.active and Color3.fromRGB(80, 220, 80) or Color3.fromRGB(200, 60, 60)
            addLog(name .. ": " .. (st.active and "ON" or "OFF") .. " | " .. st.message, col)
        else
            addLog(name .. ": NOT TESTED", Color3.fromRGB(120, 120, 120))
        end
    end

    addLog("---", Color3.fromRGB(80, 80, 80))
    addLog("Active connections:", Color3.fromRGB(150, 150, 200))
    local count = 0
    for name, c in pairs(conns) do
        if c then
            count = count + 1
            addLog("  " .. name .. ": " .. tostring(c), Color3.fromRGB(100, 200, 100))
        end
    end
    if count == 0 then
        addLog("  (none)", Color3.fromRGB(100, 100, 100))
    end

    addLog("---", Color3.fromRGB(80, 80, 80))
    addLog("Settings:", Color3.fromRGB(150, 150, 200))
    addLog("  Speed: " .. tostring(_G.ChefSpeed), Color3.fromRGB(180, 180, 180))
    addLog("  Jump: " .. tostring(_G.ChefJump), Color3.fromRGB(180, 180, 180))
    addLog("  FlySpeed: " .. tostring(_G.ChefFlySpeed), Color3.fromRGB(180, 180, 180))
    addLog("  FOV: " .. tostring(_G.ChefFOVValue), Color3.fromRGB(180, 180, 180))
    addLog("  ClickRate: " .. tostring(_G.ChefClickRate), Color3.fromRGB(180, 180, 180))

    -- Копируем в буфер
    local report = {}
    for _, child in logScroll:GetChildren() do
        if child:IsA("TextLabel") then
            table.insert(report, child.Text)
        end
    end
    local fullReport = table.concat(report, "\n")

    pcall(function()
        if setclipboard then
            setclipboard(fullReport)
            addLog("COPIED TO CLIPBOARD!", Color3.fromRGB(80, 220, 80))
        elseif Clipboard and Clipboard.Set then
            Clipboard.Set(fullReport)
            addLog("COPIED!", Color3.fromRGB(80, 220, 80))
        else
            addLog("No clipboard func available", Color3.fromRGB(220, 180, 60))
        end
    end)
end)

-- Show Errors
errB.MouseButton1Click:Connect(function()
    logWin.Visible = true

    for _, child in logScroll:GetChildren() do
        if child:IsA("TextLabel") then child:Destroy() end
    end

    addLog("=== ERRORS ===", Color3.fromRGB(220, 80, 80))

    local hasErrors = false
    for name, data in pairs(_G.ChefErrors) do
        hasErrors = true
        addLog("[" .. data.time .. "] " .. name, Color3.fromRGB(220, 100, 100))
        addLog("  " .. data.error, Color3.fromRGB(200, 150, 150))
    end

    if not hasErrors then
        addLog("No errors detected!", Color3.fromRGB(80, 200, 80))
    end
end)

-- Close
clBtn.MouseButton1Click:Connect(function()
    main.Visible = false
    logWin.Visible = false
    local rb = Instance.new("TextButton", sg)
    rb.Size = UDim2.new(0, 32, 0, 32)
    rb.Position = UDim2.new(0, 5, 0, 5)
    rb.BackgroundColor3 = Color3.fromRGB(90, 60, 200)
    rb.Text = "C"
    rb.TextColor3 = Color3.new(1,1,1)
    rb.TextSize = 14
    rb.Font = Enum.Font.GothamBold
    rb.Active = true
    Instance.new("UICorner", rb).CornerRadius = UDim.new(1, 0)
    rb.MouseButton1Click:Connect(function()
        main.Visible = true
        rb:Destroy()
    end)
end)

-- ============ RESPAWN ============
LP.CharacterAdded:Connect(function()
    task.wait(1.5)
    -- Перезапускаем активные модули после респавна
    if _G.ChefStatus["Speed"] and _G.ChefStatus["Speed"].active then
        local h = getHum()
        if h then h.WalkSpeed = _G.ChefSpeed or 50 end
    end
    if _G.ChefStatus["Jump"] and _G.ChefStatus["Jump"].active then
        local h = getHum()
        if h then h.JumpPower = _G.ChefJump or 100 end
    end
    if _G.ChefStatus["Fly"] and _G.ChefStatus["Fly"].active then
        -- Fly должен работать автоматически через Heartbeat
    end
end)

print("============================")
print("  CHEF v4.0 | DELTA SAFE")
print("  Modular System")
print("============================")
print("Кикает? Нажми 'Copy Status Report'")
print("Скинь мне результат - я найду проблему")
