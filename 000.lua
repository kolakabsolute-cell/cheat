local PG = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local CG = game:GetService("CoreGui")
local RS = game:GetService("RunService")

local g = Instance.new("ScreenGui")
g.Name = "AAA" g.ResetOnSpawn = false g.DisplayOrder = 500 g.Parent = PG

local box = Instance.new("Frame", g)
box.Size = UDim2.fromOffset(280, 240)
box.Position = UDim2.new(0, 12, 0.1, 0)
box.BackgroundColor3 = Color3.fromRGB(40, 22, 70)
box.BorderSizePixel = 0
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)

local t = Instance.new("TextLabel", box)
t.Size = UDim2.new(1, -16, 1, -16)
t.Position = UDim2.new(0, 8, 0, 8)
t.BackgroundTransparency = 1
t.Font = Enum.Font.GothamBold
t.TextSize = 16
t.TextColor3 = Color3.new(1, 1, 1)
t.TextWrapped = true
t.TextXAlignment = Enum.TextXAlignment.Left
t.TextYAlignment = Enum.TextYAlignment.Top
t.Text = "AAA\nновый скрипт работает"

-- 3 теста по очереди, каждые 20 сек
local steps = {
    function()
        RS:BindToRenderStep("AAA", 1000, function() end)
        return "1 bind step: OK"
    end,
    function()
        local f = Instance.new("Folder") f.Name = "AAAPool" f.Parent = CG
        for i = 1, 70 do
            local fr = Instance.new("Frame", f)
            fr.BorderSizePixel = 0 fr.Visible = false
            Instance.new("UIStroke", fr)
        end
        return "2 pool 70 obj: OK"
    end,
    function()
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(60, 60) b.Position = UDim2.new(0, 20, 0.6, 0)
        b.Text = "AAA2" b.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
        b.Parent = g
        return "3 button: OK"
    end,
}

local i = 0
RS:BindToRenderStep("AAAprog", 1001, function() end)
while i < #steps do
    i = i + 1
    local ok, res = pcall(steps[i])
    if not ok then
        t.Text = "ОШИБКА на шагу "..i.."\n\n"..tostring(res)
        break
    end
    t.Text = "AAA\n"..res.."\n\nкикнет - виновен шаг "..i
    task.wait(20)
end

task.wait(60)
t.Text = "AAA\nВСЕ 3 ШАГА OK\n60 сек без кика\nобвязка чиста"
