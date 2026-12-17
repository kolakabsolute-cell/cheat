local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
if PG:FindFirstChild("FIN") then PG.FIN:Destroy() end
local S=Instance.new("ScreenGui")
S.Name="FIN" S.ResetOnSpawn=false S.DisplayOrder=9999 S.Parent=PG
local W=Instance.new("Frame")
W.Size=UDim2.new(0,300,0,300) W.Position=UDim2.new(0.5,-150,0.06,0)
W.BackgroundColor3=Color3.fromRGB(10,11,16) W.Active=true W.Draggable=true W.Parent=S
Instance.new("UICorner",W).CornerRadius=UDim.new(0,8)
local LG=Instance.new("ScrollingFrame")
LG.Size=UDim2.new(1,-12,0,130) LG.Position=UDim2.new(0,6,0,6)
LG.BackgroundTransparency=1 LG.ScrollBarThickness=3
LG.CanvasSize=UDim2.new(0,0,0,0) LG.Parent=W
local A1=Instance.new("UIListLayout") A1.Padding=UDim.new(0,3) A1.Parent=LG
local BN=Instance.new("ScrollingFrame")
BN.Size=UDim2.new(1,-12,1,-142) BN.Position=UDim2.new(0,6,0,140)
BN.BackgroundTransparency=1 BN.ScrollBarThickness=3
BN.CanvasSize=UDim2.new(0,0,0,0) BN.Parent=W
local A2=Instance.new("UIListLayout") A2.Padding=UDim.new(0,4) A2.Parent=BN
task.spawn(function() while S.Parent do task.wait(0.4)
LG.CanvasSize=UDim2.new(0,0,0,A1.AbsoluteContentSize.Y)
BN.CanvasSize=UDim2.new(0,0,0,A2.AbsoluteContentSize.Y) end end)
local LOG={}
local function say(t) t=tostring(t) LOG[#LOG+1]=t print("[FIN] "..t)
local l=Instance.new("TextLabel")
l.Size=UDim2.new(1,-4,0,0) l.AutomaticSize=Enum.AutomaticSize.Y
l.BackgroundTransparency=1 l.Text="» "..t
l.TextColor3=Color3.fromRGB(185,235,205) l.Font=Enum.Font.Code
l.TextSize=11 l.TextWrapped=true
l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=LG end
local function btn(t,cb) local b=Instance.new("TextButton")
b.Size=UDim2.new(1,-4,0,26) b.BackgroundColor3=Color3.fromRGB(28,32,42)
b.Text=t b.TextColor3=Color3.new(1,1,1) b.Font=Enum.Font.GothamMedium
b.TextSize=12 b.BorderSizePixel=0 b.Parent=BN
Instance.new("UICorner",b).CornerRadius=UDim.new(0,5)
if cb then b.MouseButton1Click:Connect(cb) end return b end
local function inp(p,d) local t=Instance.new("TextBox")
t.Size=UDim2.new(1,-4,0,26) t.BackgroundColor3=Color3.fromRGB(20,22,28)
t.Text=d or "" t.PlaceholderText=p t.TextColor3=Color3.new(1,1,1)
t.Font=Enum.Font.Gotham t.TextSize=12 t.ClearTextOnFocus=false
t.BorderSizePixel=0 t.Parent=BN
Instance.new("UICorner",t).CornerRadius=UDim.new(0,5) return t end
local M={}
for _,d in RS.Network:GetDescendants() do
if d.ClassName:find("Remote") then M[#M+1]=d end end
local function R(n) for _,x in M do if x.Name==n then return x end end end
local function call(n,...)
local r=R(n) if not r then say("X "..n) return nil end
local a={...}
local z={pcall(function()
if r:IsA("RemoteEvent") then return r:FireServer(table.unpack(a)) end
return r:InvokeServer(table.unpack(a)) end)}
if not z[1] then say("ER "..n.." "..tostring(z[2]):sub(1,45)) return nil end
local o={} for i=2,#z do o[#o+1]=tostring(z[i]):sub(1,45) end
return z[2] end
local hz,fw=false,false
local eggName,eggAmt="Wooden Egg",10
local WINNER=nil
local function tryBuy(nm,am)
local r=R("Eggs_RequestPurchase") if not r then return nil end
local F={{nm,am},{am,nm},{nm},{nm,am,1},{["name"]=nm,["amount"]=am}}
local L={"pos","rev","one","p3","dict"}
for i,f in F do
local z={pcall(function()
if r:IsA("RemoteEvent") then return r:FireServer(table.unpack(f)) end
return r:InvokeServer(table.unpack(f)) end)}
if z[1] then
local v=z[2]
if v~=false and v~=nil then WINNER={i=i,args=f} say("✅ формат "..L[i].." -> "..tostring(v):sub(1,40)) return true end
end
task.wait(0.05) end
return false end
local function curRoot() local c=PG:FindFirstChild("MainLeft")
if c then c=c:FindFirstChild("Left") end
if c then c=c:FindFirstChild("Currency") end return c end
local function lbl(f) for _,x in f:GetDescendants() do
if x.Name=="Amount" and (x:IsA("TextLabel") or x:IsA("TextBox")) then return x end end
for _,x in f:GetDescendants() do if x:IsA("TextLabel") then return x end end return nil end
local MUL={k=1e3,m=1e6,b=1e9,t=1e12,q=1e15}
local function num(s) s=tostring(s):lower():gsub("%s","")
local n=tonumber(s:gsub("[^%d%.]","")) if not n then return nil end
local x=s:match("([kmbtq])") if x then n=n*(MUL[x] or 1) end return n end
local function fmt(v) local u={{"q",1e15},{"t",1e12},{"b",1e9},{"m",1e6},{"k",1e3}}
for _,x in u do if v>=x[2] then return string.format("%.2f%s",v/x[2],x[1]) end end
return tostring(math.floor(v)) end
local EN=inp("Название яйца","Wooden Egg")
local EA=inp("Сколько открыть","10")
btn("ПОИСК ФОРМАТА ЯЙЦА",function()
eggName=EN.Text eggAmt=tonumber(EA.Text) or 10
say("тест: "..eggName.." x"..eggAmt)
local v=call("CustomEggs_Get")
say("CustomEggs_Get = "..tostring(v))
call("Index: Request Hatch Count")
tryBuy(eggName,eggAmt)
if not WINNER then say("❌ ни один формат не прошёл") end end)
local hb=btn("AUTO HATCH: OFF",function()
hz=not hz hb.Text="AUTO HATCH: "..(hz and "ON" or "OFF") end)
local fb=btn("AUTO FARM: OFF",function()
fw=not fw fb.Text="AUTO FARM: "..(fw and "ON" or "OFF") end)
btn("ВАЛЮТЫ",function() local c=curRoot()
if not c then say("нет Currency") return end
for _,f in c:GetChildren() do local x=lbl(f)
if x then say(f.Name.." = "..x.Text) end end end)
local DV=inp("Сумма диамов","999T")
btn("ЗАПИСАТЬ ДИАМАНДЫ",function()
local v=num(DV.Text) if not v then say("не распарсил") return end
local c=curRoot() if not c then return end
for _,f in c:GetChildren() do local x=lbl(f)
if x and f.Name:lower():find("diamond") then x.Text=fmt(v) say(f.Name.." -> "..fmt(v)) end end end)
local CD=inp("Промокод","TOXIC")
btn("РЕДЕМ КОД",function()
call("PromoCodes: Redeem",CD.Text)
call("MerchCodes: Redeem",CD.Text) end)
btn("КОДЫ СПИСКОМ",function()
for _,c in {"TOXIC","GAMING","LUCKY","MYTHIC","SPRING","EASTER","HOLIDAY"} do
call("PromoCodes: Redeem",c) end end)
btn("ПЕТЫ: экипа лучших",function()
call("Pets_EquipBest",10) call("Pets_ToggleAutoEquip",true) end)
btn("ДАННЫЕ: бусты/индекс",function()
say("boosts = "..tostring(call("Boosts: Get Boosts Data")))
say("hatch count = "..tostring(call("Index: Request Hatch Count"))) end)
btn("РЕБЁРС",function() call("Rebirth_Request") end)
btn("МОНЕТНЫЙ ДОЖДЬ",function() call("Currency_Rain") end)
btn("СПИН ВРАТА",function() call("Spinny Wheel: Request Spin") end)
btn("РАЗБИТЬ ЛУК-КУБ",function()
call("Random Events: Request Lucky Block Data")
call("MiniLuckyBlock_Consume") end)
btn("КОПИРОВАТЬ ЛОГ",function() local t=table.concat(LOG,"\n")
if setclipboard then pcall(setclipboard,t) end
say("скопировано "..#t) end)
local KW={"break","block","tile","rock","grass","stone","wood","ore"}
task.spawn(function() while task.wait(0.25) do
if hz then
local r=R("AutoHatch_Toggle")
if r then pcall(r.FireServer,r) end
if WINNER then pcall(function()
if r:IsA("RemoteEvent") then else end end) end end
if fw then
local c=LP.Character
local rp=c and c:FindFirstChild("HumanoidRootPart")
if rp then local bp,bd
for _,d in workspace:GetDescendants() do
if d:IsA("BasePart") then local s=d.Name:lower()
for _,k in KW do if s:find(k,1,true) then
local dd=(d.Position-rp.Position).Magnitude
if dd<90 and (not bd or dd<bd) then bp,bd=d.Position,dd end
break end end end end
if bp then rp.CFrame=CFrame.new(bp+Vector3.new(0,2,0))
local a=R("BR_Resync") if a then pcall(a.FireServer,a) end end end end end)
say("FINAL готов. Ремоутов: "..#M)
say("Порядок: ПОИСК ФОРМАТА ЯЙЦА -> AUTO HATCH")
