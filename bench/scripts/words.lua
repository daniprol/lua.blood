-- Text work as scripts do it: split, count, change, join, format.
local text = ("It was the best of times, it was the worst of times, it was the age of wisdom... "):rep(200)
local lines = {}
for round = 1, 30 do
  local counts, order = {}, {}
  for word in text:lower():gmatch("%a+") do
    if not counts[word] then counts[word] = 0 order[#order + 1] = word end
    counts[word] = counts[word] + 1
  end
  table.sort(order)
  for _, word in ipairs(order) do lines[#lines + 1] = ("%-10s %5d"):format(word, counts[word]) end
  local swapped = text:gsub("(%a+) (%a+)", "%2 %1")
  local marked = text:gsub("%a+", function(word) return "<" .. word .. ">" end)
  lines[#lines + 1] = #swapped + #marked
end
print(#table.concat(lines, "\n"))
