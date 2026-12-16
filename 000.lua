--[[ HYP v3.3 - hook-free, mobile, ESP-safe ]]
if type(getgenv) ~= "function" then return error("нужен executor") end
if getgenv().HYPERION and HYPERION.Unload then pcall(HYPERION.Unload) end

local PL  = game:GetService("Players")
local RS  = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS  = game:GetService("TweenService")
local VIM = game:GetService("VirtualInputManager")
local Lit = game:GetService("Lighting")
local CG  = game:GetService("CoreGui")
local WS  = workspace
local LP  = PL.LocalPlayer
local Cam = WS.CurrentCamera
local PG  = LP:WaitForChild("PlayerGui")

local HY = { Ver = "3.3", Ready = false, Loops = {}, Conns = {}, Mods = {} }
getgenv().HYPERION = HY
getgenv().HY = HY

HY.Cap = {
    Draw = (function() local o,v = pcall(function() return Drawing and Drawing.new end) return o and v ~= nil end)(),
    File = (function() local o = pcall(function()
               return type(writefile)=="function" and type(readfile)=="function" end) return o end)(),
}

--==================== MATH ====================
local M = {}
function M.c(x,a,b) return x < a and a or (x > b and b or x) end
function M.rr(a,b) return a + math.random()*(b-a) end
function M.rnd(x,n) local p = 10^(n or 0) return math.floor(x*p+0.5)/p end
function M.no(t,f) return (math.noise(t*(f or 1))*2 - 1) end

--==================== CORE ====================
function HY:conn(sig, fn)
    local c = sig:Connect(function(...)
        local ok, e = pcall(fn, ...)
        if not ok then warn("[HY] "..tostring(e)) end
    end)
    table.insert(HY.Conns, c)
    return c
end

function HY:loop(name, dt, prio, fn)
    if self.Loops[name] then return end
    local acc, err = 0, 0
    self.Loops[name] = true
    RS:BindToRenderStep(name, prio, function(d)
        acc = acc + d
        if acc < dt then return end
        acc = 0
        local ok, e = pcall(fn, d)
        if not ok then
            err = err + 1
            if err >= 40 then
                RS:UnbindFromRenderStep(name)
                HY.Loops[name] = nil
                warn("[HY] "..name.." off: "..tostring(e))
            end
        elseif err > 0 then err = err - 1 end
    end)
end

--==================== STATE ===================
local S = {}
function HY.Set(k, v)
    if S[k] == nil then return end
    S[k] = v
    local r = HY._r and HY._r[k]
    if r then
        if r.w then pcall(r.w, v) end
        if r.c then pcall(r.c, v) end
    end
end
function HY.Get(k) return S[k] end
function HY.Bind(k, fn)
    HY._r = HY._r or {}
    HY._r[k] = HY._r[k] or {}
    HY._r[k].c = fn
end

local function D(k, v) S[k] = v end
D("acc", Color3.fromRGB(150,95,255))
D("fps_on", false)
D("mob_btn", true)
D("rend_core", true)
D("esp_delay", 6)

-- ESP: выключено по умолчанию
D("esp_on", false)     D("esp_box", true)     D("esp_hp", true)
D("esp_hpbg", false)   D("esp_name", false)   D("esp_dist", false)
D("esp_tracer", false) D("esp_offs", false)   D("esp_team", true)
D("esp_rain", false)   D("esp_npcs", false)
D("esp_maxdist", 900)  D("esp_thick", 1)      D("esp_hz", 25)

D("aim_on", false)     D("aim_fov", 110)      D("aim_fovdraw", true)
D("aim_smooth", 0.18)  D("aim_fall", true)    D("aim_hum", true)
D("aim_amp", 1.3)      D("aim_react", 55)     D("aim_pred", false)
D("aim_lead", 0.10)    D("aim_vis", true)     D("aim_head", true)
D("aim_team", false)

D("trig_on", false)    D("trig_fov", 28)      D("trig_delay", 250)
D("trig_burst", 2)

D("mv_speed", 1)       D("mv_blend", true)    D("mv_accel", 16)
D("mv_air", false)     D("mv_jump", 0)        D("mv_infj", false)
D("mv_fly", false)     D("mv_flyspd", 60)     D("mv_owner", false)
D("mv_noclip", false)  D("mv_void", false)    D("void_y", -80)

D("cb_hit", false)     D("cb_hitsize", 3.5)   D("cb_atk", false)
D("cb_range", 18)      D("cb_delay", 130)

D("w_bright", false)   D("w_fog", false)
D("ab_on", false)      D("ab_chat", true)     D("ab_idle", true)
D("ab_chatgap", 120)   D("ab_movgap", 60)

--==================== THEME ===================
local TH = {
    bg = Color3.fromRGB(16,16,20), bg2 = Color3.fromRGB(22,22,27),
    bg3 = Color3.fromRGB(30,30,37), ln = Color3.fromRGB(44,44,54),
    tx = Color3.new(1,1,1), sub = Color3.fromRGB(150,150,164),
}
local ROW = 38
local MOB = (UIS.TouchEnabled and Cam.ViewportSize.X < 900) or Cam.ViewportSize.X < 720
HY.MOB = MOB

local function cor(p, r) local c = Instance.new("UICorner",p) c.CornerRadius = UDim.new(0,r or 6) return c end
local function stk(p, c, t) local s = Instance.new("UIStroke",p) s.Color = c or TH.ln s.Thickness = t or 1 return s end
local function mk(cl, pr, pa)
    local i = Instance.new(cl)
    for k,v in pairs(pr or {}) do i[k] = v end
    i.Parent = pa
    return i
end
local function newGui(name, parent)
    local g = Instance.new("ScreenGui")
    g.Name = name g.ResetOnSpawn = false g.DisplayOrder = 100
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    g.Parent = parent or PG
    return g
end

--==================== NOTIFY ==================
local nG = newGui("HY_N")
nG.DisplayOrder = 90
local nL = mk("Frame", { BackgroundTransparency=1, AnchorPoint=Vector2.new(1,0),
    Position=UDim2.new(1,-10,0,10), Size=UDim2.new(0, MOB and 180 or 230, 0, 400) }, nG)
mk("UIListLayout", { VerticalAlignment=Enum.VerticalAlignment.Top,
    Padding=UDim.new(0,5), SortOrder=Enum.SortOrder.LayoutOrder }, nL)

local function notify(t, x, d)
    if not nL.Parent then return end
    local f = mk("Frame", { Size=UDim2.new(1,0,0,44),
        BackgroundColor3=Color3.fromRGB(20,20,25), BorderSizePixel=0 }, nL)
    cor(f,6)
    mk("Frame", { Size=UDim2.new(0,3,1,0), BackgroundColor3=S.acc, BorderSizePixel=0 }, f)
    mk("TextLabel", { BackgroundTransparency=1, Position=UDim2.new(0,10,0,4),
        Size=UDim2.new(1,-18,0,16), Font=Enum.Font.GothamBold, TextSize=13,
        TextColor3=TH.tx, TextXAlignment=Enum.TextXAlignment.Left, Text=t }, f)
    mk("TextLabel", { BackgroundTransparency=1, Position=UDim2.new(0,10,0,20),
        Size=UDim2.new(1,-18,0,20), Font=Enum.Font.Gotham, TextSize=11,
        TextColor3=TH.sub, TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left, Text=x or "" }, f)
    task.delay(d or 2.5, function() if f.Parent then f:Destroy() end end)
