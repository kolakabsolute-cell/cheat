print("=== PS99 Gem diagnostic ===")

local plr = game.Players.LocalPlayer
local ls = plr.leaderstats
local hasStat = ls and (ls:FindFirstChild("Gems") or ls:FindFirstChild("Diamonds"))
print("leaderstats Gems/Diamonds exists:", hasStat ~= nil)

local rg = getremotefunctions or GetRemoteFunctions
print("getremotefunctions available:", type(rg) == "function")
if rg then
    local count = 0
    for n in pairs(rg()) do
        if type(n) == "string" and string.lower(n):find("gem") or string.lower(n):find("diamond") then
            print("CAND:", n); count = count + 1
        end
    end
    print("currency candidates via getter:", count)
end

local descCount = 0
for _, o in game:GetDescendants() do
    if o:IsA("RemoteFunction") then
        local low = string.lower(o.Name)
        if low:find("gem") or low:find("diamond") or low:find("crystal") then
            print("RF DESC:", o.Name, "| parent path:", o:GetFullName())
            descCount = descCount + 1
        end
    end
end
print("RemoteFunction currency objects in descendants:", descCount)