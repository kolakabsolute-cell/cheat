local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
local L={}
local WIN
local function A(s) L[#L+1]=tostring(s) print("[SCN] "..tostring(s)) end
local function save()
	local t=table.concat(L,"\n")
	pcall(function() writefile("ps99.txt",t) end)
	pcall(function() setclipboard(t) end)
	if WIN then WIN.Text=t end
end

if PG:FindFirstChild("SCN3") then PG.SCN3:Destroy() end
local sg=Instance.new("ScreenGui")
sg.Name="SCN3" sg.DisplayOrder=9999 sg.Parent=PG
local fr=Instance.new("Frame")
fr.Size=UDim2.new(0,330,0,330) fr.Position=UDim2.new(0.5,-165,0.2,0)
fr.BackgroundColor3=Color3.new(0.05,0.05,0.07)
fr.Active=true fr.Draggable=true fr.Parent=sg
Instance.new("UICorner",fr).CornerRadius=UDim.new(0,8)
local bt=Instance.new("TextButton")
bt.Size=UDim2.new(1,-12,0,30) bt.Position=UDim2.new(0,6,0,6)
bt.BackgroundColor3=Color3.fromRGB(40,130,90) bt.Text="ЗАПУСТИТЬ"
bt.TextColor3=Color3.new(1,1,1) bt.Font=Enum.Font.GothamBold
bt.TextSize=14 bt.BorderSizePixel=0 bt.Parent=fr
WIN=Instance.new("TextBox")
WIN.Size=UDim2.new(1,-12,1,-44) WIN.Position=UDim2.new(0,6,0,42)
WIN.BackgroundColor3=Color3.new(0.09,0.09,0.11) WIN.BorderSizePixel=0
WIN.Text="" WIN.TextColor3=Color3.fromRGB(200,240,215)
WIN.Font=Enum.Font.Code WIN.TextSize=11 WIN.TextWrapped=true
WIN.ClearTextOnFocus=false WIN.TextXAlignment=Enum.TextXAlignment.Left
WIN.TextYAlignment=Enum.TextYAlignment.Top WIN.Parent=fr

local function remotes()
	local o={}
	for _,d in RS.Network:GetDescendants() do
		if d.ClassName:find("Remote") then o[#o+1]=d end
	end
	return o
end
local M=remotes()

local function F(v)
	if typeof(v)=="table" then
		local p={}
		for i=1,math.min(#v,3) do p[#p+1]=tostring(v[i]) end
		return "{#"..#v.." "..table.concat(p," , ").."}"
	end
	return tostring(v)
end

local function T(nm,...)
	local r
	for _,x in M do if x.Name==nm then r=x break end end
	if not r then A("X нет: "..nm) return end
	local a={...}
	local z={pcall(function()
		if r:IsA("RemoteEvent") then return r:FireServer(table.unpack(a))
		else return r:InvokeServer(table.unpack(a)) end
	end)}
	if z[1] then
		local o={}
		for i=2,#z do o[#o+1]=F(z[i]) end
		A("OK "..nm.."("..table.concat(a,",")..") -> "..(#o>0 and table.concat(o," | ") or "void"))
	else
		A("ER "..nm.." -> "..tostring(z[2]):sub(1,60))
	end
end

local function SR(w)
	A("--- ["..w.."]")
	local c=0
	for _,r in M do
		if r.Name:lower():find(w,1,true) then
			c+=1
			if c<=9 then A("  "..r.Name) end
		end
	end
	if c==0 then A("  (нет)") end
	if c>9 then A("  +ещё "..(c-9)) end
end

local seen={}
local function deep(t,path,d)
	if d>3 or seen[t] then return end
	seen[t]=true
	local c=0
	for k,v in pairs(t) do
		c+=1
		if c>150 then return end
		local ks=tostring(k):lower()
		if ks:find("egg") or ks:find("chance") or ks:find("luck") or ks:find("rarity") then
			if type(v)=="table" then
				local s={} local n=0
				for _,vv in pairs(v) do n+=1 if n<=8 then s[#s+1]=tostring(vv) end end
				A("  "..path.."."..tostring(k).."={"..table.concat(s," ").."}")
			else
				A("  "..path.."."..tostring(k).."="..tostring(v))
			end
		elseif type(v)=="table" then
			pcall(deep,v,path.."."..tostring(k),d+1)
		end
	end
end

local mods=0
local function walk(f,d)
	if d>2 then return end
	local c=0
	for _,m in f:GetChildren() do
		c+=1
		if c>30 then return end
		if m:IsA("ModuleScript") then
			mods+=1
			if mods<=25 then
				local ok,dt=pcall(require,m)
				if ok and type(dt)=="table" then pcall(deep,dt,"__"..m.Name,0) end
			end
		elseif m:IsA("Folder") then
			pcall(walk,m,d+1)
		end
	end
end

bt.MouseButton1Click:Connect(function()
	L={}
	local ok,err=pcall(function()
		A("=== REMOTES ===")
		A("всего: "..#M)
		SR("egg") SR("hatch") SR("diamond") SR("luck")
		SR("boost") SR("break") SR("claim") SR("code")
		SR("rebirth") SR("trade")
		save()

		A("=== GUI ALMAZY ===")
		for _,g in PG:GetDescendants() do
			if (g:IsA("TextLabel") or g:IsA("TextBox")) and g.Visible then
				local nm=(g.Name..g.Parent.Name):lower()
				if nm:find("diamond") or nm:find("coin") or nm:find("gem") then
					local v=tonumber(tostring(g.Text):gsub("%D",""))
					if v and v>=100 then A("  "..g.Name.." = "..g.Text) end
				end
			end
		end
		save()

		A("=== EGGS ===")
		T("CustomEggs_Get")
		T("Farming_GetEggs")
		T("Index: Request Hatch Count")
		T("Eggs_RequestPurchase","Wooden Egg")
		T("Eggs_RequestPurchase",1)
		T("Eggs_RequestPurchase","Wooden Egg",10)
		T("CustomEggs_Hatch","Wooden Egg")
		T("Exclusive Eggs: Open")
		T("AutoHatch_Toggle")
		save()

		A("=== CODES ===")
		T("PromoCodes: Redeem","TOXIC")
		T("MerchCodes: Redeem","TOXIC")
		A("=== PETS ===")
		T("Pets_GetEquipped")
		save()

		A("=== MODULES ===")
		local dir=RS:FindFirstChild("__DIRECTORY")
		if dir then pcall(walk,dir,0) else A("  нет __DIRECTORY") end
		local z=RS:FindFirstChild("ZoneEggIndex")
		if z then
			local c=0
			for _,a in z:GetAttributes() do
				c+=1
				if c<=15 then A("  "..a.."="..tostring(z:GetAttribute(a))) end
			end
			if c==0 then A("  ZoneEggIndex без атрибутов") end
		end
		save()

		A("=== ГОТОВО ===")
	end)
	if not ok then A("ОШИБКА: "..tostring(err)) end
	save()
end)

A("нажми ЗАПУСТИТЬ. Файл: ps99.txt")
