--[[ INJECT TEST - кикает ли сам факт инжекта ]]
local PG = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

local g = Instance.new("ScreenGui")
g.Name = "INJ" g.ResetOnSpawn = false g.DisplayOrder = 900 g.Parent = PG

local b = Instance.new("Frame", g)
b.Size = UDim2.fromOffset(300, 120)
b.Position = UDim2.new(0.5, -150, 0.4, 0)
b.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
b.BorderSizePixel = 0
Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)

local t = Instance.new("TextLabel", b)
t.Size = UDim2.new(1, -16, 1, -16)
t.Position = UDim2.new(0, 8, 0, 8)
t.BackgroundTransparency = 1
t.Font = Enum.Font.GothamBold
t.TextSize = 18
t.TextColor3 = Color3.new(1, 1, 1)
t.Text = "INJECT TEST\nzhdi 60 sekund"

task.spawn(function()
    for i = 60, 1, -1 do
        t.Text = "INJECT TEST\n" .. i .. " sekund"
        task.wait(1)
    end
    t.Text = "60 SEK\nKIKANET NE\nINJEKT"
end)
