--[[==================================================================================
                        BISECT MOBILE  (zero-tap)
   1) инжекти HYPERION
   2) инжекти этот скрипт
   3) просто жди — тест пойдёт сам, результат на экране
   4) кикнуло? заходи снова, инжекти только этот скрипт -> он сам покажет виновника
===================================================================================]]

local Players = game:GetService("Players")
local LP      = Players.LocalPlayer
local PG      = LP:WaitForChild("PlayerGui")

local PATH, FILE = "HYPERION", "HYPERION/bisect.txt"
local HAS_IO = (type(writefile) == "function" and type(readfile) == "function")

--==================== ФАЙЛ (переживает кик) ======================================
local function append(line)
    print("[BIS] " .. line)
    if not HAS_IO then return end
    pcall(function()
        if not isfolder(PATH) then makefolder(PATH) end
        local old = (isfile(FILE) and readfile(FILE)) or ""
        if #old > 8000 then old = "" end
        writefile(FILE, old .. line .. "\n")
    end)
end

local function readAll()
    if not HAS_IO then return nil end
    local ok, t = pcall(function() return readfile(FILE) end)
    return ok and t or nil
end

--==================== UI (большая плашка, чтобы читалось с телефона) =============
local old = PG:FindFirstChild("BisectUI")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui", PG)
gui.Name = "BisectUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 200

local box = Instance.new("Frame", gui)
box.Size = UDim2.fromOffset(300, 260)
box.Position = UDim2.new(0, 12, 0.18, 0)
box.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
box.BorderSizePixel = 0
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", box)
stroke.Color = Color3.fromRGB(60, 60, 72)
stroke.Thickness = 1

