-- Teal is Lua with types, and its compiler is a large program that is written in Teal. Its repository also has the
-- compiled files. So here the compiler, running in luna, compiles parts of itself, and has to get the same.

local teal = require("tl")

local function read(path)
  local file = assert(io.open(path))
  local text = file:read("*a")
  file:close()
  return text
end

for _, name in ipairs(arg) do
  local compiled = assert(teal.gen(read("teal/" .. name .. ".tl")))
  assert(compiled .. "\n" == read("teal/" .. name .. ".lua"), "teal/" .. name .. ".tl was compiled to something else")
end
