--[[================================================================================
                    H Y P E R I O N   //   DIAGNOSTIC BUILD  v2.3
   Всё выключено по умолчанию. Задача: найти модуль, который вызывает кик.
   Tab "Bisect": включай группы по одной, либо запустив "Автотест" —
   он по 20 сек включает следующую группу и ПИШЕТ ЛОГ В ФАЙЛ.
   После кика: заходи снова -> Bisect -> "Прочитать лог".
================================================================================]]

if type(getgenv) ~= "function" then return error("[HYPERION] нужен executor") end
if getgenv().HYPERION and type(getgenv().HYPERION.Unload) == "function" then pcall(getgenv().HYPERION.Unload) end

--================================================================== SERVICES ======
local Players  = game:GetService("Players")
local RS       = game:GetService("RunService")
local UIS      = game:GetService("UserInputService")
local TS       = game:GetService("TweenService")
local HttpS    = game:GetService("HttpService")
local VIM      = game:GetService("VirtualInputManager")
local Lighting = game:GetService("Lighting")
local WS       = workspace

local LP        = Players.LocalPlayer
local Cam       = WS.CurrentCamera
local PlayerGui = LP:WaitForChild("PlayerGui")

local H = { Version = "2.3-diag", Ready = false, Loops = {}, Conns = {}, Errs = {}, Modules = {} }
getgenv().HYPERION = H

H.Cap = {
    Drawing = (function() local o,v = pcall(function() return Drawing and Drawing.new end) return o and v ~= nil end)(),
    FileIO  = (function() local o = pcall(function()
                  return type(writefile)=="function" and type(readfile)=="function" and type(isfile)=="function"
              end) return o end)(),
    Debug   = (function() local o = pcall(function() return type(debug.getconstants)=="function" end) return o end)(),
}
local okEx, ex = pcall(function() return identifyexecutor and identifyexecutor() or "unknown" end)
H.Executor = okEx and tostring(ex) or "unknown"

--================================================================== MATH ===========
local M = {}
function M.clamp(x,a,b) return x < a and a or (x > b and b or x) end
function M.lerp(a,b,t) return a + (b-a)*t end
function M.round(x,n) local p = 10^(n or 0) return math.floor(x*p + 0.5)/p end
function M.rand(a,b) return a + math.random()*(b-a) end
function M.noise(t,f) return (math.noise(t*(f or 1))*2 - 1) end
function M.norm(x,sd)
    local u = math.max(math.random(), 1e-9)
    return x + sd*math.sqrt(-2*math.log(u))*math.cos(2*math.pi*math.random())
end
function M.hdelay(base,spread) return math.abs(M.norm(base or 60, spread or 25))/1000 end

--================================================================== CORE ==========
function H:conn(sig, fn)
    local c = sig:Connect(function(...)
        local ok, e = pcall(fn, ...)
        if not ok then warn("[HYPERION] conn: "..tostring(e)) end
    end)
    table.insert(H.Conns, c)
    return c
end

function H:loop(name, dt, prio, fn)
    if self.Loops[name] then return end
    local acc, errs = 0, 0
    self.Errs[name] = 0
    self.Loops[name] = true
    RS:BindToRenderStep(name, prio, function(d)
        acc += d
        if acc < dt then return end
        acc = 0
        local ok, e = pcall(fn, d)
        if not ok then
            errs += 1
            self.Errs[name] = errs
            if errs >= 30 then
                RS:UnbindFromRenderStep(name); self.Loops[name] = nil
                warn(("[HYPERION] '%s' отключён: %s"):format(name, tostring(e)))
            end
        elseif errs > 0 then errs -= 1; self.Errs[name] = errs end
    end)
end

--================================================================== STATE =========
local State, Defaults, meta = {}, {}, {}
local function D(k, v, kind, ec)
    Defaults[k] = v; State[k] = v; meta[k] = { kind = kind or type(v), ec = ec }
end

function H.Set(k, v)
    if State[k] == nil then return end
    State[k] = v
    local r = H._reg and H._reg[k]
    if r then
        if r.widget and r.widget.render then pcall(r.widget.render, v) end
        if r.cb then pcall(r.cb, v) end
    end
end
function H.Get(k) return State[k] end
function H.Bind(k, fn)
    H._reg = H._reg or {}
    H._reg[k] = H._reg[k] or {}
    H._reg[k].cb = fn
end

-- ---------------- defaults: ВСЁ ВЫКЛЮЧЕНО --------------------------------------
D("ui_accent", Color3.fromRGB(150,95,255), "color")
D("menu_key",  Enum.KeyCode.Insert, "keybind", "KeyCode")
D("show_fps",  true,  "bool")
D("debug_log", false, "bool")
D("mob_btn",   true,  "bool")
D("mob_size",  58,    "slider")
D("mob_opac",  0.85,  "slider")
-- aim
D("aim_on",false,"bool");    D("aim_fov",110,"slider")
D("aim_fovdraw",true,"bool");D("aim_fovcol",Color3.fromRGB(150,95,255),"color")
D("aim_smooth",0.18,"slider");D("aim_falloff",true,"bool")
D("aim_human",true,"bool");  D("aim_amp",1.3,"slider")
D("aim_freq",0.7,"slider");  D("aim_react",55,"slider")
D("aim_pred",false,"bool");  D("aim_lead",0.10,"slider")
D("aim_grav",true,"bool");   D("aim_vis",true,"bool")
D("aim_team",false,"bool");  D("aim_head",true,"bool")
D("aim_trig",false,"bool");  D("aim_trig_delay",75,"slider")
D("aim_trig_fov",28,"slider")
-- esp
D("esp_on",false,"bool");    D("esp_players",true,"bool")
D("esp_npcs",false,"bool");  D("esp_filter","","text")
D("esp_box",true,"bool");    D("esp_corner",false,"bool")
D("esp_thick",1,"slider");   D("esp_name",true,"bool")
D("esp_dist",true,"bool");   D("esp_hp",true,"bool")
D("esp_hpbg",true,"bool");   D("esp_tracer",false,"bool")
D("esp_tr_org","Bottom","dropdown")
D("esp_offs",true,"bool");   D("esp_team",true,"bool")
D("esp_rain",false,"bool");  D("esp_maxdist",1500,"slider")
-- move
D("mv_speed",1,"slider");    D("mv_mode","Blend","dropdown")
D("mv_accel",16,"slider");   D("mv_air",false,"bool")
D("mv_jump",0,"slider");     D("mv_infjump",false,"bool")
D("mv_fly",false,"bool");    D("mv_flyspd",60,"slider")
D("mv_owner",false,"bool");  D("mv_noclip",false,"bool")
D("mv_antivoid",false,"bool");D("void_y",-80,"slider")
D("mv_tpstep",24,"slider")
D("key_fly",Enum.KeyCode.F,"keybind","KeyCode")
D("key_noclip",Enum.KeyCode.X,"keybind","KeyCode")
D("key_aim",Enum.KeyCode.K,"keybind","KeyCode")
-- combat
D("cb_hit",false,"bool");    D("cb_hitsize",3.5,"slider")
D("cb_atk",false,"bool");    D("cb_range",18,"slider")
D("cb_delay",130,"slider")
-- world
D("w_fullbright",false,"bool"); D("w_fog",false,"bool")
-- antiban
D("ab_on",false,"bool");     D("ab_chat",true,"bool")
D("ab_idle",true,"bool");    D("ab_chatgap",120,"slider")
D("ab_movgap",60,"slider");  D("ab_thresh",100,"slider")
-- bisect
D("bs_every",20,"slider")

--================================================================== THEME =========
local TH = {
    bg  = Color3.fromRGB(16,16,20),  bg2 = Color3.fromRGB(22,22,27),
    bg3 = Color3.fromRGB(30,30,37),  ln  = Color3.fromRGB(44,44,54),
    tx  = Color3.fromRGB(236,236,241), sub = Color3.fromRGB(150,150,164),
}
local ROW = 32
H.Mobile = (UIS.TouchEnabled and Cam.ViewportSize.X < 900) or (Cam.ViewportSize.X < 720)
if H.Mobile then ROW = 38 end
local function acc() return State.ui_accent end

--================================================================== HELPERS =======
local function cor(p,r) local c = Instance.new("UICorner",p) c.CornerRadius = UDim.new(0,r or 6) return c end
local function stk(p,c,t) local s = Instance.new("UIStroke",p) s.Color = c or TH.ln; s.Thickness = t or 1 return s end
local function pd(p,t,b,l,r)
    local x = Instance.new("UIPadding",p)
    x.PaddingTop = UDim.new(0,t or 0) x.PaddingBottom = UDim.new(0,b or 0)
    x.PaddingLeft = UDim.new(0,l or 0) x.PaddingRight = UDim.new(0,r or 0)
    return x
end
local function mk(cl, pr, pa)
    local i = Instance.new(cl)
    for k,v in pairs(pr or {}) do i[k] = v end
    i.Parent = pa
    return i
end
local function rootGui(name)
    local g = Instance.new("ScreenGui")
    g.Name = name; g.ResetOnSpawn = false; g.DisplayOrder = 100
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    g.Parent = PlayerGui
    return g
end
local function log(...) if State.debug_log then print("[HYPERION]", ...) end end

--================================================================== FILE LOG ======
local BLog = { path = "HYPERION", file = "bisect.txt" }
function H.BLog(text)
    local line = ("[%s] %s\n"):format(os.date("%H:%M:%S"), text)
    print("[BISect] " .. text)
    if not H.Cap.FileIO then return end
    pcall(function()
        if not isfolder(BLog.path) then makefolder(BLog.path) end
        local full = joinpath(BLog.path, BLog.file)
        local old = ""
        if isfile and isfile(full) then old = readfile(full) end
        if #old > 20000 then old = "" end          -- не раздуваем
        writefile(full, old .. line)
    end)
end
function H.BLogRead()
    if not H.Cap.FileIO then return nil, "fileio недоступен" end
    local full = joinpath(BLog.path, BLog.file)
    if not (isfile and isfile(full)) then return nil, "лога нет" end
    return readfile(full)
end

