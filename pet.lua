local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
if PG:FindFirstChild("Z") then PG.Z:Destroy() end
local S=Instance.new("ScreenGui")
S.Name="Z" S.DisplayOrder=9999 S.ResetOnSpawn=false S.Parent=PG
local W=Instance.new("Frame")
W.Size=UDim2.new(0,320,0,340) W.Position=UDim2.new(0.5,-160,0.06,0)
W.BackgroundColor3=Color3.fromRGB(8,10,14)
W.Active=true W.Draggable=true W.Parent=S
Instance.new("UICorner",W).CornerRadius=UDim.new(0,8)
local SC=Instance.new("ScrollingFrame")
SC.Size=UDim2.new(1,-12,0,148) SC.Position=UDim2.new(0,6,0,6)
SC.BackgroundTransparency=1 SC.CanvasSize=UDim2.new(0,0,0,0)
SC.ScrollBarThickness=3 SC.Parent=W
local A1=Instance.new("UIListLayout")
A1.Padding=UDim.new(0,3) A1.Parent=SC
local BT=Instance.new("ScrollingFrame")
BT.Size=UDim2.new(1,-12,1,-160) BT.Position=UDim2.new(0,6,0,158)
BT.BackgroundTransparency=1 BT.CanvasSize=UDim2.new(0,0,0,0)
BT.ScrollBarThickness=3 BT.Parent=W
local A2=Instance.new("UIListLayout")
A2.Padding=UDim.new(0,4) A2.Parent=BT
task.spawn(function() while S.Parent do task.wait(0.4)
SC.CanvasSize=UDim2.new(0,0,0,A1.AbsoluteContentSize.Y)
BT.CanvasSize=UDim2.new(0,0,0,A2.AbsoluteContentSize.Y) end end)
local LOG={}
local function say(t) t=tostring(t) LOG[#LOG+1]=t print("[Z] "..t)
local l=Instance.new("TextLabel")
l.Size=UDim2.new(1,-4,0,0) l.AutomaticSize=Enum.AutomaticSize.Y
l.BackgroundTransparency=1 l.Text="» "..t
l.TextColor3=Color3.fromRGB(190,235,210) l.Font=Enum.Font.Code
l.TextSize=11 l.TextWrapped=true
l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=SC end
local function box(t,cb) local b=Instance.new("TextButton")
b.Size=UDim2.new(1,-4,0,26) b.BackgroundColor3=Color3.fromRGB(28,32,42)
b.Text=t b.TextColor3=Color3.new(1,1,1)
b.Font=Enum.Font.GothamMedium b.TextSize=12
b.BorderSizePixel=0 b.Parent=BT
Instance.new("UICorner",b).CornerRadius=UDim.new(0,5)
if cb then b.MouseButton1Click:Connect(cb) end return b end
local function inp(ph,d) local t=Instance.new("TextBox")
t.Size=UDim2.new(1,-4,0,26)
t.BackgroundColor3=Color3.fromRGB(20,22,28)
t.Text=d or "" t.PlaceholderText=ph
t.TextColor3=Color3.new(1,1,1) t.Font=Enum.Font.Gotham
t.TextSize=12 t.BorderSizePixel=0 t.Parent=BT
Instance.new("UICorner",t).CornerRadius=UDim.new(0,5) return t end
local M={}
for _,d in RS.Network:GetDescendants() do
if d.ClassName:find("Remote") then M[#M+1]=d end end
say("remo: "..#M)
local function get(n) for _,x in M do if x.Name==n then return x end end end
local function T(nm,...) local r=get(nm)
if not r then say("X "..nm) return end
local a={...}
local z={pcall(function()
if r:IsA("RemoteEvent") then return r:FireServer(table.unpack(a)) end
return r:InvokeServer(table.unpack(a)) end)}
local o={} for i=2,#z do o[#o+1]=tostring(z[i]):sub(1,70) end
say((z[1] and "OK " or "ER ")..nm.." -> "..(#o>0 and table.concat(o," | ") or "void")) end
local MUL={k=1e3,m=1e6,b=1e9,t=1e12,q=1e15,s=1e18}
local function num(s) s=tostring(s):lower():gsub("%s","")
local d=s:gsub("[^%d]","")
local n=tonumber(d) if not n then return nil end
local x=s:match("([kmbtqs])") if x then n=n*(MUL[x] or 1) end
return n end
local function fmt(v) local u={{"s",1e18},{"q",1e15},{"t",1e12},
{"b",1e9},{"m",1e6},{"k",1e3}}
for _,x in u do if v>=x[2] then return string.format("%.2f%s",v/x[2],x[1]) end end
return tostring(math.floor(v)) end
local function curRoot() local p=PG:FindFirstChild("MainLeft")
if p then p=p:FindFirstChild("Left") end
if p then p=p:FindFirstChild("Currency") end return p end
local function scan() local o={} local c=curRoot()
if not c then return o end
for _,f in c:GetChildren() do local a=f:FindFirstChild("Amount")
if a then o[#o+1]={n=f.Name,l=a} end end
return o end
box("ВАЛЮТЫ",function() local c=scan()
if #c==0 then say("Currency не найдена") end
for _,x in c do say(x.n.." = "..x.l.Text) end end)
local dia=inp("Сколько диамов",1e15)
box("ДИAMONDS -> значение",function() local v=num(dia.Text)
if not v then say("не распарсил") return end
for _,x in scan() do
if x.n:lower():find("diamond") then
x.l.Text=fmt(v) say(x.n.." -> "..fmt(v)) end end end)
local egg=inp("Название яйца","Wooden Egg")
box("ТЕСТ ЯЙЦА",function() local n=egg.Text
T("CustomEggs_Get"); T("Farming_GetEggs")
T("Eggs_RequestPurchase",n); T("Eggs_RequestPurchase",1)
T("Eggs_RequestPurchase",n,10); T("Eggs_RequestPurchase",1,10)
T("CustomEggs_Hatch",n); T("Exclusive Eggs: Open"); T("Exclusive Eggs: Open",1) end)
local code=inp("Промокод","TOXIC")
box("РЕДЕМ КОДА",function() local c=code.Text
T("PromoCodes: Redeem",c); T("MerchCodes: Redeem",c)
T("PrestonShop_CheckCode",c) end)
box("КОДЫ СПИКОМ",function()
for _,c in {"TOXIC","GAMING","PS99","LUCKY","MYTHIC","SPRING"} do
T("PromoCodes: Redeem",c) end end)
box("ПЕТЫ",function() T("Pets_GetEquipped") end)
local hz=false
local hb=box("AUTO HATCH: OFF",function() hz=not hz
hb.Text="AUTO HATCH: "..(hz and "ON" or "OFF") end)
local fw=false
local fb=box("AUTO FARM: OFF",function() fw=not fw
fb.Text="AUTO FARM: "..(fw and "ON" or "OFF") end)
local KW={"break","block","tile","rock","grass","stone","wood","ore"}
local function tgt() local best,bd
for _,d in workspace:GetDescendants() do
if d:IsA("BasePart") then local n=d.Name:lower()
for _,k in KW do if n:find(k,1,true) then
local dd=(d.Position-bd):Magnitude break end end end end
return best end
task.spawn(function() while task.wait(0.25) do
if hz then local r=get("AutoHatch_Toggle")
if r then pcall(function() r:FireServer() end) end end
if fw then local c=LP.Character
local rp=c and c:FindFirstChild("HumanoidRootPart")
if rp then local bp,bd
for _,d in workspace:GetDescendants() do
if d:IsA("BasePart") then
for _,k in KW do
if d.Name:lower():find(k,1,true) then
local dd=(d.Position-rp.Position).Magnitude
if dd<90 and (not bd or dd<bd) then bp,bd=d.Position,dd end
break end end end end
if bp then rp.CFrame=CFrame.new(bp+Vector3.new(0,2,0))
local r=get("BR_Resync") if r then pcall(r.FireServer,r) end
local a=get("BR_SetAnchor") if a then pcall(a.FireServer,a,rp.CFrame) end
end end end end)
box("КОПИРОВАТЬ ЛОГ",function() local t=table.concat(LOG,"\n")
if setclipboard then pcall(setclipboard,t) end
say("скопировано "..#t.." симв.") end)
box("ОЧИСТИТЬ ЛОГ",function() for _,c in SC:GetChildren() do
if c:IsA("TextLabel") then c:Destroy() end end LOG={} end)
say("FINAL готов. Жми ВАЛЮТЫ и ТЕСТ ЯЙЦА")
