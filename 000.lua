--[[ HYP v3.0 - hook-free, mobile, complete ]]
if type(getgenv)~="function" then return error("нужен executor") end
if getgenv().HY and HY.Unload then pcall(HY.Unload) end

local PL=game:GetService("Players") local RS=game:GetService("RunService")
local UIS=game:GetService("UserInputService") local TS=game:GetService("TweenService")
local VIM=game:GetService("VirtualInputManager") local Lit=game:GetService("Lighting")
local CG=game:GetService("CoreGui") local WS=workspace
local LP=PL.LocalPlayer local Cam=WS.CurrentCamera local PG=LP:WaitForChild("PlayerGui")

local HY={Ver="3.0",Ready=false,Loops={},Conns={},Mods={}}
getgenv().HY=HY getgenv().HYPERION=HY

HY.Cap={Draw=(function() local o,v=pcall(function() return Drawing and Drawing.new end) return o and v~=nil end)(),
        File=(function() local o=pcall(function() return type(writefile)=="function" and type(readfile)=="function" end) return o end)()}

--==================== MATH ====================
local M={}
function M.c(x,a,b) return x<a and a or (x>b and b or x) end
function M.r(x,n) local p=10^(n or 0) return math.floor(x*p+0.5)/p end
function M.rr(a,b) return a+math.random()*(b-a) end
function M.no(t,f) return (math.noise(t*(f or 1))*2-1) end

--==================== CORE ====================
function HY:conn(s,f) local c=s:Connect(function(...) local ok,e=pcall(f,...) if not ok then warn("[HY] "..tostring(e)) end end) table.insert(HY.Conns,c) return c end
function HY:loop(n,dt,pr,f)
  if self.Loops[n] then return end
  local acc,err=0,0
  self.Loops[n]=true
  RS:BindToRenderStep(n,pr,function(d)
    acc+=d if acc<dt then return end acc=0
    local ok,e=pcall(f,d)
    if not ok then err+=1 if err>=40 then RS:UnbindFromRenderStep(n) HY.Loops[n]=nil warn("[HY] "..n..": "..tostring(e)) end
    elseif err>0 then err-=1 end
  end)
end

--==================== STATE ===================
local S={} local function D(k,v) S[k]=v end
D("esp_on",true) D("esp_box",true) D("esp_name",false) D("esp_dist",false) D("esp_hp",true)
D("esp_hpbg",false) D("esp_tracer",false) D("esp_offs",false) D("esp_team",true) D("esp_rain",false)
D("esp_npcs",false) D("esp_maxdist",900) D("esp_thick",1) D("esp_hz",30) D("esp_tr_org","Bottom")
D("aim_on",false) D("aim_fov",110) D("aim_fovdraw",true) D("aim_smooth",0.18) D("aim_fall",true)
D("aim_hum",true) D("aim_amp",1.3) D("aim_react",55) D("aim_pred",false) D("aim_lead",0.1)
D("aim_vis",true) D("aim_head",true) D("aim_team",false)
D("trig_on",false) D("trig_fov",28) D("trig_delay",250) D("trig_burst",2)
D("mv_speed",1) D("mv_mode","Blend") D("mv_accel",16) D("mv_air",false) D("mv_jump",0) D("mv_infj",false)
D("mv_fly",false) D("mv_flyspd",60) D("mv_owner",false) D("mv_noclip",false) D("mv_void",false) D("void_y",-80)
D("cb_hit",false) D("cb_hitsize",3.5) D("cb_atk",false) D("cb_range",18) D("cb_delay",130)
D("w_bright",false) D("w_fog",false)
D("ab_on",false) D("ab_chat",true) D("ab_idle",true) D("ab_chatgap",120) D("ab_movgap",60)
D("ui_acc",Color3.fromRGB(150,95,255)) D("mob_btn",true) D("mob_size",58) D("show_fps",true)

function HY.Set(k,v) S[k]=v local r=HY._r and HY._r[k] if r and r.w then pcall(r.w,v) end if r and r.c then pcall(r.c,v) end end
function HY.Bind(k,f) HY._r=HY._r or {} HY._r[k]=HY._r[k] or {} HY._r[k].c=f end

--==================== THEME/UI =================
local TH={bg=Color3.fromRGB(16,16,20),bg2=Color3.fromRGB(22,22,27),bg3=Color3.fromRGB(30,30,37),
          ln=Color3.fromRGB(44,44,54),tx=Color3.new(1,1,1),sub=Color3.fromRGB(150,150,164)}
local ROW=38
local MOB=(UIS.TouchEnabled and Cam.ViewportSize.X<900) or Cam.ViewportSize.X<720
HY.MOB=MOB
local function cor(p,r) local c=Instance.new("UICorner",p) c.CornerRadius=UDim.new(0,r or 6) return c end
local function stk(p,c,t) local s=Instance.new("UIStroke",p) s.Color=c or TH.ln s.Thickness=t or 1 return s end
local function mk(cl,pr,pa) local i=Instance.new(cl) for k,v in pairs(pr or {}) do i[k]=v end i.Parent=pa return i end
local function gui(name,parent) local g=Instance.new("ScreenGui") g.Name=name g.ResetOnSpawn=false g.DisplayOrder=100
  g.ZIndexBehavior=Enum.ZIndexBehavior.Sibling g.Parent=parent or PG return g end

--==================== NOTIFY ==================
local nG=gui("HY_N") nG.DisplayOrder=90
local nL=mk("Frame",{BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),
  Position=UDim2.new(1,-10,0,10),Size=UDim2.new(0,MOB and 190 or 240,0,400)},nG)
mk("UIListLayout",{VerticalAlignment=Enum.VerticalAlignment.Top,Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},nL)
local function notify(t,x,d)
  local f=mk("Frame",{Size=UDim2.new(1,0,0,44),BackgroundColor3=Color3.fromRGB(20,20,25),BorderSizePixel=0},nL) cor(f,6)
  mk("Frame",{Size=UDim2.new(0,3,1,0),BackgroundColor3=S.ui_acc,BorderSizePixel=0},f)
  mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,10,0,4),Size=UDim2.new(1,-18,0,16),
    Font=Enum.Font.GothamBold,TextSize=13,TextColor3=TH.tx,TextXAlignment=Enum.TextXAlignment.Left,Text=t},f)
  mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,10,0,20),Size=UDim2.new(1,-18,0,20),
    Font=Enum.Font.Gotham,TextSize=11,TextColor3=TH.sub,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,Text=x or ""},f)
  task.delay(d or 2.5,function() if f.Parent then f:Destroy() end end)
