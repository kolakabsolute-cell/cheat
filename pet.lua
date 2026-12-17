local P=game:GetService("Players").LocalPlayer
local PG=P:WaitForChild("PlayerGui")
if PG:FindFirstChild("MM") then PG.MM:Destroy() end
local g=Instance.new("ScreenGui")
g.Name="MM"
g.ResetOnSpawn=false
g.DisplayOrder=9999
g.Parent=PG
local f=Instance.new("Frame",g)
f.Size=UDim2.new(0,250,0,300)
f.Position=UDim2.new(0.5,-125,0.08,0)
f.BackgroundColor3=Color3.fromRGB(12,13,18)
f.Active=true
f.Draggable=true
f.Parent=g
print("WIN_OK")
