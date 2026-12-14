-- PS99 GemGiveButton (mobile, no threads dependency, uses standard RemoteFunction:InvokeServer)
-- Вкл/выкл:  _G.PS99_GEMBTN_DEAD = false -> true  (true = остановить и закрыть GUI)
_G.PS99_GEMBTN_DEAD = false

local SETTINGS = {
    GAIN        = 1e6,   -- сколько алмазов даём за 1 "нажатие" кнопки (1e6 = миллион)
    SpamDelay   = 0.45,  -- авто-спам в режиме AUTO, секунд между начислениями
    CalMaxSec   = 2.5,   -- макс ждать синхронизации сервера при тесте аргументов
    CalStep     = 0.2,   -- шаг замера прироста (сек)
    GoodGain    = 1000,  -- минимальный видимый прирост, чтобы считать аргументы валидными
}

local PLR   = game:GetService("Players"):WaitForChild(game.Players.LocalPlayer.Name, 30) or game.Players.LocalPlayer
local PLRG  = PLR

-- ---- helpers -----------------------------------------------------------------
local taskWait = (task and task.wait) or wait

local function unpackSafe(t)
    if not t then return nil end
    if table.unpack then return table.unpack(t) end
    return unpack(t)
end

local function waitFor(parent, name, timeout)
    local ok, ch = pcall(function() return parent:WaitForChild(name, timeout or 30) end)
    if ok and ch then return ch end
    ch = parent:FindFirstChild(name)
    return ch
end

local function readGems()
    -- основной источник - ValueObject в leaderstats (то, что реально видит игрок)
    local ls = PLRG.leaderstats
    if ls then
        for _, nm in {"Gems", "Diamonds"} do
            local vo = ls:FindFirstChild(nm)
            if vo and vo.Value then
                local v = vo.Value.Value
                if type(v) == "number" then return math.floor(v), n end
            end
        end
    end
    -- запасной - глобальное значение (работает не везде, но вдруг есть)
    local getG = GetGlobalValue or getglobalvalue or getglobal
    if getG then
        for _, gname in {"PS99_Gems", "Gems", "PS99_Diamonds", "Diamonds"} do
            local ok, cur = pcall(getG, gname)
            if ok and type(cur) == "number" then return math.floor(cur), gname end
        end
    end
    return nil, nil
end

local function fmtNum(n)
    if not n then return "?" end
    local s = tostring(math.floor(n))
    local out, c = "", 0
    for i = #s, 1, -1 do
        out = s:sub(i, i) .. out
        c = c + 1
        if c % 3 == 0 and i ~= 1 then out = "," .. out end
    end
    return out
end

-- ---- поиск кандидатов на начисление алмазов -----------------------------------
-- три источника: RemoteFunction, LocalFunction (через вызов), wrapper из getremotefunctions
local KEYWORDS = { "gem", "diamond", "crystal" }  -- алмазная валюта; cash сюда НЕ берём (это монеты)

local function nameHasCurrency(nameStr)
    local low = string.lower(tostring(nameStr or ""))
    for _, kw in KEYWORDS do
        if low:find(kw, 1, true) then return true end
    end
    return false
end

local candidates = {}  -- list of {kind='rf'|'lf'|'wrap', obj=<function or RemoteFunction>, name=string}

local function addCandidate(kind, obj, nm)
    if not obj then return end
    table.insert(candidates, { kind = kind, obj = obj, name = tostring(nm or "??") })
end

local function collectCandidates()
    candidates = {}

    -- 1) сканирование игры (работает без getremotefunctions - главный путь на мобилке)
    pcall(function()
        for _, o in game:GetDescendants() do
            if o:IsA("RemoteFunction") and nameHasCurrency(o.Name) then
                addCandidate("rf", o, o.Name)
            elseif o:IsA("LocalFunction") and nameHasCurrency(o.Name) then
                -- LocalFunction можно вызвать напрямую как функцию через executor-поддержку
                addCandidate("lf", o, o.Name)
            end
        end
    end)

    -- 2) wrapper-функции из getremotefunctions (если API есть - доп. шанс)
    local rg = getremotefunctions or GetRemoteFunctions or getremote functions
    if type(rg) == "function" then
        local ok, list = pcall(rg)
        if ok and type(list) == "table" then
            for n, fnObj in pairs(list) do
                if nameHasCurrency(n) and type(fnObj) ~= "table" then
                    addCandidate("wrap", fnObj, n)
                end
            end
        end
    end
