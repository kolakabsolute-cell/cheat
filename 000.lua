--[[==================================================================================
                          H Y P E R I O N   //   S I L E N T   M O B I L E
   hook-free (0 patched metatables) + меню + мобильная кнопка.
   Включение/выключение — из меню. Конфиги — если есть fileio.
===================================================================================]]

if type(getgenv) ~= "function" then return error("[HYPERION] нужен executor") end
if getgenv().HYPERION and type(getgenv().HYPERION.Unload) == "function" then pcall(getgenv().HYPERION.Unload) end

--================================================================== SERVICES ======
local Players  = game:GetService("Players")
local RS       = game:GetService("RunService")
local UIS      = game:GetService("UserInputService")
local TS       = game:GetService("TweenService")
local HttpS    = game:GetService("HttpService")
local CG       = game:GetService("CoreGui")
local VIM      = game:GetService("VirtualInputManager")
local Lighting = game:GetService("Lighting")
local WS       = workspace

local LP  = Players.LocalPlayer
local Cam = WS.CurrentCamera

local H = { Version = "2.0", Hooks = false, Ready = false, Loops = {}, Conns = {}, Errs = {} }
getgenv().HYPERION = H

H.Cap = {
    Drawing = (function() local o,v = pcall(function() return Drawing and Drawing.new end) return o and v ~= nil end)(),
    FileIO  = (function() local o = pcall(function()
                  return type(writefile)=="function" and type(readfile)=="function" and type(isfile)=="function" end)
                return o end)(),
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
function M.delay(base,spread) return math.abs(M.norm(base or 60, spread or 25))/1000 end

--================================================================== CONNS ==========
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
                warn(("[HYPERION] модуль '%s' выключен: %s"):format(name, tostring(e)))
            end
        elseif errs > 0 then errs -= 1; self.Errs[name] = errs end
    end)
end

--================================================================== STATE =========
local State, Defaults, meta = {}, {}, {}

local function D(key, val, kind, ec)
    Defaults[key] = val
    State[key]    = val
    meta[key]     = { kind = kind or type(val), ec = ec }
end

function H.Set(key, v)
    if State[key] == nil then return end
    State[key] = v
    local reg = H._reg and H._reg[key]
    if reg then
        if reg.widget and reg.widget.render then pcall(reg.widget.render, v) end
        if reg.cb then pcall(reg.cb, v) end
    end
end
function H.Get(key) return State[key] end
function H.Bind(key, fn)
    H._reg = H._reg or {}
    H._reg[key] = H._reg[key] or {}
    H._reg[key].cb = fn
end

-- ключи ---------------------------------------------------------------------
-- UI
D("ui_accent", Color3.fromRGB(150,95,255), "color")
D("menu_key",  Enum.KeyCode.Insert, "keybind", "KeyCode")
D("mob_btn",   true, "bool")
D("mob_size",  58, "slider")
D("mob_opac",  0.85, "slider")
D("show_fps",  true, "bool")
-- aim
D("aim_on",false,"bool");      D("aim_fov",110,"slider")
D("aim_fovdraw",true,"bool");  D("aim_fovcol",Color3.fromRGB(150,95,255),"color")
D("aim_smooth",0.18,"slider"); D("aim_falloff",true,"bool")
D("aim_human",true,"bool");    D("aim_amp",1.3,"slider")
D("aim_freq",0.7,"slider");    D("aim_react",55,"slider")
D("aim_pred",true,"bool");     D("aim_lead",0.10,"slider")
D("aim_grav",true,"bool");     D("aim_vis",true,"bool")
D("aim_team",false,"bool");    D("aim_head",true,"bool")
D("aim_fp",false,"bool")
D("aim_trig",false,"bool");    D("aim_trig_delay",75,"slider")
D("aim_trig_fov",28,"slider")
D("key_aim",Enum.KeyCode.K,"keybind","KeyCode")
-- esp
D("esp_on",true,"bool");   D("esp_players",true,"bool")
D("esp_npcs",false,"bool");D("esp_filter","")
D("esp_box",true,"bool");  D("esp_corner",false,"bool")
D("esp_thick",1,"slider"); D("esp_name",true,"bool")
D("esp_dist",true,"bool"); D("esp_hp",true,"bool")
D("esp_hpbg",true,"bool"); D("esp_tracer",false,"bool")
D("esp_tr_org","Bottom","dropdown")
D("esp_offs",true,"bool"); D("esp_team",true,"bool")
D("esp_rain",false,"bool");D("esp_maxdist",1500,"slider")
-- move
D("mv_speed",1,"slider");   D("mv_mode","Blend","dropdown")
D("mv_accel",16,"slider");  D("mv_air",true,"bool")
D("mv_jump",50,"slider");   D("mv_infjump",false,"bool")
D("mv_fly",false,"bool");   D("mv_flyspd",60,"slider")
D("mv_owner",true,"bool")
D("mv_noclip",false,"bool");D("mv_antivoid",true,"bool")
D("void_y",-80,"slider");   D("mv_tpstep",24,"slider")
D("key_fly",Enum.KeyCode.F,"keybind","KeyCode")
D("key_noclip",Enum.KeyCode.X,"keybind","KeyCode")
-- combat / world
D("cb_hit",false,"bool");   D("cb_hitsize",3.5,"slider")
D("cb_atk",false,"bool");   D("cb_range",18,"slider")
D("cb_delay",130,"slider")
D("w_fullbright",false,"bool")
D("w_fog",false,"bool")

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
    local ok = pcall(function() g.Parent = CG end)
    if not ok or g.Parent ~= CG then g.Parent = LP:WaitForChild("PlayerGui") end
    return g
end

