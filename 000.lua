--[[ BOOT AUTOTEST - сам гоняет ступени 0..4, после кика показывает виновника ]]
local STEP = 15
local PL = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LP = PL.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")

local FILE = "HY/bootauto.txt"
local function ensure() pcall(function() if not isfolder("HY") then makefolder("HY") end end) end
ensure()

-- плашка
local g = Instance.new("ScreenGui")
g.Name = "BOOTAUTO" g.ResetOnSpawn = false g.DisplayOrder = 700 g.Parent = PG
local box = Instance.new("Frame", g)
box.Size = UDim2.fromOffset(310, 230)
box.Position = UDim2.new(0.5, -155, 0.28, 0)
box.BackgroundColor3 = Color3.fromRGB(20, 18, 34)
box.BorderSizePixel = 0
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
Instance.new("UIStroke", box).Color = Color3.fromRGB(70, 60, 110)
local t = Instance.new("TextLabel", box)
t.Size = UDim2.new(1,-16,1,-16) t.Position = UDim2.new(0,8,0,8)
t.BackgroundTransparency = 1 t.Font = Enum.Font.GothamBold t.TextSize = 15
t.TextColor3 = Color3.new(1,1,1) t.TextWrapped = true
t.TextXAlignment = Enum.TextXAlignment.Left
t.TextYAlignment = Enum.TextYAlignment.Top

local function say(s) t.Text = s end
local function logf(s)
    print("[BT] "..s)
    pcall(function()
        local old = (isfile(FILE) and readfile(FILE)) or ""
        writefile(FILE, old .. s .. "\n")
    end)
end

--===== ПОКАЗАТЬ РЕЗУЛЬТАТ ПРОШЛОГО ЗАПУСКА =====
do
    local old = (isfile(FILE) and readfile(FILE)) or ""
    local last, culprit
    for line in string.gmatch(old, "[^\r\n]+") do
        local n = string.match(line, "STAGE (%d+)")
        if n then culprit = n end
        if string.find(line, "ALL CLEAN") then culprit = "clean" end
        if string.find(line, "AUTOTEST START") then last = true end
    end
    if culprit == "clean" then
        say("ПРОШЛЫЙ РАЗ:\nВСЕ 5 СТУПЕНЕЙ ЧИСТЫ.\nКик не от инициализации.\n\n(новый тест через 3с...)")
    elseif culprit then
        say("ПРОШЛЫЙ РАЗ:\nКИК на СТУПЕНИ "..culprit.."\n\n("..culprit.." = виновник)\nновый тест через 3с...")
    else
        say("BOOT AUTOTEST\nновый тест через 3с...")
    end
end

task.wait(3)
writefile(FILE, "")
logf("=== START ===")

local conns = {}
getgenv().HYPERION = { Ver = "bt", Conns = conns }

task.spawn(function()
    logf("STAGE 0 active: getgenv")
    say("СТУПЕНЬ 0: getgenv\n\nждём "..STEP.." сек...")
    task.wait(STEP)

    RS:BindToRenderStep("BT", 1000, function() end)
    logf("STAGE 1 active: +BindToRenderStep")
    say("СТУПЕНЬ 1: +bind step\n\nждём "..STEP.." сек...")
    task.wait(STEP)

    table.insert(conns, RS.RenderStepped:Connect(function() end))
    logf("STAGE 2 active: +RenderStepped conn")
    say("СТУПЕНЬ 2: +RenderStepped\n\nждём "..STEP.." сек...")
    task.wait(STEP)

    table.insert(conns, UIS.InputBegan:Connect(function() end))
    table.insert(conns, UIS.InputChanged:Connect(function() end))
    table.insert(conns, UIS.InputEnded:Connect(function() end))
    table.insert(conns, LP.CharacterAdded:Connect(function() end))
    logf("STAGE 3 active: +Input/CharAdded conns")
    say("СТУПЕНЬ 3: +Input/CharAdded\n\nждём "..STEP.." сек...")
    task.wait(STEP)

    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    getgenv().BT_RP = rp
    local c = LP.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h then
        local jp, ws = h.JumpPower, h.WalkSpeed  -- чистое чтение
    end
    logf("STAGE 4 active: +Raycast/charRead")
    say("СТУПЕНЬ 4: +Raycast/charRead\n\nждём "..STEP.." сек...")
    task.wait(STEP)

    logf("ALL CLEAN (75s, 5 stages)")
    say("ВСЕ 5 СТУПЕНЕЙ ЧИСТЫ\n75 сек без кика.\n\nИнициализация не виновата.")
end)