end

-- ---- аргументные комбинации для начисления --------------------------------------
local function buildArgVariants(amount)
    -- PS99 может ждать разное: просто amount / currency-строку / игрока / и то и другое / reverse
    local variants = {
        { amount },
        { PLRG, amount },
        { amount, 0 },
        { "Gems", amount },
        { "gems", amount },
        { "Diamonds", amount },
        { PLRG, "gems", amount },
        { amount, true },
        { amount, "gems" },
    }
    return variants
end

-- ---- один вызов кандидата с конкретными аргументами -------------------------------
local function callOne(cand, args)
    local obj = cand.obj
    if not obj then return nil end

    if cand.kind == "rf" then
        -- RemoteFunction:InvokeServer(args...) - каноничный путь
        local ok, res = pcall(function()
            return obj:InvokeServer(unpackSafe(args))
        end)
        if not ok then return nil end
        return res

    elseif cand.kind == "lf" or cand.kind == "wrap" then
        -- LocalFunction / wrapper вызываются как обычные функции
        if type(obj) ~= "function" and not getgenv then
            -- на некоторых executor'ах LocalFunction всё равно вызывает черезInvoke/Call-обёртку
        end
        local ok, res = pcall(function()
            return obj(unpackSafe(args))
        end)
        if not ok then return nil end
        return res
    end
    return nil
end

-- ---- тест конкретной комбинации с замером реального прироста алмазов --------------
local busyCalibrate = false   -- защита от параллельных калибровок

local function testCombo(cand, args, beforeGems)
    local ret = callOne(cand, args)

    -- 1) быстрый сигнал: функция вернула число нового баланса >= before + minGain
    if type(ret) == "number" and beforeGems and ret >= (beforeGems + SETTINGS.GoodGain) then
        return true, (ret - beforeGems)
    end

    -- 2) ждём replication leaderstats (сервер подтвердит начисление)
    local t = 0
    while not _G.PS99_GEMBTN_DEAD and t < SETTINGS.CalMaxSec do
        taskWait(SETTINGS.CalStep)
        t = t + SETTINGS.CalStep

        local now = readGems()
        if now ~= nil and beforeGems ~= nil and now >= (beforeGems + SETTINGS.GoodGain) then
            return true, (now - beforeGems)
        end
    end

    return false, 0
end

-- ---- калибровка: найти рабочий кандидата + рабочие аргументы -----------------------
-- перебираем кандидатов, для каждого тестируем все аргументные варианты; запоминаем лучший прирост
local foundCand  = nil   -- кандидат, который реально даёт алмазы
local foundArgs  = nil   -- аргументы, которые дали максимальный прирост
local allTested  = false -- полный набор кандидатов прогнан без успеха