--================================================================== NOTIFY =========
local Notify = {}; H.Notify = Notify
local nGui, nList
function Notify.Init()
    nGui = rootGui("HYPERION_N")
    nGui.DisplayOrder = 90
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
    task.delay(dur or 2.8, function()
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
local RGui, RLayer = nil, {}
H.Render = RLayer

local function guiText()
    local f = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(320,14),
        Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.new(1,1,1),
        AnchorPoint = Vector2.new(0.5,0.5), BorderSizePixel = 0 }, RGui)
    local s = stk(f, Color3.new(0,0,0), 2.4)
    return { raw = f, set = function(_,p)
        if p.Position then f.Position = UDim2.fromOffset(p.Position.X, p.Position.Y) end
        if p.Size then f.TextSize = p.Size end
        if p.Color then f.TextColor3 = p.Color end
        if p.Text then f.Text = tostring(p.Text) end
        if p.Center then f.TextXAlignment = Enum.TextXAlignment.Center end
        if p.Transparency then f.TextTransparency = p.Transparency end
        if p.Visible ~= nil then f.Visible = p.Visible end
    end }
end

local function guiShape(kind)
    local f = mk("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1,1,1) }, RGui)
    local s = stk(f, Color3.new(1,1,1), 1)
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    local cn = cor(f, 6)
    local filled = true
    return { raw = f, set = function(_,p)
        if p.Position then f.Position = UDim2.fromOffset(p.Position.X, p.Position.Y) end
        if p.Size then f.Size = UDim2.fromOffset(math.max(p.Size.X,1), math.max(p.Size.Y,1)) end
        if p.Radius then
            f.Size = UDim2.fromOffset(p.Radius*2, p.Radius*2)
            cn.CornerRadius = UDim.new(1,0)
        end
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
            return { raw = d, set = function(_,p)
                for k,v in pairs(p) do pcall(function() if d[k] ~= nil then d[k] = v end end) end
            end }
        end
    end
    if kind == "Text" then return guiText() end
    return guiShape(kind)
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
local conns = {}
local WReg = {}
H._reg = WReg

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
        Size = UDim2.fromOffset(15,15), BackgroundColor3 = Color3.fromRGB(95,95,106), BorderSizePixel = 0 }, box)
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

local function wSlider(par, key, label, min, max, dec, order)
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
        val.Text = tostring(v)
        fl.Size = UDim2.fromScale(M.clamp((v-min)/(max-min),0,1), 1)
    end
    local drag = false
    local function apply(i)
        local rel = M.clamp((i.Position.X - tr.AbsolutePosition.X)/math.max(tr.AbsoluteSize.X,1), 0, 1)
        H.Set(key, M.round(min + (max-min)*rel, dec))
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
    local function render(v) btn.Text = tostring(v).." ▾" end
    return { render = render }
end

local capturing = nil
H:conn(UIS.InputBegan, function(i, gp)
    if not capturing or gp then return end
    local v = i.KeyCode ~= Enum.KeyCode.Unknown and i.KeyCode or i.UserInputType
    if v == Enum.KeyCode.Unknown then return end
    local k = capturing; capturing = nil
    H.Set(k, v)
end)

local function wKey(par, key, label, order, ec)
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
    local function render(v) btn.Text = v.Name or "?"; btn.TextColor3 = TH.sub end
    return { render = render }
end

local function wInput(par, key, label, order)
    local r = rowBase(par, label, order)
    local tb = mk("TextBox", { AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-10,0.5,0),
        Size = UDim2.fromOffset(120,ROW-10), BackgroundColor3 = TH.bg, BorderSizePixel = 0,
        Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TH.tx, Text = tostring(State[key]),
        PlaceholderText = "...", ClearTextOnFocus = false }, r)
    cor(tb,4)
    H:conn(tb:GetPropertyChangedSignal("Text"), function() H.Set(key, tb.Text) end)
    local function render(v) tb.Text = tostring(v) end
    return { render = render }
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
        ColorSequenceKeypoint.new(0,  Color3.fromRGB(255,0,0)),
        ColorSequenceKeypoint.new(1/6,Color3.fromRGB(255,255,0)),
        ColorSequenceKeypoint.new(2/6,Color3.fromRGB(0,255,0)),
        ColorSequenceKeypoint.new(3/6,Color3.fromRGB(0,255,255)),
        ColorSequenceKeypoint.new(4/6,Color3.fromRGB(0,0,255)),
        ColorSequenceKeypoint.new(5/6,Color3.fromRGB(255,0,255)),
        ColorSequenceKeypoint.new(1,  Color3.fromRGB(255,0,0)),
    }) }, hue)
    local hex = mk("TextLabel", { Position = UDim2.new(0,0,0,130), Size = UDim2.new(1,-26,0,14),
        BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 11, TextColor3 = TH.sub, ZIndex = 7 }, pop)
    local hh,ss,vv = State[key]:ToHSV()
    local function commit()
        local c = Color3.fromHSV(hh,ss,vv)
        State[key] = c; sw.BackgroundColor3 = c; sv.BackgroundColor3 = Color3.fromHSV(hh,1,1)
        hex.Text = ("#%02X%02X%02X"):format(math.floor(c.R*255+0.5), math.floor(c.G*255+0.5), math.floor(c.B*255+0.5))
        local reg = WReg[key]
        if reg then
            if reg.widget and reg.widget.render then pcall(reg.widget.render, c) end
            if reg.cb then pcall(reg.cb, c) end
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
        Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = TH.sub, Text = str }, par)
end

--================================================================== CONFIG IO =====
local CFG = { path = "HYPERION" }
local function enc(key, v)
    local t = typeof(v)
    if t == "Color3" then return { __c = { v.R, v.G, v.B } } end
    if t == "Enum" then return { __e = (meta[key] and meta[key].ec) or "KeyCode", n = v.Name } end
    return v
end
local function dec(key, v)
    if type(v) == "table" then
        if v.__c then return Color3.new(v.__c[1], v.__c[2], v.__c[3]) end
        if v.__e then
            local e = Enum[v.__e]
            if e and e[v.n] ~= nil then return e[v.n] end
        end
    end
    return v
