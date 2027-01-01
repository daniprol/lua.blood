-- The spectral norm of a matrix: number loops, lists and calls.
local function entry(i, j)
  local ij = i + j - 1
  return 1 / (ij * (ij - 1) * 0.5 + i)
end

local function multiply(x, n, transposed)
  local y = {}
  for i = 1, n do
    local sum = 0
    for j = 1, n do
      sum = sum + x[j] * (transposed and entry(j, i) or entry(i, j))
    end
    y[i] = sum
  end
  return y
end

local n = 250
local u, v = {}, nil
for i = 1, n do u[i] = 1 end
for _ = 1, 10 do
  v = multiply(multiply(u, n), n, true)
  u = multiply(multiply(v, n), n, true)
end
local uv, vv = 0, 0
for i = 1, n do
  uv = uv + u[i] * v[i]
  vv = vv + v[i] * v[i]
end
print(("%.9f"):format(math.sqrt(uv / vv)))
