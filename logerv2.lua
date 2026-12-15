-- PS99_LOGGER_v2.lua : read-only scanner, instant on-screen panel, standard Roblox API only (works on Solara mobile), screenshot-friendly no flicker
-- RunService.Heartbeat ONLY (no getremotefunctions/GetGlobalValue needed). Ownership via run-id so old copy dies on re-paste.

local GuiName = "PS99_LOG_V2"; local MYID = math.random(); _G.PS99_LOGV2_ID = MYID; local alive = true

local function stillOurs() return _G.PS99_LOGV2_ID == MYID and alive and _G.PS99_LOGV2_DEAD ~= true end

local PLR; pcall(function() PLR = game:GetService("Players").LocalPlayer end); if not PLR then return end
local RunSvc = game:GetService("RunService")

-- kill any previous instance of THIS gui before we proceed (fixes the "nothing appeared because flag stayed true" trap)
local parentGui = PLR:FindFirstChild("PlayerGui")
pcall(function() if not parentGui then parentGui = PLR:WaitForChild("PlayerGui", 20) end end)
if not parentGui then pcall(function() parentGui = game:GetService("CoreGui") end) end
if not parentGui then warn("no gui parent"); return end
for _, old in ipairs(parentGui:GetChildren()) do if old.Name == GuiName then pcall(function() old:Destroy() end) end end

local sg = Instance.new("ScreenGui"); sg.Name = GuiName; sg.ResetOnSpawn = false; sg.DisplayOrder = 999998; pcall(function() sg.Parent = parentGui end)
if sg.Parent ~= parentGui then warn("cannot parent ScreenGui"); return end

local statusL, bodyL, prevBtn, nextBtn, copyBtn, xBtn = {},{},nil,nil,nil,nil  -- statusL used just as table holder; we'll store labels below by real vars instead below to avoid confusion

-- simpler: declare actual label vars (do not mix table+labels): local statusLabel/bodyLabel
local statusLabel, bodyLabel = nil, nil

local function mk(labelType)
    local inst = Instance.new(labelType)
    inst.BackgroundTransparency = 0.18; inst.BackgroundColor3 = Color3.fromRGB(18,14,44); inst.TextColor3 = Color3.fromRGB(255,255,255)
    inst.TextStrokeColor3 = Color3.fromRGB(0,0,0); inst.TextStrokeTransparency = 0.55; inst.TextWrapped = true
    pcall(function() inst.Font=Enum.Font.GothamMedium end); inst.TextScaled = false; inst.TextSize = 11
    inst.TextXAlignment = Enum.TextXAlignment.Left; inst.TextYAlignment = Enum.TextYAlignment.Top; inst.ZIndex = 900
    inst.Parent = sg; return inst
end

-- draw header + huge readable text panel IMMEDIATELY (this is the "grey field" like ping, guaranteed visible even if scanner later dies mid-run)
statusLabel = mk("TextLabel"); statusLabel.Size = UDim2.new(0.98, -8, 0, 36); statusLabel.Position = UDim2.new(0.01, 4, 0.045, 0)
pcall(function() statusLabel.BackgroundTransparency=0.28; statusLabel.Font=Enum.Font.GothamBold; statusLabel.TextSize=15; statusLabel.TextColor3=Color3.fromRGB(255,238,120) end)
statusLabel.Text = "PS99 LOGGER v2 LOADED - collecting RemoteFunctions ... wait SCAN DONE then < > page and screenshot"; bodyLabel = mk("TextLabel")
bodyLabel.Size = UDim2.new(0.97, -16, 1, -142); bodyLabel.Position = UDim2.new(0.015, 8, 0, 86); bodyLabel.Text = "(building list...)\n\nThis panel stays still between page presses so you can screenshot at any time."; bodyLabel.TextSize = 12

local function setStatus(t) if statusLabel then pcall(function() statusLabel.Text=t end) end end
local function setBody(t) if bodyLabel then pcall(function() bodyLabel.Text=(t or "") end) end end

-- ---- data (only what we can actually build with plain Roblox API) ----
local allRF = {}; local allRE = {}; local hot = {}   -- hot matches currency/luck/hatch etc for fast priority screenshot pages
local KEYWORDS = {"gem","diamond","crystal","luck","lucky","fairy","hatch","egg","claim","crate","chest","add","open","currency","cash","rainbow","galaxy","shine","myth","secret","mega","rebirth","buy","shop"}
local relSeen = {}
local MAX_ITEMS = 600; local MAX_SCAN_NODES = 40000; local PER_TICK = 300

