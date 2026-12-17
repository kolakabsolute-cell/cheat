local ok,t=pcall(readfile,"ps99_scan.txt")
if not ok then print("нет ps99_scan.txt — сначала запусти сканер") return end
local L={} for x in t:gmatch("[^\r\n]+") do L[#L+1]=x end
local PER,N=18,math.ceil(#L/PER)
local pg=1
print("строк: "..#L.."  страниц: "..N)
local G=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
if G:FindFirstChild("PAGER") then G.PAGER:Destroy() end
local s=Instance.new("ScreenGui") s.Name="PAGER" s.DisplayOrder=9999 s.Parent=G
local f=Instance.new("Frame")
f.Size=UDim2.new(0,340,0,360) f.Position=UDim2.new(0.5,-170,0.5,-180)
f.BackgroundColor3=Color3.new(0.05,0.05,0.07) f.Active=true f.Draggable=true f.Parent=s
Instance.new("UICorner",f).CornerRadius=UDim.new(0,8)
local lab=Instance.new("TextLabel")
lab.Size=UDim2.new(1,-12,1,-42) lab.Position=UDim2.new(0,6,0,6)
lab.BackgroundTransparency=1 lab.TextColor3=Color3.fromRGB(205,240,220)
lab.Font=Enum.Font.Code lab.TextSize=11 lab.TextWrapped=true
lab.TextYAlignment=Enum.TextYAlignment.Top lab.TextXAlignment=Enum.TextXAlignment.Left lab.Parent=f
local bar=Instance.new("Frame")
bar.Size=UDim2.new(1,-12,0,30) bar.Position=UDim2.new(0,6,1,-34)
bar.BackgroundTransparency=1 bar.Parent=f
local lay=Instance.new("UIListLayout")
lay.FillDirection=Enum.FillDirection.Horizontal lay.Padding=UDim.new(0,4) lay.Parent=bar
local function mk(tx,cb)
	local b=Instance.new("TextButton")
	b.Size=UDim2.new(0,76,1,0) b.BackgroundColor3=Color3.fromRGB(30,34,44)
	b.Text=tx b.TextColor3=Color3.new(1,1,1) b.Font=Enum.Font.Gotham b.TextSize=12
	b.BorderSizePixel=0 b.Parent=bar
	Instance.new("UICorner",b).CornerRadius=UDim.new(0,5)
	b.MouseButton1Click:Connect(cb) return b
end
local function slice()
	local a=(pg-1)*PER+1 b=math.min(a+PER-1,#L)
	local o={} for i=a,b do o[#o+1]=L[i] end
	return table.concat(o,"\n")
end
local inf
local function draw() lab.Text=slice() inf.Text=pg.."/"..N end
inf=mk("1/"..N,function() end)
mk("< PREV",function() if pg>1 then pg-=1 draw() end end)
mk("NEXT >",function() if pg<N then pg+=1 draw() end end)
mk("COPY",function()
	if setclipboard then pcall(setclipboard,slice()) end
end)
draw()
print("PAGER готов. Листай > и жми COPY на каждой странице")
