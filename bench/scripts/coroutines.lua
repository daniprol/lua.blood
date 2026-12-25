-- Switching between coroutines: 2 million times there and back.
local function numbers(n)
  return coroutine.wrap(function()
    for i = 1, n do coroutine.yield(i) end
  end)
end

local function even(source)
  return coroutine.wrap(function()
    for i in source do
      if i % 2 == 0 then coroutine.yield(i) end
    end
  end)
end

local sum = 0
for i in even(numbers(1500000)) do sum = sum + i end
print(sum)