local function calibrate()
    busyCalibrate = true
    setLabelStatus("КАЛИБРОВКА... (жду ~5-10 сек)")

    collectCandidates()

    if #candidates == 0 then
        foundCand = nil
        allTested = true
        busyCalibrate = false
        setLabelStatus("НЕ НАЙДЕНА валютная функция (алмазы = сервер-only)")
        return false
    end

    local bestDelta = 0
    local bestCand, bestArgsCombo = nil, nil

    for _, cand in candidates do
        if _G.PS99_GEMBTN_DEAD or allTested or _G.PS99_GEMBTN_DEAD then break end

        local before = readGems()

        for _, args in buildArgVariants(SETTINGS.GAIN) do
            if _G.PS99_GEMBTN_DEAD then break end

            local ok, delta = testCombo(cand, args, before)
            if ok and delta > bestDelta then
                bestDelta = delta
                bestCand  = cand
                bestArgsCombo = args
                if delta >= SETTINGS.GAIN * 0.4 then  -- прирост близок к заявленному - хватит искать лучше
                    break
                end
            end
        end

        if bestDelta >= SETTINGS.GAIN * 0.4 then
            break
        end
    end

    if bestCand and bestArgsCombo and bestDelta > 0 then
        foundCand = bestCand
        foundArgs = bestArgsCombo
        setLabelStatus(string.format("РАБОТАЕТ: %s (+%s алмазов за тест)",
            tostring(bestCand.name), fmtNum(bestDelta)))
        allTested = false
        busyCalibrate = false
        return true
    else
        allTested  = true
        foundCand  = nil
        foundArgs  = nil
        setLabelStatus("Ни одна комбинация не дала алмазы -> серверная валидация/кэп")
        busyCalibrate = false
        return false
    end
end

-- ---- мгновенное "нажатие" по найденной рабочей сигнатуре --------------------------
local function quickGive()
    if not (foundCand and foundArgs) then return end
    callOne(foundCand, foundArgs)   -- известная рабочая комбинация - жмём без теста
end

-- ---- GUI (экранная кнопка для мобилки) --------------------------------------------
local guiObj, btnMain, btnAuto, btnKill, statusObj

local function destroyGui()
    _G.PS99_GEMBTN_DEAD = true
    pcall(function() if guiObj then guiObj:Destroy() end end)
    guiObj = nil
end

local function setPropertySafe(obj, prop, val)
    pcall(function() obj[prop] = val end)
end

local function newBase(parent, name, anchorX, posX, posY, sizeX, sizeY)
    local inst = Instance.new("Frame")
    inst.Name = name
    inst.Size = UDim2.new(0, sizeX, 0, sizeY)
    inst.Position = UDim2.new(anchorX, posX, 1, posY)  -- якорим от низа
    inst.AnchorPoint = Vector2.new(0.5, 1)
    inst.BackgroundTransparency = 0.45
    setPropertySafe(inst, "BackgroundTransparency", 0.45)
    setPropertySafe(inst, "Active", true)
    setPropertySafe(inst, "ZIndex", 1000 + math.random(1, 8))
    inst.Parent = parent
    return inst
end

local function makeTextParent(frame)
    local t = Instance.new("TextLabel")
    t.Name = "Txt"
    t.BackgroundTransparency = 1
    t.Size = UDim2.new(1, -10, 1, 0)
    t.TextColor3 = Color3.fromRGB(255, 255, 255)
    t.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    t.TextStrokeTransparency = 0.2
    t.TextWrapped = true
    t.RichText = true
    setPropertySafe(t, "TextWrapped", true)
    t.Font = Enum.Font.GothamBold
    t.TextSize = 18
    t.ZIndex = 1000
    t.Parent = frame
    return t
end