end
function CFG.Save(name)
    if not H.Cap.FileIO then return false, "fileio недоступен" end
    if not isfolder(CFG.path) then makefolder(CFG.path) end
    local out = {}
    for k,v in pairs(State) do out[k] = enc(k, v) end
    local ok,e = pcall(function()
        writefile(joinpath(CFG.path,(name or "cfg")..".json"), HttpS:JSONEncode(out))
    end)
    return ok, e
end
function CFG.Load(name)
    if not H.Cap.FileIO then return false, "fileio недоступен" end
    local f = joinpath(CFG.path,(name or "cfg")..".json")
    if not (isfile and isfile(f)) then return false, "нет файла" end
    local ok, d = pcall(HttpS.JSONDecode, HttpS, readfile(f))
    if not ok then return false, "битый json" end
    for k,v in pairs(d) do if State[k] ~= nil then H.Set(k, dec(k, v)) end end
    return true
end

--================================================================== UTILS =========
local function char()
    local c = LP.Character
    if not c then return nil end
    local hum = c:FindFirstChildOfClass("Humanoid")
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

--================================================================== MODULE: ESP ===
local ESP = {}; H.Modules = H.Modules or {}; H.Modules.ESP = ESP
local npcCache, npcT = {}, 0

local function list()
    local out, now = {}, os.clock()
    if State.esp_players or State.aim_on or State.aim_trig then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local c = p.Character
                local hum = c and c:FindFirstChildOfClass("Humanoid")
                local root = c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
                if c and hum and root and hum.Health > 0 then
                    local d = (root.Position - Cam.CFrame.Position).Magnitude
                    if d <= State.esp_maxdist then
                        out[#out+1] = { kind="p", inst=p, char=c, hum=hum, root=root,
                            name = p.DisplayName, dist = d }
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
                    local hum = m:FindFirstChildOfClass("Humanoid")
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

local function col(e)
    if State.esp_rain then return Color3.fromHSV((os.clock()*0.06 + e.dist*0.001) % 1, 0.7, 1) end
    if e.kind == "p" and State.esp_team and e.inst.Team then return e.inst.Team.Color end
    if e.kind == "p" then return Color3.fromRGB(235,80,80) end
    return Color3.fromRGB(255,205,70)
end

local function corners(c)
    local center, size = c:GetBoundingBox()
    local h = size*0.5
    local p = center.Position
    return {
        p + Vector3.new(-h.X, h.Y, -h.Z), p + Vector3.new(h.X, h.Y, -h.Z),
        p + Vector3.new(-h.X,-h.Y, -h.Z), p + Vector3.new(h.X,-h.Y, -h.Z),
        p + Vector3.new(-h.X, h.Y,  h.Z), p + Vector3.new(h.X, h.Y,  h.Z),
        p + Vector3.new(-h.X,-h.Y,  h.Z), p + Vector3.new(h.X,-h.Y,  h.Z),
    }
end

function ESP.Update()
    if not State.esp_on then return end
    local vp = Cam.ViewportSize
    local org = State.esp_tr_org
    local from = org == "Mouse" and Vector2.new(UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y)
        or org == "Center" and vp/2
        or org == "Top" and Vector2.new(vp.X/2, 0)
        or Vector2.new(vp.X/2, vp.Y)

    for _, e in ipairs(list()) do
        local c = col(e)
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
                        local a = Alloc.Get("Line")
                        a:set({ From = Vector2.new(q[1],q[2]), To = Vector2.new(q[1]+13*q[3],q[2]),
                                Color = c, Thickness = State.esp_thick, Visible = true })
                        local b = Alloc.Get("Line")
                        b:set({ From = Vector2.new(q[1],q[2]), To = Vector2.new(q[1],q[2]+13*q[4]),
                                Color = c, Thickness = State.esp_thick, Visible = true })
                    end
                else
                    local o = Alloc.Get("Square")
                    o:set({ Position = Vector2.new(minX,minY), Size = Vector2.new(w,h), Color = c,
                            Thickness = State.esp_thick, Filled = false, Visible = true })
                end
            end
            if State.esp_hp then
                local f = M.clamp(e.hum.Health / math.max(e.hum.MaxHealth,1), 0, 1)
                if State.esp_hpbg then
                    local o = Alloc.Get("Square")
                    o:set({ Position = Vector2.new(minX-5,minY), Size = Vector2.new(3,h),
                            Color = Color3.new(0,0,0), Filled = true, Transparency = 0.45, Visible = true })
                end
                local o = Alloc.Get("Square")
                o:set({ Position = Vector2.new(minX-5, maxY-h*f), Size = Vector2.new(3, h*f),
                        Color = Color3.fromRGB(255, math.floor(255*(1-f)), 0), Filled = true, Visible = true })
            end
            if State.esp_name then
                local o = Alloc.Get("Text")
                o:set({ Text = e.name, Position = Vector2.new((minX+maxX)/2, minY-13), Color = c,
                        Size = 14, Center = true, Outline = true, Visible = true })
            end
            if State.esp_dist then
                local o = Alloc.Get("Text")
                o:set({ Text = M.round(e.dist,0).."м", Position = Vector2.new((minX+maxX)/2, maxY+13),
                        Color = Color3.new(1,1,1), Size = 12, Center = true, Outline = true, Visible = true })
            end
            if State.esp_tracer then
                local o = Alloc.Get("Line")
                o:set({ From = from, To = Vector2.new((minX+maxX)/2, maxY), Color = c, Thickness = 1, Visible = true })
            end
        elseif State.esp_offs then
            local sp = Cam:WorldToViewportPoint(e.root.Position)
            local v = Vector2.new(sp.X, sp.Y) - vp/2
            if v.Magnitude < 1 then v = Vector2.new(0,1) end
            local o = Alloc.Get("Text")
            o:set({ Text = "▲", Position = vp/2 + v.Unit*(math.min(vp.X,vp.Y)/2 - 24), Color = c,
                    Size = 16, Center = true, Outline = true, Visible = true })
        end
    end
end

--================================================================== MODULE: AIM ===
local Aim = {}; H.Modules.Aim = Aim
Aim.t = nil; Aim.des = nil; Aim.lastSwitch = 0; Aim.react = 0; Aim.lastFire = 0

