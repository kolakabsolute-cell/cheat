print("[PS99] part1 loading...")
local G=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local old=G:FindFirstChild("PS99")
if old then old:Destroy() end
local P=getgenv().PS99 or {}
getgenv().PS99=P
P.out=P.out or {}
local S=Instance.new("ScreenGui")
S.Name="PS99" S.DisplayOrder=9999 S.ResetOnSpawn=false S.Parent=G
local F=Instance.new("Frame")
F.Size=UDim2.new(0,320,0,300)
F.Position=UDim2.new(0.5,-160,0.12,0)
F.BackgroundColor3=Color3.fromRGB(8,10,14)
F.Active=true F.Draggable=true F.Parent=S
Instance.new("UICorner",F).CornerRadius=UDim.new(0,8)
local LOG=Instance.new("ScrollingFrame")
LOG.Size=UDim2.new(1,-12,0,140) LOG.Position=UDim2.new(0,6,0,6)
LOG.BackgroundTransparency=1 LOG.ScrollBarThickness=3
LOG.CanvasSize=UDim2.new(0,0,0,0) LOG.Parent=F
local LL=Instance.new("UIListLayout")
LL.Padding=UDim.new(0,3) LL.Parent=LOG
local BTN=Instance.new("ScrollingFrame")
BTN.Size=UDim2.new(1,-12,1,-154) BTN.Position=UDim2.new(0,6,0,150)
BTN.BackgroundTransparency=1 BTN.ScrollBarThickness=3
BTN.CanvasSize=UDim2.new(0,0,0,0) BTN.Parent=F
local BL=Instance.new("UIListLayout")
BL.Padding=UDim.new(0,4) BL.Parent=BTN
task.spawn(function()
while S.Parent do task.wait(0.4)
LOG.CanvasSize=UDim2.new(0,0,0,LL.AbsoluteContentSize.Y)
BTN.CanvasSize=UDim2.new(0,0,0,BL.AbsoluteContentSize.Y)
end
end)
function P.save()
local t=table.concat(P.out,"\n")
pcall(function() writefile("ps99_out.txt",t) end)
end
function P.say(t)
t=tostring(t)
P.out[#P.out+1]=t
print("[PS99] "..t)
local L=Instance.new("TextLabel")
L.Size=UDim2.new(1,-4,0,0)
L.AutomaticSize=Enum.AutomaticSize.Y
L.BackgroundTransparency=1
L.Text="» "..t
L.TextColor3=Color3.fromRGB(195,235,215)
L.Font=Enum.Font.Code L.TextSize=11 L.TextWrapped=true
L.TextXAlignment=Enum.TextXAlignment.Left L.Parent=LOG
local k=LOG:GetChildren()
if#k>120 then
for i=1,#k-120 do
if k[i]:IsA("TextLabel") then k[i]:Destroy() end
end
end
P.save()
end
function P.btn(t,cb)
local B=Instance.new("TextButton")
B.Size=UDim2.new(1,-4,0,26)
B.BackgroundColor3=Color3.fromRGB(28,32,42)
B.Text=t B.TextColor3=Color3.new(1,1,1)
B.Font=Enum.Font.GothamMedium B.TextSize=12
B.BorderSizePixel=0 B.Parent=BTN
Instance.new("UICorner",B).CornerRadius=UDim.new(0,5)
if cb then B.MouseButton1Click:Connect(cb) end
return B
end
local M={}
for _,d in game:GetService("ReplicatedStorage").Network:GetDescendants() do
if d.ClassName:find("Remote") then M[#M+1]=d end
end
P.M=M
P.say("PART1 OK. Ремоутов: "..#M)
print("[PS99] PART1 OK — запусти PART2")
