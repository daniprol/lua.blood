-- Runs tests that were written for the test runner "busted", which itself needs libraries in C.
--
--     luna spec.lua FILE...
--
-- It has the part of busted that the libraries in libraries.txt use: `describe` groups tests, `it` is a test,
-- `before_each` and `after_each` run around every test of their group and of the groups inside. `assert` is
-- luassert, as in busted.

package.path = "./?.lua;./?/init.lua;" .. package.path
assert = require("luassert")
match, spy, stub, mock = require("luassert.match"), require("luassert.spy"), require("luassert.stub"), require("luassert.mock")

local passed, failed = 0, 0
-- The groups around the code that runs now, from the outside to the inside.
local groups = {}
-- What the running test has passed to `finally`.
local final = {}

local function name_of_test(name)
  local names = {}
  for _, group in ipairs(groups) do names[#names + 1] = group.name end
  names[#names + 1] = name
  return table.concat(names, " / ")
end

-- Calls `run`, and answers whether it went well. If not, it says so.
local function try(name, run)
  local ok, problem = xpcall(run, function(problem)
    if type(problem) == "table" and problem.message then problem = problem.message end
    return debug.traceback(tostring(problem), 2)
  end)
  if not ok then
    failed = failed + 1
    print("FAILED: " .. name_of_test(name) .. "\n" .. problem .. "\n")
  end
  return ok
end

function describe(name, body)
  groups[#groups + 1] = { name = name, before = {}, after = {}, finally = {} }
  try("(group)", body)
  local group = table.remove(groups)
  for _, run in ipairs(group.finally) do try(name .. " (teardown)", run) end
end

function it(name, body)
  final = {}
  local ok = try(name, function()
    for _, group in ipairs(groups) do
      for _, run in ipairs(group.before) do run() end
    end
    body()
  end)
  for _, run in ipairs(final) do ok = try(name .. " (finally)", run) and ok end
  for i = #groups, 1, -1 do
    for _, run in ipairs(groups[i].after) do ok = try(name .. " (after_each)", run) and ok end
  end
  if ok then passed = passed + 1 end
end

function before_each(run) table.insert(groups[#groups].before, run) end
function after_each(run) table.insert(groups[#groups].after, run) end
function setup(run) run() end
function teardown(run) table.insert(groups[#groups].finally, run) end
function pending() end
function randomize() end
function finally(run) table.insert(final, run) end

context, insulate, expose, test, spec = describe, describe, describe, it, it
lazy_setup, strict_setup, lazy_teardown, strict_teardown = setup, setup, teardown, teardown

-- A few tests ask for the functions like this.
package.loaded.busted = _G

for _, file in ipairs(arg) do
  groups = { { name = file, before = {}, after = {}, finally = {} } }
  try("(file)", assert(loadfile(file)))
end
print(passed .. " passed, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)