function Aim.close()
    local best, bs = nil, State.aim_fov
    local mouse = Vector2.new(UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y)
    for _, e in ipairs(list()) do
        if not (e.kind == "p" and State.aim_team == false and e.inst.Team and e.inst.Team == LP.Team) then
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

function Aim.predict(e)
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
    if not State.aim_fp and Cam.CameraType == Enum.CameraType.Custom then
        -- работаем только от 3-го лица (от 1-го лица камера своя)
    end
    local t = Aim.close()
    if t ~= Aim.t then
        Aim.t = t
        Aim.react = State.aim_human and M.delay(State.aim_react, 25) or 0
        Aim.lastSwitch = os.clock()
    end
    if not Aim.t then Aim.des = nil return end
    if os.clock() - Aim.lastSwitch < Aim.react then
        Aim.des = Cam.CFrame
        return
    end
    local goal = CFrame.new(Cam.CFrame.Position, Aim.predict(Aim.t))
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
    local o = Alloc.Get("Circle")
    o:set({ Position = Vector2.new(UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y),
            Radius = State.aim_fov, Color = State.aim_fovcol, Thickness = 1, Filled = false,
            NumSides = 90, Visible = true })
end

--================================================================== MODULE: MOVE ==
local Move = {}; H.Modules.Move = Move
Move.fly = false; Move.noclipOn = false; Move.safe = nil; Move.lastJump = 0
Move.vert = 0

local flyBV, flyBG

function Move.SetFly(on)
    local c, hum, root = char()
    if not c then return end
    Move.fly = on
    if on then
        if State.mv_owner then pcall(function() root:SetNetworkOwner(nil) end) end
        hum.PlatformStand = true
        flyBV = Instance.new("BodyVelocity")
        flyBV.MaxForce = Vector3.new(1e9,1e9,1e9)
        flyBV.Velocity = Vector3.zero
        flyBV.Parent = root
        flyBG = Instance.new("BodyGyro")
        flyBG.MaxTorque = Vector3.new(1e9,1e9,1e9)
        flyBG.P = 1e5
        flyBG.CFrame = Cam.CFrame
        flyBG.Parent = root
    else
        if flyBV then flyBV:Destroy(); flyBV = nil end
        if flyBG then flyBG:Destroy(); flyBG = nil end
        hum.PlatformStand = false
        pcall(function() root:SetNetworkOwner(LP) end)
    end
end

function Move.SmoothTP(pos)
    local _,_,root = char()
    if not root then return end
    local a = root.Position
    local n = M.clamp(math.ceil((pos - a).Magnitude / State.mv_tpstep), 1, 90)
    task.spawn(function()
        for i = 1, n do
            if not root.Parent then return end
            root.CFrame = CFrame.new(a:Lerp(pos, i/n))
            RS.Heartbeat:Wait()
        end
    end)
end

--================================================================== MODULE: WORLD =
local World = {}; H.Modules.World = World
World.saved = nil

function World.ToggleFullbright(on)
    if on then
        if not World.saved then
            World.saved = {
                B = Lighting.Brightness, C = Lighting.ClockTime, F = Lighting.FogEnd,
                G = Lighting.GlobalShadows, E = Lighting.EnvironmentDiffuseScale,
                ES = Lighting.EnvironmentSpecularScale,
            }
        end
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
    elseif World.saved then
        Lighting.Brightness = World.saved.B
        Lighting.ClockTime  = World.saved.C
        Lighting.FogEnd     = World.saved.F
        Lighting.GlobalShadows = World.saved.G
        Lighting.EnvironmentDiffuseScale = World.saved.E
        Lighting.EnvironmentSpecularScale = World.saved.ES
        World.saved = nil
    end
end

--================================================================== MODULE: COMBAT
local Combat = {}; H.Modules.Combat = Combat
Combat.lastAtk = 0
Combat.scanCache = nil