end
HY.Notify = notify

--==================== RENDER POOL =============
-- Все объекты создаются ОДИН раз при загрузке (Prefill).
-- В бою: только Visible / Position / Color. Никакого Instance.new.
local RGui = newGui("HY_R", S.rend_core and CG or PG)
local Pool = { free = {}, live = {}, made = 0 }
HY.Pool = Pool

local function makeShape()
    local f = mk("Frame", { BorderSizePixel=0, BackgroundColor3=Color3.new(1,1,1) }, RGui)
    local s = stk(f, Color3.new(1,1,1), 1)
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    local cn = cor(f, 6)
    local filled = false
    return { set = function(_, p)
        if p.Position then f.Position = UDim2.fromOffset(p.Position.X, p.Position.Y) end
        if p.Size then f.Size = UDim2.fromOffset(math.max(p.Size.X,1), math.max(p.Size.Y,1)) end
        if p.Radius then
            f.Size = UDim2.fromOffset(p.Radius*2, p.Radius*2)
            cn.CornerRadius = UDim.new(1,0)
        end
        if p.Color then f.BackgroundColor3 = p.Color s.Color = p.Color end
        if p.Thickness then s.Thickness = p.Thickness end
        if p.Filled ~= nil then
            filled = p.Filled
            f.BackgroundTransparency = filled and (p.Transparency or 0) or 1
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

local function makeText()
    local f = mk("TextLabel", { BackgroundTransparency=1, Size=UDim2.fromOffset(300,14),
        Font=Enum.Font.GothamMedium, TextColor3=Color3.new(1,1,1),
        AnchorPoint=Vector2.new(0.5,0.5), BorderSizePixel=0 }, RGui)
    stk(f, Color3.new(0,0,0), 2.4)
    return { set = function(_, p)
        if p.Position then f.Position = UDim2.fromOffset(p.Position.X, p.Position.Y) end
        if p.Size then f.TextSize = p.Size end
        if p.Color then f.TextColor3 = p.Color end
        if p.Text then f.Text = tostring(p.Text) end
        if p.Center then f.TextXAlignment = Enum.TextXAlignment.Center end
        if p.Visible ~= nil then f.Visible = p.Visible end
    end }
end

local function renderNew(kind)
    if HY.Cap.Draw then
        local o, d = pcall(function() return Drawing.new(kind) end)
        if o and d then
            return { set = function(_, p)
                for k,v in pairs(p) do
                    pcall(function() if d[k] ~= nil then d[k] = v end end)
                end
            end }
        end
    end
    if kind == "Text" then return makeText() end
    return makeShape()
end

function Pool.get(kind)
    local p = Pool.free[kind]
    if not p then p = {} Pool.free[kind] = p end
    local o = table.remove(p)
    if not o then
        if Pool.made >= 130 then return nil end
        o = renderNew(kind)
        Pool.made = Pool.made + 1
    end
    Pool.live[kind] = Pool.live[kind] or {}
    local L = Pool.live[kind]
    L[#L+1] = o
    return o
end

function Pool.flush()
    for kind, list in pairs(Pool.live) do
        local p = Pool.free[kind] or {}
        Pool.free[kind] = p
        for i = #list, 1, -1 do
            local o = table.remove(list, i)
            pcall(function() o:set({ Visible = false }) end)
            p[#p+1] = o
        end
    end
    Pool.live = {}
end

-- пред-создание: всё в момент инжекта, а не в бою
function Pool.prefill(kind, n)
    local p = Pool.free[kind]
    if not p then p = {} Pool.free[kind] = p end
    for _ = 1, n do
        local o = renderNew(kind)
        pcall(function() o:set({ Visible = false }) end)
        p[#p+1] = o
        Pool.made = Pool.made + 1
    end
end

HY.ReparentRender = function()
    pcall(function()
        RGui.Parent = S.rend_core and CG or PG
    end)
end

--==================== WIDGETS =================
local WReg = {}
HY._r = WReg
local wconns = {}

local function rowOf(par, label, order)
    local r = mk("Frame", { BackgroundColor3=TH.bg3, Size=UDim2.new(1,0,0,ROW),
        BorderSizePixel=0, LayoutOrder=order }, par)
    cor(r,5)
    mk("TextLabel", { BackgroundTransparency=1, Position=UDim2.new(0,10,0,0),
        Size=UDim2.new(1,-108,1,0), Font=Enum.Font.GothamMedium, TextSize=13,
        TextColor3=TH.tx, TextXAlignment=Enum.TextXAlignment.Left, Text=label }, r)
    return r
end

local function wToggle(par, key, label, order)
    local r = rowOf(par, label, order)
    local bx = mk("Frame", { AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-10,0.5,0),
        Size=UDim2.fromOffset(36,19), BackgroundColor3=TH.bg, BorderSizePixel=0 }, r)
    cor(bx,9)
    local dt = mk("Frame", { AnchorPoint=Vector2.new(0,0.5), Position=UDim2.new(0,2,0.5,0),
        Size=UDim2.fromOffset(15,15), BackgroundColor3=Color3.fromRGB(95,95,106),
        BorderSizePixel=0 }, bx)
    cor(dt,7)
    local function rend(v)
        TS:Create(bx, TweenInfo.new(0.13), { BackgroundColor3 = v and S.acc or TH.bg }):Play()
        TS:Create(dt, TweenInfo.new(0.13), {
            Position = UDim2.new(0, v and 19 or 2, 0.5, 0),
            BackgroundColor3 = v and Color3.new(1,1,1) or Color3.fromRGB(95,95,106),
        }):Play()
    end
    rend(S[key])
    table.insert(wconns, r.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            HY.Set(key, not S[key])
        end
    end))
    return rend
end

local function wSlider(par, key, label, mn, mx, dec, order)
    local r = rowOf(par, label, order)
    local vl = mk("TextLabel", { BackgroundTransparency=1, AnchorPoint=Vector2.new(1,0.5),
        Position=UDim2.new(1,-12,0.5,0), Size=UDim2.fromOffset(50,18),
        Font=Enum.Font.GothamBold, TextSize=12, TextColor3=S.acc,
        TextXAlignment=Enum.TextXAlignment.Right, Text="" }, r)
    local tr = mk("Frame", { AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-68,0.5,0),
        Size=UDim2.fromOffset(62,4), BackgroundColor3=TH.bg, BorderSizePixel=0 }, r)
    cor(tr,2)
    local fl = mk("Frame", { Size=UDim2.fromScale(0,1), BackgroundColor3=S.acc, BorderSizePixel=0 }, tr)
    cor(fl,2)
    local function rend(v)
        vl.Text = (key == "mv_jump" and v == 0) and "game" or tostring(v)
        fl.Size = UDim2.fromScale(M.c((v-mn)/math.max(mx-mn, 0.001), 0, 1), 1)
    end
    rend(S[key])
    local drag = false
    local function apply(inp)
        local rel = M.c((inp.Position.X - tr.AbsolutePosition.X)/math.max(tr.AbsoluteSize.X,1), 0, 1)
        HY.Set(key, M.rnd(mn + (mx-mn)*rel, dec))
    end
    table.insert(wconns, tr.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            drag = true apply(i)
        end
    end))
    table.insert(wconns, UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch) then apply(i) end
    end))
    table.insert(wconns, UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end))
    return rend
