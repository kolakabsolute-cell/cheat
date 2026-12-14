-- PS99 RarityLuck100 (mobile-safe, no threads)
-- Заливает мега-множители в global values редких дропов PS99.
-- Вкл/выкл:  _G.PS99_RARITY100 = true / false

_G.PS99_RARITY100 = true

local SETTINGS = {
    -- главный лок. Остальные сверхредкие глобы множатся от него же.
    BaseLuck       = 1e12,

    -- мега-веса для самых редких категорий (1e15 ≈ доминирование над всем)
    RainbowWeight  = 1e15,
    GalaxyWeight   = 1e15,
    ShineWeight    = 1e15,
    MegaWeight     = 1e15,
    SecretWeight   = 1e15,
    MythicWeight   = 1e15,
    GoldWeight     = 1e13,
    DiamondWeight  = 1e13,
    RainbowColorWeight = 1e14,
    ShinyColorWeight   = 1e14,
    GlitchColorWeight  = 1e14,

    -- чтобы обычные Common/Rare/Epic не перекрывали редкое,
    -- им ставим очень маленький вес.
    CommonWeight   = 0.0001,
    RareWeight     = 0.001,
    EpicWeight     = 0.01,

    RefreshHz      = 4,   -- раз в секунду перезаписывать глобы
}

local player   = game:GetService("Players").LocalPlayer
local RUNTIME  = game:GetService("RunService")

-- getglobal/setglobal для обычных executors + GetGlobalValue/SetGlobalValue как альтернатива
local getG = GetGlobalValue or getglobalvalue or getglobal
local setG = SetGlobalValue or setglobalvalue or setglobal

-- все имена глобальных значений, которые PS99 использует для редкости
local GLOBAL_NAMES = {
    -- общий множитель удачи (главный)
    "PS99_Luck",
    "Luck",
    "PS99_LuckyMultiplier",
    "LuckyMultiplier",
    "PS99_ChanceMultiplier",
    "ChanceMultiplier",
    "PS99_GlobalLuck",
    "GlobalLuck",
    "FairyLuck",
    "PS99_FairyLuck",
    "LuckyBlockMultiplier",
    "PS99_LuckyBlockMultiplier",

    -- вес сверхредких категорий
    "PS99_RainbowWeight", "PS99_GalaxyWeight", "PS99_ShineWeight",
    "PS99_MegaWeight",    "PS99_SecretWeight",   "PS99_MythicWeight",
    "PS99_GoldWeight",    "PS99_DiamondWeight",
    "PS99_RainbowColorWeight","PS99_ShinyColorWeight","PS99_GlitchColorWeight",
    "RainbowLuck",  "PS99_RainbowLuck",
    "GalaxyLuck",   "PS99_GalaxyLuck",
    "ShineLuck",    "PS99_ShineLuck",
    "MegaLuck",     "PS99_MegaLuck",
    "SecretLuck",   "PS99_SecretLuck",
    "MythicLuck",   "PS99_MythicLuck",
    "RarityChance", "PS99_RarityChance",
    "RarityMultiplier", "PS99_RarityMultiplier",
    "PS99_PetRarityLuck",
    "PS99_LuckyEgg", "LuckyEggMultiplier",

    -- обычные категории, которые надо задавить
    "PS99_CommonWeight", "PS99_RareWeight", "PS99_EpicWeight",
}

local function write(name, value)
    if not setG then return end
    pcall(function()
        -- если глоб уже существует — перезаписать; если нет — создать с таким значением
        local okGet, current = getG and pcall(getG, name) or (false, nil)
        if okGet == true and type(current) == "number" and current >= 0 then
            pcall(setG, name, value)
        else
            pcall(setG, name, value)
        end
    end)
end

-- карта: имя глоба -> какое значение ему ставить
local function targetValueFor(name)
    if name:find("RainbowWeight") or name:find("RainbowLuck")  then return SETTINGS.RainbowWeight end
    if name:find("GalaxyWeight")  or name:find("GalaxyLuck")   then return SETTINGS.GalaxyWeight  end
    if name:find("ShineWeight")   or name:find("ShineLuck")    then return SETTINGS.ShineWeight   end
    if name:find("MegaWeight")    or name:find("MegaLuck")     then return SETTINGS.MegaWeight    end
    if name:find("SecretWeight")  or name:find("SecretLuck")   then return SETTINGS.SecretWeight  end
    if name:find("MythicWeight")  or name:find("MythicLuck")   then return SETTINGS.MythicWeight  end
    if name:find("GoldWeight")                                        then return SETTINGS.GoldWeight    end
    if name:find("DiamondWeight")                                     then return SETTINGS.DiamondWeight end
    if name:find("RainbowColor")                                       then return SETTINGS.RainbowColorWeight end
    if name:find("ShinyColor")                                         then return SETTINGS.ShinyColorWeight   end
    if name:find("GlitchColor")                                        then return SETTINGS.GlitchColorWeight  end

    if name:find("CommonWeight")  then return SETTINGS.CommonWeight end
    if name:find("RareWeight")    then return SETTINGS.RareWeight   end
    if name:find("EpicWeight")    then return SETTINGS.EpicWeight   end

    -- все прочие (PS99_Luck, FairyLuck, ChanceMultiplier, LuckyBlock...) = базовый лок
    return SETTINGS.BaseLuck
end

local function applyOnce()
    for _, name in ipairs(GLOBAL_NAMES) do
        write(name, targetValueFor(name))
    end
end

-- первый pass сразу после loadstring
applyOnce()

RUNTIME.Heartbeat:Connect(function(dt)
    if not _G.PS99_RARITY100 then return end

    if not (player.Character and player.Character:FindFirstChild("HumanoidRootPart")) then
        return
    end

    applyOnce()
end)

print("[PS99 RarityLuck100] loaded. toggle with: _G.PS99_RARITY100 = false/true")