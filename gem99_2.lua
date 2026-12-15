-- PS99_Gems2_v3.lua fixed for mobile Solara/Wave-style executors
-- Big bottom button: first press calibrates, later presses add once.
-- X closes cheat.

local GuiName = 'PS99_GemBtnV3'
local RUN_ID = math.random() .. ':' .. os.clock()
_G.PS99_GEMBTN_V3_RUN_ID = RUN_ID
_G.PS99_GEMBTN_V3_DEAD = false

local SETTINGS = {
    GAIN          = 1000000, -- diamonds per press
    ScanChunk     = 2500,
    ScanBudget    = 0.45,
    MaxScanNodes  = 20000,
    MaxQueueItems = 30000,
    CalDeadline   = 6.0,
    CalStep       = 0.12,
    SyncWindow    = 0.55,
    GoodGain      = 25,
}
SETTINGS.GAIN = math.max(1, math.floor(SETTINGS.GAIN))
local AMOUNT = SETTINGS.GAIN
local UNKNOWN_CONFIRM_MIN = math.max(SETTINGS.GoodGain, AMOUNT * 0.05)

local function isAlive()
    return _G.PS99_GEMBTN_V3_RUN_ID == RUN_ID and not _G.PS99_GEMBTN_V3_DEAD
end

local Players = game:GetService('Players')
local PLR = Players.LocalPlayer or Players:GetPlayers()[1]
if not PLR then warn('[PS99 GemBtnV3] no LocalPlayer / attach failed') return end

local taskWait = (task and task.wait) or wait
if type(taskWait) ~= 'function' then warn('[PS99 GemBtnV3] no task/wait'); return end
local UNPACK = table.unpack or unpack
if type(UNPACK) ~= 'function' then warn('[PS99 GemBtnV3] no table.unpack'); return end

local getG = GetGlobalValue or getglobalvalue or getglobal
local REMOTE_GETTER = getremotefunctions or GetRemoteFunctions

local CAND_KEYWORDS = {'gem','diamond','crystal','currency'}
local BAL_KEYWORDS = {'gem','diamond','crystal'}
local GEM_GLOBALS = { 'PS99_Gems','Gems','PS99_Diamonds','Diamonds','PS99_Crystal','Crystals' }

local function lowerText(s) return string.lower(tostring(s or '')) end
local function hasKeyword(text, keywords)
    text = lowerText(text)
    for _, kw in ipairs(keywords) do
        if string.find(text, kw, 1, true) then return true end
    end
    return false
end

-- balance reading ------------------------------------------------------------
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

-- GUI variables / status -----------------------------------------------------
local pgParent = nil
local guiObj, statusObj, giveBtn, closeBtn = nil,nil,nil,nil
local statusMessage = 'Click the button to search/calibrate gem adders.'
local lastBalanceText = 'gem counter: not readable yet'

local function setStatus(msg)
    if msg then statusMessage = tostring(msg) end
    if statusObj then
        pcall(function() statusObj.Text = statusMessage .. '\n\n' .. lastBalanceText end)
    end
end

local function fmtNum(n)
    if not n then return '?' end
    local s = tostring(math.floor(n))
    local out = ''
    local c = 0
    for i = #s, 1, -1 do
        out = s:sub(i,i) .. out
        c = c + 1
        if c % 3 == 0 and i ~= 1 then out = ',' .. out end
    end
    return out
end

-- candidate scan ------------------------------------------------------------
local candidates = {}
local testedCandidates = {}
local candidateSeen = {}

local scanQueue = {}
local scanHead = 1
local scanStarted = false
local searchDone = false
local scannedNodes = 0
local scanSeenInstances = {}

local MAX_CANDIDATES = 150

local function enqueueInstance(inst)
    if inst and scanSeenInstances[inst] ~= true then
        scanSeenInstances[inst] = true
        table.insert(scanQueue, inst)
        return true
    end
    return false
end

local function addCandidate(cand)
    if not cand or not cand.obj then return false end
    if #candidates >= MAX_CANDIDATES then searchDone = true; return false end
    if candidateSeen[cand.obj] ~= true then
        candidateSeen[cand.obj] = true
        table.insert(candidates, cand)
        return true
    end
    return false
end

local CLASS_METHODS = {
    RemoteFunction = 'rf',
    RemoteEvent = 're',
    BindableFunction = 'bf',
    LocalFunction = 'lf',
}

local function hasPathKeyword(inst)
    local ok, full = pcall(function() return inst:GetFullName() end)
    return ok and full and hasKeyword(full, CAND_KEYWORDS)
end

