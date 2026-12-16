--[[ DIAG - сам по себе, ловит ошибку на экран ]]
local ok, err = pcall(function()

local RS = game:GetService("RunService")
local LP = game:GetService("Players").LocalPlayer
local PG = LP:WaitForChild("PlayerGui")
local CG = game:GetService("CoreGui")

-- плашка результата
local g = Instance.new("ScreenGui")
g.Name = "DIAG" g.ResetOnSpawn = false g.DisplayOrder = 400 g.Parent = PG
local box = Instance.new("Frame", g)
box.Size = UDim2.fromOffset(300, 320)
box.Position = UDim2.new(0, 10, 0.08, 0)
box.BackgroundColor3 = Color3.fromRGB(14,14,18)
box.BorderSizePixel = 0
Instance.new("UICorner", box).CornerRadius = UDim.new(0,10)
local txt = Instance.new("TextLabel", box)
txt.Size = UDim2.new(1,-16,1,-16)
txt.Position = UDim2.new(0,8,0,8)
txt.BackgroundTransparency = 1
txt.Font = Enum.Font.Code txt.TextSize = 12
txt.TextColor3 = Color3.new(1,1,1)
txt.TextXAlignment = Enum.TextXAlignment.Left
txt.TextYAlignment = Enum.TextYAlignment.Top
txt.TextWrapped = true

local out = {}
local function say(s) out[#out+1] = s txt.Text = table.concat(out, "\n") end

say("DIAG start")

-- log в файл, переживает кик
local function logf(s)
    print("[DIAG] "..s)
    pcall(function()
        if not isfolder("HY") then makefolder("HY") end
        local f = "HY/diag.txt"
        local old = (isfile(f) and readfile(f)) or ""
        writefile(f, old .. s .. "\n")
    end)
end

--====== ТЕСТ 1: bind-step ======
say("[1] bind step...")
logf("T1 bind step")
RS:BindToRenderStep("DIAG", 1000, function() end)
say("   OK")

--====== ТЕСТ 2: GUI + кнопка в PlayerGui ======
say("[2] PlayerGui GUI...")
logf("T2 playergui")
local bgui = Instance.new("ScreenGui")
bgui.Name = "DIAG2" bgui.ResetOnSpawn = false bgui.Parent = PG
local b = Instance.new("TextButton", bgui)
b.Size = UDim2.fromOffset(50,50) b.Position = UDim2.fromOffset(10,300)
b.Text = "" b.BackgroundColor3 = Color3.fromRGB(20,20,25)
Instance.new("UICorner", b).CornerRadius = UDim.new(1,0)
say("   OK")

--====== ТЕСТ 3: пул объектов в CoreGui ======
say("[3] pool CoreGui...")
logf("T3 pool")
local rg = Instance.new("Folder") rg.Name = "DIAG3" rg.Parent = CG
local made = 0
for i = 1, 74 do
    local f = Instance.new("Frame", rg)
    f.BorderSizePixel = 0 f.BackgroundColor3 = Color3.new(1,1,1) f.Visible = false
    Instance.new("UIStroke", f)
    made = made + 1
end
say("   OK ("..made.." frames)")

--====== ТЕСТ 4: уведомления ======
say("[4] notify...")
logf("T4 notify")
for i = 1, 6 do
    local f = Instance.new("Frame")
    f.Size = UDim2.new(0,150,0,36) f.BackgroundColor3 = Color3.fromRGB(20,20,25)
    f.BorderSizePixel = 0 f.Parent = bgui
    task.wait(0.05)
    task.delay(3, function() if f.Parent then f:Destroy() end end)
end
say("   OK")

say("")
say("ВСЕ 4 ТЕСТА ПРОЙДЕНЫ.")
say("Если НЕ кикнуло 90 сек ->")
say("обвязка чиста, копать модули.")
say("Если кикнуло -> виновен")
say("последний пройденный тест.")

logf("DONE all passed")

task.delay(90, function()
    say("90 сек прошло.")
    say("КИКА НЕ БЫЛО.")
    logf("90s NO KICK")
end)

end)

-- если что-то упало - показываем ошибку на экран (консоль не нужна)
if not ok then
    local PG = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local g = Instance.new("ScreenGui")
    g.Name = "DIAGERR" g.ResetOnSpawn = false g.DisplayOrder = 500 g.Parent = PG
    local f = Instance.new("Frame", g)
    f.Size = UDim2.fromOffset(320,200) f.Position = UDim2.new(0,10,0.2,0)
    f.BackgroundColor3 = Color3.fromRGB(40,14,14) f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0,10)
    local t = Instance.new("TextLabel", f)
    t.Size = UDim2.new(1,-16,1,-16) t.Position = UDim2.new(0,8,0,8)
    t.BackgroundTransparency = 1 t.Font = Enum.Font.Code t.TextSize = 12
    t.TextColor3 = Color3.new(1,1,1) t.TextWrapped = true
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextYAlignment = Enum.TextYAlignment.Top
    t.Text = "ОШИБКА:\n\n"..tostring(err)
    pcall(function()
        if not isfolder("HY") then makefolder("HY") end
        writefile("HY/err.txt", tostring(err))
    end)
end
