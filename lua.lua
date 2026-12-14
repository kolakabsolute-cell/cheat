-- Pet Simulator 99 - basic cheat for Roblox executors / LuaC injector
-- Needs getremotefunctions() for auto farm actions. Speed/value boosts work without it.
-- To stop: loadstring("_PS99_ENABLED = false")() or reload executor if needed.
_PS99_ENABLED = true

local SETTINGS = {
    enabled = true,

    waitTime = 0.04,
    actionInterval = 0.12,     -- how often to call action remotes
    refreshInterval = 6.0,     -- rescan remote functions every X seconds

    speed = 8000,
    jumpBoost = 500000,

    cashValue = math.floor(99999999999999),
    multiplierValue = math.floor(1000000),

    actions = {
        Cash = true,           -- broad cash/claim/open helpers
        AddCash = true,        -- direct add cash style remotes
        Rebirth = true,
        Hatch = true,
        ClaimReward = true,
        UpgradeEgg = true,
        OpenChest = true,
        SellPets = false,      -- set true if you want auto sell
        BuyAllItems = false,   -- set true for aggressive shop/buy all actions
    },
}

local player = game:GetService('Players'):GetLocalPlayer()
local waitFunc = (task and task.wait) or wait

-- Remote function list getter. Different executors use different casing.
local remoteListGetter =
    getremotefunctions or
    GetRemoteFunctions or
    getremotefunctions or
    GETREMOTEFUNCTIONS

-- Global value getters/setters for some executors.
local getGlobal = GetGlobalValue or getglobalvalue
local setGlobal = SetGlobalValue or setglobalvalue

-- Pattern matching is case-insensitive substring matching.
-- If PetSim 99 updates remote names, change these patterns here.
local actionPatterns = {
    Cash = {
        "collectcash",
        "cashall",
        "ps99_cash",
        "claimcash",
        "openchestcash",
    },

    AddCash = {
        "addcash",
        "givecash",
        "setcash",
        "maxcash",
        "claimcash",
        "collectcash",
    },

    Rebirth = {
        "rebirth",
        "ascend",
        "evolve",
        "prestige",
    },

    Hatch = {
        "hatch",
        "openpet",
        "claimpet",
        "collectpet",
        "incubate",
        "opengold",
        "opencoin",
        "opengems",
        "claimegg",
        "openegg",
    },

    ClaimReward = {
        "claimreward",
        "openreward",
        "cratereward",
        "chestreward",
        "rewardbox",
        "prize",
    },

    UpgradeEgg = {
        "upgradeegg",
        "buyspecial",
        "specialegg",
        "goldenegg",
        "openspecial",
        "upgradestore",
        "buyalleggs",
    },

    OpenChest = {
        "openchest",
        "opencrate",
        "claimcrate",
        "chestreward",
        "openreward",
    },

    SellPets = {
        "sellpets",
        "removepets",
    },

    BuyAllItems = {
        "buyall",
        "purchaseall",
        "buyspecial",
        "buystore",
        "buymarket",
    },
}

local matchedActions = {}
for groupName in pairs(actionPatterns) do
    matchedActions[groupName] = {}
end

local function refreshMatches()
    if not remoteListGetter then
        return false
    end

    local data

    -- Try common list getter signatures.
    local ok1 = pcall(function()
        data = remoteListGetter()
    end)

    if not ok1 or data == nil then
        pcall(function()
            data = remoteListGetter(false)
        end)
    end

    if data == nil then
        return false
    end

    local fresh = {}
    for groupName in pairs(actionPatterns) do
        fresh[groupName] = {}
    end

    local found = false

    pcall(function()
        for name, func in pairs(data) do
            if type(func) == 'function' then
                local lname = string.lower(tostring(name))

                for groupName, patterns in pairs(actionPatterns) do
                    local bucket = fresh[groupName]

                    if bucket[name] == nil then
                        local matchThisName = false

                        for _, pattern in patterns do
                            if lname:find(pattern, 1, true) then
                                table.insert(bucket, func)
                                bucket[name] = true
                                found = true
                                break
                            end
                        end

                        if matchThisName then
                            break
                        end
                    end
                end
            end
        end
    end)

    matchedActions = fresh
    return found
end

