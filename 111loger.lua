local pg = game.Players.LocalPlayer:WaitForChild("PlayerGui", 20) or game:GetService("CoreGui")
local sg = Instance.new("ScreenGui"); sg.Name="Smoke"; sg.Parent = pg; sg.ResetOnSpawn=false; sg.DisplayOrder=999999
local lab = Instance.new("TextLabel"); lab.Size=UDim2.fromScale(0.8, 0.3); lab.Position=UDim2.fromScale(0.1,0.1)
lab.BackgroundTransparency=0.4; lab.BackgroundColor3=Color3.fromRGB(25,18,55); lab.Text="SMOKE OK / attach alive"
lab.TextColor3=Color3.fromRGB(255,255,255); lab.TextWrapped=true; lab.Font=Enum.Font.GothamBold; lab.TextSize=22; lab.Parent=sg
game["RunService"]:GetService and nil; local t=os.clock()
game["RunService"].Heartbeat:Connect(function() if os.clock()-t>7 then lab.Text=lab.Text.."\nstill "+math.floor(os.clock()-t).."s" end end)

-- PS99_LOGGER.lua  (read-only scanner, non-flicker paged UI for mobile Solara)
-- Вкл/выкл остановки: тап X. Закрыть навсегда = X.

local GuiName = 'PS99_LoggerV1'
local RUN_ID = math.random() .. ':' .. os.clock()
_G.PS99_LOGGER_RUN_ID = RUN_ID
_G.PS99_LOGGER_DEAD = false

if _G.PS99_LOGGER_RUNNING ~= true then
    _G.PS99_LOGGER_RUNNING = true
else
    warn('[LOGGER] another instance already running; close it with X first')
    return
end

local SETTINGS = {
    PageItems        = 8,
    ScanNodesPerTick = 260,
    MaxTotalScanned  = 120000,
    MaxQueueLen      = 90000,
    BannerEverySec   = 1.6,   -- how slow progress counter updates (stable screenshot ok)
}

local taskWait = (task and task.wait) or wait

local Players = game:GetService('Players')
local PLR = Players.LocalPlayer or Players:GetPlayers()[1]
if not PLR then warn('[LOGGER] no LocalPlayer / attach failed') return end

local RunService = game:GetService('RunService')

-- ---- mutable state (declared before functions so closures can see them) ----
local resultsByClass = { RemoteFunction = {}, RemoteEvent = {}, BindableFunction = {} }
local statsLines = {}
local apiLines = {}
local movementBaseCaptured = false
local movementLines = {}

local scanQueue = {}
local scanSeen = {}
local scanHead = 1
local scannedCount = 0
local rootsEnqueued = false
local scanFinished = false

local pagesBySection = { [1] = { 'API ENVIRONMENT page 1/1' } }   -- filled later: [2..6]
local activeSection = 3
local sectionPage = { 1, 1, 1, 1, 1, 1 }

local statusLabel, bodyLabel, counterLabel, foundLabel = nil, nil, nil, nil
local giveBtnX, prevBtn, nextBtn, copyBtn, testBtn
local sectionButtons = {}
local guiParent = nil
local hbConn = nil
local dirtyRender = true
local lastBannerClock = os.clock() - 99

local moveTest = { active = false, phase = 0, t0 = 0, targetSpeed = 150,
    resultBefore = nil, resultAfter1s = nil, resultAfter2s = nil, doneLine = nil }

-- ---- helpers ----
local function isAlive()
    return _G.PS99_LOGGER_RUN_ID == RUN_ID and not _G.PS99_LOGGER_DEAD
end

local function setProp(obj, prop, val)
    return pcall(function() obj[prop] = val end)
end

local function relPathToServiceRoot(inst)
    local chain = {}
    local node = inst
    local guard = 0
    while node and node.Parent and guard < 30 do
        table.insert(chain, tostring(node.Name))
        if node.Parent == nil then break end
        if node.Parent.Parent == nil or node.Parent == game or
           node.Parent:GetFullName():match('^game$') then
            -- reached service root like ReplicatedStorage/Workspace
            table.insert(chain, tostring(node.Parent.Name))
            break
        end
        node = node.Parent
        guard = guard + 1
    end
    if #chain == 0 then return '<unknown>' end
    -- reverse
    local out = ''
    for i = #chain, 1, -1 do
        if i == #chain then out = chain[i] else out = out .. '/' .. chain[i] end
    end
    return out
end