function Combat.scan()
    if Combat.scanCache then return Combat.scanCache end
    local found = {}
    if H.Cap.Debug then
        pcall(function()
            local roots = { LP.PlayerScripts, game:GetService("ReplicatedStorage") }
            for _, r in ipairs(roots) do
                for _, d in ipairs(r:GetDescendants()) do
                    if d:IsA("ModuleScript") or d:IsA("LocalScript") then
                        local ok, mod = pcall(require, d)
                        if type(mod) == "table" then
                            for k, v in pairs(mod) do
                                if type(v) == "function" then
                                    local s = string.lower(tostring(k))
                                    if s:find("attack") or s:find("swing") or s:find("hit") or s:find("damage") then
                                        found[#found+1] = { name = k, fn = v, owner = d }
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end)
    end
    Combat.scanCache = found
    return found
end

function Combat.attack(e)
    local dir = e and (e.root.Position - Cam.CFrame.Position) or Cam.CFrame.LookVector
    local mods = Combat.scan()
    for _, f in ipairs(mods) do
        pcall(f.fn, dir)
    end
    pcall(function()
        local x, y = UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y
        VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.delay(0.04, function() pcall(function() VIM:SendMouseButtonEvent(x,y,0,false,game,0) end) end)
    end)
end

--================================================================== MODULE: VISUALS
local Vis = {}; H.Modules.Vis = Vis
local fps, fpsT, frames = 60, 0, 0

function Vis.Watermark()
    if not State.show_fps then return end
    local o = Alloc.Get("Text")
    o:set({ Text = ("HYPERION %s  •  %d fps  •  %s"):format(H.Version, fps, H.Mobile and "mobile" or "pc"),
            Position = Vector2.new(10, 12), Color = acc(), Size = 15, Visible = true })
end

function Vis.Start()
    H:loop("hypr_visuals", 0, Enum.RenderPriority.Last.Value + 2, function(dt)
        frames += 1
        if os.clock() - fpsT >= 1 then
            fps = frames; frames = 0; fpsT = os.clock()
        end
        ESP.Update()
        Aim.DrawFOV()
        Vis.Watermark()
        Alloc.Flush()
    end)
end

--================================================================== START LOOPS ===
function H.Start()
    -- AIM: пишем CFrame камеры после её обновления движком (без хуков)
    H:loop("hypr_aim", 0, Enum.RenderPriority.Camera.Value + 1, function()
        Aim.Update()
    end)
    H:loop("hypr_aimwrite", 0, Enum.RenderPriority.Camera.Value + 2, function()
        Aim.Write()
    end)

    -- TRIGGER
    H:loop("hypr_trig", 0.016, Enum.RenderPriority.Camera.Value, function()
        if not State.aim_trig then return end
        if os.clock() - Aim.lastFire < M.rand(State.aim_trig_delay, State.aim_trig_delay + 40)/1000 then return end
        local m = Vector2.new(UIS:GetMouseLocation().X, UIS:GetMouseLocation().Y)
        for _, e in ipairs(list()) do
            if not blocked(e) then
                local sp, on = Cam:WorldToViewportPoint(e.root.Position)
                if on and (Vector2.new(sp.X,sp.Y) - m).Magnitude <= State.aim_trig_fov then
                    Aim.lastFire = os.clock()
                    pcall(function()
                        local x, y = m.X, m.Y
                        VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
                        task.delay(0.045, function()
                            pcall(function() VIM:SendMouseButtonEvent(x,y,0,false,game,0) end)
                        end)
                    end)
                    break
                end
            end
        end
    end)

    -- MOVE
    H:loop("hypr_move", 0, Enum.RenderPriority.Character.Value + 1, function(dt)
        local c, hum, root = char()
        if not c then return end

        -- speed
        if State.mv_speed > 1.001 then
            if State.mv_mode == "Blend" then
                if hum.MoveDirection.Magnitude > 0 then
                    local mult = State.mv_speed
                    local des = hum.MoveDirection * (hum.WalkSpeed * mult)
                    local cur = root.AssemblyLinearVelocity
                    local tg = Vector3.new(des.X, cur.Y, des.Z)
                    root.AssemblyLinearVelocity = cur:Lerp(tg, M.clamp(dt*State.mv_accel, 0, 1))
                end
            else
                hum.WalkSpeed = 16 * State.mv_speed
            end
        elseif State.mv_mode == "WalkSpeed" then
            hum.WalkSpeed = 16
        end

        -- air control
        if State.mv_air and hum.MoveDirection.Magnitude > 0 and not grounded() then
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, v.Z*0.985)
        end

        -- infinite jump
        if State.mv_infjump and not grounded() and hum:GetState() ~= Enum.HumanoidStateType.Jumping
           and os.clock() - Move.lastJump > 0.12 then
            Move.lastJump = os.clock()
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)

    H:conn(UIS.JumpRequest, function()
        if not State.mv_infjump then return end
        local _, hum = char()
        if hum and not grounded() and os.clock() - Move.lastJump > 0.12 then
            Move.lastJump = os.clock()
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)

    H:loop("hypr_jump", 0.3, Enum.RenderPriority.Last.Value, function()
        local _, hum = char()
        if hum and math.abs(hum.JumpPower - State.mv_jump) > 0.5 then
            hum.JumpPower = State.mv_jump
        end
    end)

    -- FLY
    H:loop("hypr_fly", 0, Enum.RenderPriority.Character.Value + 2, function()
        if not Move.fly then return end
        local c, hum, root = char()
        if not c then Move.SetFly(false) return end
        local dir = hum.MoveDirection
        local v = Move.vert
        if UIS:IsKeyDown(Enum.KeyCode.Space) then v = 1 end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then v = -1 end
        local mv = dir * State.mv_flyspd + Vector3.new(0, v * State.mv_flyspd, 0)
        if mv.Magnitude > 0 then
            local n = State.aim_human and M.noise(os.clock(), 0.7)*0.02 or 0
            mv *= (1 + n)
        end
        if flyBV then flyBV.Velocity = mv end
        if flyBG then flyBG.CFrame = Cam.CFrame end
    end)

    -- NOCLIP
    H:loop("hypr_noclip", 0.1, Enum.RenderPriority.Last.Value, function()
        local c = LP.Character
        if not c then return end
        local want = State.mv_noclip
        if Move.noclipOn ~= want then
            Move.noclipOn = want
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then
                    if want then
                        if p.__hc == nil then p.__hc = p.CanCollide end
                        p.CanCollide = false
                    elseif p.__hc ~= nil then
                        p.CanCollide = p.__hc
                        p.__hc = nil
                    end
                end
            end
            if want and State.mv_owner then
                local _,_,root = char()
                if root then pcall(function() root:SetNetworkOwner(nil) end) end
            end
        end
    end)

    -- ANTI VOID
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

    -- HITBOX
    H:loop("hypr_hit", 0.25, Enum.RenderPriority.Last.Value + 1, function()
        local c = LP.Character
        if not c then return end
        local hd = c:FindFirstChild("Head")
        if hd and hd:IsA("BasePart") then
            local want = State.cb_hit and State.cb_hitsize or 2
            local s = Vector3.new(want, want, want)
            if (hd.Size - s).Magnitude > 0.05 then hd.Size = s end
        end
    end)

    -- AUTO ATTACK
    H:loop("hypr_atk", 0.05, Enum.RenderPriority.Last.Value, function()
        if not State.cb_atk then return end
        if os.clock() - Combat.lastAtk < State.cb_delay/1000 then return end
        local _,_,root = char()
        if not root then return end
        for _, e in ipairs(list()) do
            if e.dist <= State.cb_range then
                Combat.lastAtk = os.clock()
                Combat.attack(e)
                break
            end
        end
    end)

    -- FULLBRIGHT / FOG
    H:Bind("w_fullbright", function(v) World.ToggleFullbright(v) end)
    H:Bind("w_fog", function(v) Lighting.FogEnd = v and 300 or (World.saved and World.saved.F or 100000) end)
    H:Bind("mv_fly", function(v) Move.SetFly(v) end)

    -- респаун
    H:conn(LP.CharacterAdded, function(c)
        Move.noclipOn = false
        Move.safe = nil
        if Move.fly then
            task.wait(0.5)
            H.Set("mv_fly", false)
            task.wait(0.1)
            H.Set("mv_fly", true)
        end
        if State.mv_noclip then
            task.wait(0.5)
            H.Set("mv_noclip", false)
            task.wait(0.1)
            H.Set("mv_noclip", true)
        end
    end)

    Vis.Start()
