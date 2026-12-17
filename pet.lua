local RS=game:GetService("ReplicatedStorage");local PLR=game:GetService("Players");local LP=PLR.LocalPlayer;local G=LP:WaitForChild("PlayerGui")
if G:FindFirstChild("FX") then G.FX:Destroy() end
local g=Instance.new("ScreenGui");g.Name="FX";g.ResetOnSpawn=false;g.DisplayOrder=9999;g.Parent=G
local w=Instance.new("Frame");w.Size=UDim2.new(0,300,0,290);w.Position=UDim2.new(0.5,-150,0.05,0);w.BackgroundColor3=Color3.fromRGB(10,11,16);w.Active=true;w.Draggable=true;w.Parent=g;Instance.new("UICorner",w)
local lg=Instance.new("ScrollingFrame");lg.Size=UDim2.new(1,-12,0,118);lg.Position=UDim2.new(0,6,0,6);lg.BackgroundTransparency=1;lg.CanvasSize=UDim2.new(0,0,0,0);lg.Parent=w
local a1=Instance.new("UIListLayout");a1.Parent=lg
local bn=Instance.new("ScrollingFrame");bn.Size=UDim2.new(1,-12,1,-130);bn.Position=UDim2.new(0,6,0,130);bn.BackgroundTransparency=1;bn.CanvasSize=UDim2.new(0,0,0,0);bn.Parent=w
local a2=Instance.new("UIListLayout");a2.Padding=UDim.new(0,4);a2.Parent=bn
task.spawn(function()while g.Parent do task.wait(0.4);lg.CanvasSize=UDim2.new(0,0,0,a1.AbsoluteContentSize.Y);bn.CanvasSize=UDim2.new(0,0,0,a2.AbsoluteContentSize.Y)end end)
local LOG={}
local function say(t)t=tostring(t);LOG[#LOG+1]=t;print("[FX] "..t);local e=Instance.new("TextLabel");e.Size=UDim2.new(1,-4,0,0);e.AutomaticSize=Enum.AutomaticSize.Y;e.BackgroundTransparency=1;e.Text="» "..t;e.TextColor3=Color3.fromRGB(180,235,205);e.Font=Enum.Font.Code;e.TextSize=11;e.TextWrapped=true;e.Parent=lg end
local function btn(t,f)local b=Instance.new("TextButton");b.Size=UDim2.new(1,-4,0,26);b.BackgroundColor3=Color3.fromRGB(28,32,42);b.Text=t;b.TextColor3=Color3.new(1,1,1);b.Font=Enum.Font.GothamMedium;b.TextSize=12;b.Parent=bn;Instance.new("UICorner",b);if f then b.MouseButton1Click:Connect(f)end;return b end
local function inp(p2,d)local t=Instance.new("TextBox");t.Size=UDim2.new(1,-4,0,26);t.BackgroundColor3=Color3.fromRGB(20,22,28);t.Text=d or "";t.PlaceholderText=p2;t.TextColor3=Color3.new(1,1,1);t.Font=Enum.Font.Gotham;t.TextSize=12;t.ClearTextOnFocus=false;t.Parent=bn;Instance.new("UICorner",t);return t end
local M={}
for _,d in RS.Network:GetDescendants() do if d.ClassName:find("Remote") then M[#M+1]=d end end
local function R(n)for _,x in M do if x.Name==n then return x end end end
local function call(n,...)local r=R(n);if not r then say("X "..n)end;local z={pcall(function()if r:IsA("RemoteEvent") then return r:FireServer(...)end;return r:InvokeServer(...)end)};say((z[1]and"OK "or"ER ")..n.." "..tostring(z[2]):sub(1,40))end
local PR={};local t0=0
local function refP()PR={};for _,d in workspace:GetDescendants() do local p=d:FindFirstChildWhichIsA("ProximityPrompt");if p then PR[#PR+1]=p end end end
refP()
local eOn,aOn=false,false
local eb=btn("AUTO E: OFF",function()eOn=not eOn;eb.Text="AUTO E: "..(eOn and"ON"or"OFF")end)
local hb=btn("AUTO HATCH: OFF",function()aOn=not aOn;hb.Text="AUTO HATCH: "..(aOn and"ON"or"OFF");if aOn then call("AutoHatch_Enable")else call("AutoHatch_Disable")end end)
btn("СПИСОК ВАЛЮТ",function()local c=G:FindFirstChild("MainLeft");if c then c=c:FindFirstChild("Left")end;if c then c=c:FindFirstChild("Currency")end;if c then for _,f in c:GetChildren() do local x=f:FindFirstChild("Amount");if not x then for _,y in f:GetDescendants() do if y:IsA("TextLabel") then x=y;break end end end;say(f.Name.." = "..(x and x.Text or "?"))end end end)
local DV=inp("Сумма диамов","999T")
btn("ЗАПИСАТЬ ДИАМАНДЫ",function()local v=tonumber((DV.Text:lower():gsub("[^%d%.]","")));local m={["k"]=1e3,["m"]=1e6,["b"]=1e9,["t"]=1e12,["q"]=1e15};local f2=DV.Text:lower():match("([kmbtq])");if v and f2 then v=v*(m[f2] or 1)end;if not v then say("не распарсил")end;local c=G:FindFirstChild("MainLeft");if c then c=c:FindFirstChild("Left")end;if c then c=c:FindFirstChild("Currency")end;if c then for _,f in c:GetChildren() do local x=f:FindFirstChild("Amount");if not x then for _,y in f:GetDescendants() do if y:IsA("TextLabel") then x=y;break end end end;if x and f.Name:lower():find("diamond") then x.Text=DV.Text;say(f.Name.." -> "..DV.Text)end end end end)
local CD=inp("Промокод","TOXIC")
btn("РЕДЕМ",function()call("PromoCodes: Redeem",CD.Text);call("MerchCodes: Redeem",CD.Text)end)
btn("КОДЫ СПИСКОМ",function()for _,c in {"TOXIC","GAMING","LUCKY","MYTHIC","SPRING","EASTER","HOLIDAY"} do call("PromoCodes: Redeem",c)end end)
btn("ПЕТЫ: экипа",function()call("Pets_EquipBest",10);call("Pets_ToggleAutoEquip",true)end)
btn("ДАННЫЕ БУСТОВ",function()call("Boosts: Get Boosts Data");call("Index: Request Hatch Count")end)
btn("РЕБЁРС",function()call("Rebirth_Request")end)
btn("МОНЕТНЫЙ ДОЖДЬ",function()call("Currency_Rain")end)
btn("ПРОМТЫ ("..#PR..")",function()refP();local n=0;for _,p in PR do n=n+1;if n<=20 then say(tostring(p.ActionText).." / "..tostring(p.ObjectText))end end;say("всего: "..#PR)end)
btn("КОПИРОВАТЬ ЛОГ",function()local t=table.concat(LOG,"\n");if setclipboard then pcall(setclipboard,t)end;say("скопировано "..#t)end)
task.spawn(function()local c2=0;while task.wait(0.15)do c2=c2+1;if c2>33 then c2=0;refP()end;if eOn then local ch=LP.Character;local rp=ch and ch:FindFirstChild("HumanoidRootPart");if rp then for _,p in PR do if p.Parent and p.Enabled then local m=p.Parent;local pos;if m:IsA("Model") then local pp=m:GetModelCFrame().Position;pos=pp else pos=m.Position end;if(p.Distance or 12)>0 and(p.Depth or 12)>0 then local d=(pos-rp.Position).Magnitude;if d<12 then pcall(function()p:Fire(LP)end)end end end end end end;if aOn and c2==0 then call("AutoHatch_Enable")end end end)
say("FX готов. Prompt-ов: "..#PR)
say("Порядок: СПИСОК ВАЛЮТ → AUTO E → AUTO HATCH")
