-- Sorting: once with `<`, and once with a function that compares.
local seed = 42
local function random()
  seed = (seed * 16807) % 2147483647
  return seed
end

local numbers, records = {}, {}
for i = 1, 200000 do
  numbers[i] = random()
  records[i] = { key = random() }
end
table.sort(numbers)
table.sort(records, function(a, b) return a.key < b.key end)
print(numbers[1], numbers[#numbers], records[1].key, records[#records].key)
