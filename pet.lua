local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")

local L={}
local function A(s)
	L[#L+1]=tostring(s)
	print(s)
end

if PG:FindFirstChild("ES") then PG.ES:Destroy() end
local s=Instance.new("ScreenGui")
s.Name="ES" s.DisplayOrder=9999 s.Parent=PG
local f=Instance.new("Frame")
f.Size=UDim2.new(0,330,0,320) f.Position=UDim2.new(0.5,-165,0.2,0)
f.BackgroundColor3=Color3.new(0.06,0.06,0.08)
f.Active=true f.Draggable=true f.Parent=s
Instance.new("UICorner",f).CornerRadius=UDim.new(0,8)

local b=Instance.new("TextButton")
b.Size=UDim2.new(1,-12,0,30) b.Position=UDim2.new(0,6,0,6)
b.BackgroundColor3=Color3.fromRGB(40,130,90)
b.Text="ЗАПУСТИТЬ" b.TextColor3=Color3.new(1,1,1)
b.Font=Enum.Font.GothamBold b.TextSize=14 b.BorderSizePixel=0 b.Parent=f

local t=Instance.new("TextBox")
t.Size=UDim2.new(1,-12,1,-44) t.Position=UDim2.new(0,6,0,42)
t.BackgroundColor3=Color3.new(0.1,0.1,0.12) t.BorderSizePixel=0
t.Text="" t.TextColor3=Color3.fromRGB(200,240,215)
t.Font=Enum.Font.Code t.TextSize=11 t.TextWrapped=true
t.ClearTextOnFocus=false
t.TextXAlignment=Enum.TextXAlignment.Left
t.TextYAlignment=Enum.TextYAlignment.Top t.Parent=f

local M={}
for _,d in RS.Network:GetDescendants() do
	if d.ClassName:find("Remote") then M[d.Name]=d end
end

local function F(v)
	if typeof(v)=="table" then
		local p={}
		for i=1,math.min(#v,2) do p[#p+1]=tostring(v[i]) end
		return "{#"..#v.." "..table.concat(p,",").."}"
	end
	return tostring(v)
end

local function T(name,...)
	local r=M[name]
	if not r then A("X "..name) return end
	local a={...}
	local z={pcall(function()
		if r:IsA("RemoteEvent") then return r:FireServer(table.unpack(a))
		else return r:InvokeServer(table.unpack(a)) end
	end)}
	if z[1] then
		local o={}
		for i=2,#z do o[#o+1]=F(z[i]) end
		A("OK "..name.." -> "..(#o>0 and table.concat(o," ") or "void"))
		return z[2]
	end
	A("ER "..name.." -> "..tostring(z[2]):sub(1,50))
end

b.MouseButton1Click:Connect(function()
	L={}
	T("CustomEggs_Get")
	T("Farming_GetEggs")
	T("Index: Request Hatch Count")
	T("Eggs_RequestPurchase","Wooden Egg")
	T("Eggs_RequestPurchase",1)
	T("Eggs_RequestPurchase","Wooden Egg",10)
	T("CustomEggs_Hatch","Wooden Egg")
	T("PromoCodes: Redeem","TOXIC")
	T("Pets_GetEquipped")
	T("AutoHatch_Toggle")
	for _,g in PG:GetDescendants() do
		if (g:IsA("TextLabel") or g:IsA("TextBox")) and g.Visible then
			local n=(g.Name..g.Parent.Name):lower()
			if (n:find("diamond") or n:find("coin")) then
				local v=tonumber(tostring(g.Text):gsub("%D",""))
				if v and v>=100 then A("GUI "..g.Name.."="..g.Text) end
			end
		end
	end
	t.Text=table.concat(L,"\n")
	if setclipboard then pcall(setclipboard,t.Text) end
	pcall(function() writefile("es.txt",t.Text) end)
end)

A("нажми ЗАПУСТИТЬ")
