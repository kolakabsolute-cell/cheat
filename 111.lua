-- PS99 basic mobile cheat
-- speed + jump/infinite + auto nearby click/open buttons
_G.PS99_MOBILE_ON = true

local SETTINGS = {
    Speed        = 120,      -- скорость бега, 0 = выключить
    JumpPower    = 150,      -- прыжок, 0 = выключить
    InfiniteJump = true,     -- бесконечный прыжок

    AutoClick     = false,    -- nearby ClickDetector: монеты/кнопки/хатчи
    AutoProximity = false,    -- nearby ProximityPrompt: промпты/ящики/открытие

    Radius            = 140, -- радиус поиска кнопок вокруг персонажа в studs
    FireTime          = 0.3, -- как часто дёргать кнопки рядом

    RefreshAfterFires = 10,  -- пересобирать список nearby-объектов каждые N дёрганий
}

local player    = game:GetService("Players").LocalPlayer
local RUNTIME   = game:GetService("RunService")
local WORKSPACE = game:GetService("Workspace")

local cachedButtons   = {}
local timeSinceFire   = 0
local fireCycle       = 0

local function getPosition(obj)
    local node = obj

    while node do
        if node:IsA("BasePart") then
            return node.Position
        end
        node = node.Parent
    end

    local ok, pivotPos = pcall(function()
        return obj:GetPivot().Position
    end)

    if ok and pivotPos ~= nil then
        return pivotPos
    end

    return nil
end

local function readFlag(obj, propName)
    local ok, val = pcall(function()
        return obj[propName]
    end)

    -- если инжектор не даёт читать свойство — считаем "включено", потому что по умолчанию так и есть
    if not ok then
        return true
    end

    return val ~= false
end

local function addIfNearby(obj, rootPosition)
    if SETTINGS.AutoClick and obj:IsA("ClickDetector") and readFlag(obj, "Enabled") then
        local pos = getPosition(obj)
        if pos and (rootPosition - pos).Magnitude <= SETTINGS.Radius then
            table.insert(cachedButtons, obj)
        end
    end

    if SETTINGS.AutoProximity and obj:IsA("ProximityPrompt") and readFlag(obj, "Enabled") then
        pcall(function()
            if obj.RequiredHoldDuration > 0 then
                obj.RequiredHoldDuration = 0
            end
        end)

        local pos = getPosition(obj)
        if pos and (rootPosition - pos).Magnitude <= SETTINGS.Radius then
            table.insert(cachedButtons, obj)
        end
    end
end

local function refreshCache()
    cachedButtons = {}

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not root then
        return
    end

    for _, obj in ipairs(WORKSPACE:GetDescendants()) do
        addIfNearby(obj, root.Position)
    end
end

RUNTIME.Heartbeat:Connect(function(deltaTime)
    if not _G.PS99_MOBILE_ON then
        return
    end

    local character = player.Character

    if character then
        local humanoid = character:FindFirstChildOfClass("Humanoid")

        if humanoid then
            if SETTINGS.Speed > 0 and humanoid.WalkSpeed ~= SETTINGS.Speed then
                pcall(function()
                    humanoid.WalkSpeed = SETTINGS.Speed
                end)
            end

            if SETTINGS.JumpPower > 0 and humanoid.JumpPower ~= SETTINGS.JumpPower then
                pcall(function()
                    humanoid.JumpPower = SETTINGS.JumpPower
                end)
            end

            if SETTINGS.InfiniteJump then
                pcall(function()
                    if humanoid:GetState() == Enum.HumanoidStateType.Freefall then
                        humanoid:ChangeState(Enum.HumanoidStateType.Running)
                    end
                end)
            end
        end
    end

    timeSinceFire = timeSinceFire + deltaTime

    if timeSinceFire >= SETTINGS.FireTime then
        timeSinceFire = 0
        fireCycle = fireCycle + 1

        if fireCycle == 1 or fireCycle % SETTINGS.RefreshAfterFires == 0 then
            refreshCache()
        end

        for _, obj in ipairs(cachedButtons) do
            if obj.Parent then
                if obj:IsA("ClickDetector") then
                    pcall(fireclickdetector, obj)
                elseif obj:IsA("ProximityPrompt") then
                    pcall(fireproximityprompt, obj)
                end
            end
        end
    end
end)

print("[PS99 mobile] loaded: speed + jump + auto nearby buttons")
