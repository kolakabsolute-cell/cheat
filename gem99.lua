-- PS99_GemMax_v2.lua fixed
-- Auto attempt to add diamonds/gems every RefreshTime seconds
-- Вкл/выкл: _G.PS99_GEMS_ON = true/false
_G.PS99_GEMS_ON = true

local RUN_ID = math.random() .. ':' .. os.clock()
_G.PS99_GEMS_RUN_ID = RUN_ID

local SETTINGS = {
    Value       = 1000000000000, -- how many gems per action
    RefreshTime = 4.0,
    CalDeadline = 7.0,
    CalStep     = 0.15,
    SyncWindow  = 0.8,
    GoodGain    = 25,
}
SETTINGS.Value = math.max(1, math.floor(SETTINGS.Value))

local AMOUNT = SETTINGS.Value
local UNKNOWN_CONFIRM_MIN = math.max(SETTINGS.GoodGain, AMOUNT * 0.05)

local Players = game:GetService('Players')
local PLR = Players.LocalPlayer or Players:GetPlayers()[1]
if not PLR then warn('[PS99 GemMax] no LocalPlayer') return end

local RunService = game:GetService('RunService')

local taskWait = (task and task.wait) or wait
if type(taskWait) ~= 'function' then warn('[PS99 GemMax] no task/wait'); return end

local UNPACK = table.unpack or unpack
if type(UNPACK) ~= 'function' then warn('[PS99 GemMax] no table.unpack'); return end

local getG = GetGlobalValue or getglobalvalue or getglobal
local setG = SetGlobalValue or setglobalvalue or setglobal
local REMOTE_GETTER = getremotefunctions or GetRemoteFunctions
local hasGetter = type(REMOTE_GETTER) == 'function'

if setG == nil and not hasGetter then
    warn('[PS99 GemMax] no SetGlobalValue and no getremotefunctions')
    return
end

_G.PS99_GEMS_STATUS = 'loaded: initializing...'

local GEM_GLOBALS = {
    'PS99_Gems', 'Gems', 'PS99_Diamonds', 'Diamonds',
    'PS99_GemCount', 'GemCount', 'Crystals', 'PS99_Crystal',
    'PS99_GemBalance', 'PS99_TotalGems', 'FreeGems', 'PS99_FreeGems',
}

local AMOUNT_STR = tostring(AMOUNT)
local ARG_SETS = {
    { AMOUNT },
    { PLR, AMOUNT },
    { AMOUNT, 0 },
    { PLR, AMOUNT, 0 },
    { 'gems', AMOUNT },
    { 'gems', AMOUNT, 0 },
    { 'gems', AMOUNT_STR },
    { AMOUNT, 'gems' },
    { AMOUNT, true },
    { PLR, 'gems', AMOUNT },
}

local function writeGlobals()
    if type(setG) ~= 'function' then return 0 end
    local wrote = 0
    for _, name in ipairs(GEM_GLOBALS) do
        local ok = pcall(function() setG(name, AMOUNT) end)
        if ok then wrote = wrote + 1 end
    end
    return wrote
end

local BAL_KEYWORDS = {'gem','diamond','crystal'}
local CAND_KEYWORDS = {'gem','diamond','crystal','currency'}

local function hasKeyword(text, keywords)
    text = string.lower(tostring(text or ''))
    for _, kw in ipairs(keywords) do
        if string.find(text, kw, 1, true) then return true end
    end
    return false
end

local function findGemLeaderstats()
    local ok, bal, src = pcall(function()
        local ls = PLR.leaderstats
        if not ls then return nil end
        for _, ch in ipairs(ls:GetChildren()) do
            if ch:IsA('ValueObject') then
                local val = ch.Value
                if type(val) == 'number' then
                    if hasKeyword(ch.Name, BAL_KEYWORDS) then return math.floor(val), tostring(ch.Name) end
                elseif type(val) == 'string' then
                    local num = tonumber(val)
                    if num and hasKeyword(ch.Name, BAL_KEYWORDS) then return math.floor(num), tostring(ch.Name) end
                end
            end
        end
        return nil
    end)
    if ok then return bal, src end
    return nil, nil
end

local function findGemGlobals()
    if type(getG) ~= 'function' then return nil, nil end
    local ok, bal, src = pcall(function()
        for _, name in ipairs(GEM_GLOBALS) do
            local current = getG(name)
            if type(current) == 'number' and hasKeyword(name, {'gem','diamond','crystal'}) then
                return math.floor(current), name
            end
        end
        return nil
    end)
    if ok then return bal, src end
    return nil, nil
end

local function readBalance()
    local b, s = findGemLeaderstats()
    if b then return b, s end
    return findGemGlobals()
end

local candidates = {}
local candidateSeen = {}

local MAX_COLLECT = 160
local function addWrapperCandidate(fn, name)
    if #candidates >= MAX_COLLECT then return false end
    if candidateSeen[fn] ~= true then
        candidateSeen[fn] = true
        table.insert(candidates, { name = tostring(name), obj = fn })
        return true
    end
    return false
end

