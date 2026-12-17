local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
if PG:FindFirstChild("CHEAT") then PG.CHEAT:Destroy() end
local G=Instance.new("ScreenGui")
G.Name="CHEAT" G.ResetOnSpawn=false G.DisplayOrder=9999 G.Parent=PG
local W=Instance.new("Frame")
W.Size=UDim2.new(0,300,0,320)
W.Position=UDim2.new(0.5,-150,0.04,0)
W.BackgroundColor3=Color3.fromRGB(10,11,16)
W.BorderSizePixel=0 W.Active=true W.Draggable=true W.Parent=G
local CR=Instance.new("UICorner") CR.Parent=W
local LG=Instance.new("ScrollingFrame")
LG.Size=UDim2.new(1,-12,0,112) LG.Position=UDim2.new(0,6,0,6)
LG.BackgroundTransparency=1 LG.ScrollBarThickness=3
LG.CanvasSize=UDim2.new(0,0,0,0) LG.Parent=W
local L1=Instance.new("UIListLayout") L1.Parent=LG
local BN=Instance.new("ScrollingFrame")
BN.Size=UDim2.new(1,-12,1,-124) BN.Position=UDim2.new(0,6,0,124)
BN.BackgroundTransparency=1 BN.ScrollBarThickness=3
BN.CanvasSize=UDim2.new(0,0,0,0) BN.Parent=W
local L2=Instance.new("UIListLayout")
L2.Padding=UDim.new(0,4) L2.SortOrder=Enum.SortOrder.LayoutOrder L2.Parent=BN
local ORD=0
local LOG={}
local function SAY(t)
	t=tostring(t) LOG[#LOG+1]=t print("[C] "..t)
	local e=Instance.new("TextLabel")
	e.Size=UDim2.new(1,-4,0,0)
	e.AutomaticSize=Enum.AutomaticSize.Y
	e.BackgroundTransparency=1
	e.Text="» "..t
	e.TextColor3=Color3.fromRGB(180,235,205)
	e.Font=Enum.Font.Code e.TextSize=11
	e.TextWrapped=true
	e.TextXAlignment=Enum.TextXAlignment.Left
	e.Parent=LG
	local k=LG:GetChildren()
	if #k>150 then for i=1,#k-150 do if k[i]:IsA("TextLabel") then k[i]:Destroy() end end end
end
local function BTN(txt,fn)
	ORD=ORD+1
	local b=Instance.new("TextButton")
	b.Size=UDim2.new(1,-4,0,26)
	b.LayoutOrder=ORD
	b.BackgroundColor3=Color3.fromRGB(28,32,42)
	b.Text=txt b.TextColor3=Color3.new(1,1,1)
	b.Font=Enum.Font.GothamMedium b.TextSize=12
	b.BorderSizePixel=0 b.Parent=BN
	local c=Instance.new("UICorner") c.Parent=b
	if fn then b.MouseButton1Click:Connect(function()
		local ok,e=pcall(fn)
		if not ok then SAY("ERR: "..tostring(e):sub(1,60)) end
	end) end
	return b
end
local function INP(ph,val)
	ORD=ORD+1
	local t=Instance.new("TextBox")
	t.Size=UDim2.new(1,-4,0,26)
	t.LayoutOrder=ORD
	t.BackgroundColor3=Color3.fromRGB(20,22,28)
	t.Text=val or "" t.PlaceholderText=ph
	t.TextColor3=Color3.new(1,1,1)
	t.Font=Enum.Font.Gotham t.TextSize=12
	t.ClearTextOnFocus=false t.BorderSizePixel=0
	t.Parent=BN
	local c=Instance.new("UICorner") c.Parent=c and Instance.new("UICorner")
	return t
end
task.spawn(function()
	while G.Parent do
		task.wait(0.4)
		LG.CanvasSize=UDim2.new(0,0,0,L1.AbsoluteContentSize.Y)
		BN.CanvasSize=UDim2.new(0,0,0,L2.AbsoluteContentSize.Y)
	end
end)
local REM={}
for _,d in RS.Network:GetDescendants() do
	if d.ClassName:find("Remote") then REM[#REM+1]=d end
end
local function RR(n)
	for _,x in REM do if x.Name==n then return x end end
	return nil
end
local function CALL(n,...)
	local r=RR(n)
	if not r then return nil,"no remote" end
	local a={...}
	local z={pcall(function()
		if r:IsA("RemoteEvent") then return r:FireServer(table.unpack(a)) end
		return r:InvokeServer(table.unpack(a))
	end)}
	if not z[1] then return nil,tostring(z[2]) end
	local o={}
	for i=2,#z do o[#o+1]=tostring(z[i]):sub(1,40) end
	return table.concat(o," | ")
end
local EGG="Mossy Egg"
local AMT=10
local function HATCH()
	local r=RR("Eggs_RequestPurchase")
	if not r then SAY("нет Eggs_RequestPurchase") return false end
	local ok,v=pcall(function() return r:InvokeServer(EGG,AMT) end)
	return ok and v~=false and v~=nil
end
local TH=workspace:FindFirstChild("__THINGS")
local function EGGNAMES()
	local o={}
	local z=TH and TH:FindFirstChild("ZoneEggs")
	if not z then return o end
	for _,zn in z:GetChildren() do
		for _,e in zn:GetChildren() do
			local nm=nil
			for _,x in e:GetDescendants() do
				if x:IsA("TextLabel") then
					local s=x.Text
					if s and s:find("Egg") and not s:find("Capsule") then nm=s end
				end
			end
			o[#o+1]=tostring(e.Name).." = "..tostring(nm or "?")
		end
	end
	return o
end
local function CUR()
	local c=PG:FindFirstChild("MainLeft")
	if c then c=c:FindFirstChild("Left") end
	if c then c=c:FindFirstChild("Currency") end
	return c
end
local function LABEL(f)
	local x=f:FindFirstChild("Amount")
	if x and (x:IsA("TextLabel") or x:IsA("TextBox")) then return x end
	for _,y in f:GetDescendants() do
		if y:IsA("TextLabel") then return y end
	end
	return nil
end
local MUL={k=1e3,m=1e6,b=1e9,t=1e12,q=1e15,s=1e18}
local function NUM(s)
	s=tostring(s):lower()
	local n=tonumber(s:gsub("[^%d%.]",""))
	if not n then return nil end
	local f=s:match("([kmbtqs])")
	if f then n=n*(MUL[f] or 1) end
	return n
end
local function FMT(v)
	local u={{"s",1e18},{"q",1e15},{"t",1e12},{"b",1e9},{"m",1e6},{"k",1e3}}
	for _,x in u do
		if v>=x[2] then return string.format("%.2f%s",v/x[2],x[1]) end
	end
	return tostring(math.floor(v))
end
local BREAK=false
local HATCHON=false
local function BESTBK(rp)
	local b=TH and TH:FindFirstChild("Breakables")
	if not b then return nil end
	local best,bd
	for _,zn in b:GetChildren() do
		for _,e in zn:GetChildren() do
			local h=e:FindFirstChild("Hitbox") or e:FindFirstChildWhichIsA("BasePart")
			if h then
				local d=(h.Position-rp.Position).Magnitude
				if d<80 and (not bd or d<bd) then best,bd=h.Position,d end
			end
		end
	end
	return best
end
local function BESTEGG(rp)
	local z=TH and TH:FindFirstChild("ZoneEggs")
	if not z then return nil end
	local best,bd
	for _,zn in z:GetChildren() do
		for _,e in zn:GetChildren() do
			local p=e:FindFirstChildWhichIsA("BasePart")
			if p then
				local d=(p.Position-rp.Position).Magnitude
				if d<80 and (not bd or d<bd) then best,bd=p.Position,d end
			end
		end
	end
	return best
end
local EG=INP("Яйцо",EGG)
local AM=INP("Сколько открыть","10")
BTN("ЯЙЦО x1",function()
	EGG=EG.Text AMT=tonumber(AM.Text) or 1
	SAY("buy "..EGG.." x"..AMT.." -> "..tostring(HATCH()))
end)
local HB=BTN("AUTO HATCH: OFF",function() end)
HB.MouseButton1Click:Connect(function()
	HATCHON=not HATCHON
	HB.Text="AUTO HATCH: "..(HATCHON and "ON" or "OFF")
	HB.BackgroundColor3=HATCHON and Color3.fromRGB(38,120,84) or Color3.fromRGB(28,32,42)
end)
local FB=BTN("AUTO BREAK: OFF",function() end)
FB.MouseButton1Click:Connect(function()
	BREAK=not BREAK
	FB.Text="AUTO BREAK: "..(BREAK and "ON" or "OFF")
	FB.BackgroundColor3=BREAK and Color3.fromRGB(38,120,84) or Color3.fromRGB(28,32,42)
end)
BTN("СПИСОК ЯИЦ",function()
	local o=EGGNAMES()
	SAY("найдено: "..#o)
	for i=1,math.min(#o,12) do SAY(o[i]) end
end)
BTN("ВАЛЮТЫ",function()
	local c=CUR()
	if not c then SAY("Currency не найдена") return end
	for _,f in c:GetChildren() do
		local x=LABEL(f)
		if x then SAY(f.Name.." = "..x.Text) end
	end
end)
local DV=INP("Сумма диамов","999T")
BTN("ЗАПИСАТЬ ДИАМАНДЫ",function()
	local v=NUM(DV.Text)
	if not v then SAY("не распарсил: "..DV.Text) return end
	local c=CUR()
	if not c then SAY("нет Currency") return end
	local n=0
	for _,f in c:GetChildren() do
		local x=LABEL(f)
		if x and f.Name:lower():find("diamond") then
			x.Text=FMT(v) SAY(f.Name.." -> "..FMT(v)) n=n+1
		end
	end
	if n==0 then SAY("диамонты не найдены") end
end)
local CD=INP("Промокод","TOXIC")
BTN("РЕДЕМ КОД",function()
	SAY("promo: "..tostring(CALL("PromoCodes: Redeem",CD.Text)))
	SAY("merch: "..tostring(CALL("MerchCodes: Redeem",CD.Text)))
end)
BTN("КОДЫ СПИСКОМ",function()
	for _,c in {"TOXIC","GAMING","PS99","LUCKY","MYTHIC","SPRING","EASTER","HOLIDAY","SUBSCRIBE"} do
		local r=CALL("PromoCodes: Redeem",c)
		SAY(c.." -> "..tostring(r):sub(1,30))
	end
end)
BTN("ПЕТЫ: ЭКИПА",function()
	SAY("equipBest: "..tostring(CALL("Pets_EquipBest",10)))
	SAY("autoEquip: "..tostring(CALL("Pets_ToggleAutoEquip",true)))
end)
BTN("ДАННЫЕ: БУСТЫ",function()
	SAY("boosts: "..tostring(CALL("Boosts: Get Boosts Data")))
	SAY("hatchCount: "..tostring(CALL("Index: Request Hatch Count")))
end)
BTN("РАЗНОЕ: ДЖДЬ/РЕБЁРС",function()
	SAY("rain: "..tostring(CALL("Currency_Rain")))
	SAY("rebirth: "..tostring(CALL("Rebirth_Request")))
end)
BTN("ПРОБА SELL",function()
	local cands={"SellAll","Pets_SellAll","Inventory_SellAll","Sell","Junk_Sell","Convert"}
	for _,n in cands do
		SAY(n..": "..tostring(CALL(n,1)))
	end
end)
BTN("ОЧИСТИТЬ ЛОГ",function()
	LOG={}
	for _,x in LG:GetChildren() do
		if x:IsA("TextLabel") then x:Destroy() end
	end
end)
BTN("КОПИРОВАТЬ ЛОГ",function()
	local t=table.concat(LOG,"\n")
	if setclipboard then pcall(setclipboard,t) end
	SAY("скопировано "..#t.." символов")
end)
task.spawn(function()
	while task.wait(0.12) do
		if HATCHON then HATCH() end
		if BREAK then
			local ch=LP.Character
			local rp=ch and ch:FindFirstChild("HumanoidRootPart")
			if rp then
				local b=BESTBK(rp)
				if b then
					rp.CFrame=CFrame.new(b+Vector3.new(0,3,0))
					pcall(function() RR("BR_SetAnchor"):FireServer(rp.CFrame) end)
					pcall(function() RR("BR_SetTarget"):FireServer(b) end)
					pcall(function() RR("BR_Resync"):FireServer() end)
				else
					local e=BESTEGG(rp)
					if e then rp.CFrame=CFrame.new(e+Vector3.new(0,3,0)) end
				end
			end
		end
	end
end)
SAY("МЕНЮ готово. Ремоутов: "..#REM)
SAY("Формат яйца: "..EG.." x"..AMT)
end)
if not ok0 then SAY("ОШИБКА ЗАГРУЗКИ: "..tostring(e0):sub(1,80)) end
