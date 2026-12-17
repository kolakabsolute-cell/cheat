local RS=game:GetService("ReplicatedStorage")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:WaitForChild("PlayerGui")
if PG:FindFirstChild("PS99") then PG.PS99:Destroy() end

local S=Instance.new("ScreenGui")
S.Name="PS99" S.DisplayOrder=9999 S.Parent=PG

local W=Instance.new("Frame")
W.Size=UDim2.new(0,300,0,330)
W.Position=UDim2.new(0.5,-150,0.2,0)
W.BackgroundColor3=Color3.fromRGB(15,15,20)
W.Active=true W.Draggable=true W.Parent=S
Instance.new("UICorner",W).CornerRadius=UDim.new(0,10)

local function scroll(h,y)
	local f=Instance.new("ScrollingFrame")
	f.Size=UDim2.new(1,-12,0,h) f.Position=UDim2.new(0,6,0,y)
	f.BackgroundTransparency=1 f.ScrollBarThickness=3
	f.CanvasSize=UDim2.new(0,0,0,0) f.Parent=W
	local l=Instance.new("UIListLayout")
	l.Padding=UDim.new(0,4) l.Parent=f
	task.spawn(function()
		while f.Parent do
			task.wait(0.4)
			f.CanvasSize=UDim2.new(0,0,0,l.AbsoluteContentSize.Y)
		end
	end)
	return f
end

local B=scroll(170,6)
local G=scroll(146,182)

local function say(t)
	local l=Instance.new("TextLabel")
	l.Size=UDim2.new(1,-4,0,0)
	l.AutomaticSize=Enum.AutomaticSize.Y
	l.BackgroundTransparency=1
	l.Text="› "..tostring(t)
	l.TextColor3=Color3.fromRGB(200,240,215)
	l.Font=Enum.Font.Code l.TextSize=11
	l.TextWrapped=true
	l.TextXAlignment=Enum.TextXAlignment.Left
	l.Parent=G
end

local function btn(t,cb)
	local b=Instance.new("TextButton")
	b.Size=UDim2.new(1,-4,0,28)
	b.BackgroundColor3=Color3.fromRGB(30,34,44)
	b.Text=t b.TextColor3=Color3.new(1,1,1)
	b.Font=Enum.Font.GothamMedium b.TextSize=12 b.Parent=B
	Instance.new("UICorner",b).CornerRadius=UDim.new(0,5)
	if cb then b.MouseButton1Click:Connect(cb) end
	return b
end

local function inp(p,d)
	local t=Instance.new("TextBox")
	t.Size=UDim2.new(1,-4,0,26)
	t.BackgroundColor3=Color3.fromRGB(24,26,32)
	t.Text=d or "" t.PlaceholderText=p
	t.TextColor3=Color3.new(1,1,1)
	t.Font=Enum.Font.Gotham t.TextSize=12
	t.ClearTextOnFocus=false t.Parent=B
	Instance.new("UICorner",t).CornerRadius=UDim.new(0,5)
	return t
end

