local function tree(d) if d == 0 then return {} end return {tree(d-1), tree(d-1)} end
local function check(t) if t[1] then return 1 + check(t[1]) + check(t[2]) end return 1 end
local n = 0
for i = 1, 20 do n = n + check(tree(15)) end
print(n)
