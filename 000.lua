--[[==================================================================================
                        H Y P E R I O N   //   S I L E N T
              hook-free client: 0 patched metatables, 0 hooked globals
     detect surface -> Guard tab. property writes / remote rate / physics anomalies.
===================================================================================]]

if type(getgenv) ~= "function" then return error("[HYPERION] нужен executor") end
if getgenv().HYPERION and type(getgenv().HYPERION.Unload) == "function" then pcall(getgenv().HYPERION.Unload) end

--================================================================== CORE ===========
local H = {
    Version = "1.0-SILENT",
    NoHooks = true,          -- жёстко: в этом билде хуки не используются нигде
    Modules = {}, Conns = {}, Loops = {}, Errs = {},
    Ready = false,
}
getgenv().HYPERION = H

local Players = game:GetService("Players")
local RS      = game:GetService("RunService")
local UIS     = game:GetService("UserInputService")
local TS      = game:GetService("TweenService")
local HS      = game:GetService("HttpService")
local CG      = game:GetService("CoreGui")

local LP     = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- capabilities (хуки намеренно НЕ используются — только для отчёта)
H.Cap = {
    Drawing = (function() local o,v = pcall(function() return Drawing and Drawing.new end) return o and v ~= nil end)(),
    FileIO  = (function() return type(writefile)=="function" and type(readfile)=="function"
                            and type(isfile)=="function" and type(makefolder)=="function" end)(),
    Debug   = (function() local o = pcall(function() return debug and debug.getconstants end) return o end)(),
    ScriptFn= (function() return type(getscriptinfo)=="function" or type(getscriptfunction)=="function" end)(),
    Reg     = (function() local o,v = pcall(function() return debug and debug.getregistry and debug.getregistry() end) return o and type(v)=="table" end)(),
}
local okEx, ex = pcall(function() return identifyexecutor and identifyexecutor() or "unknown" end)
H.Executor = okEx and tostring(ex) or "unknown"

-- соединения (только RBX-сигналы — метатаблицы не трогаем)
function H:conn(sig, fn)
    local c = sig:Connect(function(...)
        local ok, e = pcall(fn, ...)
        if not ok then warn("[HYPERION] conn: "..tostring(e)) end
    end)
    table.insert(H.Conns, c)
    return c
end

-- кадрový цикл с предохранителем: модуль гаснет сам, а не роняет клиент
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

--================================================================== MATH ===========
local M = {}
H.Math = M
function M.clamp(x,a,b) return x < a and a or (x > b and b or x) end
function M.lerp(a,b,t) return a + (b-a)*t end
function M.round(x,n) local p = 10^(n or 0) return math.floor(x*p + 0.5)/p end
function M.rand(a,b) return a + math.random()*(b-a) end
function M.noise(t,f) return (math.noise(t*(f or 1)) * 2 - 1) end
function M.normal(mu,sd)
    local u = math.max(math.random(), 1e-9)
    return mu + sd*math.sqrt(-2*math.log(u))*math.cos(2*math.pi*math.random())
end
function M.delay(base,spread) return math.abs(M.normal(base or 60, spread or 25))/1000 end
function M.v2(x,y) return Vector2.new(x,y) end

--================================================================== CONFIG =========
local CFG = { data = {}, meta = {}, path = "HYPERION" }
H.Config = CFG
local D = function(k,v,kind,a,b) CFG.data[k]=v; CFG.meta[k]={kind=kind or type(v),a=a,b=b} end
function CFG:Get(k) return self.data[k] end
function CFG:Set(k,v) if self.data[k] ~= nil then self.data[k]=v end if self.OnChange then self.OnChange(k,v) end end

