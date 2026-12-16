--[[ LOOP TEST - bind-step vs Heartbeat vs nicikla ]]
local RS = game:GetService("RunService")
local PG = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

-- ===== VOBERI REZHIM: "bind", "heart" ili "none" =====
local MODE = "bind"

local FILE = "HY/looptest.txt"
pcall(function() if not isfolder("HY") then makefolder("HY") end end)
local function logf(s)
    print("[LT] "..s)
    pcall(function()
        local old = (isfile(FILE) and readfile(FILE)) or ""
        writefile(FILE, old .. s .. "\n")
    end)
end

-- плашка
local g = Instance.new("ScreenGui")
g.Name = "LOOPT" g.ResetOnSpawn = false g.DisplayOrder = 800 g.Parent = PG
local box = Instance.new("Frame", g)
box.Size = UDim2.fromOffset(320, 220)
box.Position = UDim2.new(0.5, -160, 0.28, 0)
box.BackgroundColor3 = Color3.fromRGB(24, 18, 34)
box.BorderSizePixel = 0
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
Instance.new("UIStroke", box).Color = Color3.fromRGB(90, 60, 140)
local t = Instance.new("TextLabel", box)
t.Size = UDim2.new(1,-16,1,-16) t.Position = UDim2.new(0,8,0,8)
t.BackgroundTransparency = 1 t.Font = Enum.Font.GothamBold t.TextSize = 15
t.TextColor3 = Color3.new(1,1,1) t.TextWrapped = true
t.TextXAlignment = Enum.TextXAlignment.Left
t.TextYAlignment = Enum.TextYAlignment.Top

local function say(s) t.Text = s end

-- показать результат прошлого прогона
do
    local old = (isfile(FILE) and readfile(FILE)) or ""
    if string.find(old, "RESULT bind: KICK") then
        say("PROSHLYI PROGN:\nmode=bind -> KICK")
    elseif string.find(old, "RESULT bind: CLEAN") then
        say("PROSHLYI PROGN:\nmode=bind -> CHISTO")
    end
    if string.find(old, "RESULT heart: KICK") then
        say("\nmode=heart -> KICK")
    elseif string.find(old, "RESULT heart: CLEAN") then
        say("\nmode=heart -> CHISTO")
    end
    if string.find(old, "RESULT none: KICK") then
        say("\nmode=none -> KICK")
    elseif string.find(old, "RESULT none: CLEAN") then
        say("\nmode=none -> CHISTO")
    end
    say("\n\nTEPER REZHIM: " .. MODE)
    say("prosto zhdi")
end

logf("START mode=" .. MODE)

-- сам тест
if MODE == "bind" then
    RS:BindToRenderStep("LT", Enum.RenderPriority.Last.Value + 2, function() end)
elseif MODE == "heart" then
    RS.Heartbeat:Connect(function() end)
end
-- MODE == "none" -> ничего не создаём

task.delay(90, function()
    logf("RESULT " .. MODE .. ": CLEAN")
    say("90 SEKD PROSHLO")
    say("mode=" .. MODE .. " -> CHISTO")
    say("\nTEPER SMENI MODE I")
    say("INZHECTI SNOVA")
end)
