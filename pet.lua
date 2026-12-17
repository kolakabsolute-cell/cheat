local P=getgenv().PS99
if not P then print("ЗАПУСТИ PART1") return end
local C={"TOXIC","GAMING","PS99","SPRING2025","EASTER","WINTER","LUCKY","MYTHIC"}
local function red(code)
  local r
  for _,x in P.M do
    if x.Name:find("PromoCodes: Redeem") then r=x break end
  end
  if not r then P.say("нет PromoCodes") return end
  local z={pcall(r.InvokeServer,r,code)}
  P.say(code.." -> "..(z[1] and tostring(select(2,pcall(function()
    return r:InvokeServer(code) end))) or tostring(z[2]):sub(1,40)))
end
P.btn("ВСЕ КОДЫ",function()
  for _,c in C do red(c) end
end)
P.btn("СВОЙ КОД",function()
  P.say("впиши код в поле ниже и жми")
end)
P.say("кодов в списке: "..#C)
print("[B] OK")
