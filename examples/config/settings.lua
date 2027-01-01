-- Settings are a good first use of Lua: a plain list of values, but with comments, sums and `if`.
local is_small_screen = false

return {
    title = "Orcs and Towers",
    window = { width = 1280, height = is_small_screen and 600 or 720 },
    volume = 0.8,
    levels = { "cave", "forest", "tower" },
    prices = { sword = 12.5, axe = 9, bow = 3 * 5 },
}