local KEYWORD_GROUPS = {
    { name='CURRENCY',    words={'gems','gem','diamonds','diamond','crystal','currency','cash','coins','coin','money','income','sell'} },
    { name='HATCH/REWARD',words={'hatch','egg','incubate','crack','reward','claim','crate','chest','gift'} },
    { name='LUCK/RARITY', words={'luck','lucky','fairy','rarity','mythical','mythic','rainbow','galaxy','shine','mega','secret','chance','multiplier','boost','weight'} },
    { name='REBIRTH/LVL', words={'rebirth','ascend','prestige','evolve','level','xp','exp','upgrade','enhance'} },
    { name='SHOP/BUY',    words={'buy','purchase','special','market','price','cost','promote','promo'} },
}

local function classifyText(txt)
    local low = string.lower(tostring(txt or ''))
    local tags, primary = {}, nil
    for _, grp in ipairs(KEYWORD_GROUPS) do
        for _, kw in ipairs(grp.words) do
            if low:find(kw, 1, true) then
                if not tags[grp.name] then tags[grp.name] = true end
                if primary == nil then primary = grp.name end
                break
            end
        end
    end
    local tlist = {}
    for k in pairs(tags) do table.insert(tlist, k) end
    table.sort(tlist)
    return primary or 'OTHER', table.concat(tlist, ' ')
end

-- ---- snapshot functions (read-only) ----
local function snapshotAPI()
    apiLines = {}
    local checks = {
        {'getremotefunctions / GetRemoteFunctions',      getremotefunctions or GetRemoteFunctions or getremote functions},
        {'SetGlobalValue family',                        SetGlobalValue or setglobalvalue or setglobal},
        {'GetGlobalValue family',                        GetGlobalValue or getglobalvalue or getglobal},
        {'getgenv / getfenv (env access)',               getgenv or getfenv},
        {'loadstring (executor load)',                   loadstring or Loadstring},
        {'fireclickdetector',                            fireclickdetector},
        {'fireproximityprompt',                          fireproximityprompt},
        {'setclipboard (COPY button uses this)',         setclipboard or Clipboard or copy to clipboard marker},
        {'task.spawn / coroutine.wrap available',        (task and task.spawn ~= nil) or (coroutine and coroutine.wrap ~= nil)},
        {'Humanoid.InfiniteJump writable?',              (function()
                local pcallok, humExists = false, false
                pcall(function() humExists = PLR.Character ~= nil end)
                return 'check movement test for live'
            end)()},
        {'WalkSpeed / JumpPower writable client-side',   'yes-standard (server may override see movement test)'},
    }
    for _, pair in ipairs(checks) do
        table.insert(apiLines, string.format('%-46s : %s', pair[1], pair[2]))
    end
end

local function fmtAttrValue(v)
    if v == nil then return 'nil' end
    if type(v) == 'number' then return tostring(math.floor(v + 0.5)) end
    if type(v) == 'boolean' then return v and 'true' or 'false' end
    if type(v) == 'string' then
        if #v > 42 then return string.sub(v, 1, 40) .. '..' end
        return '"' .. v .. '"'
    end
    return 'type:' .. type(v)
end