local function initGui()
    local pg = waitFor(PLRG, "PlayerGui", 60) or game:GetService("CoreGui")
    if not pg then return end

    guiObj = Instance.new("ScreenGui")
    setPropertySafe(guiObj, "Name", "PS99_GemBtn")
    setPropertySafe(guiObj, "ResetOnSpawn", false)
    setPropertySafe(guiObj, "ZIndexBehavior", Enum.ZIndexBehavior.Sibling)
    setPropertySafe(guiObj, "DisplayOrder", 9999)
    guiObj.Parent = pg

    -- большая кнопка: +1M алмазов (центр низа - не мешает джойстику слева и прыжку справа)
    local mainBase = newBase(guiObj, "GemMain", 0.5, 0, -74, 220, 66)
    statusObj = makeTextParent(mainBase)
    btnMain = mainBase  -- сам фрейм кликаем? фрейм не кликабелен как Button -> сделаю TextButton вместо Frame ниже

    -- надёжнее для тача: именно TextButton
    mainBase:Destroy()
    local tb = Instance.new("TextButton")
    tb.Name = "GemGive"
    tb.Size = UDim2.new(0, 232, 0, 68)
    tb.Position = UDim2.new(0.5, 0, 1, -76)
    tb.AnchorPoint = Vector2.new(0.5, 1)
    setPropertySafe(tb, "BackgroundTransparency", 0.35)
    setPropertySafe(tb, "TextColor3", Color3.fromRGB(255,240,120))
    tb.TextStrokeColor3 = Color3.fromRGB(0,0,0)
    tb.TextStrokeTransparency = 0.1
    tb.Font = Enum.Font.GothamBold
    tb.TextSize = 20
    tb.Text = "💎 +1 000 000 алмазов"
    setPropertySafe(tb, "Active", true)
    setPropertySafe(tb, "ZIndex", 1010)
    setPropertySafe(tb, "TextWrapped", true)
    tb.Parent = guiObj
    btnMain = tb

    local sub = Instance.new("TextLabel")
    sub.Name = "Sub"
    sub.BackgroundTransparency = 1
    sub.Size = UDim2.new(1, 0, 0, 26)
    sub.Position = UDim2.new(0, 0, 1, -28)
    sub.AnchorPoint = Vector2.new(0.5, 1)
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 14
    sub.TextColor3 = Color3.fromRGB(255,255,255)
    sub.TextStrokeColor3 = Color3.fromRGB(0,0,0)
    sub.TextStrokeTransparency = 0.3
    sub.RichText = true
    setPropertySafe(sub, "RichText", true)
    setPropertySafe(sub, "ZIndex", 1011)
    sub.Text = "сейчас алмазов: ?"
    sub.Parent = guiObj
    statusObj = sub  -- показываем текущее кол-во + статус калибровки здесь

    -- AUTO (спам по миллиону) + ВЫКЛ - вертикальный столбик правый верх
    local auto = Instance.new("TextButton")
    auto.Name = "AutoToggle"
    auto.Size = UDim2.new(0, 78, 0, 44)
    auto.Position = UDim2.new(1, -94, 0, 78)
    auto.AnchorPoint = Vector2.new(1, 0)
    setPropertySafe(auto, "BackgroundTransparency", 0.4)
    setPropertySafe(auto, "TextColor3", Color3.fromRGB(120,255,160))
    auto.TextStrokeColor3 = Color3.fromRGB(0,0,0)
    auto.TextStrokeTransparency = 0.15
    auto.Font = Enum.Font.GothamBold
    auto.TextSize = 16
    auto.Text = "AUTO\nOFF"
    setPropertySafe(auto, "Active", true)
    setPropertySafe(auto, "ZIndex", 1005)
    auto.Parent = guiObj
    btnAuto = auto

    local kill = Instance.new("TextButton")
    kill.Name = "KillX"
    kill.Size = UDim2.new(0, 44, 0, 44)
    kill.Position = UDim2.new(1, -12, 0, 12)
    kill.AnchorPoint = Vector2.new(1, 0)
    setPropertySafe(kill, "BackgroundTransparency", 0.4)
    setPropertySafe(kill, "TextColor3", Color3.fromRGB(255,90,90))
    kill.TextStrokeColor3 = Color3.fromRGB(0,0,0)
    kill.TextStrokeTransparency = 0.15
    kill.Font = Enum.Font.GothamBold
    kill.TextSize = 22
    kill.Text = "✕"
    setPropertySafe(kill, "Active", true)
    setPropertySafe(kill, "ZIndex", 1006)
    kill.Parent = guiObj
    btnKill = kill
end

-- ---- статус-строка под главной кнопкой --------------------------------------------
local lastStatusMsg = "калибровка не начиналась (жми на большую кнопку)"

local function setLabelStatus(msg)
    if type(msg) == "string" and msg ~= "" then
        lastStatusMsg = string.sub(msg, 1, 90)  -- чтобы не лезло за край экрана
    end
