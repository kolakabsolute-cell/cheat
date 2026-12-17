print("BUILD-7 START")
local MODE=1
local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
local M={}
for _,d in RS.Network:GetDescendants() do
if d.ClassName:find("Remote") then M[#M+1]=d end
end
local function get(n)
for _,x in M do if x.Name==n then return x end end
end
local function T(nm,...)
local r=get(nm)
if not r then print("[X] "..nm) return end
local z={pcall(function()
if r:IsA("RemoteEvent") then return r:FireServer(...) end
return r:InvokeServer(...)
end)}
local o={}
for i=2,#z do o[#o+1]=tostring(z[i]):sub(1,80) end
print((z[1] and "[OK] " or "[ER] ")..nm.." "..table.concat(o," | "))
end
if MODE==1 then
print("=== VAJUTY ===")
local c=PG:FindFirstChild("MainLeft")
if c then c=c:FindFirstChild("Left") end
if c then c=c:FindFirstChild("Currency") end
if not c then print("no Currency") else
for _,f in c:GetChildren() do
local a=f:FindFirstChild("Amount")
print(f.Name.." = "..(a and a.Text or "?"))
end
end
elseif MODE==2 then
print("=== JAYCA ===")
T("CustomEggs_Get")
T("Farming_GetEggs")
T("Eggs_RequestPurchase","Wooden Egg")
T("Eggs_RequestPurchase",1)
T("Eggs_RequestPurchase","Wooden Egg",10)
T("Eggs_RequestPurchase",1,10)
T("CustomEggs_Hatch","Wooden Egg")
T("Exclusive Eggs: Open")
T("AutoHatch_Toggle")
end
print("BUILD-7 DONE mode "..MODE)
