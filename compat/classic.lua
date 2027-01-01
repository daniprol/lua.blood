-- rxi/classic has no tests of its own, so this is a small one.

local Object = require("classic")

local Unit = Object:extend()
function Unit:new(hp) self.hp = hp end
function Unit:hurt(amount) self.hp = self.hp - amount end
function Unit:__tostring() return "a unit with " .. self.hp end

local Orc = Unit:extend()
function Orc:new(hp, rage)
  Orc.super.new(self, hp)
  self.rage = rage
end
function Orc:hurt(amount)
  Orc.super.hurt(self, amount)
  self.rage = self.rage + amount
end

local Shouting = Object:extend()
function Shouting:shout() return "RAGE " .. self.rage end
Orc:implement(Shouting)

local orc = Orc(30, 1)
orc:hurt(5)
assert(orc.hp == 25 and orc.rage == 6)
assert(orc:shout() == "RAGE 6")
assert(orc:is(Orc) and orc:is(Unit) and orc:is(Object) and not Unit(1):is(Orc))
-- A class that extends another one also gets its metamethods.
assert(tostring(orc) == "a unit with 25")