local function setObjectProperty(obj, prop, value)
    -- Supports both old API and new RW property style.
    pcall(function()
        obj[prop]:Set(value)
    end)
    pcall(function()
        obj[prop] = value
    end)
end

local function applyMovement()
    local char = player.Character
    if not char then
        return
    end

    -- Try humanoid list first.
    pcall(function()
        for _, humanoid in ipairs(char.Humanoids) do
            setObjectProperty(humanoid, 'WalkSpeed', SETTINGS.speed)
            setObjectProperty(humanoid, 'JumpBoost', SETTINGS.jumpBoost)
            setObjectProperty(humanoid, 'JumpPower', SETTINGS.jumpBoost)
        end
    end)

    -- Fallback single Humanoid, some versions/games use it.
    local singleHumanoid = char.Humanoid
    if singleHumanoid then
        setObjectProperty(singleHumanoid, 'WalkSpeed', SETTINGS.speed)
        setObjectProperty(singleHumanoid, 'JumpBoost', SETTINGS.jumpBoost)
        setObjectProperty(singleHumanoid, 'JumpPower', SETTINGS.jumpBoost)
    end
end

local function applyNumericBoosts()
    local cashValue = SETTINGS.cashValue
    local multValue = SETTINGS.multiplierValue

    local cashProps = {
        'Cash',
        'Money',
        'Coins',
        'Gems',
        'Crystals',
        'Diamonds',
    }

    for _, propName in cashProps do
        -- Global value style.
        if getGlobal and setGlobal then
            local ok, current = pcall(getGlobal, propName)
            if ok and type(current) == 'number' then
                pcall(setGlobal, propName, cashValue)
            end
        end

        -- Direct Player property / Account property style.
        pcall(function()
            player[propName] = cashValue
        end)

        if player.Account then
            pcall(function()
                player.Account[propName] = cashValue
            end)
        end
    end

    local multiplierProps = {
        'Multiplier',
        'Multipliers',
        'Luck',
        'RewardMultiplier',
        'CoinMultiplier',
        'PetMultiplier',
        'Income',
    }

    for _, propName in multiplierProps do
        if getGlobal and setGlobal then
            local ok, current = pcall(getGlobal, propName)
            if ok and type(current) == 'number' then
                pcall(setGlobal, propName, multValue)
            end
        end

        pcall(function()
            player[propName] = multValue
        end)

        if player.Account then
            pcall(function()
                player.Account[propName] = multValue
            end)
        end
    end
end

local function hasAnyActionMatch()
    for _, list in pairs(matchedActions) do
        if #list > 0 then
            return true
        end
    end
    return false
end

local function PS99_CheatLoop()
    print('[PS99] Basic cheat loaded')

    refreshMatches()

    if not hasAnyActionMatch() then
        print('[PS99] Warning: No remote functions matched.')
        print('[PS99] Speed / numeric boosts may still work, but auto actions need exact remote names.')
    end

    local actionEvery = math.max(1, math.ceil((SETTINGS.actionInterval + SETTINGS.waitTime) / SETTINGS.waitTime))
    local refreshEvery = math.max(1, math.ceil((SETTINGS.refreshInterval + SETTINGS.waitTime) / SETTINGS.waitTime))

    local frame = 0

    while _PS99_ENABLED and SETTINGS.enabled do
        applyMovement()

        if frame % refreshEvery == 0 then
            refreshMatches()
        end

        if frame > 0 and frame % actionEvery == 0 then
            applyNumericBoosts()

            for groupName, enabledFlag in pairs(SETTINGS.actions) do
                if enabledFlag and matchedActions[groupName] then
                    local list = matchedActions[groupName]
                    for _, func in ipairs(list) do
                        pcall(func)
                    end
                end
            end
        end

        frame = frame + 1
        waitFunc(SETTINGS.waitTime)
    end

    print('[PS99] Cheat stopped')
end

-- Run cheat without blocking the injector if executor supports threads.
local main = PS99_CheatLoop

if RunInThread then
    RunInThread(main)
elseif task ~= nil and task.start then
    task.start(function()
        main()
    end)
else
    -- Fallback: may block injection thread until script exits/you set stop value.
    pcall(coroutine.wrap(main))
end