local ok,err=pcall(function()
	local R={}
	for _,d in RS.Network:GetDescendants() do
		if d.ClassName:find("Remote") then table.insert(R,d) end
	end
	say("Ремоутов: "..#R)

	local function send(r,...)
		local a={...}
		local good,res
		if r:IsA("RemoteEvent") then good,res=pcall(r.FireServer,r,table.unpack(a))
		else good,res=pcall(r.InvokeServer,r,table.unpack(a)) end
		say(r.Name..(good and " ok" or (" ERR "..tostring(res))))
	end

	local q=inp("Поиск: egg / diamond","")
	btn("НАЙТИ ремоуты",function()
		local s=q.Text:lower() local c=0
		for _,r in R do
			if s=="" or r.Name:lower():find(s,1,true) then
				c+=1
				if c<=30 then say(r.Name.." ["..(r:IsA("RemoteFunction") and "F" or "E").."]") end
			end
		end
		say("найдено: "..c)
	end)

	local egg=inp("Название яйца","Wooden Egg")
	local amt=inp("Сколько открыть","10")

	btn("ТЕСТ ЯЙЦА",function()
		local n=tonumber(amt.Text) or 1
		local c=0
		for _,r in R do
			local x=r.Name:lower()
			if x:find("egg") or x:find("hatch") or x:find("open") then
				c+=1
				if c<=4 then
					say("--- "..r.Name)
					send(r,egg.Text,n)
					send(r,n,egg.Text)
					send(r,egg.Text)
				end
			end
		end
		say("кандидатов: "..c)
	end)

	local function counters()
		local o={}
		for _,t in PG:GetDescendants() do
			if (t:IsA("TextLabel") or t:IsA("TextBox")) and t.Visible then
				local nm=(t.Name.." "..t.Parent.Name):lower()
				local v=tonumber((t.Text or ""):gsub("[^%d%.]",""))
				if v and v>=100 and #t.Text<=14 and (nm:find("diamond") or nm:find("gem")) then
					table.insert(o,{o=t,v=v,x=t.Text})
				end
			end
		end
		return o
	end

	btn("Где алмазы?",function()
		local c=counters()
		if #c==0 then say("счётчики не найдены") end
		for _,s in c do say(s.o:GetFullName().." = "..s.x) end
	end)

	btn("НАЙТИ ремоут алмазов",function()
		local before={}
		for _,s in counters() do before[s.o]=s.v end
		if next(before)==nil then say("нет счётчика") return end
		local A=100000
		local sets={{A},{A,1},{"Diamonds",A},{"diamonds",A},{"Add",A},{amount=A}}
		say("сканирую...")
		for _,r in R do
			for _,a in sets do
				pcall(function()
					if r:IsA("RemoteEvent") then r:FireServer(table.unpack(a))
					else r:InvokeServer(table.unpack(a)) end
				end)
				task.wait(0.05)
				for o,v in pairs(before) do
					if o.Parent then
						local nv=tonumber((o.Text or ""):gsub("[^%d%.]",""))
						if nv and nv~=v then
							say("✅ "..r.Name.." → "..o.Text)
							return
						end
					end
				end
			end
		end
		say("не сработало")
	end)

	local farm,hatch=false,false
	local fb=btn("AUTO FARM: OFF",function()
		farm=not farm
		fb.Text="AUTO FARM: "..(farm and "ON" or "OFF")
	end)
	local hb=btn("AUTO HATCH: OFF",function()
		hatch=not hatch
		hb.Text="AUTO HATCH: "..(hatch and "ON" or "OFF")
	end)

	task.spawn(function()
		while task.wait(0.15) do
			if farm then
				local ch=LP.Character
				local rp=ch and ch:FindFirstChild("HumanoidRootPart")
				if rp then
					local best,bd
					for _,o in workspace:GetDescendants() do
						if o:IsA("BasePart") then
							local n=o.Name:lower()
							if n:find("break") or n:find("block") or n:find("tile") or n:find("rock") then
								local d=(o.Position-rp.Position).Magnitude
								if d<80 and (not bd or d<bd) then best,bd=o.Position,d end
							end
						end
					end
					if best then
						rp.CFrame=CFrame.new(best+Vector3.new(0,2,0))
						for _,r in R do
							if r.Name=="BR_SetTarget" then pcall(r.FireServer,r,best) end
						end
					end
				end
			end
			if hatch then
				for _,r in R do
					local x=r.Name:lower()
					if x:find("egg") or x:find("hatch") then
						pcall(function()
							if r:IsA("RemoteEvent") then r:FireServer(egg.Text,tonumber(amt.Text) or 1)
							else r:InvokeServer(egg.Text,tonumber(amt.Text) or 1) end
						end)
					end
				end
			end
		end
	end)

	say("ГОТОВО")
end)

if not ok then say("ОШИБКА: "..tostring(err)) end