end

local function wButton(par, label, order, fn)
    local b = mk("TextButton", { BackgroundColor3=TH.bg3, Size=UDim2.new(1,0,0,ROW),
        BorderSizePixel=0, Font=Enum.Font.GothamMedium, TextSize=13, TextColor3=TH.tx,
        Text=label, AutoButtonColor=false, LayoutOrder=order }, par)
    cor(b,5)
    table.insert(wconns, b.Activated:Connect(function()
        local ok, e = pcall(fn)
        if not ok then notify("Ошибка", tostring(e)) end
    end))
    return b
end

--==================== HELPERS =================
local function getChar()
    local c = LP.Character
    if not c then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart or c:FindFirstChildWhichIsA("BasePart")
    if h and r then return c, h, r end
    return nil
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.IgnoreWater = true

local function isGround()
    local _, _, r = getChar()
    if not r then return nil end
    rp.FilterDescendantsInstances = { LP.Character }
    return WS:Raycast(r.Position, Vector3.new(0,-5.5,0), rp)
end

local function hasVis(e)
    if not S.aim_vis then return false end
    rp.FilterDescendantsInstances = { LP.Character, Cam }
    local o = Cam.CFrame.Position
    local res = WS:Raycast(o, e.r.Position - o, rp)
    if not res then return false end
    return res.Instance:FindFirstAncestorOfClass("Model") ~= e.c
end

--==================== PRESERVE ================
local Pr = { jp = nil, ws = nil, head = nil, ready = false }
function Pr.capture()
    local c, h = getChar()
    if not h then return end
    Pr.jp = h.JumpPower
    Pr.ws = h.WalkSpeed
    Pr.ready = true
    if c then
        local hd = c:FindFirstChild("Head")
        if hd then Pr.head = hd.Size end
    end
end

--==================== SUSPICION ===============
local Sus = { sp = 0, tp = 0, fr = 0, last = nil }
function Sus.tick(dt)
    local _, _, r = getChar()
    if not r then return end
    local base = Pr.ws or 16
    local lim = S.mv_blend and (base*1.35) or (base*math.max(S.mv_speed,1))
    local hz = Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude
    if hz > lim*1.3 then Sus.sp = Sus.sp + dt else Sus.sp = math.max(0, Sus.sp - dt*0.5) end
    if Sus.last and (r.Position - Sus.last).Magnitude > 45*dt + 8 then Sus.tp = Sus.tp + 1 end
    Sus.last = r.Position
    if r.AssemblyLinearVelocity.Y < -400 then Sus.fr = Sus.fr + dt end
end
function Sus.score()
    return math.floor(Sus.sp*6 + Sus.tp*12 + Sus.fr*3)
end

--==================== ESP =====================
local ESP = {}
HY.Mods.ESP = ESP
local geo = {}
ESP.started = false