local pathQ = {}; local pathHead = 1; local scanned = 0; local scanning = true; local done = false; local lastProgressClock = os.clock() - 5

local relNameToService = function(node)
    local chain = {}
    while node ~= nil and node.Parent ~= nil and #chain < 24 do
        table.insert(chain, tostring(node.Name))
        node = node.Parent
        if node.Parent == nil then break end
        if game:GetDescendants and nil or false then end
    end
    -- stop when parent == game? we walk until reaching service child whose parent has no further meaningful; simplest: include top by walking full to game in caller instead. Here just build reverse of collected names (callers pass starting from service root so first name already is service name).
    local out = "" for i=#chain,1,-1 do out = (out=="" and chain[i] or (out.."/"..chain[i])) end return out
end

local pushItem = function(tblList, hotT, className, inst, fullNamePath)
    if #tblList >= MAX_ITEMS then return end
    local line = string.format("[%s] %s", className, fullNamePath)
    local lowName = string.lower(fullNamePath)
    local isHot = false for _, kw in KEYWORDS do if lowName:find(kw,1,true) then isHot = true break end end
    if hot[fullNamePath] then return end
    table.insert(tblList, line) hot[fullNamePath] = 1
    if isHot then pcall(function() table.insert(hot, line) end) end
end

local enqueueIfNew = function(inst)
    if inst ~= nil and relSeen[inst] ~= 1 then relSeen[inst] = 1; table.insert(pathQ, inst) end
end

local startCollectingRoots = function()
    for _, svcN in ipairs({"ReplicatedStorage", "ReplicatedFirst"}) do
        pcall(function() local svc = game:GetService(svcN); if svc then enqueueIfNew(svc) end end)
    end
end

startCollectingRoots()

-- BFS chunk scanner (no task/coroutine at all): called only inside Heartbeat handler = guaranteed on mobile too
local stepScan = function()
    if done or not stillOurs() then return end
    local budgetEnd = os.clock() + 0.15   -- tiny slice keeps frame smooth & avoids UI death freeze
    while scanning and pathHead <= #pathQ do
        if #pathQ - pathHead + 1 > 90000 then statusLabel and setStatus("scan stopped: huge queue"); break end
        if scanned >= MAX_SCAN_NODES then scanning=false; done=true; break end
        if os.clock() > budgetEnd then break end
        local node = pathQ[pathHead]; pathQ[pathHead]=nil; pathHead = pathHead + 1; scanned = scanned + 1
        if node.Parent == nil then continue end
        if node:IsA("RemoteFunction") then local full; pcall(function() full=node:GetFullName():gsub("^game%.","") end); pushItem(allRF, hot, "REMOTE_FN", node, full or tostring(node.Name))
        elseif node:IsA("RemoteEvent") then local full; pcall(function() full=node:GetFullName():gsub("^game%.","") end); pushItem(allRE, hot, "REMOTE_EV", node, full or tostring(node.Name)) end
        pcall(function() for _, ch in ipairs(node:GetChildren()) do enqueueIfNew(ch) end end)
    end
    if not scanning then
        done = true
    end
end

