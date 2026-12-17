print("###E1###")
local RS=game:GetService("ReplicatedStorage")
local M={}
for _,d in RS.Network:GetDescendants() do
  if d.ClassName:find("Remote") then M[#M+1]=d end
end
local function T(n,...)
  for _,x in M do
    if x.Name==n then
      local z={pcall(function()
        if x:IsA("RemoteEvent") then return x:FireServer(...) end
        return x:InvokeServer(...) end)}
      local o={}
      for i=2,#z do o[#o+1]=tostring(z[i]):sub(1,80) end
      print((z[1] and "OK " or "ER ")..n.." "..table.concat(o," | "))
      return
    end
  end
  print("X "..n)
end
T("CustomEggs_Get")
T("Farming_GetEggs")
T("Eggs_RequestPurchase","Wooden Egg")
T("Eggs_RequestPurchase",1)
T("Eggs_RequestPurchase","Wooden Egg",10)
T("Eggs_RequestPurchase",1,10)
T("CustomEggs_Hatch","Wooden Egg")
T("AutoHatch_Toggle")
print("###E2###")
