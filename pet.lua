print("[PS99] part2 loading...")
local P=getgenv().PS99
if not P then print("СНАЧАЛА PART1!") return end
local function fmt(v)
if typeof(v)=="table" then
local p={}
for i=1,math.min(#v,2) do p[#p+1]=tostring(v[i]) end
return "{#"..#v.." "..table.concat(p,",").."}"
end
return tostring(v)
end
function P.call(nm,...)
local r
for _,x in P.M do
if x.Name==nm then r=x break end
end
if not r then P.say("X нет: "..nm) return end
local a={...}
local as={}
for i=1,#a do as[i]=fmt(a[i]) end
local z={pcall(function()
if r:IsA("RemoteEvent") then return r:FireServer(table.unpack(a))
else return r:InvokeServer(table.unpack(a)) end
end)}
if z[1] then
local o={}
for i=2,#z do o[#o+1]=fmt(z[i]) end
P.say("OK "..nm.."("..table.concat(as,",")..") -> "..(#o>0 and table.concat(o," | ") or "void"))
else
P.say("ER "..nm.."("..table.concat(as,",")..") -> "..tostring(z[2]):sub(1,50))
end
end
P.say("=== EGGS ===")
P.call("CustomEggs_Get")
P.call("Farming_GetEggs")
P.call("Index: Request Hatch Count")
P.call("Eggs_RequestPurchase","Wooden Egg")
P.call("Eggs_RequestPurchase",1)
P.call("Eggs_RequestPurchase","Wooden Egg",10)
P.call("Eggs_RequestPurchase",1,10)
P.call("CustomEggs_Hatch","Wooden Egg")
P.call("Exclusive Eggs: Open")
P.call("Exclusive Eggs: Open",1)
P.call("AutoHatch_Toggle")
P.say("=== CODES ===")
P.call("PromoCodes: Redeem","TOXIC")
P.call("MerchCodes: Redeem","TOXIC")
P.call("PrestonShop_CheckCode","TOXIC")
P.say("=== PETS ===")
P.call("Pets_GetEquipped")
P.say("=== CURRENCY ===")
P.call("DiamondParty_Buy",1)
P.call("DiamondParty_Claim")
P.call("Currency_Rain")
P.btn("AUTO HATCH вкл/выкл",function() P.call("AutoHatch_Toggle") end)
P.say("PART2 OK — запусти PART3")
print("[PS99] PART2 OK")
