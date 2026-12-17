local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
if PG:FindFirstChild("SCN") then PG.SCN:Destroy() end
local S=Instance.new("ScreenGui")
S.Name="SCN" S.DisplayOrder=9999 S.Parent=PG
local W=Instance.new("Frame")
W.Size=UDim2.new(0,330,0,340)
W.Position=UDim2.new(0.5,-165,0.25,0)
W.BackgroundColor3=Color3.fromRGB(10,12,18)
W.Active=true W.Draggable=true W.Parent=S
Instance.new("UICorner",W).CornerRadius=UDim.new(0,10)
local RUN=Instance.new("TextButton")
RUN.Size=UDim2.new(1,-12,0,32)
RUN.Position=UDim2.new(0,6,0,6)
RUN.BackgroundColor3=Color3.fromRGB(38,130,90)
RUN.Text="ЗАПУСТИТЬ СКАН" RUN.TextColor3=Color3.new(1,1,1)
RUN.Font=Enum.Font.GothamBold RUN.TextSize=14 RUN.BorderSizePixel=0 RUN.Parent=W
Instance.new("UICorner",RUN).CornerRadius=UDim.new(0,6)
local T=Instance.new("TextBox")
T.Size=UDim2.new(1,-12,1,-46)
T.Position=UDim2.new(0,6,0,44)
T.BackgroundColor3=Color3.fromRGB(16,18,24)
T.Text="" T.TextColor3=Color3.fromRGB(200,240,220)
T.Font=Enum.Font.Code T.TextSize=11
T.TextWrapped=false T.ClearTextOnFocus=false
T.TextXAlignment=Enum.TextXAlignment.Left
T.TextYAlignment=Enum.TextYAlignment.Top
T.BorderSizePixel=0 T.Parent=W
Instance.new("UICorner",T).CornerRadius=UDim.new(0,6)
local OUT={}
local function A(s) table.insert(OUT,s) end
local function show() T.Text=table.concat(OUT,"\n") end
local REM={}
for _,d in RS.Network:GetDescendants() do
	if d.ClassName:find("Remote") then table.insert(REM,d) end
end
local function fmt(v)
	if typeof(v)=="table" then
		local c=0 local ks={}
		for k,vv in pairs(v) do c+=1 if c<=5 then ks[#ks+1]=tostring(k).."="..tostring(vv) end end
		if #v>0 then ks[1]="# "..tostring(#v).." ["..tostring(v[1]).."] "..table.concat(ks,",") end
		return "{"..table.concat(ks,"; ").."}"
	end
	return tostring(v)
end
local function P(name,...)
	local r
	for _,x in REM do if x.Name==name then r=x break end end
	if not r then A("X "..name) return end
	local t={pcall(function()
		if r:IsA("RemoteEvent") then return r:FireServer(...)
		else return r:InvokeServer(...) end
	end)}
	if t[1] then
		local o={}
		for i=2,#t do o[#o+1]=fmt(t[i]) end
		A("OK "..name.."("..table.concat({...}," , ")..") -> "..(#o>0 and table.concat(o," | ") or "void"))
	else
		A("ER "..name.."("..table.concat({...}," , ")..") -> "..tostring(t[2]))
	end
end
RUN.MouseButton1Click:Connect(function()
	OUT={}
	A("### REMOTE SEARCH")
	local words={"egg","diamond","currency","break","luck","boost","claim","rebirth","trade","inventory","code","party","vault","sell","strength","world"}
	for _,w in words do
		A("--- ["..w.."]")
		local c=0
		for _,r in REM do
			if r.Name:lower():find(w,1,true) then
				c+=1
				if c<=12 then A("  "..r.Name.." ["..(r:IsA("RemoteFunction") and "F" or "E").."]") end
			end
		end
		if c>12 then A("  ...ище "..(c-12)) end
	end
	A("### GUI COUNTERS")
	for _,g in PG:GetDescendants() do
		if (g:IsA("TextLabel") or g:IsA("TextBox")) and g.Visible then
			local txt=tostring(g.Text or "")
			local num=tonumber(txt:gsub("[^%d%.]",""))
			if num and num>=100 and #txt<=16 then
				local nm=(g.Name.." "..g.Parent.Name):lower()
				if nm:find("diamond") or nm:find("gem") or nm:find("coin") then
					A("  "..g:GetFullName().." = "..txt)
				end
			end
		end
	end
	A("### PETS")
	P("Pets_GetEquipped")
	P("Pets_GetEquipped",1)
	A("### EGGS")
	P("CustomEggs_Get")
	P("Farming_GetEggs")
	P("Index: Request Hatch Count")
	P("Eggs_RequestPurchase","Wooden Egg")
	P("Eggs_RequestPurchase",1)
	P("Eggs_RequestPurchase","Wooden Egg",10)
	P("Eggs_RequestPurchase",1,10)
	P("CustomEggs_Hatch","Wooden Egg")
	P("Exclusive Eggs: Open")
	P("Exclusive Eggs: Open",1)
	P("AutoHatch_Toggle")
	P("VL_Hatch")
	A("### CODES")
	P("PromoCodes: Redeem","TOXIC")
	P("MerchCodes: Redeem","TOXIC")
	P("PrestonShop_CheckCode","TOXIC")
	A("### CURRENCY")
	P("DiamondParty_Buy",1)
	P("DiamondParty_Claim")
	P("Currency_Rain")
	A("### ZONE EGG INDEX")
	local z=RS:FindFirstChild("ZoneEggIndex")
	if z then
		local c=0
		for _,a in z:GetAttributes() do
			c+=1
			if c<=30 then A("  "..a.."="..tostring(z:GetAttribute(a))) end
		end
		if c==0 then A("  (без атрибутов)") end
	else A("  (нет)") end
	A("### MODULE SCAN")
	local done={}
	local function deep(t,p,d)
		if d>4 or type(t)~="table" then return end
		for k,v in pairs(t) do
			local ks=tostring(k):lower()
			if ks:find("egg") or ks:find("chance") or ks:find("luck") or ks:find("rarity") then
				if type(v)=="table" then
					local s={} local c=0
					for _,vv in pairs(v) do c+=1 if c<=8 then s[#s+1]=tostring(vv) end end
					A("  "..p.."."..tostring(k).."={"..table.concat(s," ").."}")
				else
					A("  "..p.."."..tostring(k).."="..tostring(v))
				end
			elseif type(v)=="table" then
				deep(v,p.."."..tostring(k),d+1)
			end
		end
	end
	local function walk(f)
		for _,m in f:GetChildren() do
			if m:IsA("ModuleScript") and not done[m] then
				done[m]=true
				local o,d=pcall(require,m)
				if o and type(d)=="table" then deep(d,"__"..m.Name,0) end
			elseif m:IsA("Folder") then
				pcall(walk,m)
			end
		end
	end
	local dir=RS:FindFirstChild("__DIRECTORY")
	if dir then walk(dir) end
	local txt=table.concat(OUT,"\n")
	if setclipboard then pcall(setclipboard,txt) end
	pcall(function() if writefile then writefile("ps99_scan.txt",txt) end end)
	A("")
	A("### ВСЕГО СИМВОЛОВ: "..#txt.." | СКОПИРОВАНО")
	show()
	print("[SCN] готово, "..#txt.." символов")
end)
A("Нажми ЗАПУСТИТЬ СКАН. Потом длинным тапом по тексту = копировать вручную, или возьми файл ps99_scan.txt из папки Дельты.")
show()
