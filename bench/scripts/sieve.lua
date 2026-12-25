local count
for r = 1, 5 do
  local t = {}
  for i = 2, 1000000 do t[i] = true end
  for i = 2, 1000 do if t[i] then for j = i*i, 1000000, i do t[j] = false end end end
  count = 0
  for i = 2, 1000000 do if t[i] then count = count + 1 end end
end
print(count)