end
HY.Notify=notify

--==================== RENDER POOL ==============
local RGui=gui("HY_R")
HY.Render={}
local function mkShape()
  local f=mk("Frame",{BorderSizePixel=0,BackgroundColor3=Color3.new(1,1,1)},RGui)
  local s=stk(f,Color3.new(1,1,1),1) s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  local cn=cor(f,6) local filled=true
  return {set=function(_,p)
    if p.Position then f.Position=UDim2.fromOffset(p.Position.X,p.Position.Y) end
    if p.Size then f.Size=UDim2.fromOffset(math.max(p.Size.X,1),math.max(p.Size.Y,1)) end
    if p.Radius then f.Size=UDim2.fromOffset(p.Radius*2,p.Radius*2) cn.CornerRadius=UDim.new(1,0) end
    if p.Color then f.BackgroundColor3=p.Color s.Color=p.Color end
    if p.Thickness then s.Thickness=p.Thickness end
    if p.Filled~=nil then filled=p.Filled f.BackgroundTransparency=p.Filled and (p.Transparency or 0) or 1 end
    if p.From and p.To then local d=p.To-p.From
      f.Position=UDim2.fromOffset(p.From.X,p.From.Y)
      f.Size=UDim2.fromOffset(math.max(d.Magnitude,1),p.Thickness or 1)
      f.Rotation=math.deg(math.atan2(d.Y,d.X)) end
    if p.Visible~=nil then f.Visible=p.Visible end end}
end
local function mkText()
  local f=mk("TextLabel",{BackgroundTransparency=1,Size=UDim2.fromOffset(300,14),
    Font=Enum.Font.GothamMedium,TextColor3=Color3.new(1,1,1),AnchorPoint=Vector2.new(0.5,0.5),
    BorderSizePixel=0},RGui)
  local s=stk(f,Color3.new(0,0,0),2.4)
  return {set=function(_,p)
    if p.Position then f.Position=UDim2.fromOffset(p.Position.X,p.Position.Y) end
    if p.Size then f.TextSize=p.Size end
    if p.Color then f.TextColor3=p.Color end
    if p.Text then f.Text=tostring(p.Text) end
    if p.Center then f.TextXAlignment=Enum.TextXAlignment.Center end
    if p.Visible~=nil then f.Visible=p.Visible end end}
end
HY.Render.new=function(k)
  if HY.Cap.Draw then local o,d=pcall(function() return Drawing.new(k) end)
    if o and d then return {set=function(_,p) for kk,v in pairs(p) do pcall(function() if d[kk]~=nil then d[kk]=v end end) end end} end end
  if k=="Text" then return mkText() end return mkShape()
end

local Pool={free={},live={},made=0}
HY.Pool=Pool
function Pool.get(k)
  local p=Pool.free[k] if not p then p={} Pool.free[k]=p end
  local o=table.remove(p)
  if not o then if Pool.made>=140 then return nil end o=HY.Render.new(k) Pool.made+=1 end
  Pool.live[k]=Pool.live[k] or {} local L=Pool.live[k] L[#L+1]=o return o
end
function Pool.flush()
  for k,l in pairs(Pool.live) do
    local p=Pool.free[k] or {} Pool.free[k]=p
    for i=#l,1,-1 do local o=table.remove(l,i) pcall(function() o:set({Visible=false}) end) p[#p+1]=o end
  end
  Pool.live={}
end

--==================== WIDGETS ==================
local WReg={} HY._r=WReg
local conns={}
local function rowOf(par,label,order)
  local r=mk("Frame",{BackgroundColor3=TH.bg3,Size=UDim2.new(1,0,0,ROW),BorderSizePixel=0,LayoutOrder=order},par) cor(r,5)
  mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,10,0,0),Size=UDim2.new(1,-110,1,0),
    Font=Enum.Font.GothamMedium,TextSize=13,TextColor3=TH.tx,TextXAlignment=Enum.TextXAlignment.Left,Text=label},r)
  return r
end
local function wToggle(par,k,label,order)
  local r=rowOf(par,label,order)
  local bx=mk("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(36,19),
    BackgroundColor3=TH.bg,BorderSizePixel=0},r) cor(bx,9)
  local dt=mk("Frame",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,2,0.5,0),Size=UDim2.fromOffset(15,15),
    BackgroundColor3=Color3.fromRGB(95,95,106),BorderSizePixel=0},r) cor(dt,7)
  local function rend(v)
    TS:Create(bx,TweenInfo.new(.13),{BackgroundColor3=v and S.ui_acc or TH.bg}):Play()
    TS:Create(dt,TweenInfo.new(.13),{Position=UDim2.new(0,v and 19 or 2,0.5,0),
      BackgroundColor3=v and Color3.new(1,1,1) or Color3.fromRGB(95,95,106)}):Play()
  end
  rend(S[k])
  table.insert(conns,r.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then HY.Set(k,not S[k]) end
  end))
  return rend
end
local function wSlider(par,k,label,mn,mx,dec,order)
  dec=dec or 0
  local r=rowOf(par,label,order)
  local vl=mk("TextLabel",{BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-12,0.5,0),
    Size=UDim2.fromOffset(52,18),Font=Enum.Font.GothamBold,TextSize=12,TextColor3=S.ui_acc,
    TextXAlignment=Enum.TextXAlignment.Right,Text=tostring(S[k])},r)
  local tr=mk("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-70,0.5,0),Size=UDim2.fromOffset(64,4),
    BackgroundColor3=TH.bg,BorderSizePixel=0},r) cor(tr,2)
  local fl=mk("Frame",{Size=UDim2.fromScale(0,1),BackgroundColor3=S.ui_acc,BorderSizePixel=0},tr) cor(fl,2)
  local function rend(v) vl.Text=(k=="mv_jump" and v==0) and "game" or tostring(v)
    fl.Size=UDim2.fromScale(M.c((v-mn)/math.max(mx-mn,0.001),0,1),1) end
  rend(S[k])
  local drag=false
  local function ap(i) local rel=M.c((i.Position.X-tr.AbsolutePosition.X)/math.max(tr.AbsoluteSize.X,1),0,1)
    HY.Set(k,M.r(mn+(mx-mn)*rel,dec)) end
  table.insert(conns,tr.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=true ap(i) end end))
  table.insert(conns,UIS.InputChanged:Connect(function(i)
    if drag and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then ap(i) end end))
  table.insert(conns,UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=false end end))
  return rend