end

--================================================================== MENU ==========
local gui, win, side, content, tabs, pages, selectTab
local tabOrder = 0

local function winSize()
    local v = Cam.ViewportSize
    if H.Mobile then
        return UDim2.fromOffset(math.floor(v.X*0.94), math.floor(v.Y*0.78))
    end
    return UDim2.fromOffset(560, 400)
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

local API = {}
H.API = API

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

local function reg(page, key, widget)
    WReg[key] = WReg[key] or {}
    WReg[key].widget = widget
end

function API.Toggle(page, key, label)
    local w = wToggle(page.frame, key, label, page:next())
    reg(page, key, w); return w
end
function API.Slider(page, key, label, mn, mx, dec)
    local w = wSlider(page.frame, key, label, mn, mx, dec or 0, page:next())
    reg(page, key, w); return w
end
function API.Drop(page, key, label, opts)
    local w = wDrop(page.frame, key, label, opts, page:next())
    reg(page, key, w); return w
end
function API.Key(page, key, label, ec)
    meta[key] = { kind = "keybind", ec = ec or "KeyCode" }
    local w = wKey(page.frame, key, label, page:next(), ec)
    reg(page, key, w); return w
end
function API.Input(page, key, label)
    local w = wInput(page.frame, key, label, page:next())
    reg(page, key, w); return w
end
function API.Color(page, key, label)
    local w = wColor(page.frame, key, label, page:next())
    reg(page, key, w); return w
end
function API.Button(page, label, fn) return wButton(page.frame, label, page:next(), fn) end
function API.Text(page, str) return wText(page.frame, str, page:next()) end

local function buildWindow()
    gui = rootGui("HYPERION")
    win = mk("Frame", { AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5,0,0.5,0),
        Size = winSize(), BackgroundColor3 = TH.bg, BorderSizePixel = 0 }, gui)
    cor(win,8); stk(win, TH.ln, 1)

    local head = mk("Frame", { Size = UDim2.new(0,0,0,36), BackgroundColor3 = TH.bg2, BorderSizePixel = 0 }, win)
    head.Size = UDim2.new(1,0,0,36)
    cor(head,8)
    mk("Frame", { Size = UDim2.new(0,10,0,26), Position = UDim2.new(0,0,1,0),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0 }, head)
    mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0,12,0,0), Size = UDim2.new(0,180,1,0),
        Font = Enum.Font.GothamBlack, TextSize = H.Mobile and 16 or 15, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = TH.tx, Text = "HYPERION" }, head)
    mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0,86,0,0), Size = UDim2.new(1,-150,1,0),
        Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = TH.sub, Text = "silent mobile • hook-free" }, head)
    local close = mk("TextButton", { AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-8,0.5,0),
        Size = UDim2.fromOffset(24,24), BackgroundColor3 = TH.bg3, BorderSizePixel = 0, Text = "✕",
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = TH.sub, AutoButtonColor = false }, head)
    cor(close,4)

    side = mk("Frame", { Position = UDim2.new(0,0,0,36), Size = UDim2.new(0, H.Mobile and 96 or 110, 1,-36),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0 }, win)
    pd(side, 8,8,8,8)
    mk("UIListLayout", { Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder }, side)

    content = mk("Frame", { Position = UDim2.new(0, H.Mobile and 96 or 110, 0, 36),
        Size = UDim2.new(1, H.Mobile and -96 or -110, 1,-36), BackgroundTransparency = 1 }, win)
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

    -- drag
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

    -- перестройка размера при повороте экрана
    H:conn(Cam:GetPropertyChangedSignal("ViewportSize"), function()
        if not (win and win.Parent) then return end
        win.Size = winSize()
    end)

    selectTab(1)
end

--================================================================== MOBILE BTN ====
local mob, mobPad, mobUp, mobDown
local mDrag, mMoved, mInp, mPos

local function uiSize()
    local s = gui.AbsoluteSize
    if s.X <= 0 or s.Y <= 0 then return Cam.ViewportSize end
    return s
end

local function clampPos(x,y)
    local s = uiSize()
    local sz = mob.AbsoluteSize
    return M.clamp(x, 6, math.max(6, s.X - sz.X - 6)), M.clamp(y, 6, math.max(6, s.Y - sz.Y - 6))
end

