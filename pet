local RS = game:GetService("ReplicatedStorage")

print("=== СЛУЖЕБНЫЕ ПАПКИ ReplicatedStorage ===")
for _, c in RS:GetChildren() do
    print(c.Name .. "  [" .. c.ClassName .. "]")
end

print("\n=== ИЩУ ВСЕ REMOTE В ИГРЕ ===")
local count = 0
for _, r in RS:GetDescendants() do
    if r:IsA("RemoteEvent") or r:IsA("RemoteFunction") then
        count += 1
        print(count .. ". " .. r:GetFullName() .. "  [" .. r.ClassName .. "]")
    end
end
print("Всего ремоутов: " .. count)

print("\n=== WORKSPACE ===")
for _, c in workspace:GetChildren() do
    print(c.Name .. "  [" .. c.ClassName .. "]  детей: " .. #c:GetChildren())
end