end
local function wBtn(par,label,order,fn)
  local b=mk("TextButton",{BackgroundColor3=TH.bg3,Size=UDim2.new(1,0,0,ROW),BorderSizePixel=0,
    Font=Enum.Font.GothamMedium,TextSize=13,TextColor3=TH.tx,Text=label,AutoButtonColor=false,LayoutOrder=order},par)
  cor(b,5)
  table.insert(conns,b.MouseButton1Click:Connect(function() local ok,e=pcall(fn) if not ok then notify("Ошибка",tostring(e)) end end))
  return b
end

--==================== HELPERS ==================
local function char()
  local c=LP.Character if not c then return nil end
  local h=c:FindFirstChildOfClass("Humanoid")
  local r=c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart or c:FindFirstChildWhichIsA("BasePart")
  if h and r then return c,h,r end return nil
end
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Exclude rp.IgnoreWater=true
local function ground()
  local _,_,r=char() if not r then return nil end
  rp.FilterDescendantsInstances={LP.Character}
  return WS:Raycast(r.Position,Vector3.new(0,-5.5,0),rp)
end
local function vis(e)
  if not S.aim_vis then return false end
  rp.FilterDescendantsInstances={LP.Character,Cam}
  local o=Cam.CFrame.Position
  local res=WS:Raycast(o,e.root.Position-o,rp)
  if not res then return false end
  return res.Instance:FindFirstAncestorOfClass("Model")~=e.char
end

--==================== PRESERVE =================
local Pr={base={},ready=false,hn=nil}
function Pr.cap()
  local c,h=char() if not h then return end
  Pr.base.jp=h.JumpPower Pr.base.ws=h.WalkSpeed Pr.ready=true
  if c then local hd=c:FindFirstChild("Head") if hd then Pr.hn=hd.Size end end
end

--==================== SUSPICION ================
local Sus={d={s=0,t=0,f=0},lp=nil}
function Sus.tick(dt)
  local _,h,r=char() if not (h and r) then return end
  local lim=(S.mv_mode=="Blend") and ((Pr.base.ws or 16)*1.35) or ((Pr.base.ws or 16)*math.max(S.mv_speed,1))
  local hz=Vector3.new(r.AssemblyLinearVelocity.X,0,r.AssemblyLinearVelocity.Z).Magnitude
  if hz>lim*1.3 then Sus.d.s+=dt elseif Sus.d.s>0 then Sus.d.s-=dt*0.5 end
  if Sus.lp and (r.Position-Sus.lp).Magnitude>45*dt+8 then Sus.d.t+=1 end
  Sus.lp=r.Position
  if r.AssemblyLinearVelocity.Y<-400 then Sus.d.f+=dt end
end

