local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
local M={}
for _,d in RS.Network:GetDescendants() do if d.ClassName:find("Remote") then M[#M+1]=d end end
local function R(n) for _,x in M do if x.Name==n then return x end end end
local function call(n,...) local r=R(n) if not r then return nil end local z={pcall(function() if r:IsA("RemoteEvent") then return r:FireServer(...) end return r:InvokeServer(...) end)} return z[2] end
local function buy(nm,am) local v=call("Eggs_RequestPurchase",nm,am) return v~=false and v~=nil end
local function eggList() local o={} local t=workspace.__THINGS and workspace.__THINGS:FindFirstChild("ZoneEggs") if not t then return o end for _,zn in t:GetChildren() do for _,e in zn:GetChildren() do local nm=nil for _,x in e:GetDescendants() do if x:IsA("TextLabel") then local s=x.Text if s:find("Egg") and not s:find("Capsule") then nm=s end end end o[#o+1]={n=nm or "?",p=e:FindFirstChildWhichIsA("BasePart")} end end return o end
local function cur() local c=PG:FindFirstChild("MainLeft") if c then c=c:FindFirstChild("Left") end if c then c=c:FindFirstChild("Currency") end return c end
if PG:FindFirstChild("FIN9") then PG.FIN9:Destroy() end
local g=Instance.new("ScreenGui");g.Name="FIN9";g.ResetOnSpawn=false;g.DisplayOrder=9999;g.Parent=PG
local w=Instance.new("Frame");w.Size=UDim2.new(0,300,0,300);w.Position=UDim2.new(0.5,-150,0.05,0)
w.BackgroundColor3=Color3.fromRGB(10,11,16);w.Active=true;w.Draggable=true;w.Parent=g
Instance.new("UICorner",w)
local lg=Instance.new("ScrollingFrame");lg.Size=UDim2.new(1,-12,0,110);lg.Position=UDim2.new(0,6,0,6)
lg.BackgroundTransparency=1;lg.CanvasSize=UDim2.new(0,0,0,0);lg.Parent=w
local a1=Instance.new("UIListLayout");a1.Parent=lg
local bn=Instance.new("ScrollingFrame");bn.Size=UDim2.new(1,-12,1,-122);bn.Position=UDim2.new(0,6,0,122)
bn.BackgroundTransparency=1;bn.CanvasSize=UDim2.new(0,0,0,0);bn.Parent=w
local a2=Instance.new("UIListLayout");a2.Padding=UDim.new(0,4);a2.Parent=bn
task.spawn(function() while g.Parent do task.wait(0.4) lg.CanvasSize=UDim2.new(0,0,0,a1.AbsoluteContentSize.Y) bn.CanvasSize=UDim2.new(0,0,0,a2.AbsoluteContentSize.Y) end end)
local LOG={}
local function say(t) t=tostring(t);LOG[#LOG+1]=t;print("[F9] "..t) local e=Instance.new("TextLabel")
e.Size=UDim2.new(1,-4,0,0);e.AutomaticSize=Enum.AutomaticSize.Y;e.BackgroundTransparency=1
e.Text="» "..t;e.TextColor3=Color3.fromRGB(180,235,205);e.Font=Enum.Font.Code
e.TextSize=11;e.TextWrapped=true;e.Parent=lg end
local function btn(t,f) local b=Instance.new("TextButton")
b.Size=UDim2.new(1,-4,0,26);b.BackgroundColor3=Color3.fromRGB(28,32,42)
b.Text=t;b.TextColor3=Color3.new(1,1,1);b.Font=Enum.Font.GothamMedium
b.TextSize=12;b.BorderSizePixel=0;b.Parent=bn;Instance.new("UICorner",b)
if f then b.MouseButton1Click:Connect(f) end;return b end
local function inp(p,d) local t=Instance.new("TextBox")
t.Size=UDim2.new(1,-4,0,26);t.BackgroundColor3=Color3.fromRGB(20,22,28)
t.Text=d or "";t.PlaceholderText=p;t.TextColor3=Color3.new(1,1,1)
t.Font=Enum.Font.Gotham;t.TextSize=12;t.ClearTextOnFocus=false
t.BorderSizePixel=0;t.Parent=bn;Instance.new("UICorner",t);return t end
local EN=inp("Яйцо","Mossy Egg")
local AM=inp("За раз","10")
local on=false
local hb=btn("AUTO HATCH: OFF",function() on=not on;hb.Text="AUTO HATCH: "..(on and"ON"or"OFF") end)
btn("ОДИН ЗАХОД",function() say(buy(EN.Text,tonumber(AM.Text) or 1) and "куплено" or "false") end)
btn("СПИСОК ЯИЦ",function() local o=eggList() say("яиц: "..#o) for i=1,math.min(#o,14) do say(o[i].n) end end)
btn("ВАЛЮТЫ",function() local c=cur() if not c then say("нет") return end for _,f in c:GetChildren() do local x=f:FindFirstChild("Amount") if not x then for _,y in f:GetDescendants() do if y:IsA("TextLabel") then x=y break end end end if x then say(f.Name.." = "..x.Text) end end end)
local DV=inp("Диамонты","999T")
btn("ЗАПИСАТЬ ДИАМАНДЫ",function() local s=DV.Text:lower() local v=tonumber(s:gsub("[^%d%.]",""))
local mp={k=1e3,m=1e6,b=1e9,t=1e12,q=1e15} local x=s:match("([kmbtq])")
if v and x then v=v*(mp[x] or 1) end if not v then say("err") return end
local u={{"q",1e15},{"t",1e12},{"b",1e9},{"m",1e6},{"k",1e3}} local tx=tostring(math.floor(v))
for _,y in u do if v>=y[2] then tx=string.format("%.2f%s",v/y[2],y[1]) end end
local c=cur() if not c then return end
for _,f in c:GetChildren() do local l2=f:FindFirstChild("Amount") if not l2 then for _,y in f:GetDescendants() do if y:IsA("TextLabel") then l2=y break end end end
if l2 and f.Name:lower():find("diamond") then l2.Text=tx;say(f.Name.." -> "..tx) end end end)
local CD=inp("Промокод","TOXIC")
btn("РЕДЕМ",function() say("promo: "..tostring(call("PromoCodes: Redeem",CD.Text))) end)
local fw=false
local fb=btn("AUTO BREAK: OFF",function() fw=not fw;fb.Text="AUTO BREAK: "..(fw and"ON"or"OFF") end)
btn("ЭКИПА ПЕТОВ",function() call("Pets_EquipBest",10);call("Pets_ToggleAutoEquip",true) end)
btn("КОПИРОВАТЬ ЛОГ",function() local t=table.concat(LOG,"\n") if setclipboard then pcall(setclipboard,t) end say("copied") end)
task.spawn(function() local tk=0 while task.wait(0.12) do
if on then buy(EN.Text,tonumber(AM.Text) or 1) end
if fw then tk=tk+1 if tk>40 then tk=0 end
local ch=LP.Character;local rp=ch and ch:FindFirstChild("HumanoidRootPart")
if rp then local bl=workspace.__THINGS and workspace.__THINGS:FindFirstChild("Breakables")
if bl then local best,bd
for _,zn in bl:GetChildren() do for _,e in zn:GetChildren() do
local h=e:FindFirstChild("Hitbox") or e:FindFirstChildWhichIsA("BasePart")
if h then local d=(h.Position-rp.Position).Magnitude if d<70 and (not bd or d<bd) then best,bd=h,d end end end end
if best then rp.CFrame=CFrame.new(best.Position+Vector3.new(0,2,0)) end end end end end end)
say("FIN9 готов. Ремоутов: "..#M)