-- aim
D("aim_on",false,"bool");            D("aim_write",true,"bool")
D("aim_fov",110,"slider",10,600);    D("aim_fovdraw",true,"bool")
D("aim_fovcol",Color3.fromRGB(150,95,255),"color")
D("aim_smooth",0.18,"slider",0.01,1);D("aim_falloff",true,"bool")
D("aim_human",true,"bool");          D("aim_noise_amp",1.3,"slider",0,8)
D("aim_noise_freq",0.7,"slider",0.05,4); D("aim_react",55,"slider",0,300)
D("aim_pred",true,"bool");           D("aim_lead",0.10,"slider",0,0.5)
D("aim_gravfix",true,"bool");        D("aim_vis",true,"bool")
D("aim_friendly",false,"bool");      D("aim_headpri",true,"bool")
D("aim_nofps",false,"bool");         D("aim_firstperson",false,"bool")
D("aim_trigger",false,"bool");       D("aim_trig_delay",75,"slider",0,400)
D("aim_trig_fov",28,"slider",0,200)
-- esp  ( client-side,  ноль детекта )
D("esp_on",true,"bool");             D("esp_players",true,"bool")
D("esp_npcs",false,"bool");          D("esp_npcfilter","")
D("esp_box",true,"bool");            D("esp_corner",false,"bool")
D("esp_filled",false,"bool");        D("esp_thick",1,"slider",1,4)
D("esp_name",true,"bool");           D("esp_dist",true,"bool")
D("esp_hp",true,"bool");             D("esp_hpbg",true,"bool")
D("esp_tracer",false,"bool");        D("esp_tracer_org","Bottom","dropdown",{"Bottom","Mouse","Center","Top"})
D("esp_offs",true,"bool");           D("esp_teamcol",true,"bool")
D("esp_rainbow",false,"bool");       D("esp_maxdist",1500,"slider",50,10000)
D("esp_transp",0.05,"slider",0,1)
-- move  ( главный вектор детекта: реплицируемые проперти + физика )
D("mv_speed",1,"slider",0.1,8);      D("mv_mode","Blend","dropdown",{"Blend","WalkSpeed","Velocity"})
D("mv_accel",16,"slider",1,60);      D("mv_air",true,"bool")
D("mv_jump",50,"slider",0,300);      D("mv_infjump",false,"bool")
D("mv_fly",false,"bool");            D("mv_flyspd",60,"slider",5,600)
D("mv_owner",true,"bool");           D("mv_bob",true,"bool")
D("mv_state",true,"bool")            -- форс Freefall, чтобы Standing-в-воздухе не палился
D("mv_noclip",false,"bool");         D("mv_antivoid",true,"bool")
D("void_y",-80,"slider",-1000,0);    D("mv_tpstep",24,"slider",4,200)
-- combat
D("cb_hitbox",false,"bool");         D("cb_hitsize",3.5,"slider",0.5,20)
D("cb_range",18,"slider",1,200);     D("cb_autoatk",false,"bool")
D("cb_atk_delay",130,"slider",0,1000)
-- net  ( исходящий трафик = самый частый бан )
D("net_spy",false,"bool");           D("net_min_gap",25,"slider",0,500)
D("net_jitter",true,"bool")
D("net_verbose",false,"bool")
-- guard / anti-ban
D("gd_on",true,"bool");              D("gd_autothrottle",true,"bool")
D("gd_panic",true,"bool");           D("gd_show",true,"bool")
D("gd_writecheck",true,"bool")       -- не пишем проперти тем же значением повторно
-- ui
D("ui_accent",Color3.fromRGB(150,95,255),"color")
D("menu_key",Enum.KeyCode.Insert,"keybind")
D("key_fly",Enum.KeyCode.F,"keybind"); D("key_noclip",Enum.KeyCode.X,"keybind")
D("key_aim",Enum.KeyCode.K,"keybind"); D("key_panic",Enum.KeyCode.Zero,"keybind")

function CFG:Save(n)
    if not H.Cap.FileIO then return false,"no fileio" end
    if not isfolder(self.path) then makefolder(self.path) end
    local f = joinpath(self.path,(n or "default")..".json")
    local o,e = pcall(function() writefile(f,HS:JSONEncode(self.data)) end)
    return o,e
end
function CFG:Load(n)
    if not H.Cap.FileIO then return false,"no fileio" end
    local f = joinpath(self.path,(n or "default")..".json")
    if not (isfile and isfile(f)) then return false,"нет файла" end
    local o,dec = pcall(HS.JSONDecode,HS,readfile(f))
    if not o then return false,"битый json" end
    for k,v in pairs(dec) do
        if self.data[k] ~= nil then
            self.data[k] = (self.meta[k] and self.meta[k].kind=="color") and Color3.new(v[1],v[2],v[3]) or v
        end
    end
    return true