local function buildMobile()
    local vs = uiSize()
    local size = State.mob_size

    mob = mk("TextButton", { Name = "HYPR_MOB", Active = true, AutoButtonColor = false,
        Size = UDim2.fromOffset(size, size),
        Position = UDim2.fromOffset(vs.X - size - 16, vs.Y*0.40),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0, Text = "", ZIndex = 999 }, gui)
    cor(mob, 999)
    local ring = stk(mob, acc(), 1.5)

    local ic = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1,0,1,0),
        Font = Enum.Font.GothamBlack, TextSize = size*0.42, Text = "☰",
        TextColor3 = TH.tx, ZIndex = 1000 }, mob)

    local pad = mk("Frame", { Visible = false, AnchorPoint = Vector2.new(1,1),
        Position = UDim2.new(1, -10, 1, -10), Size = UDim2.fromOffset(52, 112),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0, ZIndex = 998 }, gui)
    cor(pad, 10); stk(pad, TH.ln, 1)
    mobPad = pad

    local function mkBtn(txt, cb)
        local b = mk("TextButton", { Size = UDim2.new(1,-12,0,46), Position = UDim2.new(0,6,0,6),
            BackgroundColor3 = TH.bg3, BorderSizePixel = 0, Text = txt, Font = Enum.Font.GothamBlack,
            TextSize = 20, TextColor3 = TH.tx, AutoButtonColor = false, ZIndex = 999 }, pad)
        cor(b, 8)
        H:conn(b.InputBegan, function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                cb(1)
            end
        end)
        H:conn(b.InputEnded, function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                cb(0)
            end
        end)
        return b
    end
    mobUp = mkBtn("▲", function(v) Move.vert = v end)
    local dn = mkBtn("▼", function(v) Move.vert = -v end)
    dn.Position = UDim2.new(0,6,0,58)

    -- tap = открыть/закрыть меню, drag = перенести
    H:conn(mob.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
        and i.UserInputType ~= Enum.UserInputType.Touch then return end
        mDrag = true; mMoved = false; mInp = i.Position; mPos = mob.Position
        mob.BackgroundColor3 = TH.bg3
    end)
    H:conn(UIS.InputChanged, function(i)
        if not mDrag then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement
        and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = i.Position - mInp
        if d.Magnitude > 7 then mMoved = true end
        local x = mPos.X.Offset + d.X
        local y = mPos.Y.Offset + d.Y
        local cx, cy = clampPos(x, y)
        mob.Position = UDim2.fromOffset(cx, cy)
    end)
    H:conn(UIS.InputEnded, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1
        and i.UserInputType ~= Enum.UserInputType.Touch then return end
        if not mDrag then return end
        mDrag = false
        mob.BackgroundColor3 = TH.bg2
        if not mMoved then
            win.Visible = not win.Visible
            Notify.Send("HYPERION", win.Visible and "меню открыто" or "меню закрыто", 1.1)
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
    H:Bind("ui_accent", function(c)
        if ring and ring.Parent then ring.Color = c end
    end)
    H:Bind("mob_btn", function(v)
        if not (mob and mob.Parent) then return end
        mob.Visible = v
        if not v then pad.Visible = false end
    end)

    -- пад для Fly виден только на телефоне при включённом полёте
    H:loop("hypr_pad", 0.25, Enum.RenderPriority.Last.Value + 5, function()
        if not (pad and pad.Parent) then return end
        pad.Visible = H.Mobile and State.mob_btn and State.mv_fly
    end)
end

--================================================================== HOTKEYS =======
H:conn(UIS.InputBegan, function(i, gp)
    if gp then return end
    local function hit(key)
        local k = State[key]
        return k ~= nil and (i.KeyCode == k or i.UserInputType == k)
    end
    if hit("menu_key") then
        win.Visible = not win.Visible
    end
    if hit("key_fly") then
        H.Set("mv_fly", not State.mv_fly)
        Notify.Send("Fly", State.mv_fly and "вкл" or "выкл", 1.2)
    end
    if hit("key_noclip") then
        H.Set("mv_noclip", not State.mv_noclip)
        Notify.Send("Noclip", State.mv_noclip and "вкл" or "выкл", 1.2)
    end
    if hit("key_aim") then
        H.Set("aim_on", not State.aim_on)
        Notify.Send("Aim", State.aim_on and "вкл" or "выкл", 1.2)
    end
end)

--================================================================== CONTENT =======
local function buildContent()
    -- Combat
    local p1 = API.Tab("Combat")
    API.Header(p1, "Aimbot")
    API.Toggle(p1, "aim_on", "Включить aim")
    API.Toggle(p1, "aim_vis", "Проверка стен")
    API.Toggle(p1, "aim_team", "Только враги (по команде)")
    API.Toggle(p1, "aim_head", "Приоритет головы")
    API.Toggle(p1, "aim_fp", "Работать в 1-м лице")
    API.Slider(p1, "aim_fov", "FOV", 10, 600, 0)
    API.Toggle(p1, "aim_fovdraw", "Рисовать FOV")
    API.Color (p1, "aim_fovcol", "Цвет FOV")
    API.Slider(p1, "aim_smooth", "Smoothing", 0.01, 1, 2)
    API.Toggle(p1, "aim_falloff", "Затухание по FOV")

    API.Header(p1, "Человеческость")
    API.Toggle(p1, "aim_human", "Humanize")
    API.Slider(p1, "aim_amp", "Шум", 0, 8, 1)
    API.Slider(p1, "aim_freq", "Частота шума", 0.05, 4, 2)
    API.Slider(p1, "aim_react", "Реакция (мс)", 0, 300, 0)

    API.Header(p1, "Предсказание")
    API.Toggle(p1, "aim_pred", "Лаг-компенсация")
    API.Slider(p1, "aim_lead", "Lead", 0, 0.5, 2)
    API.Toggle(p1, "aim_grav", "Гравитация")

    API.Header(p1, "Trigger")
    API.Toggle(p1, "aim_trig", "Triggerbot")
    API.Slider(p1, "aim_trig_delay", "Задержка (мс)", 0, 400, 0)
    API.Slider(p1, "aim_trig_fov", "FOV триггера", 0, 200, 0)

    API.Header(p1, "Атака")
    API.Toggle(p1, "cb_atk", "Авто-атака")
    API.Slider(p1, "cb_range", "Радиус", 1, 200, 0)
    API.Slider(p1, "cb_delay", "Задержка (мс)", 0, 1000, 0)
    API.Toggle(p1, "cb_hit", "Расширить хитбокс")
    API.Slider(p1, "cb_hitsize", "Размер головы", 0.5, 20, 1)

    -- Visuals
    local p2 = API.Tab("Visuals")
    API.Header(p2, "Основное")
    API.Toggle(p2, "esp_on", "Включить ESP")
    API.Toggle(p2, "esp_players", "Игроки")
    API.Toggle(p2, "esp_npcs", "NPC / модели")
    API.Input (p2, "esp_filter", "Фильтр NPC")
    API.Slider(p2, "esp_maxdist", "Дистанция", 50, 10000, 0)

    API.Header(p2, "Элементы")
    API.Toggle(p2, "esp_box", "Бокс")
    API.Toggle(p2, "esp_corner", "Углы вместо бокса")
    API.Slider(p2, "esp_thick", "Толщина", 1, 4, 0)
    API.Toggle(p2, "esp_name", "Имя")
    API.Toggle(p2, "esp_dist", "Дистанция")
    API.Toggle(p2, "esp_hp", "HP-бар")
    API.Toggle(p2, "esp_hpbg", "Фон HP")
    API.Toggle(p2, "esp_tracer", "Трассер")
    API.Drop  (p2, "esp_tr_org", "Откуда трассер", {"Bottom","Mouse","Center","Top"})
    API.Toggle(p2, "esp_offs", "Стрелка за экраном")
    API.Toggle(p2, "esp_team", "Цвет команды")
    API.Toggle(p2, "esp_rain", "Радуга")

    -- Movement
    local p3 = API.Tab("Move")
    API.Header(p3, "Скорость")
    API.Slider(p3, "mv_speed", "Множитель", 0.1, 8, 2)
    API.Drop  (p3, "mv_mode", "Режим", {"Blend","WalkSpeed"})
    API.Slider(p3, "mv_accel", "Ускорение", 1, 60, 0)
    API.Toggle(p3, "mv_air", "Контроль в воздухе")
    API.Slider(p3, "mv_jump", "Jump power", 0, 300, 0)
    API.Toggle(p3, "mv_infjump", "Бесконечный прыжок")

    API.Header(p3, "Полёт / Noclip")
    API.Toggle(p3, "mv_fly", "Fly")
    API.Slider(p3, "mv_flyspd", "Скорость полёта", 5, 600, 0)
    API.Toggle(p3, "mv_owner", "Забрать network owner")
    API.Toggle(p3, "mv_noclip", "Noclip")

    API.Header(p3, "Утилиты")
    API.Toggle(p3, "mv_antivoid", "Anti-void")
    API.Slider(p3, "void_y", "Уровень пустоты", -1000, 0, 0)
    API.Slider(p3, "mv_tpstep", "Шаг телепорта", 4, 200, 0)
    API.Button(p3, "Телепорт за камеру (60)", function()
        local _,_,root = char()
        if root then Move.SmoothTP(root.Position + Cam.CFrame.LookVector*60) end
    end)
    API.Button(p3, "Сбросить скорость", function()
        H.Set("mv_speed", 1)
        local _, hum = char()
        if hum then hum.WalkSpeed = 16 end
    end)

    -- World
    local p4 = API.Tab("World")
    API.Header(p4, "Окружение")
    API.Toggle(p4, "w_fullbright", "Fullbright")
    API.Toggle(p4, "w_fog", "Убрать туман")

    -- Settings
    local p5 = API.Tab("Settings")
    API.Header(p5, "Интерфейс")
    API.Color (p5, "ui_accent", "Акцент")
    API.Key   (p5, "menu_key", "Клавиша меню", "KeyCode")
    API.Toggle(p5, "show_fps", "Водяной знак")
    API.Header(p5, "Мобильная кнопка")
    API.Toggle(p5, "mob_btn", "Показывать кнопку")
    API.Slider(p5, "mob_size", "Размер", 40, 100, 0)
    API.Slider(p5, "mob_opac", "Прозрачность", 0.1, 1, 2)

    API.Header(p5, "Горячие клавиши")
    API.Key(p5, "key_aim", "Aim", "KeyCode")
    API.Key(p5, "key_fly", "Fly", "KeyCode")
    API.Key(p5, "key_noclip", "Noclip", "KeyCode")

    API.Header(p5, "Конфиг")
    API.Button(p5, "Сохранить", function()
        local ok,e = CFG.Save("cfg")
        Notify.Send("Config", ok and "сохранено" or tostring(e))
    end)
    API.Button(p5, "Загрузить", function()
        local ok,e = CFG.Load("cfg")
        Notify.Send("Config", ok and "загружено" or tostring(e))
    end)
    API.Button(p5, "Сбросить всё", function()
        for k,v in pairs(Defaults) do H.Set(k, v) end
        Notify.Send("Config", "значения сброшены")
    end)

    API.Header(p5, "Инфо")
    API.Text(p5, "Executor: "..H.Executor)
    API.Text(p5, "Хуки: отключены (0 patched metatables)")
    API.Text(p5, "Устройство: "..(H.Mobile and "mobile" or "pc"))
    API.Text(p5, "Drawing: "..tostring(H.Cap.Drawing).."  FileIO: "..tostring(H.Cap.FileIO))

    selectTab(1)
end

--================================================================== INIT ==========
Notify.Init()

RGui = mk("Folder", { Name = "HYPERION_RENDER" }, CG)
if not RGui.Parent then
    RGui.Parent = LP:WaitForChild("PlayerGui")
end

H.Start()
buildWindow()
buildContent()
buildMobile()

H:Bind("mob_opac", function() end)
if mob then mob.BackgroundTransparency = 1 - State.mob_opac end

H.Ready = true
Notify.Send("HYPERION "..H.Version, H.Mobile and "тап по кнопке ☰ открывает меню" or "Insert — открыть меню", 4)

--================================================================== UNLOAD =======
function H.Unload()
    H.Ready = false
    for _, n in pairs(H.Loops) do pcall(function() RS:UnbindFromRenderStep(n) end) end
    for _, c in ipairs(H.Conns) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    H.Loops = {}
    Alloc.Flush()
    pcall(function() RGui:Destroy() end)
    pcall(function() gui:Destroy() end)
    pcall(function() nGui:Destroy() end)
    pcall(function() World.ToggleFullbright(false) end)
    pcall(function() if Move.fly then Move.SetFly(false) end end)
    pcall(function()
        local c = LP.Character
        if c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.__hc ~= nil then p.CanCollide = p.__hc; p.__hc = nil end
            end
        end
    end)
    getgenv().HYPERION = nil
    print("[HYPERION] выгружен")
end