--==================== ESP ======================
local ESP={} HY.Mods.ESP=ESP
local geo={}
function ESP.list()
  local out={} local cp=Cam.CFrame.Position
  if S.esp_on then
    for _,p in ipairs(PL:GetPlayers()) do
      if p~=LP then local c=p.Character local h=c and c:FindFirstChildOfClass("Humanoid")
        local r=c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
        if c and h and r and h.Health>0 then
          local d=(r.Position-cp).Magnitude
          if d<=S.esp_maxdist then out[#out+1]={p=p,c=c,h=h,r=r,n=p.DisplayName,d=d,k="p"} end
        end end
    end
  end
  if S.esp_npcs then
    for _,m in ipairs(WS:GetChildren()) do
      if m~=LP.Character then local h=m:FindFirstChildOfClass("Humanoid")
        local r=m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
        if h and r and h.Health>0 then local d=(r.Position-cp).Magnitude
          if d<=S.esp_maxdist then out[#out+1]={p=nil,c=m,h=h,r=r,n=m.Name,d=d,k="n"} end
        end end
    end
  end
  return out
end
function ESP.upd()
  if not S.esp_on then return end
  local vp=Cam.ViewportSize
  local org=S.esp_tr_org
  local from=(org=="Mouse") and Vector2.new(UIS:GetMouseLocation().X,UIS:GetMouseLocation().Y)
    or (org=="Center") and vp/2 or (org=="Top") and Vector2.new(vp.X/2,0) or Vector2.new(vp.X/2,vp.Y)
  for _,e in ipairs(ESP.list()) do
    local col
    if S.esp_rain then col=Color3.fromHSV((os.clock()*0.06+e.d*0.001)%1,0.7,1)
    elseif e.k=="p" then col=(S.esp_team and e.p.Team) and e.p.Team.Color or Color3.fromRGB(235,80,80)
    else col=Color3.fromRGB(255,205,70) end
    -- кэш габаритов
    local g=geo[e.c]
    if not g or (os.clock()-g.t)>0.5 then
      local ok,sz=pcall(function() return e.c:GetBoundingBox() end)
      if ok and sz then g={h=sz*0.5,t=os.clock()} geo[e.c]=g end
    end
    if g then
      local pp=e.r.Position local hy=g.h.Y local hx=g.h.X
      local s1=Cam:WorldToViewportPoint(Vector3.new(pp.X-hx,pp.Y+hy,pp.Z))
      local s2=Cam:WorldToViewportPoint(Vector3.new(pp.X+hx,pp.Y+hy,pp.Z))
      local s3=Cam:WorldToViewportPoint(Vector3.new(pp.X+hx,pp.Y-hy,pp.Z))
      local s4=Cam:WorldToViewportPoint(Vector3.new(pp.X-hx,pp.Y-hy,pp.Z))
      if s1.Z>0 or s2.Z>0 or s3.Z>0 or s4.Z>0 then
        local x1=math.min(s1.X,s4.X) local x2=math.max(s2.X,s3.X)
        local y1=math.min(s1.Y,s2.Y) local y2=math.max(s3.Y,s4.Y)
        if S.esp_box then
          local o=Pool.get("Square")
          if o then o:set({Position=Vector2.new(x1,y1),Size=Vector2.new(x2-x1,y2-y1),Color=col,
            Thickness=S.esp_thick,Filled=false,Visible=true}) end
        end
        if S.esp_hp then
          local f=M.c(e.h.Health/math.max(e.h.MaxHealth,1),0,1)
          if S.esp_hpbg then local o=Pool.get("Square")
            if o then o:set({Position=Vector2.new(x1-5,y1),Size=Vector2.new(3,y2-y1),
              Color=Color3.new(0,0,0),Filled=true,Visible=true}) end end
          local o=Pool.get("Square")
          if o then o:set({Position=Vector2.new(x1-5,y2-(y2-y1)*f),Size=Vector2.new(3,(y2-y1)*f),
            Color=Color3.fromRGB(255,math.floor(255*(1-f)),0),Filled=true,Visible=true}) end
        end
        if S.esp_name then local o=Pool.get("Text")
          if o then o:set({Text=e.n,Position=Vector2.new((x1+x2)/2,y1-13),Color=col,Size=14,Center=true,Visible=true}) end end
        if S.esp_dist then local o=Pool.get("Text")
          if o then o:set({Text=M.r(e.d,0).."m",Position=Vector2.new((x1+x2)/2,y2+13),
            Color=Color3.new(1,1,1),Size=12,Center=true,Visible=true}) end end
        if S.esp_tracer then local o=Pool.get("Line")
          if o then o:set({From=from,To=Vector2.new((x1+x2)/2,y2),Color=col,Thickness=1,Visible=true}) end end
      elseif S.esp_offs then
        local sp=Cam:WorldToViewportPoint(pp)
        local v=Vector2.new(sp.X,sp.Y)-vp/2
        if v.Magnitude<1 then v=Vector2.new(0,1) end
        local o=Pool.get("Text")
        if o then o:set({Text="^",Position=vp/2+v.Unit*(math.min(vp.X,vp.Y)/2-24),Color=col,Size=16,Center=true,Visible=true}) end
      end
    end
  end
end

--==================== AIM ======================
local Aim={} HY.Mods.Aim=Aim
Aim.t=nil Aim.des=nil Aim.lsw=0 Aim.react=0 Aim.lfire=0
function Aim.best()
  local b,bs=nil,S.aim_fov
  local ms=Vector2.new(UIS:GetMouseLocation().X,UIS:GetMouseLocation().Y)
  for _,e in ipairs(ESP.list()) do
    if not (e.k=="p" and S.aim_team and e.p.Team and e.p.Team==LP.Team) then
      if not vis(e) then
        local sp,on=Cam:WorldToViewportPoint(e.r.Position)
        if on then
          local sc=(Vector2.new(sp.X,sp.Y)-ms).Magnitude
          if S.aim_head then local hd=e.c:FindFirstChild("Head")
            if hd then local p2=Cam:WorldToViewportPoint(hd.Position)
              sc=math.min(sc,(Vector2.new(p2.X,p2.Y)-ms).Magnitude-8) end end
          if sc<bs then bs,bs and nil b=sc,b best=nil end
          if sc<bs then b=e bs=sc end
        end
      end
    end
  end
  return b
end
function Aim.pred(e)
  local ld=S.aim_lead
  if S.aim_pred then
    local pg=0.1 pcall(function() pg=LP:GetNetworkPing() end)
    ld=M.c(ld+pg/2,0,0.4)
  end
  local p=e.r.Position
  if S.aim_pred then
    p+=e.r.AssemblyLinearVelocity*ld
    p-=Vector3.new(0,0.5*WS.Gravity*ld*ld,0)
  end
  return p
end
function Aim.upd()
  if not S.aim_on then Aim.des=nil Aim.t=nil return end
  local t=Aim.best()
  if t~=Aim.t then Aim.t=t Aim.react=S.aim_hum and M.r(math.abs((math.random()-0.5)*2)*S.aim_react,0)/1000 or 0 Aim.lsw=os.clock() end
  if not Aim.t then Aim.des=nil return end
  if os.clock()-Aim.lsw<Aim.react then Aim.des=Cam.CFrame return end
  local goal=CFrame.new(Cam.CFrame.Position,Aim.pred(Aim.t))
  local a=1
  if S.aim_fall then
    local sp=Cam:WorldToViewportPoint(Aim.t.r.Position)
    local d=(Vector2.new(sp.X,sp.Y)-Vector2.new(UIS:GetMouseLocation().X,UIS:GetMouseLocation().Y)).Magnitude
    a=M.c(1-d/S.aim_fov,0.15,1)
  end
  local k=M.c(1-S.aim_smooth,0.02,1)
  local bl=Cam.CFrame:Lerp(goal,M.lerp(k,1,a))
  if S.aim_hum then
    local t2=os.clock()
    bl=bl*CFrame.Angles(0,math.rad(M.no(t2,S.aim_freq or 0.7)*S.aim_amp),0)
  end
  Aim.des=bl
end
function Aim.fov()
  if not (S.aim_fovdraw and (S.aim_on or S.trig_on)) then return end
  local o=Pool.get("Circle")
  if o then o:set({Position=Vector2.new(UIS:GetMouseLocation().X,UIS:GetMouseLocation().Y),Radius=S.aim_fov,
    Color=S.ui_acc,Thickness=1,Filled=false,NumSides=64,Visible=true}) end
end

--==================== TRIGGER (FIKS) ===========
-- было: спам SendMouseButtonEvent ~13/сек, всегда -> палилось игрой.
-- стало: клик ТОЛЬКО если цель реально в FOV триггера и видима,
--        сериями по trig_burst, с паузой trig_delay + разброс.
local Trig={} HY.Mods.Trig=Trig
Trig.next=0 Trig.burstLeft=0
local function click(x,y)
  pcall(function()
    VIM:SendMouseButtonEvent(x,y,0,true,game,0)
    task.delay(0.04,function() pcall(function() VIM:SendMouseButtonEvent(x,y,0,false,game,0) end) end)
  end)
end
function Trig.upd()
  if not S.trig_on then Trig.next=0 Trig.burstLeft=0 return end
  local now=os.clock()
  if now<Trig.next then return end
  local ms=Vector2.new(UIS:GetMouseLocation().X,UIS:GetMouseLocation().Y)
  for _,e in ipairs(ESP.list()) do
    if not vis(e) then
      local sp,on=Cam:WorldToViewportPoint(e.r.Position)
      if on and (Vector2.new(sp.X,sp.Y)-ms).Magnitude<=S.trig_fov then
        Trig.burstLeft=math.max(Trig.burstLeft,1)
        if Trig.burstLeft>0 then
          Trig.burstLeft-=1
          click(ms.X,ms.Y)
          Sus.d.f+=1
          Trig.next=now+(S.trig_delay+M.rr(0,S.trig_delay*0.4))/1000
        else
          Trig.next=now+(S.trig_delay*3)/1000
        end
        return
      end
    end
  end
  Trig.burstLeft=0
end

--==================== MOVE =====================
local Mv={} HY.Mods.Move=Mv
Mv.fly=false Mv.clip=false Mv.safe=nil Mv.vert=0 Mv.own=nil
local fBV,fBG
function Mv.owner()
  if not S.mv_owner then return end
  local _,_,r=char() if not r then return end
  pcall(function() if Mv.own==nil then Mv.own=r:GetNetworkOwner() end r:SetNetworkOwner(nil) end)
end
function Mv.unown()
  if Mv.own==nil then return end
  local _,_,r=char() if r then pcall(function() r:SetNetworkOwner(Mv.own) end) end
  Mv.own=nil
end
function Mv.setFly(on)
  local c,h,r=char() if not c then return end
  Mv.fly=on
  if on then
    Mv.owner() h.PlatformStand=true
    fBV=Instance.new("BodyVelocity") fBV.MaxForce=Vector3.new(1e9,1e9,1e9) fBV.Parent=r
    fBG=Instance.new("BodyGyro") fBG.MaxTorque=Vector3.new(1e9,1e9,1e9) fBG.P=1e5 fBG.Parent=r
  else
    if fBV then fBV:Destroy() fBV=nil end
    if fBG then fBG:Destroy() fBG=nil end
    h.PlatformStand=false Mv.unown()
  end
end
function Mv.setClip(on)
  local c=LP.Character if not c then return end
  Mv.clip=on
  for _,p in ipairs(c:GetDescendants()) do
    if p:IsA("BasePart") then
      if on then if p._hc==nil then p._hc=p.CanCollide end p.CanCollide=false
      elseif p._hc~=nil then p.CanCollide=p._hc p._hc=nil end
    end
  end
  if on then Mv.owner() else Mv.unown() end
end
function Mv.tp(pos)
  local _,_,r=char() if not r then return end
  local a=r.Position
  local n=M.c(math.ceil((pos-a).Magnitude/24),1,100)
  task.spawn(function() for i=1,n do if not r.Parent then return end r.CFrame=CFrame.new(a:Lerp(pos,i/n)) RS.Heartbeat:Wait() end end)
end

--==================== WORLD ====================
local Wd={} HY.Mods.World=Wd Wd.sv=nil
function Wd.apply(on)
  if on then
    if not Wd.sv then Wd.sv={B=Lit.Brightness,C=Lit.ClockTime,F=Lit.FogEnd,G=Lit.GlobalShadows} end
    Lit.Brightness=2 Lit.ClockTime=14 Lit.FogEnd=100000 Lit.GlobalShadows=false
  elseif Wd.sv then
    Lit.Brightness=Wd.sv.B Lit.ClockTime=Wd.sv.C Lit.FogEnd=Wd.sv.F Lit.GlobalShadows=Wd.sv.G Wd.sv=nil
  end
end

--==================== COMBAT ===================
local Cb={} HY.Mods.Cb=Cb Cb.last=0 Cb.cache=nil
function Cb.scan()
  if Cb.cache then return Cb.cache end
  Cb.cache={}
  pcall(function()
    local n=0
    for _,d in ipairs(LP.PlayerScripts:GetDescendants()) do
      if n>120 then return end
      if d:IsA("ModuleScript") then n+=1
        local ok,mod=pcall(require,d)
        if type(mod)=="table" then
          for k,v in pairs(mod) do
            if type(v)=="function" then
              local s=string.lower(tostring(k))
              if s:find("attack") or s:find("hit") or s:find("swing") then Cb.cache[#Cb.cache+1]=v end
            end
          end
        end
      end
    end
  end)
  return Cb.cache
end
function Cb.atk(e)
  local dir=e and (e.r.Position-Cam.CFrame.Position) or Cam.CFrame.LookVector
  for _,f in ipairs(Cb.scan()) do pcall(f,dir) end
  pcall(function() local x,y=UIS:GetMouseLocation().X,UIS:GetMouseLocation().Y click(x,y) end)
end

--==================== ANTIBAN ==================
local AB={} HY.Mods.AB=AB
AB.lc=0 AB.lm=0 AB.lj=0 AB.inj=false
local PH={"go next","gg","nice","ok","wait","lag?","brb","hmm","close","wp","again","yo"}
local legacy,ch
function AB.say(t)
  pcall(function()
    if legacy then legacy:FireServer(t,"All")
    elseif ch then if ch.TextChatAsync then ch:TextChatAsync(t) elseif ch.TextChannel then ch.TextChannel:TextChat(t) end end
  end)
  AB.lc=os.clock()
end
function AB.findChat()
  pcall(function()
    local ev=game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
    if ev then legacy=ev:FindFirstChild("SayMessageRequest") end
  end)
  pcall(function()
    local t=game:GetService("TextChatService")
    if not t or t.ChatVersion~=Enum.ChatVersion.TextChatService then return end
    for _,c in ipairs(t.TextChannels) do
      local n=string.lower(c.Name)
      if n=="all" or n:find("default") or n:find("chat") then ch=c return end
    end
    if #t.TextChannels>0 then ch=t.TextChannels[1] end
  end)
end
local function tap(k,h)
  AB.inj=true
  pcall(function() VIM:SendKeyEvent(true,k,false,game) end)
  task.delay(h or 0.12,function() pcall(function() VIM:SendKeyEvent(false,k,false,game) end) end)
end
function AB.tick()
  if not S.ab_on then return end
  if S.ab_chat and os.clock()-AB.lc>S.ab_chatgap then AB.findChat() AB.say(PH[math.random(#PH)]) end
  if S.ab_idle then
    local c,h=char()
    if c and ground() and h.MoveDirection.Magnitude<0.05 then
      local W={Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D}
      if os.clock()-AB.lm>S.ab_movgap then AB.lm=os.clock() tap(W[math.random(4)],M.rr(0.1,0.28)) task.delay(0.5,function() AB.inj=false end) end
      if os.clock()-AB.lj>math.max(S.ab_movgap*4,30) and math.random()>0.7 then
        AB.lj=os.clock() tap(Enum.KeyCode.Space,0.08) end
    end
  end
end

--==================== LOOPS ====================
local Vis={fps=60,fr=0,ft=0,acc=0}
function HY.Start()
  HY:loop("aim",0,Enum.RenderPriority.Camera.Value+1,function() Aim.upd() end)
  HY:loop("aimw",0,Enum.RenderPriority.Camera.Value+2,function()
    if S.aim_on and Aim.des then Cam.CFrame=Aim.des end end)
  HY:loop("trig",0.02,Enum.RenderPriority.Camera.Value,function() Trig.upd() end)
  HY:loop("mv",0,Enum.RenderPriority.Character.Value+1,function(dt)
    local c,h,r=char() if not (c and h) then return end
    local base=Pr.base.ws or 16
    if S.mv_speed>1.001 then
      if S.mv_mode=="WalkSpeed" then
        if math.abs(h.WalkSpeed-base*S.mv_speed)>0.01 then h.WalkSpeed=base*S.mv_speed end
      else
        if h.MoveDirection.Magnitude>0 then
          local des=h.MoveDirection*(base*S.mv_speed)
          local cur=r.AssemblyLinearVelocity
          r.AssemblyLinearVelocity=cur:Lerp(Vector3.new(des.X,cur.Y,des.Z),M.c(dt*S.mv_accel,0,1))
        end
      end
    elseif S.mv_mode=="WalkSpeed" and Pr.base.ws then
      if math.abs(h.WalkSpeed-Pr.base.ws)>0.01 then h.WalkSpeed=Pr.base.ws end
    end
    if S.mv_air and h.MoveDirection.Magnitude>0 and not ground() then
      local v=r.AssemblyLinearVelocity r.AssemblyLinearVelocity=Vector3.new(v.X,v.Y,v.Z*0.995)
    end
    if S.mv_infj and not ground() and h:GetState()~=Enum.HumanoidStateType.Jumping then h:ChangeState(Enum.HumanoidStateType.Jumping) end
  end)
  HY:loop("fly",0,Enum.RenderPriority.Character.Value+2,function()
    if not Mv.fly then return end
    local c,h=char() if not c then Mv.setFly(false) return end
    local v=Mv.vert
    if UIS:IsKeyDown(Enum.KeyCode.Space) then v=1 end
    if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then v=-1 end
    local mv=h.MoveDirection*S.mv_flyspd+Vector3.new(0,v*S.mv_flyspd,0)
    if fBV then fBV.Velocity=mv end
    if fBG then fBG.CFrame=Cam.CFrame end
  end)
  HY:loop("keep",0.5,Enum.RenderPriority.Last.Value,function()
    if not Pr.ready then return end
    local _,h=char()
    if h then
      local wj=(S.mv_jump>0) and S.mv_jump or Pr.base.jp
      if wj and math.abs(h.JumpPower-wj)>0.5 then h.JumpPower=wj end
    end
    local c=LP.Character local hd=c and c:FindFirstChild("Head")
    if hd and Pr.hn then
      local w=S.cb_hit and Vector3.new(S.cb_hitsize,S.cb_hitsize,S.cb_hitsize) or Pr.hn
      if (hd.Size-w).Magnitude>0.05 then hd.Size=w end
    end
    if Mv.clip~=S.mv_noclip then Mv.setClip(S.mv_noclip) end
  end)
  HY:loop("void",0.4,Enum.RenderPriority.Character.Value+3,function()
    if not S.mv_void then return end
    local _,_,r=char() if not r then return end
    if ground() and r.Position.Y>S.void_y then Mv.safe=r.CFrame
    elseif r.Position.Y<S.void_y then Mv.tp((Mv.safe or r.CFrame).Position) end
  end)
  HY:loop("atk",0.05,Enum.RenderPriority.Last.Value,function()
    if not S.cb_atk then return end
    if os.clock()-Cb.last<S.cb_delay/1000 then return end
    local _,_,r=char() if not r then return end
    for _,e in ipairs(ESP.list()) do
      if e.d<=S.cb_range then Cb.last=os.clock() Cb.atk(e) break end
    end
  end)
  HY:loop("ab",1,Enum.RenderPriority.Last.Value+6,function() AB.tick() end)
  HY:loop("vis",0,Enum.RenderPriority.Last.Value+2,function(dt)
    Vis.fr+=1
    if os.clock()-Vis.ft>=1 then Vis.fps=Vis.fr Vis.fr=0 Vis.ft=os.clock() end
    Sus.tick(dt)
    Vis.acc+=dt
    local iv=1/math.max(S.esp_hz,5)
    if Vis.acc>=iv then Vis.acc=0 ESP.upd() end
    Aim.fov()
    if S.show_fps then
      local o=Pool.get("Text")
      if o then o:set({Text=string.format("HY %s | %dfps | sus %d",HY.Ver,Vis.fps,
        math.floor(Sus.d.s*6+Sus.d.t*12+Sus.d.f*3)),Position=Vector2.new(12,14),Color=S.ui_acc,Size=14,Visible=true}) end
    end
    Pool.flush()
  end)
  HY:loop("pad",0.3,Enum.RenderPriority.Last.Value+5,function()
    if pad and pad.Parent then pad.Visible=MOB and S.mob_btn and S.mv_fly end
  end)
  HY.Bind("mv_fly",function(v) Mv.setFly(v) end)
  HY.Bind("w_bright",function(v) Wd.apply(v) end)
  HY.Bind("w_fog",function(v) if v then Lit.FogEnd=300 elseif Wd.sv then Lit.FogEnd=Wd.sv.F end end)
end

--==================== RESPAWN ==================
HY:conn(LP.CharacterAdded,function(c)
  Pr.ready=false
  local h=c:WaitForChild("Humanoid",10)
  task.delay(0.5,function()
    if h then Pr.base.jp=h.JumpPower Pr.base.ws=h.WalkSpeed Pr.ready=true end
    if c then local hd=c:FindFirstChild("Head") if hd then Pr.hn=hd.Size end end
    Mv.safe=nil
    if Mv.fly then Mv.setFly(false) task.wait(0.1) Mv.setFly(true) end
  end)
end)

--==================== MENU =====================
local gui,win,tabs,pages,sel
local side,content
local TABDEF={
 {n="ESP",i={
   {"esp_on","ESP"}, {"esp_box","Box"}, {"esp_hp","HP bar"}, {"esp_hpbg","HP fon"}, {"esp_name","Imya"},
   {"esp_dist","Distanciya"}, {"esp_tracer","Tracer"}, {"esp_offs","Strelka"}, {"esp_team","Cvet komandy"},
   {"esp_rain","Raduga"}, {"esp_npcs","NPC"},
   {"esp_hz","CHastota ESP",5,60,0,"s"}, {"esp_maxdist","Distanca",50,3000,0,"s"}, {"esp_thick","Tolshina",1,4,0,"s"},
 }},
 {n="AIM",i={
   {"aim_on","AIM"}, {"aim_head","Prioritet golovy"}, {"aim_team","Tolko vragi"}, {"aim_vis","Proverka sten"},
   {"aim_fovdraw","Risovat FOV"}, {"aim_fall","Zatuhanie"}, {"aim_hum","Humanize"}, {"aim_pred","Lag-komp"},
   {"aim_fov","FOV",10,600,0,"s"}, {"aim_smooth","Smooth",0.01,1,2,"s"}, {"aim_amp","Shum",0,8,1,"s"},
   {"aim_react","Reakciya ms",0,300,0,"s"}, {"aim_lead","Lead",0,0.5,2,"s"},
 }},
 {n="TRIG",i={
   {"trig_on","TRIGGERBOT"}, {"trig_fov","FOV",0,200,0,"s"}, {"trig_delay","Zaderzhka ms",50,800,0,"s"},
   {"trig_burst","Klikov v serii",1,5,0,"s"},
 }},
 {n="MOVE",i={
   {"mv_fly","FLY"}, {"mv_noclip","Noclip"}, {"mv_air","Kontrol voxel"}, {"mv_infj","Beskon. pryzhok"},
   {"mv_void","Anti-void"},
   {"mv_speed","Skorost",0.1,8,2,"s"}, {"mv_accel","Uskorenie",1,60,0,"s"}, {"mv_jump","JumpPower 0=igra",0,300,0,"s"},
   {"mv_flyspd","Skorost polyota",5,600,0,"s"}, {"void_y","Void Y",-1000,0,0,"s"},
   {"mv_owner","Network owner"},
 }},
 {n="OTHER",i={
   {"cb_hit","Hitbox"}, {"cb_hitsize","Size golovy",0.5,20,1,"s"},
   {"cb_atk","Auto-atak"}, {"cb_range","Radius",1,200,0,"s"}, {"cb_delay","Zaderzhka ms",0,1000,0,"s"},
   {"w_bright","Fullbright"}, {"w_fog","Ubrat tum"},
   {"ab_on","Anti-ban sloy"}, {"ab_chat","Chat"}, {"ab_idle","Idle dvizhenie"},
   {"show_fps","Vodyanoy znak"}, {"mob_btn","Knopka"}, {"mob_size","Razmer",40,100,0,"s"},
 }},
}
local function buildMenu()
  gui=gui("HY_M")
  win=mk("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,0),
    Size=MOB and UDim2.fromOffset(math.floor(Cam.ViewportSize.X*0.95),math.floor(Cam.ViewportSize.Y*0.8)) or UDim2.fromOffset(520,380),
    BackgroundColor3=TH.bg,BorderSizePixel=0},gui)
  cor(win,8) stk(win,TH.ln,1)
  local head=mk("Frame",{Size=UDim2.new(1,0,0,34),BackgroundColor3=TH.bg2,BorderSizePixel=0},win) cor(head,8)
  mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,12,0,0),Size=UDim2.new(1,-50,1,0),
    Font=Enum.Font.GothamBlack,TextSize=15,TextColor3=TH.tx,TextXAlignment=Enum.TextXAlignment.Left,Text="HYP v"..HY.Ver},head)
  local cl=mk("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-8,0.5,0),Size=UDim2.fromOffset(24,24),
    BackgroundColor3=TH.bg3,BorderSizePixel=0,Text="X",Font=Enum.Font.GothamBold,TextSize=13,
    TextColor3=TH.sub,AutoButtonColor=false},head) cor(cl,4)
  table.insert(conns,cl.MouseButton1Click:Connect(function() win.Visible=false end))

  side=mk("Frame",{Position=UDim2.new(0,0,0,34),Size=UDim2.new(0,80,1,-34),BackgroundColor3=TH.bg2,BorderSizePixel=0},win)
  mk("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},side)
  content=mk("Frame",{Position=UDim2.new(0,80,0,34),Size=UDim2.new(1,-80,1,-34),BackgroundTransparency=1},win)
  local pd=Instance.new("UIPadding",content)
  pd.PaddingTop=UDim.new(0,8) pd.PaddingBottom=UDim.new(0,8) pd.PaddingLeft=UDim.new(0,8) pd.PaddingRight=UDim.new(0,8)

  tabs={} pages={}
  sel=function(i)
    for k,t in ipairs(tabs) do
      t.b.BackgroundColor3=(k==i) and TH.bg3 or TH.bg2
      t.b.TextColor3=(k==i) and TH.tx or TH.sub
    end
    for k,p in ipairs(pages) do p.Visible=(k==i) end
  end
  for ti,td in ipairs(TABDEF) do
    local b=mk("TextButton",{Size=UDim2.new(1,0,0,ROW-6),BackgroundColor3=TH.bg2,BorderSizePixel=0,
      Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=TH.sub,Text=td.n,AutoButtonColor=false,LayoutOrder=ti},side)
    cor(b,4)
    local pg=mk("ScrollingFrame",{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0),BorderSizePixel=0,
      ScrollBarThickness=3,ScrollBarImageColor3=S.ui_acc,CanvasSize=UDim2.new(0,0,0,0),
      AutomaticCanvasSize=Enum.AutomaticSize.Y,Visible=false},content)
    mk("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},pg)
    tabs[#tabs+1]={b=b} pages[#pages+1]=pg
    table.insert(conns,b.MouseButton1Click:Connect(function() sel(ti) end))
    local o=0
    for _,it in ipairs(td.i) do
      o+=1
      if it[5]=="s" then
        local rend=wSlider(pg,it[1],it[2],it[3],it[4],it[5]=="s" and it[5+1] or 0,o)
        WReg[it[1]]={w=rend}
      elseif it[5] and type(it[5])=="number" then
        local rend=wSlider(pg,it[1],it[2],it[3],it[4],it[5],o)
        WReg[it[1]]={w=rend}
      else
        local rend=wToggle(pg,it[1],it[2],o)
        WReg[it[1]]={w=rend}
      end
    end
  end
  wBtn(pages[1],"Skinit vsyo",#TABDEF[1].i+1,function()
    if Mv.fly then Mv.setFly(false) end
    if Mv.clip then Mv.setClip(false) end
    Mv.unown() Wd.apply(false) Pr.cap()
    notify("Reset","vse skinuto")
  end)
  sel(1)

  -- drag
  local dr,ds,dp
  table.insert(conns,head.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
      dr=true ds=i.Position dp=win.Position end end))
  table.insert(conns,UIS.InputChanged:Connect(function(i)
    if dr and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
      local d=i.Position-ds
      win.Position=UDim2.new(dp.X.Scale,dp.X.Offset+d.X,dp.Y.Scale,dp.Y.Offset+d.Y) end end))
  table.insert(conns,UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dr=false end end))
end

--==================== MOBILE BUTTON ============
local mob,pad
local function buildMob()
  local sz=S.mob_size
  mob=mk("TextButton",{Active=true,AutoButtonColor=false,Size=UDim2.fromOffset(sz,sz),
    Position=UDim2.fromOffset(Cam.ViewportSize.X-sz-14,Cam.ViewportSize.Y*0.4),
    BackgroundColor3=TH.bg2,BorderSizePixel=0,Text="",ZIndex=999},gui)
  cor(mob,sz) stk(mob,S.ui_acc,1.5)
  mk("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0),Font=Enum.Font.GothamBlack,
    TextSize=sz*0.42,Text="=",TextColor3=TH.tx,ZIndex=1000},mob)
  pad=mk("Frame",{Visible=false,AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-10,1,-10),
    Size=UDim2.fromOffset(50,106),BackgroundColor3=TH.bg2,BorderSizePixel=0,ZIndex=998},gui)
  cor(pad,10) stk(pad,TH.ln,1)
  local function pb(txt,y,fn)
    local b=mk("TextButton",{Size=UDim2.new(1,-12,0,44),Position=UDim2.new(0,6,0,y),BackgroundColor3=TH.bg3,
      BorderSizePixel=0,Text=txt,Font=Enum.Font.GothamBlack,TextSize=18,TextColor3=TH.tx,
      AutoButtonColor=false,ZIndex=999},pad)
    cor(b,8)
    table.insert(conns,b.InputBegan:Connect(function(i)
      if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then fn(1) end end))
    table.insert(conns,b.InputEnded:Connect(function(i)
      if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then fn(0) end end))
  end
  pb("+",6,function(v) Mv.vert=v end)
  pb("-",56,function(v) Mv.vert=-v end)

  local dg,mv,ip,ps
  table.insert(conns,mob.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
      dg=true mv=false ip=i.Position ps=mob.Position end end))
  table.insert(conns,UIS.InputChanged:Connect(function(i)
    if not dg then return end
    if i.UserInputType~=Enum.UserInputType.MouseMovement and i.UserInputType~=Enum.UserInputType.Touch then return end
    local d=i.Position-ip
    if d.Magnitude>7 then mv=true end
    local v=Cam.ViewportSize
    local s2=mob.AbsoluteSize
    mob.Position=UDim2.fromOffset(M.c(ps.X.Offset+d.X,6,math.max(6,v.X-s2.X-6)),M.c(ps.Y.Offset+d.Y,6,math.max(6,v.Y-s2.Y-6)))
  end))
  table.insert(conns,UIS.InputEnded:Connect(function(i)
    if not dg then return end
    if i.UserInputType~=Enum.UserInputType.MouseButton1 and i.UserInputType~=Enum.UserInputType.Touch then return end
    dg=false
    if not mv then win.Visible=not win.Visible end
  end))
