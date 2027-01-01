-- Functions as values: making them, calling them, and changing what they share.
local function counter()
  local n = 0
  return function() n = n + 1 return n end
end

local function map(list, f)
  local result = {}
  for i, v in ipairs(list) do result[i] = f(v) end
  return result
end

local list = {}
for i = 1, 100 do list[i] = i end
local total = 0
for i = 1, 10000 do
  local next = counter()
  local mapped = map(list, function(v) return v * i + next() end)
  total = total + mapped[#mapped]
end
print(total)