--================================================================== NOTIFY ========
local Notify = {}; H.Notify = Notify
local nGui, nList
function Notify.Init()
    nGui = rootGui("Notifications"); nGui.DisplayOrder = 90
    nList = mk("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1,0),
        Position = UDim2.new(1,-12,0,12), Size = UDim2.new(0, H.Mobile and 210 or 250, 1,-24) }, nGui)
    mk("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Top,
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0,6) }, nList)
end
function Notify.Send(t, x, dur)
    if not nGui then return end
    local f = mk("Frame", { Size = UDim2.new(1,0,0,48), BackgroundColor3 = Color3.fromRGB(18,18,22),
        BorderSizePixel = 0 }, nList)
    cor(f,6)
    local bar = mk("Frame", { Size = UDim2.new(0,3,1,0), BackgroundColor3 = acc(), BorderSizePixel = 0 }, f)
    local a = mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0,11,0,4),
        Size = UDim2.new(1,-20,0,16), Font = Enum.Font.GothamBold, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = TH.tx, Text = t }, f)
    local b = mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0,11,0,21),
        Size = UDim2.new(1,-20,0,24), Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = TH.sub, Text = x or "" }, f)
    f.BackgroundTransparency = 1; bar.BackgroundTransparency = 1; a.TextTransparency = 1; b.TextTransparency = 1
    TS:Create(f,  TweenInfo.new(.15), {BackgroundTransparency=0}):Play()
    TS:Create(bar, TweenInfo.new(.15), {BackgroundTransparency=0}):Play()
    TS:Create(a,  TweenInfo.new(.15), {TextTransparency=0}):Play()
    TS:Create(b,  TweenInfo.new(.15), {TextTransparency=0}):Play()
    task.delay(dur or 3, function()
        if not f.Parent then return end
        pcall(function()
            TS:Create(f,  TweenInfo.new(.2), {BackgroundTransparency=1}):Play()
            TS:Create(bar, TweenInfo.new(.2), {BackgroundTransparency=1}):Play()
            TS:Create(a,  TweenInfo.new(.2), {TextTransparency=1}):Play()
            TS:Create(b,  TweenInfo.new(.2), {TextTransparency=1}):Play()
        end)
        task.wait(.22); f:Destroy()
    end)
end

--================================================================== RENDER ========
local RGui
H.Render = {}
local RLayer = H.Render

local function guiText()
    local f = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(320,14),
        Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.new(1,1,1),
        AnchorPoint = Vector2.new(0.5,0.5), BorderSizePixel = 0 }, RGui)
    stk(f, Color3.new(0,0,0), 2.4)
    return { set = function(_,p)
        if p.Position then f.Position = UDim2.fromOffset(p.Position.X, p.Position.Y) end
        if p.Size then f.TextSize = p.Size end
        if p.Color then f.TextColor3 = p.Color end
        if p.Text then f.Text = tostring(p.Text) end
        if p.Center then f.TextXAlignment = Enum.TextXAlignment.Center end
        if p.Transparency then f.TextTransparency = p.Transparency end
        if p.Visible ~= nil then f.Visible = p.Visible end
    end }
end

local function guiShape()
    local f = mk("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1,1,1) }, RGui)
    local s = stk(f, Color3.new(1,1,1), 1)
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    local cn = cor(f, 6)
    local filled = true
    return { set = function(_,p)
        if p.Position then f.Position = UDim2.fromOffset(p.Position.X, p.Position.Y) end
        if p.Size then f.Size = UDim2.fromOffset(math.max(p.Size.X,1), math.max(p.Size.Y,1)) end
        if p.Radius then f.Size = UDim2.fromOffset(p.Radius*2, p.Radius*2); cn.CornerRadius = UDim.new(1,0) end
        if p.Color then f.BackgroundColor3 = p.Color; s.Color = p.Color end
        if p.Thickness then s.Thickness = p.Thickness end
        if p.Filled ~= nil then
            filled = p.Filled
            f.BackgroundTransparency = p.Filled and (p.Transparency or 0) or 1
        end
        if p.Transparency ~= nil and not filled then s.Transparency = p.Transparency end
        if p.From and p.To then
            local d = p.To - p.From
            f.Position = UDim2.fromOffset(p.From.X, p.From.Y)
            f.Size = UDim2.fromOffset(math.max(d.Magnitude,1), p.Thickness or 1)
            f.Rotation = math.deg(math.atan2(d.Y, d.X))
        end
        if p.Visible ~= nil then f.Visible = p.Visible end
    end }
end

function RLayer.new(kind)
    if H.Cap.Drawing then
        local o, d = pcall(function() return Drawing.new(kind) end)
        if o and d then
            return { set = function(_,p)
                for k,v in pairs(p) do pcall(function() if d[k] ~= nil then d[k] = v end end) end
            end }
        end
    end
    if kind == "Text" then return guiText() end
    return guiShape()
end

local Alloc = { free = {}, live = {} }
H.Alloc = Alloc
function Alloc.Get(kind)
    local pool = Alloc.free[kind]
    if not pool then pool = {}; Alloc.free[kind] = pool end
    local o = table.remove(pool)
    if not o then o = RLayer.new(kind) end
    Alloc.live[kind] = Alloc.live[kind] or {}
    local L = Alloc.live[kind]; L[#L+1] = o
    return o
end
function Alloc.Flush()
    for kind, list in pairs(Alloc.live) do
        local pool = Alloc.free[kind] or {}
        Alloc.free[kind] = pool
        for i = #list, 1, -1 do
            local o = table.remove(list, i)
            pcall(function() o:set({ Visible = false }) end)
            pool[#pool+1] = o
        end
    end
    Alloc.live = {}
end

--================================================================== WIDGETS =======
local WReg = {}; H._reg = WReg
local conns = {}

local function rowBase(par, label, order)
    local r = mk("Frame", { BackgroundColor3 = TH.bg3, Size = UDim2.new(1,0,0,ROW),
        BorderSizePixel = 0, LayoutOrder = order or 0 }, par)
    cor(r,5)
    mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0,10,0,0),
        Size = UDim2.new(1,-112,1,0), Font = Enum.Font.GothamMedium, TextSize = H.Mobile and 14 or 13,
        TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = TH.tx, Text = label }, r)
    return r
end

local function wToggle(par, key, label, order)
    local r = rowBase(par, label, order)
    local box = mk("Frame", { AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-10,0.5,0),
        Size = UDim2.fromOffset(36,19), BackgroundColor3 = TH.bg, BorderSizePixel = 0 }, r)
    cor(box,9)
    local dot = mk("Frame", { AnchorPoint = Vector2.new(0,0.5), Position = UDim2.new(0,2,0.5,0),
        Size = UDim2.fromOffset(15,15), BackgroundColor3 = Color3.fromRGB(95,95,106), BorderSizePixel = 0 }, r)
    cor(dot,7)
    local function render(v)
        TS:Create(box, TweenInfo.new(.13), { BackgroundColor3 = v and acc() or TH.bg }):Play()
        TS:Create(dot, TweenInfo.new(.13), {
            Position = UDim2.new(0, v and 19 or 2, 0.5, 0),
            BackgroundColor3 = v and Color3.new(1,1,1) or Color3.fromRGB(95,95,106),
        }):Play()
    end
    render(State[key])
    H:conn(r.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            H.Set(key, not State[key])
        end
    end)
    return { render = render }
end

local function wSlider(par, key, label, mn, mx, dec, order)
    dec = dec or 0
    local r = rowBase(par, label, order)
    local val = mk("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1,0.5),
        Position = UDim2.new(1,-12,0.5,0), Size = UDim2.fromOffset(58,20), Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = acc(), TextXAlignment = Enum.TextXAlignment.Right,
        Text = tostring(State[key]) }, r)
    local tr = mk("Frame", { AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-78,0.5,0),
        Size = UDim2.fromOffset(68,4), BackgroundColor3 = TH.bg, BorderSizePixel = 0 }, r)
    cor(tr,2)
    local fl = mk("Frame", { Size = UDim2.fromScale(0,1), BackgroundColor3 = acc(), BorderSizePixel = 0 }, tr)
    cor(fl,2)
    local function render(v)
        val.Text = (key == "mv_jump" and v == 0) and "game" or tostring(v)
        fl.Size = UDim2.fromScale(M.clamp((v-mn)/math.max(mx-mn,0.001),0,1), 1)
    end
    local drag = false
    local function apply(i)
        local rel = M.clamp((i.Position.X - tr.AbsolutePosition.X)/math.max(tr.AbsoluteSize.X,1), 0, 1)
        H.Set(key, M.round(mn + (mx-mn)*rel, dec))
    end
    H:conn(tr.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true; apply(i)
        end
    end)
    H:conn(UIS.InputChanged, function(i)
        if not drag then return end
        if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then apply(i) end
    end)
    H:conn(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end)
    render(State[key])
    return { render = render }
end

local function wDrop(par, key, label, opts, order)
    local r = rowBase(par, label, order)
    local idx = 1
    for i,o in ipairs(opts) do if o == State[key] then idx = i end end
    local btn = mk("TextButton", { AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-10,0.5,0),
        Size = UDim2.fromOffset(108,ROW-10), BackgroundColor3 = TH.bg, BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = TH.sub, AutoButtonColor = false,
        Text = tostring(State[key]).." ▾" }, r)
    cor(btn,4)
    local pop = mk("Frame", { Visible = false, AnchorPoint = Vector2.new(1,0), Position = UDim2.new(1,-10,1,4),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0, ZIndex = 5 }, r)
    cor(pop,5); pd(pop,3,3,3,3)
    mk("UIListLayout", { Padding = UDim.new(0,2), SortOrder = Enum.SortOrder.LayoutOrder }, pop)
    pop.Size = UDim2.fromOffset(108, #opts*(ROW-12) + 8)
    for i,o in ipairs(opts) do
        local b = mk("TextButton", { Size = UDim2.new(1,0,0,ROW-12), BackgroundColor3 = TH.bg3,
            BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TH.tx,
            AutoButtonColor = false, Text = o, LayoutOrder = i }, pop)
        cor(b,3)
        H:conn(b.InputBegan, function() pop.Visible = false; H.Set(key, o) end)
    end
    H:conn(btn.InputBegan, function() pop.Visible = not pop.Visible end)
    return { render = function(v) btn.Text = tostring(v).." ▾" end }
end

local capturing = nil
H:conn(UIS.InputBegan, function(i, gp)
    if not capturing or gp then return end
    local v = i.KeyCode ~= Enum.KeyCode.Unknown and i.KeyCode or i.UserInputType
    if v == Enum.KeyCode.Unknown then return end
    local k = capturing; capturing = nil
    H.Set(k, v)
end)

local function wKey(par, key, label, order)
    local r = rowBase(par, label, order)
    local btn = mk("TextButton", { AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-10,0.5,0),
        Size = UDim2.fromOffset(104,ROW-10), BackgroundColor3 = TH.bg, BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = TH.sub, AutoButtonColor = false,
        Text = State[key].Name or "?" }, r)
    cor(btn,4)
    H:conn(btn.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        capturing = key; btn.Text = "..."; btn.TextColor3 = acc()
    end)
    return { render = function(v) btn.Text = v.Name or "?"; btn.TextColor3 = TH.sub end }
