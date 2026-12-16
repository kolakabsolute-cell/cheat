--[[================================================================================
                  H Y P E R I O N   //   SILENT MOBILE  v2.5
  hook-free + меню + мобильная кнопка + анти-бан + фикс TRIGGER + дешёвый ESP.
================================================================================]]
if type(getgenv) ~= "function" then return error("[HYPERION] нужен executor") end
if getgenv().HYPERION and getgenv().HYPERION.Unload then pcall(getgenv().HYPERION.Unload) end

local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local HttpS = game:GetService("HttpService")
local VIM = game:GetService("VirtualInputManager")
local Lighting = game:GetService("Lighting")
local CG = game:GetService("CoreGui")
local WS = workspace

local LP = Players.LocalPlayer
local Cam = WS.CurrentCamera
local PG = LP:WaitForChild("PlayerGui")

local H = { Version = "2.5", Ready = false, Loops = {}, Conns = {}, Errs = {}, Modules = {} }
getgenv().HYPERION = H

H.Cap = {
    Drawing = (function() local o,v = pcall(function() return Drawing and Drawing.new end) return o and v~=nil end)(),
    FileIO = (function() local o = pcall(function() return type(writefile)=="function" and type(readfile)=="function" and type(isfile)=="function" end) return o end)(),
    Debug = (function() local o = pcall(function() return type(debug.getconstants)=="function" end) return o end)(),
}
local okEx, ex = pcall(function() return identifyexecutor and identifyexecutor() or "unknown" end)
H.Executor = okEx and tostring(ex) or "unknown"

--================================================================ MATH =========
local M = {}
function M.clamp(x,a,b) return x<a and a or (x>b and b or x) end
function M.lerp(a,b,t) return a+(b-a)*t end
function M.round(x,n) local p=10^(n or 0) return math.floor(x*p+0.5)/p end
function M.rand(a,b) return a + math.random()*(b-a) end
function M.noise(t,f) return (math.noise(t*(f or 1))*2-1) end
function M.norm(x,s) local u=math.max(math.random(),1e-9) return x+s*math.sqrt(-2*math.log(u))*math.cos(2*math.pi*math.random()) end
function M.hdelay(b,s) return math.abs(M.norm(b or 60,s or 25))/1000 end

--================================================================ CORE =========
function H:conn(sig, fn)
    local c = sig:Connect(function(...) local ok,e = pcall(fn,...) if not ok then warn("[HY] "..tostring(e)) end end)
    table.insert(H.Conns, c) return c
end
function H:loop(name, dt, prio, fn)
    if self.Loops[name] then return end
    local acc, errs = 0, 0
    self.Loops[name] = true
    RS:BindToRenderStep(name, prio, function(d)
        acc += d
        if acc < dt then return end
        acc = 0
        local ok, e = pcall(fn, d)
        if not ok then
            errs += 1
            if errs >= 30 then
                RS:UnbindFromRenderStep(name); H.Loops[name] = nil
                warn("[HY] "..name.." off: "..tostring(e))
            end
        elseif errs > 0 then errs -= 1 end
    end)
end

--================================================================ STATE ========
local S, Def, meta = {}, {}, {}
local function D(k,v,kind,ec) Def[k]=v; S[k]=v; meta[k]={k=kind or type(v),e=ec} end
function H.Set(k,v)
    if S[k]==nil then return end
    S[k]=v
    local r=H._reg and H._reg[k]
    if r then if r.w and r.w.r then pcall(r.w.r,v) end if r.c then pcall(r.c,v) end end
end
function H.Get(k) return S[k] end
function H.Bind(k,fn) H._reg=H._reg or {} H._reg[k]=H._reg[k] or {} H._reg[k].c=fn end

D("accent",Color3.fromRGB(150,95,255),"color")
D("menu_key",Enum.KeyCode.Insert,"keybind","KeyCode")
D("show_fps",true,"bool"); D("dbg",false,"bool")
D("mob_btn",true,"bool"); D("mob_size",58,"slider"); D("mob_opac",0.85,"slider")
D("r_core",true,"bool"); D("esp_hz",30,"slider")
-- aim
D("aim_on",false,"bool"); D("aim_fov",110,"slider"); D("aim_fovdraw",true,"bool")
D("aim_fovcol",Color3.fromRGB(150,95,255),"color")
D("aim_smooth",0.18,"slider"); D("aim_fall",true,"bool")
D("aim_hum",true,"bool"); D("aim_amp",1.3,"slider"); D("aim_freq",0.7,"slider"); D("aim_react",55,"slider")
D("aim_pred",false,"bool"); D("aim_lead",0.10,"slider"); D("aim_grav",true,"bool")
D("aim_vis",true,"bool"); D("aim_team",false,"bool"); D("aim_head",true,"bool")
-- trigger (ФИКС: по умолчанию 250мс = ~4 клика/сек вместо 