function ESP.list()
    local out = {}
    local cp = Cam.CFrame.Position
    for _, p in ipairs(PL:GetPlayers()) do
        if p ~= LP then
            local c = p.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            local r = c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
            if c and h and r and h.Health > 0 then
                local d = (r.Position - cp).Magnitude
                if d <= S.esp_maxdist then
                    out[#out+1] = { pl=p, c=c, h=h, r=r, n=p.DisplayName, d=d, k="p" }
                end
            end
        end
    end
    if S.esp_npcs then
        for _, m in ipairs(WS:GetChildren()) do
            if m ~= LP.Character then
                local h = m:FindFirstChildOfClass("Humanoid")
                local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
                if h and r and h.Health > 0 then
                    local d = (r.Position - cp).Magnitude
                    if d <= S.esp_maxdist then
                        out[#out+1] = { pl=nil, c=m, h=h, r=r, n=m.Name, d=d, k="n" }
                    end
                end
            end
        end
    end
    return out
end

function ESP.update()
    if not (S.esp_on and ESP.started) then return end
    local vp = Cam.ViewportSize
    for _, e in ipairs(ESP.list()) do
        local col
        if S.esp_rain then
            col = Color3.fromHSV((os.clock()*0.06 + e.d*0.001) % 1, 0.7, 1)
        elseif e.k == "p" then
            col = (S.esp_team and e.pl.Team) and e.pl.Team.Color or Color3.fromRGB(235,80,80)
        else
            col = Color3.fromRGB(255,205,70)
        end

        local g = geo[e.c]
        if not g or (os.clock() - g.t) > 0.5 then
            local ok, sz = pcall(function() return e.c:GetBoundingBox() end)
            if ok and sz then geo[e.c] = { half = sz*0.5, t = os.clock() } g = geo[e.c] end
        end
        if g then
            local pp = e.r.Position
            local hx, hy = g.half.X, g.half.Y
            local s1 = Cam:WorldToViewportPoint(Vector3.new(pp.X-hx, pp.Y+hy, pp.Z))
            local s2 = Cam:WorldToViewportPoint(Vector3.new(pp.X+hx, pp.Y+hy, pp.Z))
            local s3 = Cam:WorldToViewportPoint(Vector3.new(pp.X+hx, pp.Y-hy, pp.Z))
            local s4 = Cam:WorldToViewportPoint(Vector3.new(pp.X-hx, pp.Y-hy, pp.Z))

            if s1.Z > 0 or s2.Z > 0 or s3.Z > 0 or s4.Z > 0 then
                local x1 = math.min(s1.X, s4.X)
                local x2 = math.max(s2.X, s3.X)
                local y1 = math.min(s1.Y, s2.Y)
                local y2 = math.max(s3.Y, s4.Y)

                if S.esp_box then
                    local o = Pool.get("Square")
                    if o then o:set({ Position=Vector2.new(x1,y1), Size=Vector2.new(x2-x1, y2-y1),
                        Color=col, Thickness=S.esp_thick, Filled=false, Visible=true }) end
                end
                if S.esp_hp then
                    local f = M.c(e.h.Health / math.max(e.h.MaxHealth,1), 0, 1)
                    if S.esp_hpbg then
                        local o = Pool.get("Square")
                        if o then o:set({ Position=Vector2.new(x1-5,y1), Size=Vector2.new(3, y2-y1),
                            Color=Color3.new(0,0,0), Filled=true, Visible=true }) end
                    end
                    local o = Pool.get("Square")
                    if o then o:set({ Position=Vector2.new(x1-5, y2-(y2-y1)*f), Size=Vector2.new(3, (y2-y1)*f),
                        Color=Color3.fromRGB(255, math.floor(255*(1-f)), 0), Filled=true, Visible=true }) end
                end
                if S.esp_name then
                    local o = Pool.get("Text")
                    if o then o:set({ Text=e.n, Position=Vector2.new((x1+x2)/2, y1-13),
                        Color=col, Size=14, Center=true, Visible=true }) end
                end
                if S.esp_dist then
                    local o = Pool.get("Text")
                    if o then o:set({ Text=tostring(math.floor(e.d + 0.5)).."m",
                        Position=Vector2.new((x1+x2)/2, y2+13), Color=Color3.new(1,1,1),
                        Size=12, Center=true, Visible=true }) end
                end
                if S.esp_tracer then
                    local o = Pool.get("Line")
                    if o then o:set({ From=Vector2.new(vp.X/2, vp.Y), To=Vector2.new((x1+x2)/2, y2),
                        Color=col, Thickness=1, Visible=true }) end
                end
            elseif S.esp_offs then
                local sp = Cam:WorldToViewportPoint(pp)
                local v = Vector2.new(sp.X, sp.Y) - vp/2
                if v.Magnitude < 1 then v = Vector2.new(0,1) end
                local o = Pool.get("Text")
                if o then o:set({ Text="^", Position=vp/2 + v.Unit*(math.min(vp.X,vp.Y)/2 - 24),
                    Color=col, Size=16, Center=true, Visible=true }) end
            end
        end
    end
end

--==================== AIM =====================
local Aim = {}
HY.Mods.Aim = Aim
Aim.t = nil Aim.des = nil Aim.sw = 0 Aim.react = 0

function Aim.best()
    local best = nil
    local bestScore = S.aim_fov
    local loc = UIS:GetMouseLocation()
    local ms = Vector2.new(loc.X, loc.Y)
    for _, e in ipairs(ESP.list()) do
        local friendly = (e.k == "p" and S.aim_team and e.pl.Team and e.pl.Team == LP.Team)
        if not friendly and not hasVis(e) then
            local sp, on = Cam:WorldToViewportPoint(e.r.Position)
            if on then
                local sc = (Vector2.new(sp.X, sp.Y) - ms).Magnitude
                if S.aim_head then
                    local hd = e.c:FindFirstChild("Head")
                    if hd then
                        local p2 = Cam:WorldToViewportPoint(hd.Position)
                        local sc2 = (Vector2.new(p2.X, p2.Y) - ms).Magnitude - 8
                        if sc2 < sc then sc = sc2 end
                    end
                end
                if sc < bestScore then
                    bestScore = sc
                    best = e
                end
            end
        end
    end
    return best
end

function Aim.pred(e)
    local lead = S.aim_lead
    if S.aim_pred then
        local ping = 0.1
        pcall(function() ping = LP:GetNetworkPing() end)
        lead = M.c(lead + ping/2, 0, 0.4)
    end
    local p = e.r.Position
    if S.aim_pred then
        p = p + e.r.AssemblyLinearVelocity * lead
        p = p - Vector3.new(0, 0.5*WS.Gravity*lead*lead, 0)
    end
    return p
end

function Aim.update()
    if not S.aim_on then
        Aim.des = nil Aim.t = nil
        return
    end
    local t = Aim.best()
    if t ~= Aim.t then
        Aim.t = t
        Aim.sw = os.clock()
        Aim.react = S.aim_hum and M.rr(0, S.aim_react)/1000 or 0
    end
    if not Aim.t then Aim.des = nil return end
    if os.clock() - Aim.sw < Aim.react then
        Aim.des = Cam.CFrame
        return
    end
    local goal = CFrame.new(Cam.CFrame.Position, Aim.pred(Aim.t))
    local a = 1
    if S.aim_fall then
        local sp = Cam:WorldToViewportPoint(Aim.t.r.Position)
        local loc = UIS:GetMouseLocation()
        local d = (Vector2.new(sp.X, sp.Y) - Vector2.new(loc.X, loc.Y)).Magnitude
        a = M.c(1 - d/S.aim_fov, 0.15, 1)
    end
    local k = M.c(1 - S.aim_smooth, 0.02, 1)
    local bl = Cam.CFrame:Lerp(goal, k + (1-k)*a)
    if S.aim_hum then
        bl = bl * CFrame.Angles(0, math.rad(M.no(os.clock(), 0.7) * S.aim_amp), 0)
    end
    Aim.des = bl
end

function Aim.drawFov()
    if not (S.aim_fovdraw and (S.aim_on or S.trig_on)) then return end
    local o = Pool.get("Circle")
    local loc = UIS:GetMouseLocation()
    if o then
        o:set({ Position=Vector2.new(loc.X, loc.Y), Radius=S.aim_fov, Color=S.acc,
            Thickness=1, Filled=false, NumSides=64, Visible=true })
    end
end

--==================== TRIGGER =================
local Trig = {}
HY.Mods.Trig = Trig
Trig.next = 0
Trig.left = 0

local function clickMouse(x, y)
    pcall(function()
        VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.delay(0.04, function()
            pcall(function() VIM:SendMouseButtonEvent(x, y, 0, false, game, 0) end)
        end)
    end)
end

function Trig.update()
    if not S.trig_on then
        Trig.next = 0 Trig.left = 0
        return
    end
    local now = os.clock()
    if now < Trig.next then return end
    local loc = UIS:GetMouseLocation()
    local m2 = Vector2.new(loc.X, loc.Y)
    for _, e in ipairs(ESP.list()) do
        if not hasVis(e) then
            local sp, on = Cam:WorldToViewportPoint(e.r.Position)
            if on and (Vector2.new(sp.X, sp.Y) - m2).Magnitude <= S.trig_fov then
                if Trig.left <= 0 then Trig.left = S.trig_burst end
                Trig.left = Trig.left - 1
                clickMouse(loc.X, loc.Y)
                Sus.fr = Sus.fr + 1
                Trig.next = now + (S.trig_delay + M.rr(0, S.trig_delay*0.4))/1000
                return
            end
        end
    end
    Trig.left = 0
end

--==================== MOVE ====================
local Mv = {}
HY.Mods.Move = Mv
Mv.fly = false Mv.clip = false Mv.vert = 0 Mv.safe = nil Mv.own = nil
local fBV, fBG

function Mv.takeOwner()
    if not S.mv_owner then return end
    local _, _, r = getChar()
    if not r then return end
    pcall(function()
        if Mv.own == nil then Mv.own = r:GetNetworkOwner() end
        r:SetNetworkOwner(nil)
    end)
end

function Mv.giveOwner()
    if Mv.own == nil then return end
    local _, _, r = getChar()
    if r then pcall(function() r:SetNetworkOwner(Mv.own) end) end
    Mv.own = nil
end

function Mv.setFly(on)
    local c, h, r = getChar()
    if not c then return end
    Mv.fly = on
    if on then
        Mv.takeOwner()
        h.PlatformStand = true
        fBV = Instance.new("BodyVelocity")
        fBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        fBV.Velocity = Vector3.zero
        fBV.Parent = r
        fBG = Instance.new("BodyGyro")
        fBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
        fBG.P = 1e5
        fBG.CFrame = Cam.CFrame
        fBG.Parent = r
    else
        if fBV then fBV:Destroy() fBV = nil end
        if fBG then fBG:Destroy() fBG = nil end
        h.PlatformStand = false
        Mv.giveOwner()
    end
end

function Mv.setClip(on)
    local c = LP.Character
    if not c then return end
    Mv.clip = on
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then
            if on then
                if p.__hc == nil then p.__hc = p.CanCollide end
                p.CanCollide = false
            elseif p.__hc ~= nil then
                p.CanCollide = p.__hc
                p.__hc = nil
            end
        end
    end
    if on then Mv.takeOwner() else Mv.giveOwner() end
end

function Mv.tpTo(pos)
    local _, _, r = getChar()
    if not r then return end
    local a = r.Position
    local n = M.c(math.ceil((pos - a).Magnitude / 24), 1, 100)
    task.spawn(function()
        for i = 1, n do
            if not r.Parent then return end
            r.CFrame = CFrame.new(a:Lerp(pos, i/n))
            RS.Heartbeat:Wait()
        end
    end)
end

--==================== WORLD ===================
local Wd = {}
HY.Mods.World = Wd
Wd.sv = nil
function Wd.apply(on)
    if on then
        if not Wd.sv then
            Wd.sv = { b = Lit.Brightness, c = Lit.ClockTime, f = Lit.FogEnd, g = Lit.GlobalShadows }
        end
        Lit.Brightness = 2 Lit.ClockTime = 14 Lit.FogEnd = 100000 Lit.GlobalShadows = false
    elseif Wd.sv then
        Lit.Brightness = Wd.sv.b Lit.ClockTime = Wd.sv.c
        Lit.FogEnd = Wd.sv.f Lit.GlobalShadows = Wd.sv.g
        Wd.sv = nil
    end
end

--==================== COMBAT ==================
local Cb = {}
HY.Mods.Cb = Cb
Cb.last = 0 Cb.cache = nil
function Cb.scan()
    if Cb.cache then return Cb.cache end
    Cb.cache = {}
    pcall(function()
        local n = 0
        for _, d in ipairs(LP.PlayerScripts:GetDescendants()) do
            if n > 120 then return end
            if d:IsA("ModuleScript") then
                n = n + 1
                local ok, mod = pcall(require, d)
                if type(mod) == "table" then
                    for k, v in pairs(mod) do
                        if type(v) == "function" then
                            local s = string.lower(tostring(k))
                            if s:find("attack") or s:find("hit") or s:find("swing") then
                                Cb.cache[#Cb.cache+1] = v
                            end
                        end
                    end
                end
            end
        end
    end)
    return Cb.cache
end
function Cb.attack(e)
    local dir = e and (e.r.Position - Cam.CFrame.Position) or Cam.CFrame.LookVector
    for _, f in ipairs(Cb.scan()) do pcall(f, dir) end
    local loc = UIS:GetMouseLocation()
    clickMouse(loc.X, loc.Y)
end

--==================== ANTIBAN =================
local AB = {}
HY.Mods.AB = AB
AB.lc = 0 AB.lm = 0 AB.lj = 0 AB.inj = false
AB.chChecked = false AB.legacy = nil AB.ch = nil
AB.phr = { "go next","gg","nice","ok","wait","lag?","hmm","close","wp","again","yo","brb" }

function AB.findChat()
    if AB.chChecked then return end
    pcall(function()
        local ev = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
        if ev then AB.legacy = ev:FindFirstChild("SayMessageRequest") end
    end)
    pcall(function()
        local t = game:GetService("TextChatService")
        if not t or t.ChatVersion ~= Enum.ChatVersion.TextChatService then return end
        for _, c in ipairs(t.TextChannels) do
            local n = string.lower(c.Name)
            if n == "all" or string.find(n, "default") or string.find(n, "chat") then
                AB.ch = c
                return
            end
        end
        if #t.TextChannels > 0 then AB.ch = t.TextChannels[1] end
    end)
    AB.chChecked = true
end

function AB.say(t)
    AB.findChat()
    pcall(function()
        if AB.legacy then
            AB.legacy:FireServer(t, "All")
        elseif AB.ch then
            if AB.ch.TextChatAsync then AB.ch:TextChatAsync(t)
            elseif AB.ch.TextChannel then AB.ch.TextChannel:TextChat(t) end
        end
    end)
    AB.lc = os.clock()
end
HY.Say = AB.say

local function tapKey(k, hold)
    AB.inj = true
    pcall(function() VIM:SendKeyEvent(true, k, false, game) end)
    task.delay(hold or 0.12, function()
        pcall(function() VIM:SendKeyEvent(false, k, false, game) end)
        task.delay(0.3, function() AB.inj = false end)
    end)
end

local WALK = { Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D }

function AB.tick()
    if not S.ab_on then return end
    if S.ab_chat and os.clock() - AB.lc > S.ab_chatgap then
        AB.say(AB.phr[math.random(#AB.phr)])
    end
    if S.ab_idle then
        local c, h = getChar()
        if not c then return end
        if not isGround() then return end
        if h.MoveDirection.Magnitude > 0.05 then return end
        if os.clock() - AB.lm > S.ab_movgap then
            AB.lm = os.clock()
            tapKey(WALK[math.random(4)], M.rr(0.1, 0.28))
        end
        if os.clock() - AB.lj > math.max(S.ab_movgap*4, 30) and math.random() > 0.7 then
            AB.lj = os.clock()
            tapKey(Enum.KeyCode.Space, 0.08)
        end
    end
end

--==================== LOOPS ===================
local Vis = { fps = 60, fr = 0, ft = 0, acc = 0 }

function HY.Start()
    HY:loop("aim", 0, Enum.RenderPriority.Camera.Value + 1, function()
        if S.aim_on then Aim.update() end
    end)
    HY:loop("aimw", 0, Enum.RenderPriority.Camera.Value + 2, function()
        if S.aim_on and Aim.des then Cam.CFrame = Aim.des end
    end)
    HY:loop("trig", 0.02, Enum.RenderPriority.Camera.Value, function()
        if S.trig_on then Trig.update() end
    end)

    HY:loop("mv", 0, Enum.RenderPriority.Character.Value + 1, function(dt)
        local need = (S.mv_speed > 1.001) or (not S.mv_blend and Pr.ws) or S.mv_air or S.mv_infj
        if not need then return end
        local c, h, r = getChar()
        if not (c and h) then return end
        local base = Pr.ws or 16
        if S.mv_speed > 1.001 then
            if not S.mv_blend then
                local want = base * S.mv_speed
                if math.abs(h.WalkSpeed - want) > 0.01 then h.WalkSpeed = want end
            else
                if h.MoveDirection.Magnitude > 0 then
                    local des = h.MoveDirection * (base * S.mv_speed)
                    local cur = r.AssemblyLinearVelocity
                    r.AssemblyLinearVelocity = cur:Lerp(
                        Vector3.new(des.X, cur.Y, des.Z), M.c(dt*S.mv_accel, 0, 1))
                end
            end
        elseif not S.mv_blend and Pr.ws then
            if math.abs(h.WalkSpeed - Pr.ws) > 0.01 then h.WalkSpeed = Pr.ws end
        end
        if S.mv_air and h.MoveDirection.Magnitude > 0 and not isGround() then
            local v = r.AssemblyLinearVelocity
            r.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, v.Z * 0.995)
        end
        if S.mv_infj and not isGround() and h:GetState() ~= Enum.HumanoidStateType.Jumping then
            h:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)

    -- fly-цикл живёт только при включённом полёте
    HY:loop("fly", 0, Enum.RenderPriority.Character.Value + 2, function()
        if not Mv.fly then return end
        local c, h = getChar()
        if not c then Mv.setFly(false) return end
        local v = Mv.vert
        if UIS:IsKeyDown(Enum.KeyCode.Space) then v = 1 end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then v = -1 end
        local mv = h.MoveDirection * S.mv_flyspd + Vector3.new(0, v * S.mv_flyspd, 0)
        if fBV then fBV.Velocity = mv end
        if fBG then fBG.CFrame = Cam.CFrame end
        if pad and pad.Parent then pad.Visible = MOB and S.mob_btn end
    end)

    HY:loop("keep", 0.5, Enum.RenderPriority.Last.Value, function()
        if not (S.mv_jump > 0 or S.cb_hit or Mv.clip ~= S.mv_noclip) then return end
        if not Pr.ready then return end
        local _, h = getChar()
        if h and S.mv_jump > 0 then
            if math.abs(h.JumpPower - S.mv_jump) > 0.5 then h.JumpPower = S.mv_jump end
        end
        local c = LP.Character
        local hd = c and c:FindFirstChild("Head")
        if hd and S.cb_hit and Pr.head then
            local w = Vector3.new(S.cb_hitsize, S.cb_hitsize, S.cb_hitsize)
            if (hd.Size - w).Magnitude > 0.05 then hd.Size = w end
        end
        if Mv.clip ~= S.mv_noclip then Mv.setClip(S.mv_noclip) end
    end)

    HY:loop("void", 0.4, Enum.RenderPriority.Character.Value + 3, function()
        if not S.mv_void then return end
        local _, _, r = getChar()
        if not r then return end
        if isGround() and r.Position.Y > S.void_y then
            Mv.safe = r.CFrame
        elseif r.Position.Y < S.void_y then
            Mv.tpTo((Mv.safe or r.CFrame).Position)
        end
    end)

    HY:loop("atk", 0.05, Enum.RenderPriority.Last.Value, function()
        if not S.cb_atk then return end
        if os.clock() - Cb.last < S.cb_delay/1000 then return end
        local _, _, r = getChar()
        if not r then return end
        for _, e in ipairs(ESP.list()) do
            if e.d <= S.cb_range then
                Cb.last = os.clock()
                Cb.attack(e)
                break
            end
        end
    end)

    HY:loop("ab", 1, Enum.RenderPriority.Last.Value + 6, function()
        if S.ab_on then AB.tick() end
    end)

    HY:loop("vis", 0, Enum.RenderPriority.Last.Value + 2, function(dt)
        if not (S.esp_on or S.aim_on or S.trig_on or S.fps_on) then
            Pool.flush()
            return
        end
        Vis.fr = Vis.fr + 1
        if os.clock() - Vis.ft >= 1 then
            Vis.fps = Vis.fr Vis.fr = 0 Vis.ft = os.clock()
        end
        Sus.tick(dt)
        Vis.acc = Vis.acc + dt
        if Vis.acc >= 1/math.max(S.esp_hz, 5) then
            Vis.acc = 0
            ESP.update()
        end
        Aim.drawFov()
        if S.fps_on then
            local o = Pool.get("Text")
            if o then
                o:set({
                    Text = "HY "..HY.Ver.."  "..Vis.fps.."fps  sus "..Sus.score(),
                    Position = Vector2.new(12, 14),
                    Color = S.acc, Size = 14, Visible = true,
                })
            end
        end
        Pool.flush()
    end)

    HY.Bind("mv_fly", function(v)
        Mv.setFly(v)
        if pad and pad.Parent then pad.Visible = v and MOB and S.mob_btn end
    end)
    HY.Bind("w_bright", function(v) Wd.apply(v) end)
    HY.Bind("w_fog", function(v)
        if v then Lit.FogEnd = 300
        elseif Wd.sv then Lit.FogEnd = Wd.sv.f end
    end)
    HY.Bind("rend_core", function() HY.ReparentRender() end)
    HY.Bind("mob_btn", function(v)
        if pad and pad.Parent and not Mv.fly then pad.Visible = false end
        if mob then mob.Visible = v end
    end)
end

--==================== RESPAWN ==================
HY:conn(LP.CharacterAdded, function(c)
    Pr.ready = false
    task.delay(0.6, function()
        local h = c:FindFirstChildOfClass("Humanoid")
        if h then
            Pr.jp = h.JumpPower
            Pr.ws = h.WalkSpeed
            Pr.ready = true
        end
        local hd = c:FindFirstChild("Head")
        if hd then Pr.head = hd.Size end
        Mv.safe = nil
        if Mv.fly then
            Mv.setFly(false)
            task.wait(0.1)
            Mv.setFly(true)
        end
    end)
end)

--==================== TABS =====================
local TABS = {
    { n = "ESP", i = {
        { "b", "esp_on", "ESP" },
        { "b", "esp_box", "Box" },
        { "b", "esp_hp", "HP bar" },
        { "b", "esp_hpbg", "HP fon" },
        { "b", "esp_name", "Imya" },
        { "b", "esp_dist", "Distanca" },
        { "b", "esp_tracer", "Tracer" },
        { "b", "esp_offs", "Strelka" },
        { "b", "esp_team", "Cvet komandy" },
        { "b", "esp_rain", "Raduga" },
        { "b", "esp_npcs", "NPC" },
        { "s", "esp_hz", "Chastota ESP", 5, 60, 0 },
        { "s", "esp_maxdist", "Distanca", 50, 3000, 0 },
        { "s", "esp_thick", "Tolshina", 1, 4, 0 },
    }},
    { n = "AIM", i = {
        { "b", "aim_on", "AIM" },
        { "b", "aim_head", "Prioritet golovy" },
        { "b", "aim_team", "Tolko vragi" },
        { "b", "aim_vis", "Proverka sten" },
        { "b", "aim_fovdraw", "Risovat FOV" },
        { "b", "aim_fall", "Zatuhanie" },
        { "b", "aim_hum", "Humanize" },
        { "b", "aim_pred", "Lag-kompensacia" },
        { "s", "aim_fov", "FOV", 10, 600, 0 },
        { "s", "aim_smooth", "Smooth", 0.01, 1, 2 },
        { "s", "aim_amp", "Shum", 0, 8, 1 },
        { "s", "aim_react", "Reakcia ms", 0, 300, 0 },
        { "s", "aim_lead", "Lead", 0, 0.5, 2 },
    }},
    { n = "TRIG", i = {
        { "b", "trig_on", "TRIGGERBOT" },
        { "s", "trig_fov", "FOV", 0, 200, 0 },
        { "s", "trig_delay", "Zaderzhka ms", 50, 800, 0 },
        { "s", "trig_burst", "Klikov v serii", 1, 5, 0 },
    }},
    { n = "MOVE", i = {
        { "b", "mv_fly", "FLY" },
        { "b", "mv_noclip", "Noclip" },
        { "b", "mv_blend", "Legit (velocity)" },
        { "b", "mv_air", "Kontrol v vozduhe" },
        { "b", "mv_infj", "Beskon pryzhok" },
        { "b", "mv_void", "Anti-void" },
        { "b", "mv_owner", "Network owner" },
        { "s", "mv_speed", "Skorost", 0.1, 8, 2 },
        { "s", "mv_accel", "Uskorenie", 1, 60, 0 },
        { "s", "mv_jump", "JumpPower 0=game", 0, 300, 0 },
        { "s", "mv_flyspd", "Skorost polyota", 5, 600, 0 },
        { "s", "void_y", "Void Y", -1000, 0, 0 },
    }},
    { n = "OTHER", i = {
        { "b", "cb_hit", "Hitbox" },
        { "s", "cb_hitsize", "Size golovy", 0.5, 20, 1 },
        { "b", "cb_atk", "Auto-atak" },
        { "s", "cb_range", "Radius", 1, 200, 0 },
        { "s", "cb_delay", "Zaderzhka ms", 0, 1000, 0 },
        { "b", "w_bright", "Fullbright" },
        { "b", "w_fog", "Ubrat tum" },
        { "b", "ab_on", "Anti-ban sloy" },
        { "b", "ab_chat", "Chat" },
        { "b", "ab_idle", "Idle dvizhenie" },
        { "b", "fps_on", "Vodyanoy znak" },
        { "b", "mob_btn", "Knopka menu" },
        { "b", "rend_core", "Render v CoreGui" },
        { "s", "esp_delay", "Zaderzhka ESP (s)", 0, 30, 0 },
    }},
}

--==================== MENU (LAZY) ==============
local gui, win, tabs, pages, selectTab

function HY.BuildMenu()
    if win then return end
    gui = newGui("HY_M")
    local vs = Cam.ViewportSize
    win = mk("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = MOB and UDim2.fromOffset(math.floor(vs.X*0.95), math.floor(vs.Y*0.8))
                    or UDim2.fromOffset(520, 380),
        BackgroundColor3 = TH.bg, BorderSizePixel = 0,
    }, gui)
    cor(win, 8)
    stk(win, TH.ln, 1)

    local head = mk("Frame", { Size = UDim2.new(1,0,0,34),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0 }, win)
    cor(head, 8)
    mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0,12,0,0),
        Size = UDim2.new(1,-50,1,0), Font = Enum.Font.GothamBlack, TextSize = 15,
        TextColor3 = TH.tx, TextXAlignment = Enum.TextXAlignment.Left,
        Text = "HYP v"..HY.Ver }, head)

    local cb = mk("TextButton", { AnchorPoint = Vector2.new(1,0.5),
        Position = UDim2.new(1,-8,0.5,0), Size = UDim2.fromOffset(26,24),
        BackgroundColor3 = TH.bg3, BorderSizePixel = 0, Text = "X",
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = TH.sub,
        AutoButtonColor = false }, head)
    cor(cb, 4)
    table.insert(wconns, cb.Activated:Connect(function() if win then win.Visible = false end end))

    local side = mk("Frame", { Position = UDim2.new(0,0,0,34), Size = UDim2.new(0, 78, 1, -34),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0 }, win)
    mk("UIListLayout", { Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder }, side)
    local sdp = Instance.new("UIPadding", side)
    sdp.PaddingTop = UDim.new(0,8) sdp.PaddingBottom = UDim.new(0,8)
    sdp.PaddingLeft = UDim.new(0,6) sdp.PaddingRight = UDim.new(0,6)

    local content = mk("Frame", { Position = UDim2.new(0,78,0,34),
        Size = UDim2.new(1,-78,1,-34), BackgroundTransparency = 1 }, win)
    local cdp = Instance.new("UIPadding", content)
    cdp.PaddingTop = UDim.new(0,8) cdp.PaddingBottom = UDim.new(0,8)
    cdp.PaddingLeft = UDim.new(0,8) cdp.PaddingRight = UDim.new(0,8)

    tabs = {} pages = {}
    selectTab = function(idx)
        for i, t in ipairs(tabs) do
            t.b.BackgroundColor3 = (i == idx) and TH.bg3 or TH.bg2
            t.b.TextColor3 = (i == idx) and TH.tx or TH.sub
        end
        for i, p in ipairs(pages) do p.Visible = (i == idx) end
    end

    for ti, td in ipairs(TABS) do
        local tb = mk("TextButton", { Size = UDim2.new(1,0,0,ROW-8),
            BackgroundColor3 = TH.bg2, BorderSizePixel = 0,
            Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = TH.sub,
            Text = td.n, AutoButtonColor = false, LayoutOrder = ti }, side)
        cor(tb, 4)

        local pg = mk("ScrollingFrame", { BackgroundTransparency = 1,
            Size = UDim2.new(1,0,1,0), BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = S.acc,
            CanvasSize = UDim2.new(0,0,0,0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false }, content)
        mk("UIListLayout", { Padding = UDim.new(0,5), SortOrder = Enum.SortOrder.LayoutOrder }, pg)

        tabs[#tabs+1] = { b = tb }
        pages[#pages+1] = pg
        table.insert(wconns, tb.Activated:Connect(function() selectTab(ti) end))

        local ord = 0
        for _, it in ipairs(td.i) do
            ord = ord + 1
            local rend
            if it[1] == "b" then
                rend = wToggle(pg, it[2], it[3], ord)
            else
                rend = wSlider(pg, it[2], it[3], it[4], it[5], it[6], ord)
            end
            WReg[it[2]] = { w = rend }
        end

        if ti == 1 then
            ord = ord + 1
            wButton(pg, "Skinut vse", ord, function()
                if Mv.fly then Mv.setFly(false) end
                if Mv.clip then Mv.setClip(false) end
                Mv.giveOwner() Wd.apply(false) Pr.capture()
                notify("Reset", "vse skinuto")
            end)
        end
    end
    selectTab(1)

    local drag, ds, dp
    table.insert(wconns, head.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            drag = true ds = i.Position dp = win.Position
        end
    end))
    table.insert(wconns, UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - ds
            if win then win.Position = UDim2.new(dp.X.Scale, dp.X.Offset + d.X, dp.Y.Scale, dp.Y.Offset + d.Y) end
        end
    end))
    table.insert(wconns, UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end))
end

--==================== MOBILE BUTTON ============
local mob, pad

local function buildMobBtn()
    local vs = Cam.ViewportSize
    local sz = 58
    mob = mk("TextButton", {
        Active = true, AutoButtonColor = false,
        Size = UDim2.fromOffset(sz, sz),
        Position = UDim2.fromOffset(vs.X - sz - 14, vs.Y*0.38),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0, Text = "", ZIndex = 999,
    }, gui)
    cor(mob, math.floor(sz/2))
    stk(mob, S.acc, 2)
    mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1,0,1,0),
        Font = Enum.Font.GothamBlack, TextSize = 26, Text = "\226\137\132",
        TextColor3 = TH.tx, ZIndex = 1000 }, mob)

    pad = mk("Frame", { Visible = false, AnchorPoint = Vector2.new(1,1),
        Position = UDim2.new(1,-10,1,-10), Size = UDim2.fromOffset(52,108),
        BackgroundColor3 = TH.bg2, BorderSizePixel = 0, ZIndex = 998 }, gui)
    cor(pad, 10)
    stk(pad, TH.ln, 1)

    local function padBtn(txt, y, fn)
        local b = mk("TextButton", { Size = UDim2.new(1,-12,0,44),
            Position = UDim2.new(0,6,0,y), BackgroundColor3 = TH.bg3,
            BorderSizePixel = 0, Text = txt, Font = Enum.Font.GothamBlack,
            TextSize = 20, TextColor3 = TH.tx, AutoButtonColor = false, ZIndex = 999 }, pad)
        cor(b, 8)
        table.insert(wconns, b.Activated:Connect(function() fn(1) end))
        table.insert(wconns, b.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.Touch
            or i.UserInputType == Enum.UserInputType.MouseButton1 then fn(0) end
        end))
    end
    padBtn("+", 6,  function(v) Mv.vert = v end)
    padBtn("-", 58, function(v) Mv.vert = -v end)

    local moved = false
    local dragging = false
    local startPos, startOff = nil, nil

    table.insert(wconns, mob.Activated:Connect(function()
        if moved then moved = false return end
        HY.BuildMenu()
        if win then win.Visible = not win.Visible end
    end))

    table.insert(wconns, mob.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.Touch
        and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        dragging = true moved = false
        startPos = i.Position startOff = mob.Position
    end))
    table.insert(wconns, UIS.InputChanged:Connect(function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.Touch
        and i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local d = i.Position - startPos
        if d.Magnitude > 8 then moved = true end
        local v = Cam.ViewportSize
        local s2 = mob.AbsoluteSize
        mob.Position = UDim2.fromOffset(
            M.c(startOff.X.Offset + d.X, 6, math.max(6, v.X - s2.X - 6)),
            M.c(startOff.Y.Offset + d.Y, 6, math.max(6, v.Y - s2.Y - 6)))
    end))
    table.insert(wconns, UIS.InputEnded:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.Touch
        and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        dragging = false
    end))

    HY.Menu = function(state)
        HY.BuildMenu()
        if state == nil then if win then win.Visible = not win.Visible end
        else if win then win.Visible = state end end
    end