end

local function wInput(par, key, label, order)
    local r = rowBase(par, label, order)
    local tb = mk("TextBox", { AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-10,0.5,0),
        Size = UDim2.fromOffset(120,ROW-10), BackgroundColor3 = TH.bg, BorderSizePixel = 0,
        Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TH.tx, Text = tostring(State[key]),
        PlaceholderText = "...", ClearTextOnFocus = false }, r)
    cor(tb,4)
    H:conn(tb:GetPropertyChangedSignal("Text"), function() H.Set(key, tb.Text) end)
    return { render = function(v) tb.Text = tostring(v) end }
end

local function wColor(par, key, label, order)
    local r = rowBase(par, label, order)
    local sw = mk("TextButton", { AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-10,0.5,0),
        Size = UDim2.fromOffset(56,ROW-12), BackgroundColor3 = State[key], BorderSizePixel = 0,
        Text = "", AutoButtonColor = false }, r)
    cor(sw,4)
    local pop = mk("Frame", { Visible = false, AnchorPoint = Vector2.new(1,0), Position = UDim2.new(1,-10,1,4),
        Size = UDim2.fromOffset(150,152), BackgroundColor3 = TH.bg2, BorderSizePixel = 0, ZIndex = 6 }, r)
    cor(pop,6); pd(pop,6,6,6,6)
    local sv = mk("ImageLabel", { Size = UDim2.new(1,-26,0,108), BackgroundColor3 = State[key],
        BorderSizePixel = 0, Image = "rbxassetid://4155801252", ZIndex = 6 }, pop)
    cor(sv,4)
    local hue = mk("Frame", { Position = UDim2.new(0,0,0,114), Size = UDim2.new(1,-26,0,12),
        BackgroundColor3 = Color3.new(1,1,1), BorderSizePixel = 0, ZIndex = 6 }, pop)
    cor(hue,3)
    mk("UIGradient", { Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(255,0,0)),
        ColorSequenceKeypoint.new(1/6, Color3.fromRGB(255,255,0)),
        ColorSequenceKeypoint.new(2/6, Color3.fromRGB(0,255,0)),
        ColorSequenceKeypoint.new(3/6, Color3.fromRGB(0,255,255)),
        ColorSequenceKeypoint.new(4/6, Color3.fromRGB(0,0,255)),
        ColorSequenceKeypoint.new(5/6, Color3.fromRGB(255,0,255)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(255,0,0)),
    }) }, hue)
    local hex = mk("TextLabel", { Position = UDim2.new(0,0,0,130), Size = UDim2.new(1,-26,0,14),
        BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 11, TextColor3 = TH.sub, ZIndex = 7 }, pop)
    local hh,ss,vv = State[key]:ToHSV()
    local function commit()
        local c = Color3.fromHSV(hh,ss,vv)
        State[key] = c; sw.BackgroundColor3 = c; sv.BackgroundColor3 = Color3.fromHSV(hh,1,1)
        hex.Text = ("#%02X%02X%02X"):format(math.floor(c.R*255+.5), math.floor(c.G*255+.5), math.floor(c.B*255+.5))
        local rg = WReg[key]
        if rg then
            if rg.widget and rg.widget.render then pcall(rg.widget.render, c) end
            if rg.cb then pcall(rg.cb, c) end
        end
    end
    commit()
    local mode = nil
    local function pSV(i)
        local r0 = sv.AbsolutePosition
        ss = M.clamp((i.Position.X - r0.X)/math.max(sv.AbsoluteSize.X,1),0,1)
        vv = 1 - M.clamp((i.Position.Y - r0.Y)/math.max(sv.AbsoluteSize.Y,1),0,1)
        commit()
    end
    local function pH(i)
        hh = M.clamp((i.Position.X - hue.AbsolutePosition.X)/math.max(hue.AbsoluteSize.X,1),0,1)
        commit()
    end
    H:conn(sv.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then mode="sv"; pSV(i) end end)
    H:conn(hue.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then mode="hue"; pH(i) end end)
    H:conn(UIS.InputChanged, function(i)
        if not mode then return end
        if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
            if mode=="sv" then pSV(i) else pH(i) end
        end
    end)
    H:conn(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then mode=nil end
    end)
    H:conn(sw.InputBegan, function() pop.Visible = not pop.Visible end)
    return { render = function(c) sw.BackgroundColor3 = c end }
end

local function wButton(par, label, order, fn)
    local b = mk("TextButton", { BackgroundColor3 = TH.bg3, Size = UDim2.new(1,0,0,ROW),
        BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = TH.tx,
        Text = label, AutoButtonColor = false, LayoutOrder = order or 0 }, par)
    cor(b,5)
    H:conn(b.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        b.BackgroundColor3 = acc()
        task.delay(.12, function() if b.Parent then b.BackgroundColor3 = TH.bg3 end end)
        local ok,e = pcall(fn)
        if not ok then Notify.Send("Ошибка", tostring(e)) end
    end)
    return b
end

local function wText(par, str, order)
    return mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1,0,0,16), LayoutOrder = order or 0,
        Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = TH.sub, Text = str }, par)
end

--================================================================== CONFIG IO =====
local CFG = { path = "HYPERION" }
local function enc(k, v)
    local t = typeof(v)
    if t == "Color3" then return { __c = { v.R, v.G, v.B } } end
    if t == "Enum"   then return { __e = (meta[k] and meta[k].ec) or "KeyCode", n = v.Name } end
    return v
end
local function dec(k, v)
    if type(v) == "table" then
        if v.__c then return Color3.new(v.__c[1] or 1, v.__c[2] or 1, v.__c[3] or 1) end
        if v.__e then
            local e = Enum[v.__e]
            if e and e[v.n] ~= nil then return e[v.n] end
        end
    end
    return v
end
function CFG.Save(n)
    if not H.Cap.FileIO then return false, "fileio недоступен" end
    if not isfolder(CFG.path) then makefolder(CFG.path) end
    local out = {}
    for k,v in pairs(State) do out[k] = enc(k, v) end
    local ok,e = pcall(function()
        writefile(joinpath(CFG.path,(n or "cfg")..".json"), HttpS:JSONEncode(out))
    end)
    return ok, e
end
function CFG.Load(n)
    if not H.Cap.FileIO then return false, "fileio недоступен" end
    local f = joinpath(CFG.path,(n or "cfg")..".json")
    if not (isfile and isfile(f)) then return false, "нет файла" end
    local ok, d = pcall(HttpS.JSONDecode, HttpS, readfile(f))
    if not ok then return false, "битый json" end
    for k,v in pairs(d) do if State[k] ~= nil then H.Set(k, dec(k, v)) end end
    return true
end

--================================================================== UTILS ========
local function char()
    local c = LP.Character
    if not c then return nil end
    local hum  = c:FindFirstChildOfClass("Humanoid")
    local root = c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart or c:FindFirstChildWhichIsA("BasePart")
    if hum and root then return c, hum, root end
    return nil
end

local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Exclude
rayP.IgnoreWater = true

local function grounded()
    local _,_,root = char()
    if not root then return nil end
    rayP.FilterDescendantsInstances = { LP.Character }
    return WS:Raycast(root.Position, Vector3.new(0,-5.5,0), rayP)
end

local function blocked(e)
    if not State.aim_vis then return false end
    rayP.FilterDescendantsInstances = { LP.Character, Cam }
    local o = Cam.CFrame.Position
    local res = WS:Raycast(o, e.root.Position - o, rayP)
    if not res then return false end
    return res.Instance:FindFirstAncestorOfClass("Model") ~= e.char
end

--================================================================== PRESERVE ======
local Preserve = {}; H.Preserve = Preserve
Preserve.base = {}; Preserve.ready = false; Preserve.writes = {}; Preserve.headOrig = nil

local function wr(k, v)
    Preserve.writes[k] = (Preserve.writes[k] or 0) + 1
    log("write", k, tostring(v))
end

function Preserve.CaptureHum(hum)
    if not hum then return end
    Preserve.base.JumpPower = hum.JumpPower
    Preserve.base.WalkSpeed = hum.WalkSpeed
    Preserve.ready = true
    Preserve.writes = {}
    log("capture JP", hum.JumpPower, "WS", hum.WalkSpeed)
end
function Preserve.CaptureHead(c)
    if not c then return end
    local hd = c:FindFirstChild("Head")
    if hd and hd:IsA("BasePart") then Preserve.headOrig = hd.Size end
end
function Preserve.RestoreJump()
    if not Preserve.base.JumpPower then return end
    local want = (State.mv_jump and State.mv_jump > 0) and State.mv_jump or Preserve.base.JumpPower
    local _, hum = char()
    if hum and math.abs(hum.JumpPower - want) > 0.5 then
        hum.JumpPower = want
        wr("JumpPower", want)
    end
end
function Preserve.RestoreHead()
    if not Preserve.headOrig then return end
    local want = State.cb_hit and Vector3.new(State.cb_hitsize, State.cb_hitsize, State.cb_hitsize) or Preserve.headOrig
    local c = LP.Character
    local hd = c and c:FindFirstChild("Head")
    if hd and hd:IsA("BasePart") and (hd.Size - want).Magnitude > 0.05 then
        hd.Size = want
        wr("Head.Size", want)
    end
end
function H.Reset()
    Preserve.base = {}; Preserve.headOrig = nil; Preserve.ready = false
    local c, hum = char()
    Preserve.CaptureHum(hum)
    Preserve.CaptureHead(c)
end