-- build pageable sections AFTER scan (or while partial, user can still screenshot partials)
local pages = { {"(no data yet)"}, {"no RemoteEvent captured yet"} } -- [1]=hot+allRF combined, [2]=RemoteEvents ; later fill properly
local currentPage = 1; local maxPages = 1
local rebuildPages = function()
    local out1 = {"=== PRIORITY: functions whose path contains gem/diamond/luck/hatch/claim/crate/rainbow/rebirth... ==="}
    for _, line in ipairs(hot) do table.insert(out1, line); if #out1 > 200 then break end end
    table.insert(out1, "") table.insert(out1, "=== ALL RemoteFunction under ReplicatedStorage/ReplicatedFirst (" .. #allRF .. ") ===")
    for i, line in allRF do table.insert(out1, line); if i >= 380 then table.insert(out1,"...truncated due screenshot cap; keep pressing > for more below"); break end end

    local out2 = {"=== ALL RemoteEvent under same services (" .. #allRE .. ") ===" } for i,line in allRE do table.insert(out2,line); if i>=380 then break end end

    -- chunk into readable screenshot-friendly page strings (~9 lines/page with multi-line entries? keep simple: ~7 record-lines/page so not overflow screen and readable on phone screenshot)
    pages[1] = {}; local per = 7
    for startIdx = 1, #out1, per do
        local piece = {} for k = startIdx, startIdx+per-1 do if out1[k] then table.insert(piece, out1[k]) end end
        if #piece > 0 then table.insert(pages[1], table.concat(piece,"\n")) end
    end
    pages[2] = {}; for s = 1, #out2, per do local p2={} for k=s,s+per-1 do if out2[k] then table.insert(p2,out2[k]) end end
        if #p2>0 then table.insert(pages[2],table.concat(p2,"\n")) end end

    maxPages = math.max(#pages[1], 1)   -- we only show section 1 now (priority functions = exactly what we need to author cheat); RE page via extra button below optional skip for simplicity. Keep just function pages to reduce nav & screenshots you send me = enough for me to see add/hatch remotes.
    if currentPage > maxPages then currentPage = maxPages end
end
rebuildPages()   -- first pass with partial hot data immediately so first screenshot possible before full scan ends too

local renderPage = function() setStatus("SEC1 RemoteFunction page "..currentPage.."/"..maxPages.." | scanned "..scanned.." nodes | < > bottom | X stop") setBody((pages[1][currentPage] or "no items on this page yet")) end

local mkBtn = function(name, text, szX, posXOffset, anchorFromRight, color)
    local tb = Instance.new("TextButton"); tb.Name=name; tb.Text=text
    tb.Size=UDim2.new(0,szX,0,44); tb.BackgroundColor3=Color3.fromRGB(28,24,66); tb.BackgroundTransparency=0.3
    tb.TextColor3=color or Color3.fromRGB(255,255,255); tb.TextStrokeColor3=Color3.fromRGB(0,0,0); tb.TextStrokeTransparency=0.3
    pcall(function() tb.Font=Enum.Font.GothamBold end); tb.TextScaled=false; tb.TextSize=20; tb.ZIndex=905; tb.Active=true; tb.TextWrapped=false
    tb.AnchorPoint=Vector2.new(anchorFromRight and 1 or 0, 1) if anchorFromRight then tb.Position=UDim2.new(1,posXOffset,1,-4) else tb.Position=UDim2.new(0,12-posXOffset,1,-4) end tb.Parent=sg
    return tb
end

-- nav & copy & X AFTER data/render/rebuild so no undefined-call crash; all Connect handlers only touch lexical-earlier defined fns
prevBtn = mkBtn("Prev","<",82,-134,false); nextBtn=mkBtn("Next",">",82,44,true); copyBtn=mkBtn("Copy","COPY",72,-40,false); xBtn=mkBtn("X","X",42,8,true, Color3.fromRGB(255,96,96))

pcall(function()
    prevBtn.MouseButton1Down:Connect(function() if stillOurs() then rebuildPages(); if currentPage>1 then currentPage=currentPage-1 renderPage() end end end)
    nextBtn.MouseButton1Down:Connect(function() if stillOurs() then rebuildPages(); if currentPage<maxPages then currentPage=currentPage+1 renderPage() end end end)
    copyBtn.MouseButton1Down:Connect(function() if not stillOurs() then return end local fn = setclipboard or CopyToClipboard; if type(fn)=="function" then pcall(fn, pages[1][currentPage] or "") setStatus("COPIED page "..currentPage.." to clipboard") else setStatus("no setclipboard on this injector - use screenshots instead") end end)
    xBtn.MouseButton1Down:Connect(function() alive=false; _G.PS99_LOGV2_ID=0; pcall(function() sg:Destroy() end) end)
end)

renderPage()  -- initial full draw (status text + partial list) happens here = at least grey panel + first lines shown right away unlike old broken logger

local lastRenderTick = os.clock()
RunSvc.Heartbeat:Connect(function()
    if not stillOurs() then return end   -- another paste took ownership OR user pressed X -> we quietly self-disconnect (connection remains till Roblox kills script/leaves game; no visible harm & no zombie UI)
    stepScan()
    local now = os.clock()
    if done and lastRenderTick ~= doneMarker then rebuildPages(); renderPage(); doneMarker = true end
    -- refresh status progress at most ~once per 1.2s while scanning so screenshot never mid-flicker
    if not done and (now - lastProgressClock) >= 1.4 then
        lastProgressClock = now; setStatus("Collecting RF/RE... scanned "..scanned.." nodes; queue left "..math.max(0,#pathQ-pathHead+1).." | press > for current pages now")
        rebuildPages() renderPage()
    end
end)

warn("[PS99 LOGGER v2] running. Screenshot section 'RemoteFunction' ALL its pages (< >) when it stabilizes/stopped counting; these paths let me author working add-diamond/hatch InvokeServer reads exactly matching YOUR PS99 + Solara (no getremotefunctions/SetGlobalValue assumptions anymore).")