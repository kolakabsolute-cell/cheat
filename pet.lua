local P=game:GetService("Players").LocalPlayer
local PG=P:WaitForChild("PlayerGui")
if PG:FindFirstChild("MM") then PG.MM:Destroy() end
local g=Instance.new("ScreenGui",PG)
g.Name="MM" g.ResetOnSpawn=false g.DisplayOrder=9999
local f=Instance.new("Frame",g)
f.Size=UDim2.new(0,250,0,320) f.Position=UDim2.new(0.5,-125,0.08,0)
f.BackgroundColor3=Color3.fromRGB(12,13,18) f.BorderSizePixel=0
f.Active=true f.Draggable=true f.Parent=g
Instance.new("UICorner",f)
local sf=Instance.new("ScrollingFrame",f)
sf.Size=UDim2.new(1,-8,1,-88) sf.Position=UDim2.new(0,4,0,4)
sf.BackgroundTransparency=1 sf.CanvasSize=UDim2.new(0,0,0,0)
local sl=Instance.new("UIListLayout",sf)
sl.Padding=UDim.new(0,3) sl.SortOrder=Enum.SortOrder.LayoutOrder
local lg=Instance.new("ScrollingFrame",f)
lg.Size=UDim2.new(1,-8,0,78) lg.Position=UDim2.new(0,4,1,-82)
lg.BackgroundTransparency=1 lg.CanvasSize=UDim2.new(0,0,0,0)
local ll=Instance.new("UIListLayout",lg)
task.spawn(function() while g.Parent do task.wait(0.5)
sf.CanvasSize=UDim2.new(0,0,0,sl.AbsoluteContentSize.Y)
lg.CanvasSize=UDim2.new(0,0,0,ll.AbsoluteContentSize.Y) end end)
local LOG={} local CNT=0
local function SAY(t)
t=tostring(t) LOG[#LOG+1]=t print("[MM] "..t)
local e=Instance.new("TextLabel",lg)
e.Size=UDim2.new(1,-4,0,0) e.AutomaticSize=Enum.AutomaticSize.Y
e.BackgroundTransparency=1 e.Text=t e.Font=Enum.Font.Code
e.TextSize=10 e.TextWrapped=true
e.TextColor3=Color3.fromRGB(170,230,200)
e.TextXAlignment=Enum.TextXAlignment.Left end
local M={}
for _,d in game:GetService("ReplicatedStorage").Network:GetDescendants() do
if d.ClassName:find("Remote") then M[d.Name]=d CNT+=1 end end
local function C(n,...)
local r=M[n] if not r then return "no" end
local z={pcall(function() if r:IsA("RemoteEvent") then return r:FireServer(...) end return r:InvokeServer(...) end)}
return tostring(z[2]):sub(1,28) end
local n=0
local function B(t,fn)
n+=1
local b=Instance.new("TextButton",sf)
b.Size=UDim2.new(1,-4,0,24) b.LayoutOrder=n b.Text=t
b.Font=Enum.Font.Gotham b.TextSize=11 b.BorderSizePixel=0
b.TextColor3=Color3.new(1,1,1)
b.BackgroundColor3=Color3.fromRGB(30,34,44)
b.MouseButton1Click:Connect(function() local ok,e=pcall(fn) if not ok then SAY("ERR "..tostring(e):sub(1,45)) end end)
return b end
local E,A="Mossy Egg",10
B("EGG x1",function() SAY("buy "..E.." x"..A.." -> "..C("Eggs_RequestPurchase",E,A)) end)
local h=false
local hb=B("AUTO HATCH: OFF")
hb.MouseButton1Click:Connect(function() h=not h
hb.Text="AUTO HATCH: "..(h and"ON" or"OFF")
hb.BackgroundColor3=h and Color3.fromRGB(38,120,84) or Color3.fromRGB(30,34,44) end)
local function BK(r)
local bp,bd=nil,nil
local T=workspace:FindFirstChild("__THINGS")
local Bk=T and T:FindFirstChild("Breakables") if not Bk then return nil end
for _,zn in Bk:GetChildren() do
for _,e in zn:GetChildren() do
local hb2=e:FindFirstChild("Hitbox") or e:FindFirstChildWhichIsA("BasePart")
if hb2 then local d=(hb2.Position-r.Position).Magnitude
if d<80 and(not bd or d<bd) then bp,bd=hb2.Position,d end end end end
return bp end
local k=false
local kb=B("AUTO BREAK: OFF")
kb.MouseButton1Click:Connect(function() k=not k
kb.Text="AUTO BREAK: "..(k and"ON" or"OFF")
kb.BackgroundColor3=k and Color3.fromRGB(38,120,84) or Color3.fromRGB(30,34,44) end)
B("EGG NAMES",function()
local o={} local T=workspace:FindFirstChild("__THINGS")
local Z=T and T:FindFirstChild("ZoneEggs") if not Z then SAY("no ZoneEggs") return end
for _,d in Z:GetDescendants() do if d:IsA("TextLabel") and d.Text:find("Egg") and not d.Text:find("Capsule") then o[#o+1]=d.Text end end
SAY(#o..": "..table.concat(o," | ")) end)
B("CURRENCY",function()
local C2=PG.MainLeft.Left.Currency
for _,x in C2:GetChildren() do local a=x:FindFirstChild("Amount")
SAY(x.Name.." = "..(a and a.Text or "?")) end end)
B("DIAMONDS=999T",function()
for _,x in PG.MainLeft.Left.Currency:GetChildren() do
local a=x:FindFirstChild("Amount")
if x.Name:lower():find("diamond") and a then a.Text="999T" SAY("set 999T") end end end)
B("CODES",function()
for _,c in {"TOXIC","GAMING","PS99","LUCKY","MYTHIC"} do SAY(c.." -> "..C("PromoCodes: Redeem",c)) end end)
B("PETS EQUIP",function()
SAY("best: "..C("Pets_EquipBest",10)) SAY("auto: "..C("Pets_ToggleAutoEquip",true)) end)
B("COPY LOG",function()
local t=table.concat(LOG,"\n")
if setclipboard then pcall(setclipboard,t) end
SAY("copied "..#t) end)
task.spawn(function() while task.wait(0.15) do
if h then C("Eggs_RequestPurchase",E,A) end
if k then local c=P.Character local r=c and c:FindFirstChild("HumanoidRootPart")
if r then local p=BK(r) if p then r.CFrame=CFrame.new(p+Vector3.new(0,3,0)) C("BR_Resync") end end end end end)
SAY("MM READY remotes="..CNT)