end

-- ---- главный фоновый цикл: обновляет цифру алмазов + крутит AUTO-спам -------------
-- один единственного coroutine-цикл на весь скрипт - меньше багов и лагов на мобилке
local autoOn   = false
local spamAcc  = 0

local function engineLoop()
    while not _G.PS99_GEMBTN_DEAD do
        local t0 = os.clock()
        taskWait(0.25)
        local dt = os.clock() - t0

        -- обновляем индикатор текущего количества алмазов + статус-подсказку
        if statusObj and btnMain then
            local cur = readGems()
            local line
            if cur ~= nil then
                line = "💎 сейчас: " .. fmtNum(cur)
            else
                line = "💎 счётчик алмазов не читается (но начисление может идти)"
            end
            pcall(function() btnMain.Text = string.format("💎 +%s алмазов", fmtNum(math.floor(SETTINGS.GAIN))) end)
            pcall(function()
                statusObj.Text = lastStatusMsg .. "\n" .. line .. (autoOn and "\nAUTO: ВКЛ" or "")
            end)
        end

        -- AUTO: спам рабочий сигнатурой по миллиону, пока не выключили и пока есть найденный способ
        if autoOn and foundCand and foundArgs and not busyCalibrate then
            spamAcc = spamAcc + dt
            while not _G.PS99_GEMBTN_DEAD and spamAcc >= SETTINGS.SpamDelay do
                spamAcc = spamAcc - SETTINGS.SpamDelay
                if not autoOn then break end
                quickGive()
                taskWait(0.05)  -- короткая пауза, чтобы InvokeServer не зациклился без пауз
            end
        end

        -- если AUTO включён до того как нашли рабочую комбинацию - запускает калибровку сам
        if autoOn and not foundCand and not allTested and not busyCalibrate then
            setLabelStatus("калибрую под AUTO...")
            calibrate()
        end
    end

    destroyGui()
end

-- ---- обработчики кнопок -----------------------------------------------------------
local function bindButtons()
    if btnMain then
        btnMain.MouseButton1Down:Connect(function()
            if _G.PS99_GEMBTN_DEAD then return end
            if busyCalibrate then
                setLabelStatus("идёт калибровка - подожди")
                return
            end
            if foundCand and foundArgs then
                quickGive()   -- известная комбинация - быстрый одиночный разовый прирост
                return
            end
            if allTested then
                setLabelStatus("уже пробовал ВСЕ варианты и функции -> алмазы не добавляются (сервер-only)")
                return
            end
            -- первый клик без найденной рабочей сигнатуры -> запускаем калибровку прямо здесь
            calibrate()
        end)
    end

    if btnAuto then
        btnAuto.MouseButton1Click:Connect(function()
            if _G.PS99_GEMBTN_DEAD then return end
            autoOn = not autoOn
            pcall(function() btnAuto.Text = "AUTO\n" .. (autoOn and "ON" or "OFF") end)
        end)
    end

    if btnKill then
        btnKill.MouseButton1Click:Connect(destroyGui)  -- ✕ = закрыть и остановить чит
    end
end

-- ---- запуск -----------------------------------------------------------------------
initGui()
if guiObj then
    bindButtons()

    -- запускаем единственный фоновый цикл через executor-safe ways
    if task and task.spawn then
        task.spawn(engineLoop)
    elseif task and task.start then
        task.start(engineLoop)
    else
        coroutine.wrap(engineLoop)()
    end

    print("[PS99 GemBtn] GUI loaded: жми на БОЛЬШУЮ КНОПКУ внизу - первый клик = калибровка (~5-10 сек), потом = +1M алмазов. AUTO = спам. ✕ = закрыть.")
else
    print("[PS99 GemBtn] НЕ УДАЛОСЬ создать GUI - PlayerGui не найден. Attach точно внутри сервера PS99?")
end

-- остановка: выполни отдельной строкой loadstring/Execute:  _G.PS99_GEMBTN_DEAD = true