--================================================================== SUSPICION ====
local Susp = {}; H.Susp = Susp
Susp.data = { speed = 0, teleport = 0, fire = 0, fall = 0 }
Susp.lastPos = nil
function Susp.Tick(dt)
    local c, hum, root = char()
    if not (c and hum and root) then return end
    local base = Preserve.base.WalkSpeed or 16
    local limit = (State.mv_mode == "Blend") and (base * 1.35) or (base * math.max(State.mv_speed,1))
    local horiz = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
    if horiz > limit * 1.3 then
        Susp.data.speed = M.clamp(Susp.data.speed + dt, 0, 999)
    elseif Susp.data.speed > 0 then
        Susp.data.speed = M.clamp(Susp.data.speed - dt * 0.5, 0, 999)
    end
    if Susp.lastPos then
        if (root.Position - Susp.lastPos).Magnitude > 45 * dt + 8 then Susp.data.teleport += 1 end
    end
    Susp.lastPos = root.Position
    if root.AssemblyLinearVelocity.Y < -400 then Susp.data.fall += dt end
end
function Susp.Score()
    local d = Susp.data
    return math.floor(d.speed*6 + d.teleport*12 + (Preserve.writes["Head.Size"] or 0)*2 + d.fire*3 + d.fall*2)
end
function Susp.Clear()
    Susp.data = { speed = 0, teleport = 0, fire = 0, fall = 0 }
    Susp.lastPos = nil
end

--================================================================== ESP ===========
local ESP = {}; H.Modules.ESP = ESP
local npcCache, npcT = {}, 0