end

--==================== HOTKEYS ==================
table.insert(wconns, UIS.InputBegan:Connect(function(i, gp)
    if gp or AB.inj then return end
    if i.KeyCode == Enum.KeyCode.K then
        HY.Set("aim_on", not S.aim_on)
        notify("AIM", S.aim_on and "on" or "off", 1)
    elseif i.KeyCode == Enum.KeyCode.F then
        HY.Set("mv_fly", not S.mv_fly)
        notify("FLY", S.mv_fly and "on" or "off", 1)
    elseif i.KeyCode == Enum.KeyCode.X then
        HY.Set("mv_noclip", not S.mv_noclip)
        notify("CLIP", S.mv_noclip and "on" or "off", 1)
    elseif i.KeyCode == Enum.KeyCode.T then
        HY.Set("trig_on", not S.trig_on)
        notify("TRIG", S.trig_on and "on" or "off", 1)
    elseif i.KeyCode == Enum.KeyCode.E then
        HY.Set("esp_on", not S.esp_on)
        notify("ESP", S.esp_on and "on" or "off", 1)
    end
end))

--==================== INIT =====================
Pr.capture()

-- предзаполняем пул СЕЙЧАС, чтобы в бою не было Instance.new
if not HY.Cap.Draw then
    Pool.prefill("Square", 40)
    Pool.prefill("Text", 24)
    Pool.prefill("Line", 8)
    Pool.prefill("Circle", 2)