local title = Instance.new("TextLabel", box)
title.Size = UDim2.new(1, -16, 0, 22)
title.Position = UDim2.new(0, 8, 0, 6)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextColor3 = Color3.fromRGB(160, 110, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "BISECT"

local body = Instance.new("TextLabel", box)
body.Size = UDim2.new(1, -16, 1, -74)
body.Position = UDim2.new(0, 8, 0, 30)
body.BackgroundTransparency = 1
body.Font = Enum.Font.Code
body.TextSize = 12
body.TextColor3 = Color3.fromRGB(225, 225, 235)
body.TextXAlignment = Enum.TextXAlignment.Left
body.TextYAlignment = Enum.TextYAlignment.Top
body.TextWrapped = true
body.Text = ""

local status = Instance.new("TextLabel", box)
status.Size = UDim2.new(1, -16, 0, 20)
status.Position = UDim2.new(0, 8, 1, -48)
status.BackgroundTransparency = 1
status.Font = Enum.Font.GothamMedium
status.TextSize = 12
status.TextColor3 = Color3.fromRGB(140, 220, 140)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = ""

local function mkBtn(text, x, fn)
    local b = Instance.new("TextButton", box)
    b.Size = UDim2.fromOffset(138, 30)
    b.Position = UDim2.new(0, x, 1, -26)
    b.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.TextColor3 = Color3.new(1, 1, 1)
    b.AutoButtonColor = false
    b.Text = text
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    b.MouseButton1Click:Connect(fn)
    return b
end

local function say(s) body.Text = (body.Text ~= "" and body.Text .. "\n" or "") .. s end
local function clearBody() body.Text = "" end
local function setStatus(s) status.Text = s end

--==================== Читаем прошлый результат (без тапов) ======================
local function showPrevious()
    local txt = readAll()
    if not txt then
        say("Лога нет. Запускаю тест...")
        return false
    end
    local lines = {}
    for l in string.gmatch(txt, "[^\r\n]+") do lines[#lines + 1] = l end

    say("= ПРОШЛЫЙ ЗАПУСК =")
    local from = math.max(1, #lines - 6)
    for i = from, #lines do say(lines[i]) end

    -- ищем последнюю строку вида #N NAME
    local culprit
    for i = #lines, 1, -1 do
        local n = string.match(lines[i], "#(%d+)%s+(%S+)")
        if n then culprit = ("#%s %s"):format(lines[i]:match("#(%d+)"), lines[i]:match("#%d+%s+(%S+)")) end
        if culprit then break end
    end
    if string.find(txt, "ВСЁ ЧИСТО") then
        say("")
        say("ВЫВОД: все группы чисты.")
        say("Кик не от модулей чита.")
    elseif culprit then
        say("")
        say("ПОДОЗРЕВАЕМЫЙ: " .. culprit)
        say("(это то, что было включено перед киком)")
    end
    return true
end

--==================== ПЛАН ТЕСТА ================================================
local H = getgenv().HYPERION
local plan = {}

if H then
    plan = {
        {"ESP",      function() H.Set("esp_on", true) end,      function() H.Set("esp_on", false) end},
        {"AIM",      function() H.Set("aim_on", true) end,      function() H.Set("aim_on", false) end},
        {"TRIGGER",  function() H.Set("aim_trig", true) end,    function() H.Set("aim_trig", false) end},
        {"SPEED",    function() H.Set("mv_speed", 2) end,       function() H.Set("mv_speed", 1) end},
        {"JUMPPOW",  function() H.Set("mv_jump", 70) end,       function() H.Set("mv_jump", 0) end},
        {"HITBOX",   function() H.Set("cb_hit", true) end,      function() H.Set("cb_hit", false) end},
        {"AIRCTRL",  function() H.Set("mv_air", true) end,      function() H.Set("mv_air", false) end},
        {"INJUMP",   function() H.Set("mv_infjump", true) end,  function() H.Set("mv_infjump", false) end},
        {"NOCOL",    function() H.Set("mv_noclip", true) end,   function() H.Set("mv_noclip", false) end},
        {"FLY",      function() H.Set("mv_fly", true) end,      function() H.Set("mv_fly", false) end},
        {"ANTIVOID", function() H.Set("mv_antivoid", true) end, function() H.Set("mv_antivoid", false) end},
        {"BRIGHT",   function() H.Set("w_fullbright", true) end, function() H.Set("w_fullbright", false) end},
        {"AUTOATK",  function() H.Set("cb_atk", true) end,      function() H.Set("cb_atk", false) end},
        {"AB_CHAT",  function() H.Set("ab_on", true); H.Set("ab_idle", false) end, function() H.Set("ab_chat", false) end},
        {"AB_IDLE",  function() H.Set("ab_on", true); H.Set("ab_chat", false) end, function() H.Set("ab_idle", false) end},
    }
else
    title.Text = "BISECT — HYPERION НЕ НАЙДЕН"
    title.TextColor3 = Color3.fromRGB(255, 110, 110)
    say("Глобальной переменной HYPERION нет.")
    say("Сначала инжекти файл чита, потом этот.")
    say("(результат прошлого запуска всё равно виден выше)")
end

local WAIT = 12
local running = false

local function runTest()
    if running or #plan == 0 then return end
    running = true
    clearBody()
    setStatus("")
    append("=== ТЕСТ НАЧАЛСЯ ===")

    task.spawn(function()
        for i, g in ipairs(plan) do
            pcall(g[2])
            append(("#%d %s"):format(i, g[1]))
            for t = WAIT, 1, -1 do
                setStatus(("#%d  %s   —   кик через %dс?"):format(i, g[1], t))
                task.wait(1)
            end
            pcall(g[3])
        end
        append("=== ВСЁ ЧИСТО ===")
        setStatus("ВСЁ ЧИСТО — кик не от модулей")
        running = false
    end)
end

mkBtn("СТАРТ ЗАНОВО", 8,   function() append("--- рестарт ---"); runTest() end)
mkBtn("ОЧИСТИТЬ ЛОГ", 152, function()
    pcall(function() if HAS_IO then writefile(FILE, "") end end)
    clearBody(); setStatus("лог очищен")
end)

--==================== СТАРТ ======================================================
showPrevious()
setStatus(H and "тест начнётся через 4с" or "нужен HYPERION")

if H then
    task.delay(4, runTest)
end

--==================== БОНУС: спрятать плашку кика ================================
-- освобождает экран на те самые 2-5 секунд
pcall(function()
    local prompt = CG:FindFirstChild("RobloxPromptGui")
        or game:GetService("CoreGui"):FindFirstChild("RobloxPromptGui")
    if prompt and prompt:FindFirstChild("promptOverlay") then
        prompt.promptOverlay.Enabled = false
    end
end)
