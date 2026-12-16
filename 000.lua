--[[ BOOT TEST - isolates v3.5 init ]]
local STAGE = 0 -- меняй 0 -> 1 -> 2 -> 3 -> 4

local PL = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LP = PL.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")

-- экран
local g = Instance.new("ScreenGui")
g.Name = "BOOTTEST"
g.ResetOnSpawn = false
g.DisplayOrder = 600
g.Parent = PG

local box = Instance.new("Frame", g)
box.Size = UDim2.fromOffset(300, 260)
box.Position = UDim2.new(0, 12, 0.12, 0)
box.BackgroundColor3 = Color3.fromRGB(20, 18, 34)
box.BorderSizePixel = 0
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)

local t = Instance.new("TextLabel", box)
t.Size = UDim2.new(1, -16, 1, -16)
t.Position = UDim2.new(0, 8, 0, 8)
t.BackgroundTransparency = 1
t.Font = Enum.Font.Code
t.TextSize = 13
t.TextColor3 = Color3.new(1, 1, 1)
t.TextWrapped = true
t.TextXAlignment = Enum.TextXAlignment.Left
t.TextYAlignment = Enum.TextYAlignment.Top
t.Text = "BOOT TEST"

local function log(s)
    print("[BOOT"..STAGE.."] "..s)
    pcall(function()
        if not isfolder("HY") then makefolder("HY") end
        local f = "HY/boot.txt"
        local old = (isfile(f) and readfile(f)) or ""
        writefile(f, old .. ("[stage %d] %s\n"):format(STAGE, s))
    end)
end

local function say(s)
    t.Text = t.Text .. "\n" .. s
end

-- файл, чтобы после кика увидеть stage
say("STAGE = " .. STAGE)
log("start stage " .. STAGE)

--====== GLOBAL TABLE ======
local HY = {
    Ver = "boot",
    Ready = false,
    Loops = {},
    Conns = {},
    Mods = {},
}
getgenv().HYPERION = HY
getgenv().HY = HY
say("0 getgenv ok")
log("getgenv ok")

--====== STAGE 1: MASTER BIND STEP ======
if STAGE >= 1 then
    local master = {
        { acc = 0, dt = 0, fn = function(dt)
            -- почти как v3.5 master: cheap early return
            if false then end
        end }
    }

    RS:BindToRenderStep("BOOTMASTER", Enum.RenderPriority.Last.Value + 2, function(dt)
        for _, task in ipairs(master) do
            task.acc += dt
            if task.acc >= task.dt then
                task.acc = 0
                pcall(task.fn, dt)
            end
        end
    end)

    say("1 BindToRenderStep ok")
    log("BindToRenderStep ok")
end

--====== STAGE 2: RenderStepped connection ======
if STAGE >= 2 then
    local c = RS.RenderStepped:Connect(function()
        -- v3.5 uses this for fps counter
    end)
    table.insert(HY.Conns, c)

    say("2 RenderStepped conn ok")
    log("RenderStepped conn ok")
end

--====== STAGE 3: Input / CharacterAdded connections ======
if STAGE >= 3 then
    table.insert(HY.Conns, UIS.InputBegan:Connect(function(i, gp)
        if gp then return end
        -- v3.5 hotkeys
    end))

    table.insert(HY.Conns, UIS.InputChanged:Connect(function(i)
        -- slider/drag
    end))

    table.insert(HY.Conns, UIS.InputEnded:Connect(function(i)
        -- slider/drag
    end))

    table.insert(HY.Conns, LP.CharacterAdded:Connect(function(c)
        -- preserve/respawn
    end))

    say("3 Input+CharacterAdded conn ok")
    log("Input+CharacterAdded conn ok")
end

--====== STAGE 4: RaycastParams + char capture ======
if STAGE >= 4 then
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.IgnoreWater = true
    getgenv().BOOT_RP = rp

    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        local jp = hum.JumpPower
        local ws = hum.WalkSpeed
        say("4 char captured JP=" .. tostring(jp) .. " WS=" .. tostring(ws))
        log("char captured jp=" .. tostring(jp) .. " ws=" .. tostring(ws))
    else
        say("4 char not ready")
        log("char not ready")
    end
end

say("")
say("Если кикнет — последний")
say("пройденный STAGE виноват.")
say("")
say("Меняй STAGE выше:")
say("0 -> 1 -> 2 -> 3 -> 4")

task.delay(90, function()
    say("90 сек: кика НЕ было")
    log("90s no kick")
end)

log("done stage " .. STAGE)