local function refreshCandidates()
    if not hasGetter then return false end
    candidates = {}
    candidateSeen = {}

    local ok, list = pcall(REMOTE_GETTER)
    if not ok or type(list) ~= 'table' then return false end

    for name, fn in pairs(list) do
        if type(fn) == 'function' and hasKeyword(name, CAND_KEYWORDS) then
            addWrapperCandidate(fn, name)
        end
    end

    if #candidates == 0 then return false end

    -- prioritize gem/diamond/crystal before generic currency functions
    table.sort(candidates, function(a,b)
        local na = string.lower(tostring(a.name)); local nb = string.lower(tostring(b.name))
        local sa = (string.find(na,'gem',1,true) or string.find(nb,'diamond',1,true) or string.find(na,'crystal',1,true)) and 1 or 2
        local sb = (string.find(nb,'gem',1,true) or string.find(nb,'diamond',1,true) or string.find(nb,'crystal',1,true)) and 1 or 2
        if sa ~= sb then return sa < sb end
        return tostring(a.name) < tostring(b.name)
    end)

    return true
end

local function callWrapper(obj, args)
    if obj == nil then return nil, false end

    local ok, res = pcall(function()
        if type(obj) == 'function' then
            return obj(UNPACK(args, 1, #args))
        else
            -- support cases where getter gave back RemoteFunction objects instead of wrappers
            return obj:InvokeServer(UNPACK(args, 1, #args))
        end
    end)

    if ok then return res, true end
    return nil, false
end

local function waitForIncrease(before, syncEnd)
    while os.clock() < syncEnd do
        taskWait(SETTINGS.CalStep)
        local cur = readBalance()
        if cur then
            if before then
                if cur >= before + SETTINGS.GoodGain then return cur - before end
            else
                if cur > UNKNOWN_CONFIRM_MIN then return cur end
            end
        end
    end
    return 0
end

local workingAdd = nil
local testedCandidates = {}

local function calibrateOnce()
    _G.PS99_GEMS_STATUS = 'calibrating...'

    refreshCandidates()
    if #candidates == 0 then
        if hasGetter then
            _G.PS99_GEMS_STATUS = 'no gem/currency wrapper functions found'
        else
            _G.PS99_GEMS_STATUS = 'only globals available; no add functions found'
        end
        return false
    end

    local deadline = os.clock() + SETTINGS.CalDeadline
    local bestDelta, bestCand, bestArgs = 0, nil, nil

    for _, cand in ipairs(candidates) do
        if _G.PS99_GEMS_RUN_ID ~= RUN_ID or not _G.PS99_GEMS_ON then break end
        if testedCandidates[cand] then continue end
        if os.clock() > deadline then break end

        testedCandidates[cand] = true
        local bestForCandidate = 0

        for _, args in ipairs(ARG_SETS) do
            if _G.PS99_GEMS_RUN_ID ~= RUN_ID or not _G.PS99_GEMS_ON then break end
            if os.clock() > deadline then break end

            local before = readBalance()
            local result, success = callWrapper(cand.obj, args)
            local delta = 0

            if type(result) == 'number' then
                if before == nil then
                    if result >= UNKNOWN_CONFIRM_MIN then delta = result end
                else
                    if result >= before + SETTINGS.GoodGain then delta = result - before end
                end
            end

            if success and delta < SETTINGS.GoodGain and os.clock() < deadline then
                local syncEnd = math.min(os.clock() + SETTINGS.SyncWindow, deadline)
                delta = waitForIncrease(before, syncEnd)
            end

            if delta > bestForCandidate then
                bestForCandidate = delta
            end

            if bestDelta + delta > bestDelta and (bestForCandidate >= AMOUNT * 0.4 or bestForCandidate > bestDelta) then
                bestCand = cand
                bestArgs = args
                bestDelta = bestForCandidate
            end

            if bestDelta >= AMOUNT * 0.6 then break end
        end

        if bestDelta >= AMOUNT * 0.6 or os.clock() > deadline then break end
    end

    if bestCand and bestArgs and bestDelta > 0 then
        workingAdd = { obj = bestCand.obj, args = bestArgs, name = bestCand.name }
        _G.PS99_GEMS_STATUS = string.format('found adder: %s | delta %.0f', tostring(bestCand.name), bestDelta)
        return true
    else
        _G.PS99_GEMS_STATUS = 'no gem adder confirmed (server validation/cap/API missing)'
        return false
    end
end

writeGlobals()

if hasGetter then
    local okSpawn = pcall(function()
        if task and type(task.spawn) == 'function' then
            task.spawn(calibrateOnce)
        else
            coroutine.wrap(calibrateOnce)()
        end
    end)
    if not okSpawn then warn('[PS99 GemMax] could not start calibration coroutine') end
else
    _G.PS99_GEMS_STATUS = 'globals-only mode; getremotefunctions unavailable'
end

local tickClock = os.clock()
local conn
conn = RunService.Heartbeat:Connect(function()
    if _G.PS99_GEMS_RUN_ID ~= RUN_ID or not _G.PS99_GEMS_ON then
        if conn then pcall(function() conn:Disconnect() end); conn = nil end
        _G.PS99_GEMS_STATUS = 'stopped/disconnected'
        return
    end

    local now = os.clock()
    if now - tickClock >= SETTINGS.RefreshTime then
        tickClock = now
        local wrote = writeGlobals()

        if workingAdd then
            callWrapper(workingAdd.obj, workingAdd.args)
            _G.PS99_GEMS_STATUS = 'auto adder active: ' .. tostring(workingAdd.name)
        else
            _G.PS99_GEMS_STATUS = 'global writes every ' .. tostring(SETTINGS.RefreshTime) .. ' s (wrote ' .. wrote .. ') / no confirmed adder yet'
        end

        print('[PS99 GemMax] ' .. _G.PS99_GEMS_STATUS)
    end
end)

print('[PS99 GemMax] Heartbeat connected')