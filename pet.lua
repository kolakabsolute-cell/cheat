print("[PS99] part3 loading...")
local P=getgenv().PS99
if not P then print("СНАЧАЛА PART1!") return end
local RS=game:GetService("ReplicatedStorage")
local PG=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
P.say("=== GUI СЧЁТЧИКИ ===")
for _,g in PG:GetDescendants() do
if(g:IsA("TextLabel") or g:IsA("TextBox"))and g.Visible then
local n=(g.Name..g.Parent.Name):lower()
if n:find("diamond") or n:find("coin") or n:find("gem") then
local v=tonumber(tostring(g.Text):gsub("%D",""))
if v and v>=100 then P.say("GUI "..g.Name.." = "..g.Text) end
end
end
end
P.say("=== ЗОНЫ ===")
local z=RS:FindFirstChild("ZoneEggIndex")
if z then
local c=0
for _,a in z:GetAttributes() do
c+=1
if c<=15 then P.say(a.."="..tostring(z:GetAttribute(a))) end
end
if c==0 then P.say("ZoneEggIndex без атрибутов") end
else P.say("нет ZoneEggIndex") end
P.say("=== МОДУЛИ ===")
local seen={},{n=0}
local mods=seen
local function deep(t,path,d)
if d>3 or seen[t] then return end
seen[t]=true
local c=0
for k,v in pairs(t) do
c+=1
if c>120 then return end
local ks=tostring(k):lower()
if ks:find("egg") or ks:find("chance") or ks:find("luck") or ks:find("rarity") then
if type(v)=="table" then
local s={}
local n=0
for _,vv in pairs(v) do
n+=1
if n<=8 then s[#s+1]=tostring(vv) end
end
P.say(path.."."..tostring(k).."={"..table.concat(s," ").."}")
else
P.say(path.."."..tostring(k).."="..tostring(v))
end
elseif type(v)=="table" then
pcall(deep,v,path.."."..tostring(k),d+1)
end
end
end
local function walk(f,d)
if d>2 then return end
local c=0
for _,m in f:GetChildren() do
c+=1
if c>25 then return end
if m:IsA("ModuleScript") then
mods.n+=1
if mods.n<=20 then
local ok,dt=pcall(require,m)
if ok and type(dt)=="table" then pcall(deep,dt,"__"..m.Name,0) end
end
elseif m:IsA("Folder") then pcall(walk,m,d+1) end
end
end
local dir=RS:FindFirstChild("__DIRECTORY")
if dir then pcall(walk,dir,0) else P.say("нет __DIRECTORY") end
P.say("=== ГОТОВО === "..#P.out.." строк в файле ps99_out.txt")
print("[PS99] PART3 OK — запусти READER")