end

HY.Start()

gui = newGui("HY_M")
buildMobBtn()

HY.Ready = true
notify("HYP "..HY.Ver, "Knopka = menu | E = ESP", 3)

-- ESP включается с задержкой: окно серверной проверки проходит чисто
task.delay(S.esp_delay, function()
    ESP.started = true
    if S.esp_on then
        notify("ESP", "gotov (zaderzhka proshla)", 2)
    end
end)

--==================== UNLOAD ===================
function HY.Unload()
    HY.Ready = false
    for n in pairs(HY.Loops) do
        pcall(function() RS:UnbindFromRenderStep(n) end)
    end
    HY.Loops = {}
    for _, c in ipairs(HY.Conns) do pcall(function() c:Disconnect() end) end
    for _, c in ipairs(wconns) do pcall(function() c:Disconnect() end) end
    Pool.flush()
    if Mv.fly then Mv.setFly(false) end
    if Mv.clip then Mv.setClip(false) end
    Mv.giveOwner()
    Wd.apply(false)
    local c, h = getChar()
    if h then
        if Pr.jp then h.JumpPower = Pr.jp end
        if Pr.ws then h.WalkSpeed = Pr.ws end
    end
    if c and Pr.head then
        local hd = c:FindFirstChild("Head")
        if hd then hd.Size = Pr.head end
    end
    pcall(function() RGui:Destroy() end)
    pcall(function() if gui then gui:Destroy() end end)
    pcall(function() nG:Destroy() end)
    getgenv().HYPERION = nil
    getgenv().HY = nil
    print("[HY] unloaded")
end
