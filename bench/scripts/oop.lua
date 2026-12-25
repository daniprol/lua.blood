local P = {} P.__index = P
function P.new(x) return setmetatable({x = x, y = 0}, P) end
function P:step(d) self.x = self.x + d; self.y = self.y + self.x % 3 end
local p = P.new(1)
for i = 1, 10000000 do p:step(1) end
print(p.x, p.y)
