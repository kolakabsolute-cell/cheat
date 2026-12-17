local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
if PG:FindFirstChild("C99") then PG.C99:Destroy() end
local S=Instance.new("ScreenGui");S.Name="C99";S.ResetOnSpawn=false;S.DisplayOrder=9999;S.Parent=PG
local W=Instance.new("Frame");W.Size=UDim2.new(0,300,0,300);W.Position=UDim2.new(0.5,-150,0.07,0);W.BackgroundColor3=Color3.fromRGB(10,11,15);W.Active=true;W.Draggable=true;W.Parent=S
Instance.new("UICorner",W).CornerRadius=UDim.new(0,8)
local LG=Instance.new("ScrollingFrame");LG.Size=UDim2.new(1,-12,0,128);LG.Position=UDim2.new(0,6,0,6);LG.BackgroundTransparency=1;LG.CanvasSize=UDim2.new(0,0,0,0);LG.ScrollBarThickness=3;LG.Parent=W
local A1=Instance.new("UIListLayout");A1.Padding=UDim.new(0,3);A1.Parent=LG
local BN=Instance.new("ScrollingFrame");BN.Size=UDim2.new(1,-12,1,-140);BN.Position=UDim2.new(0,6,0,140);BN.BackgroundTransparency=1;BN.CanvasSize=UDim2.new(0,0,0,0);BN.ScrollBarThickness=3;BN.Parent=W
local A2=Instance.new("UIListLayout");A2.Padding=UDim.new(0,4);A2.Parent=BN
task.spawn(function() while S.Parent do task.wait(0.4) LG.CanvasSize=UDim2.new(0,0,0,A1.AbsoluteContentSize.Y) BN.CanvasSize=UDim2.new(0,0,0,A2.AbsoluteContentSize.Y) end end)
local LOG={}
local function say(t) t=tostring(t) LOG[#LOG+1]=t print("[C99] "..t) local l=Instance.new("TextLabel");l.Size=UDim2.new(1,-4,0,0);l.AutomaticSize=Enum.AutomaticSize.Y;l.BackgroundTransparency=1;l.Text="» "..t;l.TextColor3=Color3.fromRGB(185,235,205);l.Font=Enum.Font.Code;l.TextSize=11;l.TextWrapped=true;l.TextXAlignment=Enum.TextXAlignment.Left;l.Parent=LG end
local function btn(t,cb) local b=Instance.new("TextButton");b.Size=UDim2.new(1,-4,0,26);b.BackgroundColor3=Color3.fromRGB(28,32,42);b.Text=t;b.TextColor3=Color3.new(1,1,1);b.Font=Enum.Font.GothamMedium;b.TextSize=12;b.BorderSizePixel=0;b.Parent=BN;Instance.new("UICorner",b).CornerRadius=UDim.new(0,5);if cb then b.MouseButton1Click:Connect(cb) end return b end
local function inp(p,d) local t=Instance.new("TextBox");t.Size=UDim2.new(1,-4,0,26);t.BackgroundColor3=Color3.fromRGB(20,22,28);t.Text=d or "";t.PlaceholderText=p;t.TextColor3=Color3.new(1,1,1);t.Font=Enum.Font.Gotham;t.TextSize=12;t.ClearTextOnFocus=false;t.BorderSizePixel=0;t.Parent=BN;Instance.new("UICorner",t).CornerRadius=UDim.new(0,5) return t end
local M={}
for _,d in RS.Network:GetDescendants() do if d.ClassName:find("Remote") then M[#M+1]=d end end
local function R(n) for _,x in M do if x.Name==n then return x end end end
local function call(n,...) local r=R(n) if not r then say("X "..n) return end local a={...}
 local z={pcall(function() if r:IsA("RemoteEvent") then return r:FireServer(table.unpack(a)) end return r:InvokeServer(table.unpack(a)) end)}
 local o={} for i=2,#z do o[#o+1]=tostring(z[i]):sub(1,55) end
 say((z[1] and "OK " or "ER ")..n.." "..(#o>0 and table.concat(o," | ") or "void")) end
local function cur() local c=PG:FindFirstChild("MainLeft") if c then c=c:FindFirstChild("Left") end if c then c=c:FindFirstChild("Currency") end return c end
local function lbl(f) for _,x in f:GetDescendants() do if x.Name=="Amount" and (x:IsA("TextLabel") or x:IsA("TextBox")) then return x end end for _,x in f:GetDescendants() do if x:IsA("TextLabel") then return x end end end
local MUL={k=1e3,m=1e6,b=1e9,t=1e12,q=1e15}
local function num(s) s=tostring(s):lower():gsub("%s","") local n=tonumber(s:gsub("[^%d%.]","")) if not n then return nil end local x=s:match("([kmbtq])") if x then n=n*(MUL[x] or 1) end return n end
local function fmt(v) local u={{"q",1e15},{"t",1e12},{"b",1e9},{"m",1e6},{"k",1e3}} for _,x in u do if v>=x[2] then return string.format("%.2f%s",v/x[2],x[1]) end end return tostring(math.floor(v)) end
btn("ВАЛЮТЫ",function() local c=cur() if not c then say("нет Currency") return end for _,f in c:GetChildren() do local x=lbl(f) if x then say(f.Name.." = "..x.Text) end end end)
local dia=inp("Сумма диамов","999T")
btn("ЗАПИСАТЬ ДИАМАНДЫ",function() local v=num(dia.Text) if not v then say("не распарсил") return end local c=cur() if not c then return end for _,f in c:GetChildren() do local x=lbl(f) if x and f.Name:lower():find("diamond") then x.Text=fmt(v) say(f.Name.." -> "..fmt(v)) end end end)
local code=inp("Промокод","TOXIC")
btn("РЕДЕМ",function() call("PromoCodes: Redeem",code.Text) call("MerchCodes: Redeem",code.Text) end)
btn("КОДЫ СПИском",function() for _,c in {"TOXIC","GAMING","LUCKY","MYTHIC","SPRING","EASTER","HOLIDAY"} do call("PromoCodes: Redeem",c) end end)
local hb=btn("AUTO HATCH: OFF",function() hz=not hz hb.Text="AUTO HATCH: "..(hz and "ON" or "OFF") end)
local fb=btn("AUTO FARM: OFF",function() fw=not fw fb.Text="AUTO FARM: "..(fw and "ON" or "OFF") end)
btn("ПЕТЫ: экипа лучших",function() call("Pets_EquipBest",10) call("Pets_ToggleAutoEquip",true) end)
btn("Бусты / данные",function() call("Boosts: Get Boosts Data") call("Index: Request Hatch Count") end)
btn("РЕБЁРС",function() call("Rebirth_Request") end)
btn("МОНЕТНЫЙ ДОЖДЬ",function() call("Currency_Rain") end)
btn("СПИН ВРАТА",function() call("Spinny Wheel: Request Spin") end)
btn("КОПИРОВАТЬ ЛОГ",function() local t=table.concat(LOG,"\n") if setclipboard then pcall(setclipboard,t) end say("скопировано "..#t) end)
local KW={"break","block","tile","rock","grass","stone","wood","ore"}
task.spawn(function() while task.wait(0.25) do
 if hz then local r=R("AutoHatch_Toggle") if r then pcall(r.FireServer,r) end end
 if fw then local c=LP.Character local rp=c and c:FindFirstChild("HumanoidRootPart")
  if rp then local bp,bd
   for _,d in workspace:GetDescendants() do if d:IsA("BasePart") then local s=d.Name:lower()
    for _,k in KW do if s:find(k,1,true) then local dd=(d.Position-rp.Position).Magnitude if dd<90 and (not bd or dd<bd) then bp,bd=d.Position,dd end break end end end end
   if bp then rp.CFrame=CFrame.new(bp+Vector3.new(0,2,0)) local a=R("BR_Resync") if a then pcall(a.FireServer,a) end end end end end end)
say("C99 готов, ремоутов: "..#M)
