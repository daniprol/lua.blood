local t = {}
for i = 1, 300000 do t[#t+1] = tostring(i) .. "x" end
local s = table.concat(t, ",")
local n = 0
for w in string.gmatch(s, "%d+") do n = n + #w end
print(#s, n)