end

--================================================================== NOTIFY =========
local Notify = {}; H.Notify = Notify
local nParent, nList
function Notify.Init()
    nParent = Instance.new("ScreenGui")
    nParent.Name="HYPERION_N"; nParent.ResetOnSpawn=false; nParent.DisplayOrder=90
    pcall(function() nParent.Parent = CG end)
    if not nParent.Parent then nParent.Parent = LP:WaitForChild("PlayerGui") end
    nList = Instance.new("Frame",nParent)
    nList.BackgroundTransparency=1; nList.AnchorPoint=Vector2.new(1,0)
    nList.Position=UDim2.new(1,-14,0,14); nList.Size=UDim2.new(0,250,1,-28)
    local l=Instance.new("UIListLayout",nList)
    l.VerticalAlignment=Enum.VerticalAlignment.Top; l.SortOrder=Enum.SortOrder.LayoutOrder; l.Padding=UDim.new(0,6)
end
function Notify.Send(t,x,dur)
    if not nParent then return end
    local f=Instance.new("Frame",nList)
    f.Size=UDim2.new(1,0,0,50); f.BackgroundColor3=Color3.fromRGB(18,18,22); f.BorderSizePixel=0
    Instance.new("UICorner",f).CornerRadius=UDim.new(0,6)
    local bar=Instance.new("Frame",f)
    bar.Size=UDim2.new(0,3,1,0); bar.BackgroundColor3=CFG:Get("ui_accent"); bar.BorderSizePixel=0
    local a=Instance.new("TextLabel",f)
    a.BackgroundTransparency=1; a.Position=UDim2.new(0,12,0,5); a.Size=UDim2.new(1,-22,0,17)
    a.Font=Enum.Font.GothamBold; a.TextSize=13; a.TextXAlignment=Enum.TextXAlignment.Left
    a.TextColor3=Color3.new(1,1,1); a.Text=t
    local b=Instance.new("TextLabel",f)
    b.BackgroundTransparency=1; b.Position=UDim2.new(0,12,0,22); b.Size=UDim2.new(1,-22,0,24)
    b.Font=Enum.Font.Gotham; b.TextSize=12; b.TextWrapped=true; b.TextXAlignment=Enum.TextXAlignment.Left
    b.TextYAlignment=Enum.TextYAlignment.Top; b.TextColor3=Color3.fromRGB(160,160,172); b.Text=x or ""
    f.BackgroundTransparency=1; bar.BackgroundTransparency=1; a.TextTransparency=1; b.TextTransparency=1
    TS:Create(f,TweenInfo.new(.16),{BackgroundTransparency=0}):Play()
    TS:Create(bar,TweenInfo.new(.16),{BackgroundTransparency=0}):Play()
    TS:Create(a,TweenInfo.new(.16),{TextTransparency=0}):Play()
    TS:Create(b,TweenInfo.new(.16),{TextTransparency=0}):Play()
    task.delay(dur or 3.4,function()
        if not f.Parent then return end
        pcall(function()
            TS:Create(f,TweenInfo.new(.2),{BackgroundTransparency=1}):Play()
            TS:Create(bar,TweenInfo.new(.2),{BackgroundTransparency=1}):Play()
            TS:Create(a,TweenInfo.new(.2),{TextTransparency=1}):Play()
            TS:Create(b,TweenInfo.new(.2),{TextTransparency=1}):Play()
        end)
        task.wait(.24); f:Destroy()
    end)
end

--================================================================== BINDINGS ========
local Binds = {}; H.Binds = Binds
function H:Bind(key,fn) table.insert(Binds,{key=key,fn=fn}) end
H:conn(UIS.InputBegan,function(i,gp)
    if gp then return end
    for _,b in ipairs(Binds) do if b.key==i.KeyCode or b.key==i.UserInputType then task.spawn(b.fn) end end
end)