end

--==================== HOTKEYS ==================
table.insert(conns,UIS.InputBegan:Connect(function(i,gp)
  if gp or AB.inj then return end
  if i.KeyCode==Enum.KeyCode.K then HY.Set("aim_on",not S.aim_on) notify("AIM",S.aim_on and "on" or "off",1) end
  if i.KeyCode==Enum.KeyCode.F then HY.Set("mv_fly",not S.mv_fly) notify("FLY",S.mv_fly and "on" or "off",1) end
  if i.KeyCode==Enum.KeyCode.X then HY.Set("mv_noclip",not S.mv_noclip) notify("CLIP",S.mv_noclip and "on" or "off",1) end
  if i.KeyCode==Enum.KeyCode.T then HY.Set("trig_on",not S.trig_on) notify("TRIG",S.trig_on and "on" or "off",1) end
end))

--==================== INIT =====================
Pr.cap()
HY.Start()
buildMenu()
buildMob()
HY.Ready=true
win.Visible=false
notify("HYP "..HY.Ver,"Knopka = menu | K/F/X/T = hotkeys",4)

--==================== UNLOAD ===================
function HY.Unload()
  HY.Ready=false
  for n in pairs(HY.Loops) do pcall(function() RS:UnbindFromRenderStep(n) end) end
  HY.Loops={}
  for _,c in ipairs(HY.Conns) do pcall(function() c:Disconnect() end) end
  for _,c in ipairs(conns) do pcall(function() c:Disconnect() end) end
  Pool.flush()
  if Mv.fly then Mv.setFly(false) end
  if Mv.clip then Mv.setClip(false) end
  Mv.unown() Wd.apply(false)
  local c,h=char()
  if h and Pr.base.jp then h.JumpPower=Pr.base.jp h.WalkSpeed=Pr.base.ws end
  if c then local hd=c:FindFirstChild("Head") if hd and Pr.hn then hd.Size=Pr.hn end end
  pcall(function() RGui:Destroy() gui:Destroy() nG:Destroy() end)
  getgenv().HY=nil getgenv().HYPERION=nil
  print("[HY] unloaded")
end
