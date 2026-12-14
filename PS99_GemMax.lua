-- PS99 GemMax: выкручивает алмазы (Gems/Diamonds) до огромного числа
-- Вкл/выкл:  _G.PS99_GEMS_ON = true / false

_G.PS99_GEMS_ON = true

local SETTINGS = {
    -- сколько алмазов выкручиваем (1e12 = триллион; при желании поставь больше)
    Value      = 1000000000000,

    RefreshHz  = 5,        -- как часто пере-писать / дёрнуть выдачу валюты
}

local player   = game:GetService("Players").LocalPlayer
local RUNTIME  = game:GetService("RunService")

local getG = GetGlobalValue or getglobalvalue or getglobal
local setG = SetGlobalValue or setglobalvalue or setglobal
local remoteGetter = getremotefunctions or GetRemoteFunctions

-- имена глобальных значений алмазной валюты в PS99 (много имён на случай патча)
local GEM_GLOBALS = {
    "PS99_Gems", "Gems", "PS99_Diamonds", "Diamonds",
    "PS99_GemCount", "GemCount", "PS99_Crystal", "Crystals",
    "PS99_GemBalance", "PS99_TotalGems", "PS99_DiamondBalance",
    "PS99_VIP_Gems", "FreeGems", "PS99_FreeGems",
}

-- имена функций выдачи валюты (ищем подстроку без учёта регистра)
local GEM_FN_PATTERNS = {
    "addgems","givegems","setgems","maxgems",
    "adddiamonds","givdiamonds","setdiamonds",
    "collectgems","claimgems","opengems",
    "addcoins","givecoins","collectcoins",
    "collectcash","addcash",
}

-- список найденных функций-выдач, который пересобирается периодически
local foundAddFns = {}

local function findRemoteFns()
    if not remoteGetter then return end
    local ok, list = pcall(remoteGetter)
    if not ok or type(list) ~= "table" then return end

    foundAddFns = {}
    for name, fn in pairs(list) do
        if type(fn) == "function" then
            local lname = string.lower(tostring(name))
            for _, pat in ipairs(GEM_FN_PATTERNS) do
                if lname:find(pat, 1, true) then
                    table.insert(foundAddFns, fn)
                    break
                end
            end
        end
    end
end

-- попытка записать значение вleaderstats / на игрока
local function writeLeaderstats()
    pcall(function()
        if player.leaderstats and player.leaderstats.Gems then
            player.leaderstats.Gems.Value = SETTINGS.Value
        end
    end)
    pcall(function()
        if player.leaderstats and player.leaderstats.Diamonds then
            player.leaderstats.Diamonds.Value = SETTINGS.Value
        end
    end)
end

local function applyOnce()
    -- 1. пишем во все известные алмазные глобы
    for _, name in ipairs(GEM_GLOBALS) do
        if setG then
            pcall(setG, name, SETTINGS.Value)
        end
    end

    -- 2. leaderstats (часто сервер обнуляет, но иногда на mob работает)
    writeLeaderstats()

    -- 3. дёргаем функции выдачи валюты через remote
    local arg = SETTINGS.Value
    for _, fn in ipairs(foundAddFns) do
        -- многие Add* принимают (amount, multiplier) или (player, amount)
        pcall(fn, SETTINGS.Value)
        pcall(fn, player, SETTINGS.Value)
        pcall(fn, SETTINGS.Value, 0)
        pcall(fn, player, SETTINGS.Value, 0)
    end
end

findRemoteFns()      -- первичный поиск функций
applyOnce()          -- первый pass

local tick = 0
RUNTIME.Heartbeat:Connect(function(dt)
    if not _G.PS99_GEMS_ON then return end

    local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    tick = tick + dt
    if tick < SETTINGS.RefreshHz then return end
    tick = 0

    findRemoteFns()    -- пересобрать: игра могла обновить имена функций
    applyOnce()        -- пере-писать глобы/удалить откат сервером
end)

print("[PS99 GemMax] loaded. Toggle: _G.PS99_GEMS_ON = false/true")