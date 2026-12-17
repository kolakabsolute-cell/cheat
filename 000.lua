-- ПАТЧ: постоянная кнопка меню
local LP = game:GetService("Players").LocalPlayer

local sg = LP.PlayerGui:FindFirstChild("ChefV41")
if not sg then
    warn("Меню не найдено! Сначала запусти основной скрипт CHEF v4.1")
    return
end

-- Ищем главное окно
local main = nil
for _, ch in sg:GetChildren() do
    if ch:IsA("Frame") then main = ch break end
end
if not main then
    warn("Окно CHEF не найдено")
    return
end

-- Ищем шапку и старую кнопку X
local tBar = nil
for _, ch in main:GetChildren() do
    if ch:IsA("Frame") then tBar = ch break end
end

local oldX = nil
if tBar then
    for _, ch in tBar:GetChildren() do
        if ch:IsA("TextButton") and ch.Text == "X" then oldX = ch break end
    end
end

-- Удаляем старую временную кнопку C
for _, ch in sg:GetChildren() do
    if ch:IsA("TextButton") then ch:Destroy() break end
end

-- СОЗДАЁМ ПОСТОЯННУЮ КНОПКУ
local tb = Instance.new("TextButton")
tb.Size = UDim2.new(0, 44, 0, 44)
tb.Position = UDim2.new(0, 6, 0, 6)
tb.BackgroundColor3 = Color3.fromRGB(80, 55, 190)
tb.Text = "CHEF"
tb.TextColor3 = Color3.new(1, 1, 1)
tb.TextSize = 11
tb.Font = Enum.Font.GothamBold
tb.Active = true
tb.Parent = sg
Instance.new("UICorner", tb).CornerRadius = UDim.new(1, 0)

-- Перетаскивание + отличение тапа от свайпа
local UIS = game:GetService("UserInputService")
local drag, ds, sp, moved = false, nil, nil, false

tb.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        drag = true; ds = i.Position; sp = tb.Position; moved = false
    end
end)

tb.InputChanged:Connect(function(i)
    if not drag then return end
    if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
        local d = i.Position - ds
        if math.abs(d.X) > 6 or math.abs(d.Y) > 6 then moved = true end
        tb.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
    end
end)

UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        drag = false
    end
end)

-- Тап = показать/спрятать меню
tb.MouseButton1Click:Connect(function()
    if moved then return end
    main.Visible = not main.Visible
    tb.BackgroundColor3 = main.Visible and Color3.fromRGB(110, 80, 230) or Color3.fromRGB(80, 55, 190)
end)

-- Новая кнопка X: просто прячет меню (кнопка CHEF останется)
if oldX then oldX:Destroy() end
if tBar then
    local newX = Instance.new("TextButton")
    newX.Size = UDim2.new(0, 22, 0, 22)
    newX.Position = UDim2.new(1, -25, 0, 3)
    newX.BackgroundColor3 = Color3.fromRGB(130, 30, 30)
    newX.Text = "X"
    newX.TextColor3 = Color3.new(1, 1, 1)
    newX.TextSize = 11
    newX.Font = Enum.Font.GothamBold
    newX.Parent = tBar
    Instance.new("UICorner", newX).CornerRadius = UDim.new(0, 4)
    newX.MouseButton1Click:Connect(function()
        main.Visible = false
    end)
end

print("[PATCH] Постоянная кнопка CHEF установлена!")