function ESP.List()
    local out, now = {}, os.clock()
    if State.esp_players or State.aim_on or State.aim_trig then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local c = p.Character
                local hum  = c and c:FindFirstChildOfClass("Humanoid")
                local root = c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
                if c and hum and root and hum.Health > 0 then
                    local d = (root.Position - Cam.CFrame.Position).Magnitude
                    if d <= State.esp_maxdist then
                        out[#out+1] = { kind="p", inst=p, char=c, hum=hum, root=root, name = p.DisplayName, dist = d }
                    end
                end
            end
        end
    end
    if State.esp_npcs then
        if now - npcT > 0.6 or not npcCache then
            npcT = now; table.clear(npcCache)
            local f = string.lower(State.esp_filter or "")
            for _, m in ipairs(WS:GetChildren()) do
                if m ~= LP.Character then
                    local hum  = m:FindFirstChildOfClass("Humanoid")
                    local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
                    if hum and root and hum.Health > 0 then
                        local nm = string.lower(m.Name)
                        if f == "" or string.find(nm, f, 1, true) then
                            npcCache[#npcCache+1] = { inst=m, char=m, hum=hum, root=root, name=m.Name }
                        end
                    end
                end
            end
        end
        for _, n in ipairs(npcCache) do
            if n.hum.Parent and n.hum.Health > 0 then
                local d = (n.root.Position - Cam.CFrame.Position).Magnitude
                if d <= State.esp_maxdist then
                    out[#out+1] = { kind="n", inst=n.inst, char=n.char, hum=n.hum, root=n.root, name=n.name, dist=d }
                end
            end
        end
    end
    return out
end

local function espColor(e)
    if State.esp_rain then return Color3.fromHSV((os.clock()*0.06 + e.dist*0.001) % 1, 0.7, 1) end
    if e.kind == "p" then
        if State.esp_team and e.inst.Team then return e.inst.Team.Color end
        return Color3.fromRGB(235,80,80)
    end
    return Color3.fromRGB(255,205,70)
end

local function corners(c)
    local center, size = c:GetBoundingBox()
    local h = size*0.5
    local p = center.Position
    return {
        p + Vector3.new(-h.X, h.Y, -h.Z), p + Vector3.new( h.X, h.Y, -h.Z),
        p + Vector3.new(-h.X,-h.Y, -h.Z), p + Vector3.new( h.X,-h.Y, -h.Z),
        p + Vector3.new(-h.X, h.Y,  h.Z), p + Vector3.new( h.X, h.Y,  h.Z),
        p + Vector3.new(-h.X,-h.Y,  h.Z), p + Vector3.new( h.X,-h.Y,  h.Z),
    }
end

function ESP.Update()
    if not State.esp_on then return end
    local vp = Cam.ViewportSize
    local org = State.esp_tr_org
    local from = (org == "Mouse")  and Vector2.new(UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y)
        or (org == "Center") and vp/2
        or (org == "Top")    and Vector2.new(vp.X/2, 0)
        or Vector2.new(vp.X/2, vp.Y)

    for _, e in ipairs(ESP.List()) do
        local c = espColor(e)
        local minX,minY,maxX,maxY = math.huge,math.huge,-math.huge,-math.huge
        local vis = false
        for _, pt in ipairs(corners(e.char)) do
            local sp, on = Cam:WorldToViewportPoint(pt)
            if on then
                vis = true
                if sp.X < minX then minX = sp.X end
                if sp.X > maxX then maxX = sp.X end
                if sp.Y < minY then minY = sp.Y end
                if sp.Y > maxY then maxY = sp.Y end
            end
        end
        if vis then
            local w,h = maxX-minX, maxY-minY
            if State.esp_box then
                if State.esp_corner then
                    for _, q in ipairs({{minX,minY,1,1},{maxX,minY,-1,1},{minX,maxY,1,-1},{maxX,maxY,-1,-1}}) do
                        Alloc.Get("Line"):set({ From = Vector2.new(q[1],q[2]), To = Vector2.new(q[1]+13*q[3],q[2]),
                            Color = c, Thickness = State.esp_thick, Visible = true })
                        Alloc.Get("Line"):set({ From = Vector2.new(q[1],q[2]), To = Vector2.new(q[1],q[2]+13*q[4]),
                            Color = c, Thickness = State.esp_thick, Visible = true })
                    end
                else
                    Alloc.Get("Square"):set({ Position = Vector2.new(minX,minY), Size = Vector2.new(w,h),
                        Color = c, Thickness = State.esp_thick, Filled = false, Visible = true })
                end
            end
            if State.esp_hp then
                local f = M.clamp(e.hum.Health / math.max(e.hum.MaxHealth,1), 0, 1)
                if State.esp_hpbg then
                    Alloc.Get("Square"):set({ Position = Vector2.new(minX-5,minY), Size = Vector2.new(3,h),
                        Color = Color3.new(0,0,0), Filled = true, Transparency = 0.45, Visible = true })
                end
                Alloc.Get("Square"):set({ Position = Vector2.new(minX-5, maxY-h*f), Size = Vector2.new(3, h*f),
                    Color = Color3.fromRGB(255, math.floor(255*(1-f)), 0), Filled = true, Visible = true })
            end
            if State.esp_name then
                Alloc.Get("Text"):set({ Text = e.name, Position = Vector2.new((minX+maxX)/2, minY-13),
                    Color = c, Size = 14, Center = true, Outline = true, Visible = true })
            end
            if State.esp_dist then
                Alloc.Get("Text"):set({ Text = M.round(e.dist,0).."m", Position = Vector2.new((minX+maxX)/2, maxY+13),
                    Color = Color3.new(1,1,1), Size = 12, Center = true, Outline = true, Visible = true })
            end
            if State.esp_tracer then
                Alloc.Get("Line"):set({ From = from, To = Vector2.new((minX+maxX)/2, maxY), Color = c, Thickness = 1, Visible = true })
            end
        elseif State.esp_offs then
            local sp = Cam:WorldToViewportPoint(e.root.Position)
            local v = Vector2.new(sp.X, sp.Y) - vp/2
            if v.Magnitude < 1 then v = Vector2.new(0,1) end
            Alloc.Get("Text"):set({ Text = "▲", Position = vp/2 + v.Unit*(math.min(vp.X,vp.Y)/2 - 24),
                Color = c, Size = 16, Center = true, Outline = true, Visible = true })
        end
    end
end

--================================================================== AIM ===========
local Aim = {}; H.Modules.Aim = Aim
Aim.t = nil; Aim.des = nil; Aim.lastSwitch = 0; Aim.react = 0; Aim.lastFire = 0

function Aim.Closest()
    local best, bs = nil, State.aim_fov
    local mouse = Vector2.new(UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y)
    for _, e in ipairs(ESP.List()) do
        if not (e.kind == "p" and State.aim_team and e.inst.Team and e.inst.Team == LP.Team) then
            if not blocked(e) then
                local sp, on = Cam:WorldToViewportPoint(e.root.Position)
                if on then
                    local s = (Vector2.new(sp.X,sp.Y) - mouse).Magnitude
                    if State.aim_head then
                        local hd = e.char:FindFirstChild("Head")
                        if hd then
                            local p2 = Cam:WorldToViewportPoint(hd.Position)
                            s = math.min(s, (Vector2.new(p2.X,p2.Y) - mouse).Magnitude - 8)
                        end
                    end
                    if s < bs then bs, best = s, e end
                end
            end
        end
    end
    return best
end

function Aim.Predict(e)
    local lead = State.aim_lead
    if State.aim_pred then
        local ping = 0.1
        pcall(function() ping = LP:GetNetworkPing() end)
        lead = M.clamp(lead + ping/2, 0, 0.4)
    end
    local p = e.root.Position
    if State.aim_pred then
        p += e.root.AssemblyLinearVelocity * lead
        if State.aim_grav then p -= Vector3.new(0, 0.5*WS.Gravity*lead*lead, 0) end
    end
    return p
end

function Aim.Update()
    if not State.aim_on then Aim.des = nil; Aim.t = nil return end
    local t = Aim.Closest()
    if t ~= Aim.t then
        Aim.t = t
        Aim.react = State.aim_human and M.hdelay(State.aim_react, 25) or 0
        Aim.lastSwitch = os.clock()
    end
    if not Aim.t then Aim.des = nil return end
    if os.clock() - Aim.lastSwitch < Aim.react then
        Aim.des = Cam.CFrame
        return
    end
    local goal = CFrame.new(Cam.CFrame.Position, Aim.Predict(Aim.t))
    local a = 1
    if State.aim_falloff then
        local sp = Cam:WorldToViewportPoint(Aim.t.root.Position)
        local d = (Vector2.new(sp.X,sp.Y) - Vector2.new(UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y)).Magnitude
        a = M.clamp(1 - d/State.aim_fov, 0.15, 1)
    end
    local k = M.clamp(1 - State.aim_smooth, 0.02, 1)
    local blended = Cam.CFrame:Lerp(goal, M.lerp(k, 1, a))
    if State.aim_human then
        local tt = os.clock()
        blended = blended * CFrame.Angles(
            math.rad(M.noise(tt + 9.1, State.aim_freq*0.8) * State.aim_amp * 0.35),
            math.rad(M.noise(tt, State.aim_freq) * State.aim_amp), 0)
    end
    Aim.des = blended
end

function Aim.Write()
    if not (State.aim_on and Aim.des) then return end
    Cam.CFrame = Aim.des
end

function Aim.DrawFOV()
    if not (State.aim_fovdraw and (State.aim_on or State.aim_trig)) then return end
    Alloc.Get("Circle"):set({ Position = Vector2.new(UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y),
        Radius = State.aim_fov, Color = State.aim_fovcol, Thickness = 1, Filled = false,
        NumSides = 90, Visible = true })
end

--================================================================== MOVE =========
local Move = {}; H.Modules.Move = Move
Move.fly = false; Move.noclipOn = false; Move.safe = nil; Move.lastJump = 0; Move.vert = 0; Move.ownerWas = nil
local flyBV, flyBG

function Move.TakeOwner()
    if not State.mv_owner then return end
    local _,_,root = char()
    if not root then return end
    pcall(function()
        if Move.ownerWas == nil then Move.ownerWas = root:GetNetworkOwner() end
        root:SetNetworkOwner(nil)
    end)
end
function Move.GiveOwner()
    if Move.ownerWas == nil then return end
    local _,_,root = char()
    if root then pcall(function() root:SetNetworkOwner(Move.ownerWas) end) end
    Move.ownerWas = nil
end
function Move.SetFly(on)
    local c, hum, root = char()
    if not c then return end
    Move.fly = on
    if on then
        Move.TakeOwner()
        hum.PlatformStand = true
        flyBV = Instance.new("BodyVelocity")
        flyBV.MaxForce = Vector3.new(1e9,1e9,1e9); flyBV.Velocity = Vector3.zero; flyBV.Parent = root
        flyBG = Instance.new("BodyGyro")
        flyBG.MaxTorque = Vector3.new(1e9,1e9,1e9); flyBG.P = 1e5; flyBG.CFrame = Cam.CFrame; flyBG.Parent = root
    else
        if flyBV then flyBV:Destroy(); flyBV = nil end
        if flyBG then flyBG:Destroy(); flyBG = nil end
        hum.PlatformStand = false
        Move.GiveOwner()
    end
end
function Move.SetNoclip(on)
    local c = LP.Character
    if not c then return end
    Move.noclipOn = on
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then
            if on then
                if p.__hc == nil then p.__hc = p.CanCollide end
                p.CanCollide = false
            elseif p.__hc ~= nil then
                p.CanCollide = p.__hc; p.__hc = nil
            end
        end
    end
    if on then Move.TakeOwner() else Move.GiveOwner() end
end
function Move.SmoothTP(pos)
    local _,_,root = char()
    if not root then return end
    local a = root.Position
    local n = M.clamp(math.ceil((pos - a).Magnitude / math.max(State.mv_tpstep,4)), 1, 120)
    task.spawn(function()
        for i = 1, n do
            if not root.Parent then return end
            root.CFrame = CFrame.new(a:Lerp(pos, i/n))
            RS.Heartbeat:Wait()
        end
    end)
end

--================================================================== WORLD =========
local World = {}; H.Modules.World = World
World.saved = nil
function World.Apply(on)
    if on then
        if not World.saved then
            World.saved = { B = Lighting.Brightness, C = Lighting.ClockTime, F = Lighting.FogEnd,
                G = Lighting.GlobalShadows, E = Lighting.EnvironmentDiffuseScale, ES = Lighting.EnvironmentSpecularScale }
        end
        Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
        Lighting.EnvironmentDiffuseScale = 0; Lighting.EnvironmentSpecularScale = 0
    elseif World.saved then
        Lighting.Brightness = World.saved.B; Lighting.ClockTime = World.saved.C
        Lighting.FogEnd = World.saved.F; Lighting.GlobalShadows = World.saved.G
        Lighting.EnvironmentDiffuseScale = World.saved.E
        Lighting.EnvironmentSpecularScale = World.saved.ES
        World.saved = nil
    end
end

--================================================================== COMBAT ========
local Combat = {}; H.Modules.Combat = Combat
Combat.lastAtk = 0; Combat.cache = nil
function Combat.Scan()
    if Combat.cache then return Combat.cache end
    Combat.cache = {}
    if not H.Cap.Debug then return Combat.cache end
    pcall(function()
        local seen = 0
        for _, d in ipairs(LP.PlayerScripts:GetDescendants()) do
            if seen > 150 then return end
            if d:IsA("ModuleScript") then
                seen += 1
                local okm, mod = pcall(require, d)
                if type(mod) == "table" then
                    for k, v in pairs(mod) do
                        if type(v) == "function" then
                            local s = string.lower(tostring(k))
                            if s:find("attack") or s:find("swing") or s:find("hit") or s:find("damage") then
                                table.insert(Combat.cache, { name = k, fn = v })
                            end
                        end
                    end
                end
            end
        end
    end)
    return Combat.cache
end
function Combat.Attack(e)
    local dir = e and (e.root.Position - Cam.CFrame.Position) or Cam.CFrame.LookVector
    for _, f in ipairs(Combat.Scan()) do pcall(f.fn, dir) end
    pcall(function()
        local x, y = UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y
        VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.delay(0.04, function()
            pcall(function() VIM:SendMouseButtonEvent(x,y,0,false,game,0) end)
        end)
    end)
end

--================================================================== ANTIBAN =======
local AB = {}; H.Modules.AntiBan = AB
AB.lastChat = 0; AB.lastMove = 0; AB.lastJump = 0; AB.injecting = false
AB.PHRASES = { "go next","gg","nice","ok","wait","one more","lag?","brb","re","again",
               "hmm","oops","close","no way","let's go","yo","what","wp" }

local chatChecked = false
local chatChannel = nil
local legacyEvent = nil

local function findChat()
    chatChannel = nil; legacyEvent = nil
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        local ev = rs:FindFirstChild("DefaultChatSystemChatEvents")
        if ev then legacyEvent = ev:FindFirstChild("SayMessageRequest") end
    end)
    pcall(function()
        local tcs = game:GetService("TextChatService")
        if not tcs then return end
        if tcs.ChatVersion ~= Enum.ChatVersion.TextChatService then return end
        for _, ch in ipairs(tcs.TextChannels) do
            local n = string.lower(ch.Name)
            if n == "all" or n == "general" or string.find(n, "default") or string.find(n, "chat") then
                chatChannel = ch; return
            end
        end
        if #tcs.TextChannels > 0 then chatChannel = tcs.TextChannels[1] end
    end)
    chatChecked = true
    H.BLog(("chat found: legacy=%s channel=%s"):format(
        tostring(legacyEvent ~= nil), chatChannel and chatChannel.Name or "nil"))
end

local function say(text)
    if not chatChecked then findChat() end
    if not text then return end
    pcall(function()
        if legacyEvent then legacyEvent:FireServer(text, "All"); return end
        if chatChannel then
            if chatChannel.TextChatAsync then chatChannel:TextChatAsync(text)
            elseif chatChannel.TextChannel then chatChannel.TextChannel:TextChat(text) end
        end
    end)
    AB.lastChat = os.clock()
    log("chat:", text)
end
H.Say = say

local WALK = { Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D }
local function tapKey(key, hold)
    AB.injecting = true
    pcall(function() VIM:SendKeyEvent(true, key, false, game) end)
    task.delay(hold or 0.12, function()
        pcall(function() VIM:SendKeyEvent(false, key, false, game) end)
    end)
end

function AB.IdleTick()
    if not (State.ab_on and State.ab_idle) then return end
    local c, hum = char()
    if not c then return end
    if not grounded() then return end
    if hum.MoveDirection.Magnitude > 0.05 then return end
    if os.clock() - AB.lastMove < State.ab_movgap then return end
    AB.lastMove = os.clock()
    tapKey(WALK[math.random(#WALK)], M.rand(0.10, 0.28))
    task.delay(0.5, function() AB.injecting = false end)
end

function AB.JumpTick()
    if not (State.ab_on and State.ab_idle) then return end
    local c, hum = char()
    if not c then return end
    if not grounded() then return end
    if hum.MoveDirection.Magnitude > 0.1 then return end
    if os.clock() - AB.lastJump < math.max(State.ab_movgap * 4, 30) then return end
    if math.random() > 0.3 then return end
    AB.lastJump = os.clock()
    tapKey(Enum.KeyCode.Space, M.rand(0.05, 0.12))
    task.delay(0.4, function() AB.injecting = false end)
end

function AB.ChatTick()
    if not (State.ab_on and State.ab_chat) then return end
    if os.clock() - AB.lastChat < State.ab_chatgap then return end
    say(AB.PHRASES[math.random(#AB.PHRASES)])
end

--================================================================== VISUALS =======
local Vis = {}; H.Modules.Vis = Vis
Vis.fps = 60; Vis.frames = 0; Vis.fpsT = 0
function Vis.Watermark()
    if not State.show_fps then return end
    local s = Susp.Score()
    local warn = (s >= State.ab_thresh)
    Alloc.Get("Text"):set({
        Text = ("HYPERION %s • %d fps • sus %d%s"):format(H.Version, Vis.fps, s, warn and " ⚠" or ""),
        Position = Vector2.new(12, 14),
        Color = warn and Color3.fromRGB(255,90,90) or acc(),
        Size = 15, Visible = true,
    })
end

--================================================================== BISECT =======
local Bisect = { list = {}, running = false, idx = 0 }
H.Bisect = Bisect

local function addGroup(name, on, off)
    table.insert(Bisect.list, { name = name, on = on, off = off })
end

addGroup("ESP",        function() H.Set("esp_on", true) end,               function() H.Set("esp_on", false) end)
addGroup("AIM",        function() H.Set("aim_on", true) end,               function() H.Set("aim_on", false) end)
addGroup("TRIGGER",    function() H.Set("aim_trig", true) end,             function() H.Set("aim_trig", false) end)
addGroup("SPEED blend",function() H.Set("mv_mode","Blend"); H.Set("mv_speed",2) end,
                                                                    function() H.Set("mv_speed",1) end)
addGroup("SPEED walks",function() H.Set("mv_mode","WalkSpeed"); H.Set("mv_speed",2) end,
                                                                    function() H.Set("mv_speed",1); H.Set("mv_mode","Blend") end)
addGroup("JUMPPOWER",  function() H.Set("mv_jump",70) end,                 function() H.Set("mv_jump",0) end)
addGroup("HITBOX",     function() H.Set("cb_hit", true) end,               function() H.Set("cb_hit", false) end)
addGroup("AIR CTRL",   function() H.Set("mv_air", true) end,               function() H.Set("mv_air", false) end)
addGroup("INFINITE JMP",function() H.Set("mv_infjump", true) end,          function() H.Set("mv_infjump", false) end)
addGroup("NOCOLLIDE",  function() H.Set("mv_noclip", true) end,            function() H.Set("mv_noclip", false) end)
addGroup("FLY",        function() H.Set("mv_fly", true) end,               function() H.Set("mv_fly", false) end)
addGroup("OWNER",      function() H.Set("mv_owner", true); H.Set("mv_fly", true) end,
                                                                    function() H.Set("mv_fly", false) end)
addGroup("ANTIVOID",   function() H.Set("mv_antivoid", true) end,          function() H.Set("mv_antivoid", false) end)
addGroup("FULLBRIGHT", function() H.Set("w_fullbright", true) end,         function() H.Set("w_fullbright", false) end)
addGroup("AUTOATTACK", function() H.Set("cb_atk", true) end,               function() H.Set("cb_atk", false) end)
addGroup("AB CHAT",    function() H.Set("ab_on", true); H.Set("ab_chat", true); H.Set("ab_idle", false) end,
                                                                    function() H.Set("ab_chat", false) end)
addGroup("AB IDLE",    function() H.Set("ab_on", true); H.Set("ab_chat", false); H.Set("ab_idle", true) end,
                                                                    function() H.Set("ab_idle", false) end)

function Bisect.AllOff()
    Bisect.running = false
    for _, g in ipairs(Bisect.list) do pcall(g.off) end
    Susp.Clear()
    H.BLog("--- ALL OFF ---")
    Notify.Send("Bisect", "всё выключено")
end

function Bisect.Enable(name)
    for _, g in ipairs(Bisect.list) do
        if g.name == name then
            pcall(g.on)
            H.BLog("ON: " .. name)
            Notify.Send("Bisect", "включено: " .. name, 1.5)
            return true
        end
    end
    return false
end

function Bisect.Start()
    Bisect.running = true
    Bisect.idx = 0
    Bisect.AllOff()
    H.BLog("=== AUTO TEST START ===")
    task.spawn(function()
        while Bisect.running and H.Ready do
            Bisect.idx += 1
            local g = Bisect.list[Bisect.idx]
            if not g then
                Bisect.running = false
                H.BLog("=== ALL GROUPS TESTED ===")
                break
            end
            pcall(g.on)
            H.BLog(("ON #%d %s (ждём %d сек)"):format(Bisect.idx, g.name, State.bs_every))
            Notify.Send("Автотест", ("#%d  %s"):format(Bisect.idx, g.name), State.bs_every)
            task.wait(State.bs_every)
        end
    end)
end

--================================================================== LOOPS =========
function H.Start()
    H:loop("hypr_aim", 0, Enum.RenderPriority.Camera.Value + 1, function() Aim.Update() end)
    H:loop("hypr_aimwrite", 0, Enum.RenderPriority.Camera.Value + 2, function() Aim.Write() end)

    H:loop("hypr_trig", 0.016, Enum.RenderPriority.Camera.Value, function()
        if not State.aim_trig then return end
        if os.clock() - Aim.lastFire < M.rand(State.aim_trig_delay, State.aim_trig_delay + 40)/1000 then return end
        local m = Vector2.new(UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y)
        for _, e in ipairs(ESP.List()) do
            if not blocked(e) then
                local sp, on = Cam:WorldToViewportPoint(e.root.Position)
                if on and (Vector2.new(sp.X,sp.Y) - m).Magnitude <= State.aim_trig_fov then
                    Aim.lastFire = os.clock()
                    Susp.data.fire += 1
                    pcall(function()
                        VIM:SendMouseButtonEvent(m.X, m.Y, 0, true, game, 0)
                        task.delay(0.045, function()
                            pcall(function() VIM:SendMouseButtonEvent(m.X,m.Y,0,false,game,0) end)
                        end)
                    end)
                    break
                end
            end
        end
    end)

    H:loop("hypr_move", 0, Enum.RenderPriority.Character.Value + 1, function(dt)
        local c, hum, root = char()
        if not (c and hum) then return end
        local base = Preserve.base.WalkSpeed or 16
        local mult = State.mv_speed

        if mult > 1.001 then
            if State.mv_mode == "WalkSpeed" then
                local want = base * mult
                if math.abs(hum.WalkSpeed - want) > 0.01 then
                    hum.WalkSpeed = want; wr("WalkSpeed", want)
                end
            else
                if hum.MoveDirection.Magnitude > 0 then
                    local des = hum.MoveDirection * (base * mult)
                    local cur = root.AssemblyLinearVelocity
                    root.AssemblyLinearVelocity = cur:Lerp(Vector3.new(des.X, cur.Y, des.Z),
                        M.clamp(dt*State.mv_accel, 0, 1))
                end
            end
        elseif State.mv_mode == "WalkSpeed" and Preserve.base.WalkSpeed then
            if math.abs(hum.WalkSpeed - Preserve.base.WalkSpeed) > 0.01 then
                hum.WalkSpeed = Preserve.base.WalkSpeed; wr("WalkSpeed", Preserve.base.WalkSpeed)
            end
        end

        if State.mv_air and hum.MoveDirection.Magnitude > 0 and not grounded() then
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, v.Z * 0.995)
        end

        if State.mv_infjump and not grounded()
           and hum:GetState() ~= Enum.HumanoidStateType.Jumping
           and os.clock() - Move.lastJump > 0.12 then
            Move.lastJump = os.clock()
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)

    H:conn(UIS.JumpRequest, function()
        if not State.mv_infjump then return end
        if AB.injecting then return end
        local _, hum = char()
        if hum and not grounded() and os.clock() - Move.lastJump > 0.12 then
            Move.lastJump = os.clock()
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)

    H:loop("hypr_fly", 0, Enum.RenderPriority.Character.Value + 2, function()
        if not Move.fly then return end
        local c, hum = char()
        if not c then Move.SetFly(false) return end
        local v = Move.vert
        if UIS:IsKeyDown(Enum.KeyCode.Space) then v = 1 end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then v = -1 end
        local mv = hum.MoveDirection * State.mv_flyspd + Vector3.new(0, v * State.mv_flyspd, 0)
        if mv.Magnitude > 0 then mv *= (1 + (State.aim_human and M.noise(os.clock(), 0.7)*0.02 or 0)) end
        if flyBV then flyBV.Velocity = mv end
        if flyBG then flyBG.CFrame = Cam.CFrame end
    end)

    H:loop("hypr_preserve", 0.5, Enum.RenderPriority.Last.Value, function()
        if not Preserve.ready then return end
        Preserve.RestoreJump()
        Preserve.RestoreHead()
    end)

    H:loop("hypr_noclip", 0.15, Enum.RenderPriority.Last.Value + 1, function()
        if Move.noclipOn ~= State.mv_noclip then Move.SetNoclip(State.mv_noclip) end
    end)

    H:loop("hypr_void", 0.4, Enum.RenderPriority.Character.Value + 3, function()
        if not State.mv_antivoid then return end
        local _,_,root = char()
        if not root then return end
        if grounded() and root.Position.Y > State.void_y then
            Move.safe = root.CFrame
        elseif root.Position.Y < State.void_y then
            Move.SmoothTP((Move.safe or root.CFrame).Position)
        end
    end)

    H:loop("hypr_atk", 0.05, Enum.RenderPriority.Last.Value, function()
        if not State.cb_atk then return end
        if os.clock() - Combat.lastAtk < State.cb_delay/1000 then return end
        local _,_,root = char()
        if not root then return end
        for _, e in ipairs(ESP.List()) do
            if e.dist <= State.cb_range then
                Combat.lastAtk = os.clock()
                Combat.Attack(e)
                break
            end
        end
    end)

    H:loop("hypr_ab", 1, Enum.RenderPriority.Last.Value + 6, function()
        if not State.ab_on then return end
        AB.ChatTick(); AB.IdleTick(); AB.JumpTick()
    end)

    H:loop("hypr_vis", 0, Enum.RenderPriority.Last.Value + 2, function(dt)
        Vis.frames += 1
        if os.clock() - Vis.fpsT >= 1 then
            Vis.fps = Vis.frames; Vis.frames = 0; Vis.fpsT = os.clock()
        end
        Susp.Tick(dt)
        ESP.Update()
        Aim.DrawFOV()
        Vis.Watermark()
        Alloc.Flush()
    end)

    H:loop("hypr_pad", 0.3, Enum.RenderPriority.Last.Value + 5, function()
        if not (mobPad and mobPad.Parent) then return end
        mobPad.Visible = H.Mobile and State.mob_btn and State.mv_fly
    end)

    H:Bind("w_fullbright", function(v) World.Apply(v) end)
    H:Bind("w_fog", function(v)
        if v then Lighting.FogEnd = 300 elseif World.saved then Lighting.FogEnd = World.saved.F end
    end)
    H:Bind("mv_fly", function(v) Move.SetFly(v) end)
end

--================================================================== PANIC =========
function H.Panic()
    Bisect.running = false
    for k, v in pairs(Defaults) do State[k] = v end
    for k, r in pairs(WReg) do
        if r.widget and r.widget.render then pcall(r.widget.render, State[k]) end
    end
    if Move.fly then Move.SetFly(false) end
    if Move.noclipOn then Move.SetNoclip(false) end
    Move.GiveOwner()
    World.Apply(false)
    Susp.Clear()
    H.Reset()
    H.BLog("--- PANIC: all defaults ---")
    Notify.Send("Panic", "всё сброшено")
end

--================================================================== RESPAWN =======
H:conn(LP.CharacterAdded, function(c)
    Preserve.ready = false
    local hum = c:WaitForChild("Humanoid", 10)
    Preserve.CaptureHum(hum)
    Preserve.CaptureHead(c)
    task.spawn(function()
        task.wait(0.5)
        local mv = H.Modules.Move
        mv.safe = nil
        if mv.fly then
            mv.SetFly(false); task.wait(0.1); mv.SetFly(true)
        elseif State.mv_noclip then
            mv.SetNoclip(true)
        end
    end)
end)

--================================================================== MENU =========
local gui, win, side, content, tabs, pages, selectTab
local tabOrder = 0

local function winSize()
    local v = Cam.ViewportSize
    if H.Mobile then return UDim2.fromOffset(math.floor(v.X*0.94), math.floor(v.Y*0.78)) end
    return UDim2.fromOffset(560, 410)
end

local Page = {}
Page.__index = Page
local function newPage(parent)
    local f = mk("ScrollingFrame", { BackgroundTransparency = 1, Size = UDim2.new(1,0,1,0),
        BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = acc(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false }, parent)
    mk("UIListLayout", { Padding = UDim.new(0,5), SortOrder = Enum.SortOrder.LayoutOrder }, f)
    return setmetatable({ frame = f, n = 0 }, Page)
end
function Page:next() self.n += 1 return self.n end

local API = {}; H.API = API

function API.Tab(name)
    tabOrder += 1
    local btn = mk("TextButton", { Size = UDim2.new(1,0,0,ROW), BackgroundColor3 = TH.bg2,
        BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = H.Mobile and 14 or 12,
        TextColor3 = TH.sub, Text = name, AutoButtonColor = false, LayoutOrder = tabOrder }, side)
    cor(btn,4)
    local page = newPage(content)
    tabs[#tabs+1] = { btn = btn }
    pages[#pages+1] = page
    H:conn(btn.InputBegan, function() selectTab(#tabs) end)
    return page
end
function API.Header(page, name)
    local f = mk("Frame", { BackgroundColor3 = TH.bg2, Size = UDim2.new(1,0,0,ROW-2),
        BorderSizePixel = 0, LayoutOrder = page:next() }, page.frame)
    cor(f,5)
    mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0,10,0,0), Size = UDim2.new(1,-20,1,0),
        Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = acc(), Text = name }, f)
    return f
end
local function reg(k,w) WReg[k] = WReg[k] or {}; WReg[k].widget = w end

function API.Toggle(p,k,l) local w = wToggle(p.frame,k,l,p:next()); reg(k,w); return w end
function API.Slider(p,k,l,mn,mx,d) local w = wSlider(p.frame,k,l,mn,mx,d or 0,p:next()); reg(k,w); return w end
function API.Drop(p,k,l,o) local w = wDrop(p.frame,k,l,o,p:next()); reg(k,w); return w end
function API.Key(p,k,l) local w = wKey(p.frame,k,l,p:next()); reg(k,w); return w end
function API.Input(p,k,l) local w = wInput(p.frame,k,l,p:next()); reg(k,w); return w end
function API.Color(p,k,l) local w = wColor(p.frame,k,l,p:next()); reg(k,w); return w end
function API.Button(p,l,fn) return wButton(p.frame,l,p:next(),fn) end
function API.Text(p,s) return wText(p.frame,s,p:next()) end

local function buildWindow()
    gui = rootGui("Main")
    win = mk("Frame", { AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5,0,0.5,0),
        Size = winSize(), BackgroundColor3 = TH.bg, BorderSizePixel = 0 }, gui)
    cor(win,8); stk(win, TH.ln, 1)

    local head = mk("Frame", { Size = UDim2.new(1,0,0,36), BackgroundColor3 = TH.bg2, BorderSizePixel = 0 }, win)
    cor(head,8)
    mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0,12,0,0), Size = UDim2.new(0,200,1,0),
        Font = Enum.Font.GothamBlack, TextSize = H.Mobile and 16 or 15, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = TH.tx, Text = "HYPERION diag" }, head)
    local close = mk("TextButton", { AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-8,0.5,0),
        Size = UDim2.fromOffset(24,24), BackgroundColor3 = TH.bg3, BorderSizePixel = 0, Text = "✕",
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = TH.sub, AutoButtonColor = false }, head)
    cor(close,4)

    local sideW = H.Mobile and 96 or 112
    side = mk("Frame", { Position = UDim2.new(0,0,0,36), Size = UDim2.new(0, sideW, 1,-36),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0 }, win)
    pd(side, 8,8,8,8)
    mk("UIListLayout", { Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder }, side)

    content = mk("Frame", { Position = UDim2.new(0, sideW, 0, 36),
        Size = UDim2.new(1, -sideW, 1, -36), BackgroundTransparency = 1 }, win)
    pd(content, 8,8,8,8)

    tabs, pages = {}, {}
    selectTab = function(i)
        for k,t in ipairs(tabs) do
            t.btn.BackgroundColor3 = k == i and TH.bg3 or TH.bg2
            t.btn.TextColor3 = k == i and TH.tx or TH.sub
        end
        for k,p in ipairs(pages) do p.frame.Visible = k == i end
    end

    H:conn(close.InputBegan, function() win.Visible = false end)

    local drag, ds, dp
    H:conn(head.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true; ds = i.Position; dp = win.Position
        end
    end)
    H:conn(UIS.InputChanged, function(i)
        if not drag then return end
        if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
            local d = i.Position - ds
            win.Position = UDim2.new(dp.X.Scale, dp.X.Offset + d.X, dp.Y.Scale, dp.Y.Offset + d.Y)
        end
    end)
    H:conn(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end)
    H:conn(Cam:GetPropertyChangedSignal("ViewportSize"), function()
        if win and win.Parent then win.Size = winSize() end
    end)
    selectTab(1)
end

--================================================================== MOBILE BTN ====
local mob, mobPad
local mDrag, mMoved, mInp, mPos

local function uiSize()
    local s = gui.AbsoluteSize
    if s.X <= 0 or s.Y <= 0 then return Cam.ViewportSize end
    return s
end
local function clampPos(x,y)
    local s = uiSize(); local sz = mob.AbsoluteSize
    return M.clamp(x, 6, math.max(6, s.X - sz.X - 6)), M.clamp(y, 6, math.max(6, s.Y - sz.Y - 6))
end

local function buildMobile()
    local vs = uiSize()
    local size = State.mob_size
    mob = mk("TextButton", { Name = "Btn", Active = true, AutoButtonColor = false,
        Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(vs.X - size - 16, vs.Y*0.40),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0, Text = "", ZIndex = 999 }, gui)
    cor(mob, 999)
    local ring = stk(mob, acc(), 1.5)
    local ic = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1,0,1,0),
        Font = Enum.Font.GothamBlack, TextSize = size*0.42, Text = "☰", TextColor3 = TH.tx, ZIndex = 1000 }, mob)

    mobPad = mk("Frame", { Visible = false, AnchorPoint = Vector2.new(1,1),
        Position = UDim2.new(1,-10,1,-10), Size = UDim2.fromOffset(52,112),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0, ZIndex = 998 }, gui)
    cor(mobPad,10); stk(mobPad, TH.ln, 1)

    local function padBtn(txt, y, cb)
        local b = mk("TextButton", { Size = UDim2.new(1,-12,0,46), Position = UDim2.new(0,6,0,y),
            BackgroundColor3 = TH.bg3, BorderSizePixel = 0, Text = txt, Font = Enum.Font.GothamBlack,
            TextSize = 20, TextColor3 = TH.tx, AutoButtonColor = false, ZIndex = 999 }, mobPad)
        cor(b,8)
        H:conn(b.InputBegan, function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then cb(1) end
        end)
        H:conn(b.InputEnded, function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then cb(0) end
        end)
    end
    padBtn("▲", 6,  function(v) Move.vert = v end)
    padBtn("▼", 58, function(v) Move.vert = -v end)

    H:conn(mob.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        mDrag = true; mMoved = false; mInp = i.Position; mPos = mob.Position
        mob.BackgroundColor3 = TH.bg3
    end)
    H:conn(UIS.InputChanged, function(i)
        if not mDrag then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = i.Position - mInp
        if d.Magnitude > 7 then mMoved = true end
        local cx, cy = clampPos(mPos.X.Offset + d.X, mPos.Y.Offset + d.Y)
        mob.Position = UDim2.fromOffset(cx, cy)
    end)
    H:conn(UIS.InputEnded, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        if not mDrag then return end
        mDrag = false; mob.BackgroundColor3 = TH.bg2
        if not mMoved then
            win.Visible = not win.Visible
        end
    end)

    H:Bind("mob_size", function(v)
        if not (mob and mob.Parent) then return end
        mob.Size = UDim2.fromOffset(v, v)
        if ic then ic.TextSize = v*0.42 end
    end)
    H:Bind("mob_opac", function(v)
        if not (mob and mob.Parent) then return end
        mob.BackgroundTransparency = 1 - v
        if ic then ic.TextTransparency = 1 - v end
    end)
    H:Bind("ui_accent", function(c) if ring and ring.Parent then ring.Color = c end end)
    H:Bind("mob_btn", function(v)
        if not (mob and mob.Parent) then return end
        mob.Visible = v
        if not v then mobPad.Visible = false end
    end)
end

--================================================================== HOTKEYS =======
H:conn(UIS.InputBegan, function(i, gp)
    if gp then return end
    if AB.injecting then return end
    local function hit(k)
        local v = State[k]
        return v ~= nil and (i.KeyCode == v or i.UserInputType == v)
    end
    if hit("menu_key") then win.Visible = not win.Visible end
    if hit("key_fly")     then H.Set("mv_fly", not State.mv_fly) end
    if hit("key_noclip")  then H.Set("mv_noclip", not State.mv_noclip) end
    if hit("key_aim")     then H.Set("aim_on", not State.aim_on) end
    if i.KeyCode == Enum.KeyCode.Backquote then H.Panic() end
end)

--================================================================== CONTENT =======
local function buildContent()
    -- BISECT (первая вкладка — она главная в diag-сборке)
    local pb = API.Tab("Bisect")
    API.Header(pb, "Поиск кика")
    API.Text(pb, "Включай по одной группе и смотри, кикнет ли через 5-20 сек.")
    API.Slider(pb, "bs_every", "Автотест: интервал (сек)", 5, 120, 0)
    API.Button(pb, "Всё выключить", function() Bisect.AllOff() end)
    API.Button(pb, "Автотест (по группам)", function() Bisect.Start() end)
    API.Button(pb, "Остановить автотест", function() Bisect.running = false; Notify.Send("Bisect","остановлен") end)
    API.Button(pb, "Прочитать лог", function()
        local txt, e = H.BLogRead()
        if not txt then Notify.Send("Bisect", e) return end
        local lines = {}
        for l in string.gmatch(txt, "[^\r\n]+") do table.insert(lines, l) end
        -- покажем последние 6 строк
        local s = ""
        for i = math.max(1, #lines - 5), #lines do s = s .. lines[i] .. "  |  " end
        Notify.Send("Bisect log", s, 8)
        print("[BISect log]\n" .. txt)
    end)
    API.Button(pb, "Очистить лог", function()
        pcall(function()
            if H.Cap.FileIO and isfile(joinpath(BLog.path, BLog.file)) then
                writefile(joinpath(BLog.path, BLog.file), "")
            end
        end)
        Notify.Send("Bisect","лог очищен")
    end)
    API.Header(pb, "Группы")
    for _, g in ipairs(Bisect.list) do
        API.Button(pb, "→ " .. g.name, function() Bisect.Enable(g.name) end)
    end

    -- Combat
    local p1 = API.Tab("Combat")
    API.Header(p1, "Aimbot")
    API.Toggle(p1, "aim_on", "Включить aim")
    API.Toggle(p1, "aim_vis", "Проверка стен")
    API.Toggle(p1, "aim_head", "Приоритет головы")
    API.Toggle(p1, "aim_team", "Только враги")
    API.Slider(p1, "aim_fov", "FOV", 10, 600, 0)
    API.Toggle(p1, "aim_fovdraw", "Рисовать FOV")
    API.Color(p1, "aim_fovcol", "Цвет FOV")
    API.Slider(p1, "aim_smooth", "Smoothing", 0.01, 1, 2)
    API.Toggle(p1, "aim_falloff", "Затухание по FOV")
    API.Toggle(p1, "aim_human", "Humanize")
    API.Slider(p1, "aim_amp", "Шум", 0, 8, 1)
    API.Slider(p1, "aim_freq", "Частота", 0.05, 4, 2)
    API.Slider(p1, "aim_react", "Реакция (мс)", 0, 300, 0)
    API.Toggle(p1, "aim_pred", "Лаг-компенсация")
    API.Slider(p1, "aim_lead", "Lead", 0, 0.5, 2)
    API.Header(p1, "Trigger / Attack")
    API.Toggle(p1, "aim_trig", "Triggerbot")
    API.Slider(p1, "aim_trig_delay", "Задержка (мс)", 0, 400, 0)
    API.Slider(p1, "aim_trig_fov", "FOV триггера", 0, 200, 0)
    API.Toggle(p1, "cb_atk", "Авто-атака")
    API.Slider(p1, "cb_range", "Радиус", 1, 200, 0)
    API.Slider(p1, "cb_delay", "Задержка (мс)", 0, 1000, 0)
    API.Toggle(p1, "cb_hit", "Хитбокс")
    API.Slider(p1, "cb_hitsize", "Размер головы", 0.5, 20, 1)

    -- Visuals
    local p2 = API.Tab("Visuals")
    API.Header(p2, "ESP")
    API.Toggle(p2, "esp_on", "Включить ESP")
    API.Toggle(p2, "esp_players", "Игроки")
    API.Toggle(p2, "esp_npcs", "NPC")
    API.Input(p2, "esp_filter", "Фильтр NPC")
    API.Slider(p2, "esp_maxdist", "Дистанция", 50, 10000, 0)
    API.Toggle(p2, "esp_box", "Бокс")
    API.Toggle(p2, "esp_corner", "Углы")
    API.Slider(p2, "esp_thick", "Толщина", 1, 4, 0)
    API.Toggle(p2, "esp_name", "Имя")
    API.Toggle(p2, "esp_dist", "Дистанция")
    API.Toggle(p2, "esp_hp", "HP-бар")
    API.Toggle(p2, "esp_hpbg", "Фон HP")
    API.Toggle(p2, "esp_tracer", "Трассер")
    API.Drop(p2, "esp_tr_org", "Откуда", {"Bottom","Mouse","Center","Top"})
    API.Toggle(p2, "esp_offs", "Стрелка за экраном")
    API.Toggle(p2, "esp_team", "Цвет команды")
    API.Toggle(p2, "esp_rain", "Радуга")

    -- Move
    local p3 = API.Tab("Move")
    API.Header(p3, "Скорость")
    API.Slider(p3, "mv_speed", "Множитель", 0.1, 8, 2)
    API.Drop(p3, "mv_mode", "Режим", {"Blend","WalkSpeed"})
    API.Slider(p3, "mv_accel", "Ускорение", 1, 60, 0)
    API.Toggle(p3, "mv_air", "Контроль в воздухе")
    API.Slider(p3, "mv_jump", "JumpPower (0 = game)", 0, 300, 0)
    API.Toggle(p3, "mv_infjump", "Бесконечный прыжок")
    API.Header(p3, "Полёт / Noclip")
    API.Toggle(p3, "mv_fly", "Fly")
    API.Slider(p3, "mv_flyspd", "Скорость полёта", 5, 600, 0)
    API.Toggle(p3, "mv_owner", "Network owner")
    API.Toggle(p3, "mv_noclip", "Noclip")
    API.Header(p3, "Утилиты")
    API.Toggle(p3, "mv_antivoid", "Anti-void")
    API.Slider(p3, "void_y", "Уровень пустоты", -1000, 0, 0)
    API.Slider(p3, "mv_tpstep", "Шаг телепорта", 4, 200, 0)
    API.Button(p3, "TP за камеру", function()
        local _,_,root = char()
        if root then Move.SmoothTP(root.Position + Cam.CFrame.LookVector*60) end
    end)

    -- World / AntiBan / Settings
    local p4 = API.Tab("World")
    API.Toggle(p4, "w_fullbright", "Fullbright")
    API.Toggle(p4, "w_fog", "Убрать туман")

    local p5 = API.Tab("AntiBan")
    API.Toggle(p5, "ab_on", "Анти-бан слой")
    API.Toggle(p5, "ab_chat", "Чат")
    API.Slider(p5, "ab_chatgap", "Интервал чата (сек)", 20, 600, 0)
    API.Toggle(p5, "ab_idle", "Ивл-движение (вир. ввод)")
    API.Slider(p5, "ab_movgap", "Интервал движения (сек)", 10, 300, 0)
    API.Slider(p5, "ab_thresh", "Порог sus", 20, 500, 0)
    API.Button(p5, "Сказать в чат", function() say("hello") end)
    API.Button(p5, "Сбросить sus", function() Susp.Clear() end)

    local p6 = API.Tab("Settings")
    API.Color(p6, "ui_accent", "Акцент")
    API.Key(p6, "menu_key", "Клавиша меню")
    API.Toggle(p6, "show_fps", "Водяной знак")
    API.Toggle(p6, "debug_log", "Лог в консоль")
    API.Header(p6, "Мобильная кнопка")
    API.Toggle(p6, "mob_btn", "Показывать")
    API.Slider(p6, "mob_size", "Размер", 40, 100, 0)
    API.Slider(p6, "mob_opac", "Прозрачность", 0.1, 1, 2)
    API.Header(p6, "Хоткеи")
    API.Key(p6, "key_aim", "Aim")
    API.Key(p6, "key_fly", "Fly")
    API.Key(p6, "key_noclip", "Noclip")
    API.Header(p6, "Конфиг")
    API.Button(p6, "Сохранить", function()
        local ok,e = CFG.Save("cfg"); Notify.Send("Config", ok and "сохранено" or tostring(e))
    end)
    API.Button(p6, "Загрузить", function()
        local ok,e = CFG.Load("cfg"); Notify.Send("Config", ok and "загружено" or tostring(e))
    end)
    API.Button(p6, "Паника (сброс)", function() H.Panic() end)
    API.Header(p6, "Инфо")
    API.Text(p6, "Executor: " .. H.Executor)
    API.Text(p6, "Хуки: нет (0 patched metatables)")
    API.Text(p6, "FileIO: " .. tostring(H.Cap.FileIO) .. "  Drawing: " .. tostring(H.Cap.Drawing))
    local info = API.Text(p6, "JumpPower(game): --")
    task.spawn(function()
        while H.Ready do
            pcall(function()
                info.Text = ("JumpPower(game): %s • записей: %d")
                    :format(tostring(Preserve.base.JumpPower or "?"), Preserve.writes["Head.Size"] or 0)
            end)
            task.wait(1)
        end
    end)

    selectTab(1)
end

--================================================================== INIT ==========
Notify.Init()
RGui = mk("Folder", { Name = "Overlay" }, PlayerGui)

H.Reset()
H.Start()
buildWindow()
buildContent()
buildMobile()
if mob then mob.BackgroundTransparency = 1 - State.mob_opac end

H.BLog("=== INJECT v2.3-diag === executor=" .. H.Executor .. " fileio=" .. tostring(H.Cap.FileIO))
H.Ready = true
Notify.Send("HYPERION diag", "всё выключено. Иди во вкладку Bisect", 5)

--================================================================== UNLOAD =======
function H.Unload()
    H.Ready = false
    for n in pairs(H.Loops) do pcall(function() RS:UnbindFromRenderStep(n) end) end
    for _, c in ipairs(H.Conns) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    H.Loops = {}
    Alloc.Flush()
    if Move.fly then Move.SetFly(false) end
    if Move.noclipOn then Move.SetNoclip(false) end
    Move.GiveOwner()
    World.Apply(false)
    pcall(function()
        local c, hum = char()
        if hum then
            if Preserve.base.JumpPower then hum.JumpPower = Preserve.base.JumpPower end
            if Preserve.base.WalkSpeed then hum.WalkSpeed = Preserve.base.WalkSpeed end
        end
        if c then
            local hd = c:FindFirstChild("Head")
            if hd and Preserve.headOrig then hd.Size = Preserve.headOrig end
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.__hc ~= nil then p.CanCollide = p.__hc; p.__hc = nil end
            end
        end
    end)
    pcall(function() RGui:Destroy() end)
    pcall(function() gui:Destroy() end)
    pcall(function() nGui:Destroy() end)
    getgenv().HYPERION = nil
    print("[HYPERION] unloaded")
end
