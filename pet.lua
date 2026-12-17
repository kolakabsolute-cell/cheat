local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
if PG:FindFirstChild("H9") then PG.H9:Destroy() end
local g=Instance.new("ScreenGui");g.Name="H9";g.ResetOnSpawn=false;g.DisplayOrder=9999;g.Parent=PG
local w=Instance.new("Frame");w.Size=UDim2.new(0,300,0,300);w.Position=UDim2.new(0.5,-150,0.05,0)
w.BackgroundColor3=Color3.fromRGB(10,11,16);w.Active=true;w.Draggable=true;w.Parent=g
Instance.new("UICorner",w)
local lg=Instance.new("ScrollingFrame");lg.Size=UDim2.new(1,-12,0,120);lg.Position=UDim2.new(0,6,0,6)
lg.BackgroundTransparency=1;lg.CanvasSize=UDim2.new(0,0,0,0);lg.Parent=w
local a1=Instance.new("UIListLayout");a1.Parent=lg
local bn=Instance.new("ScrollingFrame");bn.Size=UDim2.new(1,-12,1,-132);bn.Position=UDim2.new(0,6,0,130)
bn.BackgroundTransparency=1;bn.CanvasSize=UDim2.new(0,0,0,0);bn.Parent=w
local a2=Instance.new("UIListLayout");a2.Padding=UDim.new(0,4);a2.Parent=bn
task.spawn(function() while g.Parent do task.wait(0.4)
lg.CanvasSize=UDim2.new(0,0,0,a1.AbsoluteContentSize.Y)
bn.CanvasSize=UDim2.new(0,0,0,a2.AbsoluteContentSize.Y) end end)
local LOG={}
local function say(t) t=tostring(t); LOG[#LOG+1]=t; print("[H9] "..t)
local e=Instance.new("TextLabel"); e.Size=UDim2.new(1,-4,0,0)
e.AutomaticSize=Enum.AutomaticSize.Y; e.BackgroundTransparency=1
e.Text="» "..t; e.TextColor3=Color3.fromRGB(180,235,205)
e.Font=Enum.Font.Code; e.TextSize=11; e.TextWrapped=true
e.TextXAlignment=Enum.TextXAlignment.Left; e.Parent=lg end
local function btn(t,f) local b=Instance.new("TextButton")
b.Size=UDim2.new(1,-4,0,26); b.BackgroundColor3=Color3.fromRGB(28,32,42)
b.Text=t; b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.GothamMedium
b.TextSize=12; b.BorderSizePixel=0; b.Parent=bn
Instance.new("UICorner",b); if f then b.MouseButton1Click:Connect(f) end; return b end
local function inp(p,d) local t=Instance.new("TextBox")
t.Size=UDim2.new(1,-4,0,26); t.BackgroundColor3=Color3.fromRGB(20,22,28)
t.Text=d or ""; t.PlaceholderText=p; t.TextColor3=Color3.new(1,1,1)
t.Font=Enum.Font.Gotham; t.TextSize=12; t.ClearTextOnFocus=false
t.BorderSizePixel=0; t.Parent=bn; Instance.new("UICorner",t); return t end
local M={}
for _,d in RS.Network:GetDescendants() do if d.ClassName:find("Remote") then M[#M+1]=d end end
local function R(n) for _,x in M do if x.Name==n then return x end end end
local function call(n,...)
local r=R(n); if not r then say("X "..n); return nil end
local z={pcall(function()
if r:IsA("RemoteEvent") then return r:FireServer(...) end
return r:InvokeServer(...) end)}
if not z[1] then say("ER "..n); return nil end
return z[2] end
local function eggs()
local o={}; local f=workspace:FindFirstChild("__THINGS")
local z=f and f:FindFirstChild("ZoneEggs"); if not z then return o end
for _,zn in z:GetChildren() do
for _,e in zn:GetChildren() do
local p=e:FindFirstChild("Part") or e:FindFirstChildWhichIsA("BasePart")
if p then o[#o+1]={n=e.Name, id=tostring(e.Name):match("^(%d+)"), p=p} end end end
return o end
local function bks()
local o={}; local f=workspace:FindFirstChild("__THINGS")
local b=f and f:FindFirstChild("Breakables"); if not b then return o end
for _,zn in b:GetChildren() do
for _,e in zn:GetChildren() do
local h=e:FindFirstChild("Hitbox") or e:FindFirstChildWhichIsA("BasePart")
if h then o[#o+1]=h end end end
return o end
local eOn,bOn=false,false
local eb=btn("AUTO EGG: OFF",function() eOn=not eOn; eb.Text="AUTO EGG: "..(eOn and"ON"or"OFF") end)
local bb=btn("AUTO BREAK: OFF",function() bOn=not bOn; bb.Text="AUTO BREAK: "..(bOn and"ON"or"OFF") end)
btn("СПИСОК ЯИЦ",function() local o=eggs(); say("яиц: "..#o)
for i=1,math.min(#o,18) do say(o[i].n) end end)
btn("ТЕСТ ПОКУПКИ",function() local o=eggs()
if #o==0 then say("яиц нет") return end
local id=o[1].id; local r=R("Eggs_RequestPurchase")
if not r then say("нет ремоута") return end
for _,a in {{tonumber(id)},{tonumber(id),1},{id},{tonumber(id),1,1}} do
local z={pcall(function() return r:InvokeServer(table.unpack(a)) end)}
say("{"..tostring(a[1]).."} -> "..tostring(z[2]):sub(1,35)) end end)
local ID=inp("ID яйца","24")
local AM=inp("Сколько открыть","10")
btn("ПОКУПАЯ ЯЙЦО",function() local i=tonumber(ID.Text) or 24; local a=tonumber(AM.Text) or 1
local v=call("Eggs_RequestPurchase",i,a)
say("purchase -> "..tostring(v)); call("Index: Request Hatch Count") end)
btn("ВАЛЮТЫ",function() local c=PG:FindFirstChild("MainLeft")
if c then c=c:FindFirstChild("Left") end
if c then c=c:FindFirstChild("Currency") end
if not c then say("нет Currency") return end
for _,f in c:GetChildren() do local x=f:FindFirstChild("Amount")
if not x then for _,y in f:GetDescendants() do if y:IsA("TextLabel") then x=y break end end end
if x then say(f.Name.." = "..x.Text) end end end)
local DV=inp("Сумма диамов","999T")
btn("ЗАПИСАТЬ ДИАМАНДЫ",function() local s=DV.Text:lower()
local v=tonumber(s:gsub("[^%d%.]",""))
local m={k=1e3,m=1e6,b=1e9,t=1e12,q=1e15}
local x=s:match("([kmbtq])"); if v and x then v=v*(m[x] or 1) end
if not v then say("не распарсил") return end
local u={{"q",1e15},{"t",1e12},{"b",1e9},{"m",1e6},{"k",1e3}}
local txt=tostring(math.floor(v))
for _,y in u do if v>=y[2] then txt=string.format("%.2f%s",v/y[2],y[1]) end end
local c=PG:FindFirstChild("MainLeft")
if c then c=c:FindFirstChild("Left") end
if c then c=c:FindFirstChild("Currency") end
if not c then return end
for _,f in c:GetChildren() do local lbl=f:FindFirstChild("Amount")
if not lbl then for _,y in f:GetDescendants() do if y:IsA("TextLabel") then lbl=y break end end end
if lbl and f.Name:lower():find("diamond") then lbl.Text=txt; say(f.Name.." -> "..txt) end end end)
local CD=inp("Промокод","TOXIC")
btn("РЕДЕМ",function() call("PromoCodes: Redeem",CD.Text); call("MerchCodes: Redeem",CD.Text) end)
btn("КОДЫ СПИСКОМ",function() for _,c in {"TOXIC","GAMING","LUCKY","MYTHIC","SPRING","EASTER","HOLIDAY"} do
call("PromoCodes: Redeem",c) end end)
btn("ПЕТЫ: экипа",function() call("Pets_EquipBest",10); call("Pets_ToggleAutoEquip",true) end)
btn("ДАННЫЕ",function() say("boosts "..tostring(call("Boosts: Get Boosts Data")))
say("hatches "..tostring(call("Index: Request Hatch Count"))) end)
btn("РЕБЁРС",function() call("Rebirth_Request") end)
btn("МОНЕТНЫЙ ДОЖДЬ",function() call("Currency_Rain") end)
btn("КОПИРОВАТЬ ЛОГ",function() local t=table.concat(LOG,"\n")
if setclipboard then pcall(setclipboard,t) end; say("скопировано "..#t) end)
task.spawn(function() while task.wait(0.2) do
local ch=LP.Character; local rp=ch and ch:FindFirstChild("HumanoidRootPart")
if not rp then continue end
if eOn then local best,bd
for _,e in eggs() do local d=(e.p.Position-rp.Position).Magnitude
if d<70 and (not bd or d<bd) then best,bd=e,d end end
if best then rp.CFrame=CFrame.new(best.p.Position+Vector3.new(0,3,0))
local r=R("Eggs_RequestPurchase")
if r then local i=tonumber(best.id)
pcall(function() r:InvokeServer(i,1) end) end end end
if bOn then local list=bks(); local best,bd
for _,h in list do local d=(h.Position-rp.Position).Magnitude
if d<70 and (not bd or d<bd) then best,bd=h,d end end
if best then rp.CFrame=CFrame.new(best.Position+Vector3.new(0,2,0))
local a=R("BR_SetAnchor"); if a then pcall(a.FireServer,a,best.CFrame) end
local r=R("BR_Resync"); if r then pcall(r.FireServer,r) end
local s=R("BR_SetTarget"); if s then pcall(s.FireServer,s,best) end end end end end)
say("H9 готов, ремоутов: "..#M)
say("Порядок: СПИСОК ЯИЦ → ТЕСТ ПОКУПКИ → AUTO EGG")