local function snapshotStats()
    statsLines = {}
    -- leaderstats
    local okLs = pcall(function()
        local ls = PLR.leaderstats
        if not ls then table.insert(statsLines, 'leaderstats : NOT YET REPLICATED'); return end
        local nFound = 0
        for _, ch in ipairs(ls:GetChildren()) do
            if ch:IsA('ValueObject') then
                table.insert(statsLines, string.format('LS %-28s : %s', tostring(ch.Name), fmtAttrValue(ch.Value)))
                nFound = nFound + 1
            end
        end
        if nFound == 0 then table.insert(statsLines, 'leaderstats : empty children set') end
    end)
    if not okLs then table.insert(statsLines, 'leaderstats : read error') end

    -- player attributes (standard API, very often where PS99 keeps numbers server->client)
    local okAt = pcall(function()
        local names = PLR:GetAttributeNames()
        if type(names) ~= 'table' or #names == 0 then
            table.insert(statsLines, 'player attributes : none present')
            return
        end
        table.sort(names, function(a,b) return string.lower(tostring(a)) < string.lower(tostring(b)) end)
        for i = 1, math.min(#names, SETTINGS.PageItems * 14) do
            local nm = names[i]
            local val = PLR:GetAttribute(nm)
            table.insert(statsLines, string.format('ATTR %-26s : %s', tostring(nm), fmtAttrValue(val)))
        end
    end)
    if not okAt then table.insert(statsLines, 'player attributes : GetAttributeNames unavailable') end
end

local function snapshotMovementOnce()
    if movementBaseCaptured then return end
    local ch = nil
    pcall(function() ch = PLR.Character end)
    if not ch then return end
    local hum = nil
    pcall(function() hum = ch:FindFirstChild('Humanoid') end)
    if not hum then return end
    movementBaseCaptured = true
    local ws = hum.WalkSpeed
    pcall(function() ws = hum.WalkSpeed end)
    local jp, jb = '?', '?'
    pcall(function() jp = tostring(hum.JumpPower) end)
    pcall(function() jb = tostring(hum.JumpJumpBoost or hum.JumpBoost) end)
    movementLines = {
        string.format('WalkSpeed at capture     : %.0f (PS99 default-ish = server sets it)', ws),
        string.format('JumpPower / JumpBoost    : JP=%s  JB=%s', tostring(jp), tostring(jb)),
        'InfiniteJump is a standard Humanoid field (writable on client, PS99 server can reset)',
        'TEST SPEED button below writes speed, reads back after 1s and 2s to see if server overrode.',
    }
end

-- ---- scanning ----
local function enqueue(inst)
    if inst and scanSeen[inst] ~= true and #scanQueue < SETTINGS.MaxQueueLen then
        scanSeen[inst] = true
        table.insert(scanQueue, inst)
    end
end

local function recordMatch(className, name, pathText)
    local prim, tags = classifyText(name .. ' ' .. tostring(pathText))
    local rec = { class=className, name=tostring(name), path=pathText, primary=prim, tags=tags }
    table.insert(resultsByClass[className], rec)
end

local REMOTE_CLASSES = {
    RemoteFunction=true, RemoteEvent=true, BindableFunction=true,
}

local function processNode(inst)
    if not inst or inst.Parent == nil then return end

    for className in pairs(REMOTE_CLASSES) do
        if inst:IsA(className) then
            local nm = tostring(inst.Name)
            local fullTxt = nm .. ' ' .. relPathToServiceRoot(inst)
            if classifyText(fullTxt).primary ~= 'OTHER' or
               #classifyText(fullTxt).tags > 0 then
                -- keep everything that matches our intent keywords, plus name contains keyword
                recordMatch(className, nm, relPathToServiceRoot(inst))
            end
            break
        end
    end

    pcall(function()
        for _, child in ipairs(inst:GetChildren()) do enqueue(child) end
    end)
end

local function startEnqueueRoots()
    if rootsEnqueued then return end
    rootsEnqueued = true
    for _, svcName in ipairs({'ReplicatedStorage','ReplicatedFirst'}) do
        local ok, svc = pcall(function() return game:GetService(svcName) end)
        if ok and svc then enqueue(svc) end
    end
    local okW = pcall(function() enqueue(game:GetService('Workspace')) end)
    if not okW then end
    enqueue(PLR)   -- also walk player for leaderstats tree already snapshotted but children may have remotes
end

local function buildPagesFromResults(classKey)
    local list = resultsByClass[classKey]
    table.sort(list, function(a,b)
        if a.primary ~= b.primary then return a.primary < b.primary end
        return string.lower(tostring(a.name)) < string.lower(tostring(b.name))
    end)
    local lines = {}
    table.insert(lines, string.format('===== %s : %d matches (scroll all with < > then screenshot each page) =====',
        classKey, #list))
    if #list == 0 then
        table.insert(lines, 'no matching remote/BindableFunction found inside ReplicatedStorage/Workspace')
    else
        for i, r in ipairs(list) do
            table.insert(lines, string.format('#%02d [%s] %-16s | NAME: %-22s\n      tags=[%s]\n      path: %s',
                i, r.class and '' or '', r.primary .. ' ',
                (r.name and r.name:len() <= 22 and r.name or (r.name:sub(1,20) .. '..')),
                r.tags, r.path))
        end
    end

    local pages = {}
    local itemsPerPage = SETTINGS.PageItems * 1   -- records per page (each record already multi-line visually)
    itemsPerPage = SETTINGS.PageItems - 1
    for i = 2, #lines, 8 do
        table.insert(pages, {
            header = lines[1],
            body = lines[i],
        })
    end
    return pages, lines
end

-- simplified page maker for sections 3/4/5: each "page" is a slice of formatted record blocks.
local function makePagesForClass(classKey)
    local list = resultsByClass[classKey]
    table.sort(list, function(a,b)
        if a.primary ~= b.primary then return a.primary < b.primary end
        if string.lower(a.name) ~= string.lower(b.name) then
            return string.lower(a.name) < string.lower(b.name)
        end
        return a.path < b.path
    end)

    local recordBlocks = {}
    for i, r in ipairs(list) do
        local displayTag = r.tags and r.tags ~= '' and ('[' .. r.tags .. ']') or '[match]'
        local nm = (r.name:len() <= 24 and r.name or (r.name:sub(1,22) .. '..'))
        table.insert(recordBlocks, string.format(
            '#%02d %s\n   %-30s\n      path=%s',
            i, displayTag .. ' class:' .. r.class, r.primary, nm, r.path))
    end

    local perPage = SETTINGS.PageItems
    local outPages = {}
    for startIdx = 1, math.max(1,#recordBlocks), perPage do
        local slice = {}
        for k = startIdx, startIdx + perPage - 1 do
            if k <= #recordBlocks then table.insert(slice, recordBlocks[k]) end
        end
        table.insert(outPages, table.concat(slice, '\n'))
    end

    local headerLine = string.format('--- %s filtered: total %d items ---\nuse < > then phone-screenshot every page.',
        classKey, #list)
    return outPages, headerLine, #list
end

-- ---- finalize when scan done ----
local function finalizeAndBuild()
    scanFinished = true
    snapshotStats()   -- re-capture after replication settled
    snapshotMovementOnce()

    pagesBySection[1] = { { apiLines and #apiLines } }
    pagesBySection[1][1] = table.concat(apiLines, '\n')

    pagesBySection[2] = { { statsLines and #statsLines } }
    pagesBySection[2][1] = table.concat(statsLines, '\n')

    local p3, h3, n3 = makePagesForClass('RemoteFunction')
    local p4, h4, n4 = makePagesForClass('RemoteEvent')
    local p5, h5, n5 = makePagesForClass('BindableFunction')

    for i = 1, math.max(#p3,#p4,#p5) do
        pagesBySection[3] = pagesBySection[3] or {}
        pagesBySection[4] = pagesBySection[4] or {}
        pagesBySection[5] = pagesBySection[5] or {}
    end

    local function padPages(tbl, pagesArr, headerTxt)
        if not tbl then return end
        for i = 1, #pagesArr do
            tbl[i] = headerTxt .. '\n\n' .. pagesArr[i]
        end
    end

    padPages(pagesBySection[3], p3, h3 .. ' (RF: ' .. n3 .. ')')
    padPages(pagesBySection[4], p4, h4 .. ' (RE: ' .. n4 .. ')')
    padPages(pagesBySection[5], p5, h5 .. ' (BF: ' .. n5 .. ')')

    -- section6 movement base + placeholder test text
    pagesBySection[6] = {}
    if not movementBaseCaptured then
        table.insert(pagesBySection[6], 'MOVEMENT: character not captured yet.\nTap TEST SPEED after you are in your avatar server.')
    else
        table.insert(pagesBySection[6], 'MOVEMENT base snapshot:\n' .. table.concat(movementLines, '\n'))
    end
    if moveTest.doneLine then
        table.insert(pagesBySection[6], '\nSPEED OVERRIDE TEST RESULT:\n' .. moveTest.doneLine)
    end

    -- default banner on section that is ready = 3 remotes functions usually most valuable for cheat author
    activeSection = 3
    sectionPage[3] = 1
    dirtyRender = true
end

-- ---- render (only writes when dirty / banner slow updates = NO FLICKER otherwise) ----
local function renderNow()
    if not statusLabel or not bodyLabel then return end

    local secName = {'API','STATS','RemoteFunctions','RemoteEvents','Bindable','Speed'}
    local curPageNum = sectionPage[activeSection] or 1

    if not scanFinished then
        pcall(function()
            statusLabel.Text = 'LOGGING PAGES (section buttons 1-6 top, < > bottom page nav, screenshot when stable)'
            bodyLabel.Text = string.format(
                'SCANNING game objects for currency/luck/hatch/rebirth/shop remotes... please WAIT (no flicker: this text stays fixed).\n\nscanned nodes: %d   queue remaining: %d\n\nWhen finished the banner shows SCAN DONE, then take screenshots.',
                scannedCount, (#scanQueue - scanHead + 1))
        end)
        return
    end

    local arr = pagesBySection[activeSection]
    local totalPages = 0
    if arr then
        totalPages = #arr
        if curPageNum < 1 then curPageNum = 1 end
        if curPageNum > totalPages then curPageNum = totalPages end
        sectionPage[activeSection] = curPageNum
    end

    pcall(function()
        statusLabel.Text = string.format(
            'SECTION %d/6  [%s]   page %d/%d   X to close',
            activeSection, secName[activeSection], curPageNum, math.max(totalPages,1))

        bodyLabel.Text = (arr and arr[curPageNum]) or '(empty / wait finishing scan)'

        if counterLabel then
            counterLabel.Text = 'page ' .. tostring(curPageNum) .. '/' .. tostring(math.max(totalPages,1))
        end
        if foundLabel then
            if activeSection >= 3 and activeSection <= 5 then
                local counts = { ['RemoteFunction']=#resultsByClass.RemoteFunction,
                    ['RemoteEvent']=#resultsByClass.RemoteEvent,
                    ['BindableFunction']=#resultsByClass.BindableFunction }
                local mapCls = {[3]='RemoteFunction',[4]='RemoteEvent',[5]='BindableFunction'}
                foundLabel.Text = 'items in this section: ' .. tostring(counts[mapCls[activeSection]] or '?')
            else
                foundLabel.Text = ''
            end
        end
    end)

    for i = 1, 6 do
        if sectionButtons[i] then
            pcall(function()
                sectionButtons[i].BackgroundColor3 = Color3.fromRGB(
                    i == activeSection and 255 or 40, i == activeSection and 240 or 38, i == activeSection and 100 or 70)
                sectionButtons[i].TextColor3 = i == activeSection and Color3.fromRGB(0,0,0) or Color3.fromRGB(255,255,255)
            end)
        end
    end
end

-- ---- navigation functions (defined before button connect so closures lexically valid) ----
local function goSection(idx)
    if idx < 1 or idx > 6 then return end
    activeSection = idx
    dirtyRender = true
end

local function navPage(delta)
    if not scanFinished then return end
    local arr = pagesBySection[activeSection] or {}
    local newP = (sectionPage[activeSection] or 1) + delta
    if newP < 1 then newP = 1 end
    if newP > #arr then newP = #arr end
    sectionPage[activeSection] = newP
    dirtyRender = true
end

local function doCopyThisPage()
    if not scanFinished then return end
    local okClip, fn = pcall(function() return setclipboard or CopyToClipboard end)
    if not okClip or type(fn) ~= 'function' then
        -- no clipboard support: nothing to do, just show note
        if statusLabel then pcall(function() statusLabel.Text = 'COPY unavailable (no setclipboard on this injector)' end) end
        return
    end
    local arr = pagesBySection[activeSection] or {}
    local txt = arr[sectionPage[activeSection]] or ''
    pcall(fn, tostring(txt))
    if statusLabel then pcall(function() statusLabel.Text = 'page copied to clipboard ✔ paste to me/notes if you like instead of screenshots' end) end
end

local function startMovementSpeedTest()
    snapshotMovementOnce()
    moveTest.active = true
    moveTest.phase = 0
    moveTest.t0 = os.clock()
    moveTest.resultBefore = nil
    moveTest.resultAfter1s = nil
    moveTest.resultAfter2s = nil
    moveTest.doneLine = nil
    dirtyRender = true
    -- grab baseline right now
    pcall(function()
        local hum = PLR.Character and PLR.Character:FindFirstChild('Humanoid')
        if hum then moveTest.resultBefore = hum.WalkSpeed else moveTest.resultBefore = nil end
    end)
end

-- ---- create gui AFTER functions that its buttons need ----
local function destroyOldGui()
    if not guiParent then return end
    for _, old in ipairs(guiParent:GetChildren()) do
        if old.Name == GuiName then pcall(function() old:Destroy() end) end
    end
end

local function makeSecBtn(parent, idx, xFrac)
    local tb = Instance.new('TextButton')
    tb.Name = 'Sec' .. idx
    setProp(tb,'Text', '123456':sub(idx,idx,idx))
    setProp(tb,'Size', UDim2.new(xFrac, -2, 0, 46))
    setProp(tb,'Position', UDim2.new((idx-1)*xFrac, 4, 0, 8))
    setProp(tb,'BackgroundColor3', Color3.fromRGB(40,38,70))
    setProp(tb,'BackgroundTransparency', 0.35)
    setProp(tb,'TextColor3', Color3.fromRGB(255,255,255))
    setProp(tb,'TextStrokeColor3', Color3.fromRGB(0,0,0))
    setProp(tb,'TextStrokeTransparency', 0.4)
    setProp(tb,'TextWrapped', false)
    setProp(tb,'RichText', false)
    pcall(function() tb.Font = Enum.Font.GothamBold end)
    setProp(tb,'TextScaled', false)
    setProp(tb,'TextSize', 24)
    setProp(tb,'ZIndex', 1005)
    setProp(tb,'Active', true)
    tb.Parent = parent
    sectionButtons[idx] = tb
    tb.MouseButton1Down:Connect(function() if isAlive() then goSection(idx) end end)
end

local function makeBottomBtn(parent, name, text, anchorX, posX, color, w)
    local tb = Instance.new('TextButton')
    tb.Name = name
    setProp(tb,'Text', text)
    setProp(tb,'Size', UDim2.new(0, w, 0, 48))
    setProp(tb,'Position', UDim2.new(anchorX, posX, 1, -8))
    setProp(tb,'AnchorPoint', Vector2.new(anchorX, 1))
    setProp(tb,'BackgroundColor3', Color3.fromRGB(30, 28, 60))
    setProp(tb,'BackgroundTransparency', 0.3)
    setProp(tb,'TextColor3', color)
    setProp(tb,'TextStrokeColor3', Color3.fromRGB(0,0,0))
    setProp(tb,'TextStrokeTransparency', 0.35)
    pcall(function() tb.Font = Enum.Font.GothamBold end)
    setProp(tb,'TextScaled', true)
    setProp(tb,'ZIndex', 1006)
    setProp(tb,'Active', true)
    tb.Parent = parent
    return tb
end

local function initGui()
    guiParent = PLR:FindFirstChild('PlayerGui')
    if not guiParent then
        local ok, pg = pcall(function() return PLR:WaitForChild('PlayerGui', 20) end)
        if ok and pg then guiParent = pg end
    end
    if not guiParent then
        local okC, core = pcall(function() return game:GetService('CoreGui') end)
        if okC and core then guiParent = core end
    end
    if not guiParent then warn('[LOGGER] no PlayerGui/CoreGui'); return false end

    destroyOldGui()

    local sg = Instance.new('ScreenGui')
    sg.Name = GuiName
    setProp(sg,'ResetOnSpawn', false)
    setProp(sg,'DisplayOrder', 999999)
    local parented = setProp(sg,'Parent', guiParent)
    if not parented or sg.Parent ~= guiParent then return false end

    -- top: 6 section buttons
    local xFrac = 1/6.5   -- leave room for X button on right
    for i = 1, 6 do makeSecBtn(sg, i, xFrac) end

    -- top-right X close
    local xBtn = makeBottomBtn(sg, 'CloseX', 'X', 1, -8, Color3.fromRGB(255,90,90), 46)
    setProp(xBtn,'AnchorPoint', Vector2.new(1, 0))
    setProp(xBtn,'Position', UDim2.new(1, -8, 0, 8))
    setProp(xBtn,'Size', UDim2.new(0, 46, 0, 46))
    setProp(xBtn,'TextSize', 24)
    xBtn.MouseButton1Down:Connect(function()
        _G.PS99_LOGGER_DEAD = true
        pcall(function() hbConn and hbConn:Disconnect() end)
        hbConn = nil
        pcall(function() sg:Destroy() end)
        statusLabel, bodyLabel, counterLabel, foundLabel = nil,nil,nil,nil
    end)

    -- middle big text body (static between user taps -> NO FLICKER)
    statusLabel = Instance.new('TextLabel')
    setProp(statusLabel,'Size', UDim2.new(0.98, 0, 0, 34))
    setProp(statusLabel,'Position', UDim2.new(0, 0, 0, 58))
    setProp(statusLabel,'BackgroundColor3', Color3.fromRGB(15, 15, 45))
    setProp(statusLabel,'BackgroundTransparency', 0.35)
    setProp(statusLabel,'TextColor3', Color3.fromRGB(255,235,120))
    setProp(statusLabel,'TextStrokeColor3', Color3.fromRGB(0,0,0))
    setProp(statusLabel,'TextStrokeTransparency', 0.4)
    pcall(function() statusLabel.Font = Enum.Font.GothamBold end)
    setProp(statusLabel,'TextScaled', true)
    setProp(statusLabel,'Text', 'loading... wait scan')
    statusLabel.ZIndex = 1002
    setProp(statusLabel,'Parent', sg)

    bodyLabel = Instance.new('TextLabel')
    setProp(bodyLabel,'Size', UDim2.new(0.97, 0, -168, -70))   -- fills between header & bottom buttons via relative math using 0 height calc below better:
    setProp(bodyLabel,'Position', UDim2.new(0.015, 0, 0, 98))
    setProp(bodyLabel,'BackgroundTransparency', 0.15)
    bodyLabel.BackgroundColor3 = Color3.fromRGB(20, 18, 48)
    setProp(bodyLabel,'TextColor3', Color3.fromRGB(240, 255, 255))
    setProp(bodyLabel,'TextStrokeColor3', Color3.fromRGB(0,0,0))
    setProp(bodyLabel,'TextStrokeTransparency', 0.5)
    setProp(bodyLabel,'TextWrapped', true)
    pcall(function() bodyLabel.TextXAlignment = Enum.TextXAlignment.Left end)
    pcall(function() bodyLabel.TextYAlignment = Enum.TextYAlignment.Top end)
    pcall(function() bodyLabel.Font = Enum.Font.GothamMedium end)
    bodyLabel.TextScaled = false
    setProp(bodyLabel,'TextSize', 14)
    bodyLabel.ZIndex = 1003
    bodyLabel.Text = ''

    -- recompute height properly after anchor of bottom row (robust fill): use manual UDim with scale & offset:
    -- header occupies y=58..58+34=92 ; bottom buttons occupy height ~74 at bottom ; middle = full screen minus header top 98 minus bottom ~84 -> compute via negative offsets relative parent:
    setProp(bodyLabel,'Size', UDim2.new(0.97, -18, 1, -98 - 84))   -- works because Parent screen fills; Y uses scale 1 minus offsets from both ends -> auto adapts all phones
    setProp(bodyLabel,'Parent', sg)
    if bodyLabel.Parent ~= sg then setProp(bodyLabel,'Parent', sg) end

    foundLabel = Instance.new('TextLabel')
    setProp(foundLabel,'Size', UDim2.new(0.5, -6, 0, 22))
    setProp(foundLabel,'Position', UDim2.new(0.5, -4, 1, -56))
    setProp(foundLabel,'AnchorPoint', Vector2.new(0, 1))
    setProp(foundLabel,'BackgroundTransparency', 1)
    setProp(foundLabel,'TextColor3', Color3.fromRGB(140,255,170))
    setProp(foundLabel,'TextStrokeColor3', Color3.fromRGB(0,0,0))
    setProp(foundLabel,'TextStrokeTransparency', 0.6)
    pcall(function() foundLabel.Font = Enum.Font.Gotham end)
    setProp(foundLabel,'TextScaled', true)
    setProp(foundLabel,'ZIndex', 1006)
    foundLabel.Text = ''
    setProp(foundLabel,'Parent', sg)

    counterLabel = Instance.new('TextLabel')
    setProp(counterLabel,'Size', UDim2.new(0.28, 0, 0, 38))
    setProp(counterLabel,'Position', UDim2.new(0.5, 0, 1, -38))
    setProp(counterLabel,'AnchorPoint', Vector2.new(0.5, 1))
    setProp(counterLabel,'BackgroundColor3', Color3.fromRGB(20,20,50))
    setProp(counterLabel,'BackgroundTransparency', 0.25)
    setProp(counterLabel,'TextColor3', Color3.fromRGB(255,255,255))
    setProp(counterLabel,'TextStrokeColor3', Color3.fromRGB(0,0,0))
    setProp(counterLabel,'TextStrokeTransparency', 0.5)
    pcall(function() counterLabel.Font = Enum.Font.GothamBold end)
    setProp(counterLabel,'TextScaled', true)
    setProp(counterLabel,'ZIndex', 1007)
    counterLabel.Text = 'page 1/1'
    setProp(counterLabel,'Parent', sg)

    prevBtn = makeBottomBtn(sg, 'Prev', '<', 0.5, -122, Color3.fromRGB(240,240,255), 106)
    setProp(prevBtn,'AnchorPoint', Vector2.new(0, 1))
    setProp(prevBtn,'Position', UDim2.new(0.5, -122, 1, -48))
    prevBtn.MouseButton1Down:Connect(function() if isAlive() then navPage(-1) end end)

    nextBtn = makeBottomBtn(sg, 'Next', '>', 0.5, 16, Color3.fromRGB(240,240,255), 106)
    setProp(nextBtn,'AnchorPoint', Vector2.new(0, 1))
    setProp(nextBtn,'Position', UDim2.new(0.5, 16, 1, -48))
    setProp(nextBtn,'ZIndex', 1006)
    nextBtn.MouseButton1Down:Connect(function() if isAlive() then navPage(+1) end end)

    copyBtn = makeBottomBtn(sg, 'Copy', 'COPY', 0, 8, Color3.fromRGB(120,255,200), 86)
    setProp(copyBtn,'AnchorPoint', Vector2.new(0, 1))
    setProp(copyBtn,'Position', UDim2.new(0, 8, 1, -48))
    copyBtn.MouseButton1Down:Connect(function() if isAlive() then doCopyThisPage() end end)

    -- right side bottom small TEST SPEED button (only relevant to section 6)
    testBtn = makeBottomBtn(sg, 'TestSpeed', 'TEST SPD', 1, -98, Color3.fromRGB(110,200,255), 96)
    setProp(testBtn,'AnchorPoint', Vector2.new(1, 1))
    setProp(testBtn,'Position', UDim2.new(1, -98, 1, -48))
    testBtn.ZIndex = 1007
    testBtn.Visible = false
    testBtn.MouseButton1Down:Connect(function()
        if isAlive() and scanFinished then startMovementSpeedTest() end
    end)

    return true
end

-- ---- start scanning loop + slow render loop via single Heartbeat (gated so NO FLICKER when idle) ----
local function stepScan()
    if scanFinished then return end
    startEnqueueRoots()

    local doneNow = 0
    while doneNow < SETTINGS.ScanNodesPerTick do
        if #scanQueue - scanHead + 1 <= 0 then break end
        if scannedCount >= SETTINGS.MaxTotalScanned then scanFinished=true; break end
        local inst = scanQueue[scanHead]
        scanQueue[scanHead] = nil
        scanHead = scanHead + 1
        scannedCount = scannedCount + 1
        doneNow = doneNow + 1
        pcall(processNode, inst)
        if inst == nil then continue end
    end

    -- if queue drained & no pending = finalize
    if not scanFinished and (#scanQueue - scanHead + 1) <= 0 then
        finalizeAndBuild()
        dirtyRender = true
    end
end

local function stepMovementPhase()
    if not moveTest.active or not isAlive() then return end
    local now = os.clock()
    local hum = nil
    pcall(function() hum = PLR.Character and PLR.Character:FindFirstChild('Humanoid') end)

    if moveTest.phase == 0 then
        pcall(function() hum.WalkSpeed = moveTest.targetSpeed end)
        moveTest.phase = 1
    elseif moveTest.phase == 1 and (now - moveTest.t0) >= 1.05 then
        pcall(function() moveTest.resultAfter1s = hum and hum.WalkSpeed or nil end)
        moveTest.phase = 2
    elseif moveTest.phase == 2 and (now - moveTest.t0) >= 2.05 then
        pcall(function() moveTest.resultAfter2s = hum and hum.WalkSpeed or nil end)
        moveTest.phase = 3
    elseif moveTest.phase == 3 and (now - moveTest.t0) >= 3.2 then
        local kept = false
        if moveTest.resultAfter2s and moveTest.resultAfter1s and moveTest.resultAfter1s >= moveTest.targetSpeed * 0.96 and moveTest.resultAfter2s >= moveTest.targetSpeed * 0.96 then
            kept = true
        end
        moveTest.doneLine = string.format(
            'tried set WalkSpeed to %d.\nbefore: %s   after ~1s: %s   after ~2s: %s\nSERVER KEPT YOUR SPEED: %s\n%s',
            moveTest.targetSpeed, tostring(moveTest.resultBefore),
            tostring(moveTest.resultAfter1s), tostring(moveTest.resultAfter2s),
            kept and 'YES' or 'NO',
            kept and '' or '(if NO then a speed cheat MUST rewrite WS every Heartbeat/step forever)')
        moveTest.active = false
        dirtyRender = true
        snapshotMovementOnce()   -- refresh base lines so section6 shows updated info on next view
    end

    if activeSection ~= 6 then
        -- when test finishes & user later opens section 6 they still see doneLine via pages rebuild below:
    end
end

local function heartbeatLoop()
    if not isAlive() then return end

    -- scan work budgeted short each tick (no long UI freeze)
    if not scanFinished then stepScan() end

    -- movement phase state machine
    stepMovementPhase()

    local now = os.clock()
    if scanFinished then
        if dirtyRender then
            renderNow()
            dirtyRender = false
            lastBannerClock = now
        elseif now - lastBannerClock > SETTINGS.BannerEverySec then
            -- even when finished, re-render section6 test line if it just became available, plus refresh visible page occasionally for stats freshness ONLY if needed (we keep static -> only rebuild pages of section2/6 once after test result ready):
            if activeSection == 6 and moveTest.doneLine ~= nil then
                -- append/update pages[6] with test result once
                snapshotMovementOnce()
                local txt = 'MOVEMENT base:\n' .. table.concat(movementLines, '\n') .. '\n\nSPEED TEST RESULT:\n' .. moveTest.doneLine
                if not pagesBySection[6] then pagesBySection[6] = {} end
                pagesBySection[6][1] = txt
            end
            renderNow()
            lastBannerClock = now
        end
    else
        -- while scanning: progress sub-counter update slowly to avoid flicker body unchanged
        if now - lastBannerClock >= SETTINGS.BannerEverySec * 3 then
            lastBannerClock = now
            dirtyRender = true   -- only the "scanned nodes" counter changes = small stable area, screenshot still ok anytime between updates
            renderNow()
            dirtyRender = false
        end
    end

    -- show/hide TestSpeed button depending on section & readiness
    if testBtn then
        pcall(function() testBtn.Visible = (scanFinished and activeSection == 6) end)
    end
end

-- ---- boot ----
if not initGui() then warn('[LOGGER] gui failed'); return end
startEnqueueRoots()

local startOk = false
if task and type(task.spawn) == 'function' then
    local ok = pcall(function() task.spawn(heartbeatLoop); return true end)
    startOk = ok
end
if not startOk then
    local cw = coroutine and coroutine.wrap
    if cw then
        local okWrap = pcall(cw, heartbeatLoop)
        startOk = okWrap
    end
end

-- fallback: if no task/coroutine, drive loop via Heartbeat connection directly
if not startOk then
    hbConn = RunService.Heartbeat:Connect(function()
        if not isAlive() then pcall(function() hbConn and hbConn:Disconnect() end); hbConn=nil; return end
        heartbeatLoop()
    end)
end

_G.PS99_LOGGER_RUNNING = nil
print('[PS99 LOGGER] running: top buttons 1-6 sections, < > pages bottom, X stop. Wait SCAN DONE then screenshot each page & send to me.')