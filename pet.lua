print("###SCAN2###")
local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
local LOG={}
local function say(s) s=tostring(s) LOG[#LOG+1]=s print(s) end
local M={}
for _,d in RS.Network:GetDescendants() do
  if d.ClassName:find("Remote") then M[#M+1]=d end
end
local function get(n) for _,x in M do if x.Name==n then return x end end end
local function T(nm,...)
  local ok,err=pcall(function()
    local r=get(nm)
    if not r then say("[X] "..nm) return end
    local a={...}
    local z={pcall(function()
      if r:IsA("RemoteEvent") then return r:FireServer(table.unpack(a)) end
      return r:InvokeServer(table.unpack(a)) end)}
    local o={}
    for i=2,#z do o[#o+1]=tostring(z[i]):sub(1,90) end
    say((z[1] and "[OK] " or "[ER] ")..nm.."("..table.concat(a,",")..") "..(#o>0 and table.concat(o," | ") or "void"))
  end)
  if not ok then say("[X] "..nm.." -> "..tostring(err):sub(1,60)) end
end
local function findText(f)
  local best
  for _,x in f:GetDescendants() do
    if x:IsA("TextLabel") or x:IsA("TextBox") then
      if x.Name=="Amount" then return x end
      if not best then best=x end
    end
  end
  return best
end
say("=== CURRENCY ===")
local okc,err=pcall(function()
  local c=PG:FindFirstChild("MainLeft")
  if c then c=c:FindFirstChild("Left") end
  if c then c=c:FindFirstChild("Currency") end
  if not c then
    say("no Currency")
    for _,x in PG:GetChildren() do say("  "..x.Name) end
    return
  end
  for _,f in c:GetChildren() do
    local a=findText(f)
    say(f.Name.." = "..(a and tostring(a.Text) or "?"))
  end
end)
if not okc then say("[X] currency -> "..tostring(err):sub(1,60)) end
say("=== EGGS ===")
T("CustomEggs_Get")
T("Farming_GetEggs")
T("Index: Request Hatch Count")
T("Eggs_RequestPurchase","Wooden Egg")
T("Eggs_RequestPurchase",1)
T("Eggs_RequestPurchase","Wooden Egg",10)
T("Eggs_RequestPurchase",1,10)
T("CustomEggs_Hatch","Wooden Egg")
T("Exclusive Eggs: Open")
T("Exclusive Eggs: Open",1)
T("AutoHatch_Toggle")
say("=== CODES ===")
T("PromoCodes: Redeem","TOXIC")
T("PromoCodes: Redeem","GAMING")
say("=== PETS ===")
T("Pets_GetEquipped")
say("=== BREAK ===")
local okb,errb=pcall(function()
  local n=0
  for _,d in workspace:GetDescendants() do
    if d:IsA("BasePart") then
      local s=d.Name:lower()
      if s:find("break") or s:find("block") or s:find("tile") then
        n=n+1
        if n<=6 then say(d:GetFullName()) end
      end
    end
  end
  say("parts: "..n)
end)
if not okb then say("[X] break -> "..tostring(errb):sub(1,60)) end
local t=table.concat(LOG,"\n")
pcall(function() writefile("scan2.txt",t) end)
pcall(function() setclipboard(t) end)
say("###SCAN2 END### "..#LOG.." строк")
