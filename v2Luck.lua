-- PS99_RarityLuck100_v2.lua fixed
-- Вкл/выкл: _G.PS99_RARITY100 = true/false
_G.PS99_RARITY100 = true

local RUN_ID = math.random() .. ':' .. os.clock()
_G.PS99_RARITY100_RUN_ID = RUN_ID

local SETTINGS = {
    RefreshTime = 1.0,
    BaseLuck = 1000000000000,

    RainbowWeight = 1000000000000000,
    GalaxyWeight  = 1000000000000000,
    ShineWeight   = 1000000000000000,
    MegaWeight    = 1000000000000000,
    SecretWeight  = 1000000000000000,
    MythicWeight  = 1000000000000000,

    RainbowColorWeight = 100000000000000,
    ShinyColorWeight   = 100000000000000,
    GlitchColorWeight  = 100000000000000,

    GoldWeight    = 10000000000000,
    DiamondWeight = 10000000000000,

    CommonWeight = 0.0001,
    RareWeight   = 0.001,
    EpicWeight   = 0.01,
}

local Players = game:GetService('Players')
local PLR = Players.LocalPlayer or Players:GetPlayers()[1]
if not PLR then warn('[PS99 Rarity] no LocalPlayer') return end

local RunService = game:GetService('RunService')

local getG = GetGlobalValue or getglobalvalue or getglobal
local setG = SetGlobalValue or setglobalvalue or setglobal

if type(setG) ~= 'function' then
    _G.PS99_RARITY100_STATUS = 'SetGlobalValue unavailable'
    warn('[PS99 Rarity] no SetGlobalValue / setglobal')
    return
end

_G.PS99_RARITY100_STATUS = 'loaded: no apply yet'

local GLOBAL_NAMES = {
    'PS99_Luck', 'Luck', 'FairyLuck', 'PS99_FairyLuck',
    'LuckyMultiplier', 'ChanceMultiplier', 'GlobalLuck', 'PS99_GlobalLuck',
    'RainbowWeight', 'PS99_RainbowWeight', 'RainbowLuck', 'PS99_RainbowLuck',
    'GalaxyWeight', 'PS99_GalaxyWeight', 'GalaxyLuck', 'PS99_GalaxyLuck',
    'ShineWeight', 'PS99_ShineWeight', 'ShineLuck', 'PS99_ShineLuck',
    'MegaWeight', 'PS99_MegaWeight', 'MegaLuck', 'PS99_MegaLuck',
    'SecretWeight', 'PS99_SecretWeight', 'SecretLuck', 'PS99_SecretLuck',
    'MythicWeight', 'PS99_MythicWeight', 'MythicLuck', 'PS99_MythicLuck',
    'GoldWeight', 'PS99_GoldWeight', 'DiamondWeight', 'PS99_DiamondWeight',
    'RainbowColorWeight', 'ShinyColorWeight', 'GlitchColorWeight',
    'CommonWeight', 'PS99_CommonWeight', 'RareWeight', 'PS99_RareWeight',
    'EpicWeight', 'PS99_EpicWeight',
    'RarityMultiplier', 'PS99_RarityMultiplier', 'PetRarityMultiplier', 'PS99_PetRarityMultiplier',
}

local CATEGORY_KEYS = {'rainbow','galaxy','shine','mega','secret','mythic','gold','diamond'}
local CATEGORY_TO_SETTING = {
    rainbow = 'RainbowWeight',
    galaxy  = 'GalaxyWeight',
    shine   = 'ShineWeight',
    mega    = 'MegaWeight',
    secret  = 'SecretWeight',
    mythic  = 'MythicWeight',
    gold    = 'GoldWeight',
    diamond = 'DiamondWeight',
}

local COMMON_KEYS = {'common','rare','epic'}
local COMMON_TO_SETTING = {
    common = 'CommonWeight',
    rare   = 'RareWeight',
    epic   = 'EpicWeight',
}

local function valueFor(name)
    local s = string.lower(tostring(name or ''))

    if string.find(s, 'rainbowcolor', 1, true) then return SETTINGS.RainbowColorWeight end
    if string.find(s, 'shinycolor',   1, true) then return SETTINGS.ShinyColorWeight end
    if string.find(s, 'glitchcolor',  1, true) then return SETTINGS.GlitchColorWeight end

    for i = 1, #CATEGORY_KEYS do
        local kw = CATEGORY_KEYS[i]
        if string.find(s, kw, 1, true) then
            return SETTINGS[CATEGORY_TO_SETTING[kw]]
        end
    end

    for i = 1, #COMMON_KEYS do
        local kw = COMMON_KEYS[i]
        if string.find(s, kw, 1, true) then
            return SETTINGS[COMMON_TO_SETTING[kw]]
        end
    end

    return SETTINGS.BaseLuck
end

local lastApplyCount = 0
local function writeGlobalNames()
    lastApplyCount = 0
    for _, name in ipairs(GLOBAL_NAMES) do
        local ok = pcall(function()
            setG(name, valueFor(name))
        end)
        if ok then lastApplyCount = lastApplyCount + 1 end
    end
    return lastApplyCount
end

-- optional: show how many globals already existed before script writes them
if type(getG) == 'function' then
    local known = 0
    for _, name in ipairs(GLOBAL_NAMES) do
        local ok, current = pcall(function() return getG(name) end)
        if ok and type(current) == 'number' then known = known + 1 end
    end
    print(string.format('[PS99 Rarity] existing numeric globals found: %d', known))
else
    print('[PS99 Rarity] GetGlobalValue unavailable, but SetGlobalValue exists')
end

writeGlobalNames()

local tickClock = os.clock()
local lastPrint = os.clock() - 999
local conn
conn = RunService.Heartbeat:Connect(function()
    if _G.PS99_RARITY100_RUN_ID ~= RUN_ID or not _G.PS99_RARITY100 then
        if conn then pcall(function() conn:Disconnect() end); conn = nil end
        _G.PS99_RARITY100_STATUS = 'stopped/disconnected'
        return
    end

    local now = os.clock()
    if now - tickClock >= SETTINGS.RefreshTime then
        tickClock = now
        writeGlobalNames()
        _G.PS99_RARITY100_STATUS = 'global names written: ' .. tostring(lastApplyCount)

        if now - lastPrint > 3 then
            lastPrint = now
            print(_G.PS99_RARITY100_STATUS)
        end
    end
end)

print('[PS99 Rarity] Heartbeat connected')