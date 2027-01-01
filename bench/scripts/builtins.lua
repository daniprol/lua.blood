-- Small functions of the library, and `pairs`.
local floor, max, byte, char, insert, remove = math.floor, math.max, string.byte, string.char, table.insert, table.remove
local text = "the quick brown fox jumps over the lazy dog"
local counts, stack = {}, {}
local highest = 0
for i = 1, 1500000 do
  local b = byte(text, i % #text + 1)
  local letter = char(b)
  counts[letter] = (counts[letter] or 0) + 1
  highest = max(highest, floor(i / 3))
  insert(stack, b)
  if #stack > 50 then remove(stack) remove(stack) end
end
local letters = 0
for i = 1, 20000 do
  for letter, count in pairs(counts) do letters = letters + 1 end
end
print(highest, #stack, letters, counts.o)
