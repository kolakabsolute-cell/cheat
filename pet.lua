local P=getgenv().PS99
if not P then print("ЗАПУСТИ PART1") return end
local C=game:GetService("Players").LocalPlayer.PlayerGui.MainLeft.Left.Currency
local M={k=1e3,m=1e6,b=1e9,t=1e12,q=1e15}
local F={}
for _,f in C:GetChildren() do
  local a=f:FindFirstChild("Amount")
  if a then F[#F+1]={n=f.Name,l=a} end
end
function P.num(s)
  s=tostring(s):lower()
  local d=s:gsub("[^%d]","")
  local n=tonumber(d)
  if not n then return nil end
  local x=s:match("([kmbtq])")
  if x then n=n*(M[x] or 1) end
  return n
end
function P.fmt(v)
  local u={{"q",1e15},{"t",1e12},{"b",1e9},{"m",1e6},{"k",1e3}}
  for _,x in u do
    if v>=x[2] then return string.format("%.2f%s",v/x[2],x[1]) end
  end
  return tostring(math.floor(v))
end
P.cur=F
P.btn("ДИАМАНДЫ -> 1e15",function()
  local v=tonumber(P.dia or 1e15)
  for _,x in F do
    if x.n:lower():find("diamond") then x.l.Text=P.fmt(v) end
  end
end)
P.btn("ПОКАЗАТЬ ВАЛЮТЫ",function()
  for _,x in F do P.say(x.n.." = "..x.l.Text) end
end)
print("[A] OK валют: "..#F)
