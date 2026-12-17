local RS = game:GetService("ReplicatedStorage")

print("=== ReplicatedStorage ===")
for _, c in RS:GetChildren() do print(c.Name .. " [" .. c.ClassName .. "]") end

print("\n=== REMOTE (всё) ===")
local n = 0
for _, r in RS:GetDescendants() do
    if r:IsA("RemoteEvent") or r:IsA("RemoteFunction") then
        n += 1
        print(n .. ". " .. r:GetFullName() .. " [" .. r.ClassName .. "]")
    end
end
print("Итого: " .. n)

print("\n=== workspace ===")
for _, c in workspace:GetChildren() do
    print(c.Name .. " [" .. c.ClassName .. "] детей: " .. #c:GetChildren())
end