local function processNode(inst)
    if not inst or inst.Parent == nil then return end

    for className, kind in pairs(CLASS_METHODS) do
        if inst:IsA(className) then
            if hasKeyword(inst.Name, CAND_KEYWORDS) or hasPathKeyword(inst) then
                addCandidate({
                    kind = kind,
                    obj  = inst,
                    name = tostring(inst.Name)
                })
                break
            end
        end
    end

    -- enqueue children
    pcall(function()
        for _, child in ipairs(inst:GetChildren()) do
            if child then enqueueInstance(child) end
        end
    end)
end

local function compactIfNeeded()
    if scanHead > 4096 then
        local rest = {}
        local idx = 1
        for i = scanHead, #scanQueue do
            local item = scanQueue[i]
            if item then rest[idx] = item; idx = idx + 1 end
        end
        scanQueue = rest
        scanHead = 1
    end
end

local function scanChunk()
    compactIfNeeded()
    if searchDone or scannedNodes >= SETTINGS.MaxScanNodes or #candidates >= MAX_CANDIDATES then searchDone = true; return end

    local budgetEnd = os.clock() + SETTINGS.ScanBudget

    while isAlive() and scanHead <= #scanQueue do
        compactIfNeeded()

        if (#scanQueue - scanHead + 1) > SETTINGS.MaxQueueItems then
            searchDone = true
            setStatus('search stopped: too many instances scanned; reload script if needed')
            break
        end
        if #candidates >= MAX_CANDIDATES then searchDone = true; break end
        if scannedNodes >= SETTINGS.MaxScanNodes then
            searchDone = true
            setStatus('scan stopped: node limit reached')
            break
        end
        if os.clock() > budgetEnd then break end

        local inst = scanQueue[scanHead]
        scanQueue[scanHead] = nil
        scanHead = scanHead + 1
        scannedNodes = scannedNodes + 1

        pcall(processNode, inst)

        if not isAlive() then break end
    end
end

local function addWrapperCandidates()
    if type(REMOTE_GETTER) ~= 'function' then return end

    local ok, list = pcall(REMOTE_GETTER)
    if not ok or type(list) ~= 'table' then return end

    for name, fn in pairs(list) do
        if type(fn) == 'function' and hasKeyword(name, CAND_KEYWORDS) then
            addCandidate({ kind = 'wrap', obj = fn, name = tostring(name) })
        end
    end
end

local function initScanSources()
    if scanStarted then return end
    scanStarted = true

    for _, svcName in ipairs({'ReplicatedStorage','ReplicatedFirst'}) do
        local ok, svc = pcall(function() return game:GetService(svcName) end)
        if ok and svc then enqueueInstance(svc) end
    end

    enqueueInstance(PLR)
    addWrapperCandidates()
end

-- call / arg variants --------------------------------------------------------
local ARG_SETS = {
    { AMOUNT },
    { PLR, AMOUNT },
    { AMOUNT, 0 },
    { PLR, AMOUNT, 0 },
    { 'gems', AMOUNT },
    { 'gems', AMOUNT, 0 },
    { 'gems', tostring(AMOUNT) },
    { AMOUNT, 'gems' },
}

local METHODS = { rf='InvokeServer', re='FireServer', bf='FireRemote' }

local function callCandidate(cand, args)
    if not cand or not cand.obj then return nil, false end
    local obj = cand.obj

    if cand.kind == 'wrap' or cand.kind == 'lf' then
        if type(obj) ~= 'function' then return nil, false end
        local ok, res = pcall(function() return obj(UNPACK(args, 1, #args)) end)
        if ok then return res, true end
        return nil, false
    end

    local method = METHODS[cand.kind]
    if not method then return nil, false end

    local ok, res = pcall(function()
        return obj[method](obj, UNPACK(args, 1, #args))
    end)
    if ok then return res, true end
    return nil, false
end

local function sortCandidates()
    table.sort(candidates, function(a,b)
        local na, nb = lowerText(a.name), lowerText(b.name)
        local sa = (string.find(na,'gem',1,true) or string.find(na,'diamond',1,true) or string.find(na,'crystal',1,true)) and 1 or 2
        local sb = (string.find(nb,'gem',1,true) or string.find(nb,'diamond',1,true) or string.find(nb,'crystal',1,true)) and 1 or 2
        if sa ~= sb then return sa < sb end
        return na < nb
    end)
end

local foundCand, foundArgs = nil,nil
local busyCalibration = false

local function waitForIncrease(before, syncEnd)
    while isAlive() and os.clock() < syncEnd do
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

local function quickAddOnce()
    if not isAlive() then return end
    if not (foundCand and foundArgs) then return end
    callCandidate(foundCand, foundArgs)
end

local function calibrateOnce()
    if busyCalibration then setStatus('calibration already running; wait'); return end
    if not isAlive() then return end

    busyCalibration = true
    setStatus('calibrating first press... wait a few seconds')

    initScanSources()
    sortCandidates()

    local scanDeadline = os.clock() + SETTINGS.CalDeadline * 1.5

    while isAlive() and #candidates == 0 and not searchDone and os.clock() < scanDeadline do
        scanChunk()
        if #candidates == 0 then taskWait(SETTINGS.ScanBudget / 2 + 0.15) end
        if not isAlive() then break end
    end

    if #candidates == 0 then
        busyCalibration = false
        setStatus('no candidate functions/events found yet. Keep clicking or check attach/RemoteFunctions.')
        return false
    end

    sortCandidates()

    local deadline = os.clock() + SETTINGS.CalDeadline
    local bestDelta, bestCand, bestArgs = 0, nil, nil

    for _, cand in ipairs(candidates) do
        if not isAlive() then break end
        if testedCandidates[cand] then continue end
        if os.clock() > deadline then break end

        testedCandidates[cand] = true

        for _, args in ipairs(ARG_SETS) do
            if not isAlive() then break end
            if os.clock() > deadline then break end

            local before = readBalance()
            local result, success = callCandidate(cand, args)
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

            if delta > bestDelta then
                bestDelta = delta
                bestCand  = cand
                bestArgs  = args
            end

            if bestDelta >= AMOUNT * 0.6 then break end
        end

        if bestCand and bestDelta >= AMOUNT * 0.6 then break end
    end

    busyCalibration = false

    if bestCand and bestArgs and bestDelta > 0 then
        foundCand = bestCand
        foundArgs = bestArgs
        setStatus(string.format('found adder: %s | tested delta %.0f. Click again to add.', tostring(bestCand.name), bestDelta))
        return true
    end

    local untestedLeft = 0
    for _, c in ipairs(candidates) do
        if not testedCandidates[c] then untestedLeft = untestedLeft + 1 end
    end

    if searchDone and untestedLeft == 0 then
        setStatus('all candidates tested: no gem increase confirmed (server validation/cap/no direct adder)')
    else
        setStatus('no working combo yet; click button again to continue testing/scan')
    end

    return false
end

-- GUI helpers ---------------------------------------------------------------
local function setProp(obj, prop, val)
    return pcall(function() obj[prop] = val end)
end

local function destroyOldGui()
    if pgParent then
        for _, old in ipairs(pgParent:GetChildren()) do
            if old.Name == GuiName then pcall(function() old:Destroy() end) end
        end
    end
end

local function makeButton(parent, name, text, sizeX, sizeY, posX, posY, anchorX, anchorY, z, textColor)
    local tb = Instance.new('TextButton')
    tb.Name = name
    setProp(tb,'Text',text)
    setProp(tb,'Size',UDim2.new(sizeX,0,sizeY,0))
    setProp(tb,'Position',UDim2.new(posX,0,posY,0))
    setProp(tb,'AnchorPoint',Vector2.new(anchorX,anchorY))
    setProp(tb,'BackgroundColor3',Color3.fromRGB(15, 18, 35))
    setProp(tb,'BackgroundTransparency',0.45)
    setProp(tb,'TextColor3',textColor or Color3.fromRGB(255,255,255))
    setProp(tb,'TextStrokeColor3',Color3.fromRGB(0,0,0))
    setProp(tb,'TextStrokeTransparency',0.2)
    setProp(tb,'TextWrapped',true)
    setProp(tb,'RichText',false)
    pcall(function() tb.Font = Enum.Font.GothamBold end)
    setProp(tb,'TextScaled',true)
    setProp(tb,'TextSize',22)
    setProp(tb,'ZIndex',z)
    setProp(tb,'Active',true)
    tb.Parent = parent
    return tb
end

local function makeLabel(parent, name, sizeX, sizeY, posX, posY, anchorX, anchorY, z)
    local lab = Instance.new('TextLabel')
    lab.Name = name
    setProp(lab,'Size',UDim2.new(sizeX,0,sizeY,0))
    setProp(lab,'Position',UDim2.new(posX,0,posY,0))
    setProp(lab,'AnchorPoint',Vector2.new(anchorX,anchorY))
    setProp(lab,'BackgroundColor3',Color3.fromRGB(18, 18, 45))
    setProp(lab,'BackgroundTransparency',0.62)
    setProp(lab,'TextColor3',Color3.fromRGB(255,255,255))
    setProp(lab,'TextStrokeColor3',Color3.fromRGB(0,0,0))
    setProp(lab,'TextStrokeTransparency',0.35)
    setProp(lab,'TextWrapped',true)
    setProp(lab,'RichText',false)
    pcall(function() lab.Font = Enum.Font.GothamBold end)
    setProp(lab,'TextScaled',true)
    setProp(lab,'TextSize',17)
    setProp(lab,'ZIndex',z)
    lab.Text = ''
    lab.Parent = parent
    return lab
end

local function initGui()
    pgParent = PLR:FindFirstChild('PlayerGui')
    if not pgParent then
        local okPG, pg = pcall(function() return PLR:WaitForChild('PlayerGui', 20) end)
        if okPG and pg then pgParent = pg end
    end
    if not pgParent then
        local okCore, core = pcall(function() return game:GetService('CoreGui') end)
        if okCore and core then pgParent = core end
    end
    if not pgParent then return false end

    destroyOldGui()

    guiObj = Instance.new('ScreenGui')
    setProp(guiObj,'Name', GuiName)
    setProp(guiObj,'ResetOnSpawn', false)
    setProp(guiObj,'DisplayOrder', 99999)
    local parented = pcall(function() guiObj.Parent = pgParent end)
    if not parented or guiObj.Parent ~= pgParent then return false end

    statusObj = makeLabel(guiObj, 'Status', 0.88, 96, 0.5, -145, 0.5, 1, 1003)
    giveBtn   = makeButton(guiObj, 'GiveGem', 'click / calibrate', 0.7, 66, 0.5, -72, 0.5, 1, 1010, Color3.fromRGB(255,235,110))
    closeBtn  = makeButton(guiObj, 'CloseX', 'X', 48, 48, 1, -10, 1, 10, 1004, Color3.fromRGB(255,95,95))

    if not guiObj or not statusObj or not giveBtn then return false end

    setProp(statusObj,'Text', statusMessage .. '\n\n' .. lastBalanceText)
    return true
end

local function stopCheat(destroyNow)
    _G.PS99_GEMBTN_V3_DEAD = true
    if destroyNow and guiObj then
        pcall(function() guiObj:Destroy() end)
        guiObj, statusObj, giveBtn, closeBtn = nil,nil,nil,nil
    end
end

local function engineLoop()
    local nextUpdate = os.clock() + 0.35

    while isAlive() do
        taskWait(0.35)
        if not isAlive() then break end

        -- update labels only about every 0.6s; avoids expensive UI changes on mobile
        if os.clock() < nextUpdate then continue end
        nextUpdate = os.clock() + 0.6

        local bal, sourceName = readBalance()
        if bal then
            lastBalanceText = string.format('diamonds/gems: %s (%s)', fmtNum(bal), tostring(sourceName or '?'))
        else
            lastBalanceText = 'diamond counter not readable / no global or leaderstats value found'
        end

        if giveBtn then
            pcall(function() giveBtn.Text = '💎 +' .. fmtNum(AMOUNT) .. ' diamonds' end)
        end

        if statusObj then
            pcall(function() statusObj.Text = statusMessage .. '\n\n' .. lastBalanceText end)
        end
    end

    stopCheat(false)
end

-- start -------------------------------------------------------------------
if not initGui() then
    warn('[PS99 GemBtnV3] GUI parent unavailable (PlayerGui/CoreGui). Attach inside server?')
    return
end

pcall(function()
    giveBtn.MouseButton1Down:Connect(function()
        if not isAlive() then return end
        if busyCalibration then setStatus('busy calibrating; wait'); return end

        if foundCand and foundArgs then
            quickAddOnce()
            setStatus('clicked add once; wait 1-2 sec for server sync')
            return
        end

        local untestedLeft = 0
        for _, c in ipairs(candidates) do
            if not testedCandidates[c] then untestedLeft = untestedLeft + 1 end
        end

        if searchDone and #candidates > 0 and untestedLeft == 0 then
            setStatus('exhausted candidates. Close X or reload script.')
            return
        end

        local ok = calibrateOnce()
        if ok and foundCand and foundArgs then
            quickAddOnce()
        end
    end)

    closeBtn.MouseButton1Down:Connect(function()
        stopCheat(true)
    end)
end

local startedLoop = false
if task and type(task.spawn) == 'function' then
    local okSpawn, res = pcall(function() task.spawn(engineLoop); return true end)
    startedLoop = okSpawn and res or false
end
if not startedLoop then
    local wrap = coroutine.wrap or nil
    if wrap then
        local okWrap = pcall(wrap, engineLoop)
        startedLoop = okWrap
    end
end

if not startedLoop then
    warn('[PS99 GemBtnV3] cannot start UI update loop')
else
    warn('[PS99 GemBtnV3] loaded: big button = search/add, X = close')
end