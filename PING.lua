-- PS99_PING.lua mobile-safe attach test
local RUN_ID = math.random() .. ':' .. os.clock()
_G.PS99_PING_RUN_ID = RUN_ID
_G.PS99_PING_DEAD = false

local Players = game:GetService('Players')
local PLR = Players.LocalPlayer or Players:GetPlayers()[1]
if not PLR then warn('[PS99 PING] no LocalPlayer / attach failed') return end

local taskWait = (task and task.wait) or wait
if type(taskWait) ~= 'function' then warn('[PS99 PING] no task/wait') return end

local parentGui = PLR:FindFirstChild('PlayerGui')
if not parentGui then
    local okPG, pg = pcall(function() return PLR:WaitForChild('PlayerGui', 20) end)
    if okPG and pg then parentGui = pg end
end
if not parentGui then
    local okCore, core = pcall(function() return game:GetService('CoreGui') end)
    if okCore then parentGui = core end
end
if not parentGui then warn('[PS99 PING] PlayerGui/CoreGui unavailable') return end

for _, old in ipairs(parentGui:GetChildren()) do
    if old.Name == 'PS99PingSG' then pcall(function() old:Destroy() end) end
end

local function setProp(obj, prop, val)
    return pcall(function() obj[prop] = val end)
end

local sg = Instance.new('ScreenGui')
sg.Name = 'PS99PingSG'
setProp(sg,'ResetOnSpawn',false)
setProp(sg,'DisplayOrder',999999)
setProp(sg,'Parent',parentGui)
if sg.Parent ~= parentGui then warn('[PS99 PING] cannot create ScreenGui') return end

local lab = Instance.new('TextLabel')
setProp(lab,'Size',UDim2.new(0.88,0,0,170))
setProp(lab,'Position',UDim2.new(0.5,0,0.12,0))
setProp(lab,'AnchorPoint',Vector2.new(0.5,0))
setProp(lab,'BackgroundTransparency',0.45)
pcall(function()
    lab.BackgroundColor3 = Color3.fromRGB(20, 15, 40)
    lab.TextColor3 = Color3.fromRGB(240, 255, 255)
    lab.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    lab.TextStrokeTransparency = 0.2
    lab.Font = Enum.Font.GothamBold
    lab.TextSize = 18
    lab.TextWrapped = true
    lab.TextScaled = false
end)
lab.Text = 'ping: starting...'
lab.ZIndex = 100000
lab.Parent = sg

local getter = getremotefunctions or GetRemoteFunctions
local hasGetter = type(getter) == 'function'
local hasSetGlobal = type(SetGlobalValue) == 'function' or type(setglobalvalue) == 'function' or type(setglobal) == 'function'
local started = os.clock()

while _G.PS99_PING_RUN_ID == RUN_ID and not _G.PS99_PING_DEAD do
    taskWait(0.5)

    if sg.Parent ~= parentGui then parentGui = sg.Parent end
    if lab.Parent == nil then break end

    local charOk, charName = pcall(function() return PLR.Character.Name end)
    local speedLine = 'char=no'
    if charOk and charName then
        local humLine = ''
        pcall(function()
            local char = PLR.Character
            local root = char and char:FindFirstChild('HumanoidRootPart')
            local hum = char and char:FindFirstChild('Humanoid')
            if root then speedLine = 'root=yes' end
            if hum then speedLine = speedLine .. ' / WS=' .. math.floor(hum.WalkSpeed) end
        end)
    end

    local rarityStatus = _G.PS99_RARITY100_STATUS or 'rarity script: NOT loaded'
    local gemsStatus   = _G.PS99_GEMS_STATUS or 'gem script: NOT loaded'

    pcall(function()
        lab.Text = string.format(
            'PING OK\nattach alive for %.1f s\n%s\nPlayer: %s\nremote getter: %s\nSetGlobalValue: %s\n%s\n%s',
            os.clock() - started,
            speedLine,
            tostring(PLR.Name),
            hasGetter and 'YES' or 'NO',
            hasSetGlobal and 'YES' or 'NO',
            rarityStatus,
            gemsStatus
        )
    end)
end