--================================================================== RENDER =========
local Render = {}; H.Render = Render
local RParent
local function guiQuad()
    local f=Instance.new("Frame",RParent)
    f.BorderSizePixel=0; f.BackgroundColor3=Color3.new(1,1,1)
    local st=Instance.new("UIStroke",f); st.Thickness=1; st.Color=Color3.new(1,1,1)
    st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    local cn=Instance.new("UICorner",f); local filled=true
    return { set=function(_,p)
        if p.Position then f.Position=UDim2.fromOffset(p.Position.X,p.Position.Y) end
        if p.Size then f.Size=UDim2.fromOffset(math.max(p.Size.X,1),math.max(p.Size.Y,1)) end
        if p.Radius and p.Radius > 0 then cn.CornerRadius=UDim.new(1,0) end
        if p.Color then f.BackgroundColor3=p.Color; st.Color=p.Color end
        if p.Thickness then st.Thickness=p.Thickness end
        if p.Filled ~= nil then
            filled = p.Filled
            if p.Filled then f.BackgroundTransparency = p.Transparency or 0 else f.BackgroundTransparency=1 end
        end
        if p.Transparency ~= nil then if filled then f.BackgroundTransparency=p.Transparency else st.Transparency=p.Transparency end end
        if p.From and p.To then
            local d=p.To-p.From
            f.Position=UDim2.fromOffset(p.From.X,p.From.Y)
            f.Size=UDim2.fromOffset(math.max(d.Magnitude,1),p.Thickness or 1)
            f.Rotation=math.deg(math.atan2(d.Y,d.X))
        end
        if p.Visible ~= nil then f.Visible=p.Visible end
    end, remove=function(s) f:Destroy() end }
end
local function guiText()
    local f=Instance.new("TextLabel",RParent)
    f.BackgroundTransparency=1; f.BorderSizePixel=0; f.Size=UDim2.fromOffset(320,14)
    f.Font=Enum.Font.GothamMedium; f.TextSize=14; f.TextColor3=Color3.new(1,1,1)
    f.AnchorPoint=Vector2.new(0.5,0.5)
    local s=Instance.new("UIStroke",f); s.Thickness=2.4; s.Color=Color3.new(0,0,0)
    return { set=function(_,p)
        if p.Position then f.Position=UDim2.fromOffset(p.Position.X,p.Position.Y) end
        if p.Size then f.TextSize=p.Size end
        if p.Color then f.TextColor3=p.Color end
        if p.Text then f.Text=tostring(p.Text) end
        if p.Center then f.TextXAlignment=Enum.TextXAlignment.Center end
        if p.Outline then s.Enabled=true end
        if p.Transparency then f.TextTransparency=p.Transparency end
        if p.Visible ~= nil then f.Visible=p.Visible end
    end, remove=function(s) f:Destroy() end }
end
function Render.New(kind)
    if H.Cap.Drawing then
        local o,d = pcall(function() return Drawing.new(kind) end)
        if o and d then
            return { set=function(_,p) for k,v in pairs(p) do pcall(function() if d[k]~=nil then d[k]=v end end) end end,
                     remove=function(s) pcall(function() d:Remove() end) end, raw=d }
        end
    end
    if kind=="Text" then return guiText() end
    return guiQuad()
end

local Alloc = { free={}, live={} }; H.Alloc = Alloc
function Alloc.Get(kind)
    local pool = Alloc.free[kind]
    if not pool then pool={}; Alloc.free[kind]=pool end
    local o = table.remove(pool)
    if not o then o = Render.New(kind) end
    Alloc.live[kind]=Alloc.live[kind] or {}
    local L=Alloc.live[kind]; L[#L+1]=o
    return o
end
function Alloc.Flush()
    for kind,list in pairs(Alloc.live) do
        local pool = Alloc.free[kind] or {}
        Alloc.free[kind]=pool
        for i=#list,1,-1 do
            local o=table.remove(list,i)
            pcall(function() o:set({Visible=false}) end)
            pool[#pool+1]=o
        end
    end
    Alloc.live={}
end

--================================================================== UI =============
local UI = {}; H.UI = UI
local TH = { bg=Color3.fromRGB(16,16,20), bg2=Color3.fromRGB(21,21,26), bg3=Color3.fromRGB(28,28,34),
             stroke=Color3.fromRGB(40,40,48), text=Color3.new(1,1,1), sub=Color3.fromRGB(150,150,162) }
local function cn(p,r) local c=Instance.new("UICorner",p) c.CornerRadius=U