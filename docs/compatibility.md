# Which Lua this is

luna runs Lua 5.1, with what LuaJIT adds and a few safe parts of later versions. `_VERSION` is `"Lua 5.1"`, and `jit` is nil. Every line
on this page was compared with Lua 5.1.5 and LuaJIT 2.1.

Why 5.1: most programs with Lua in them use it, and so do Neovim, Redis and LuaJIT. Later versions changed what old scripts mean. In 5.3 and
later, for example, `10 / 2` prints `5.0`. Here it prints `5`.

luna passes [Lua's own tests](https://github.com/lua/tests/tree/v5-1-3) for 5.1, and the tests of 11 libraries such as Penlight, inspect and
the Teal compiler. [compat/skipped.txt](../compat/skipped.txt) lists the lines that are left out, each with its reason.
[compat/libraries.txt](../compat/libraries.txt) lists the libraries. `compat/run.sh` runs all of it.

## What is added to 5.1

| What | From |
|---|---|
| `goto` and labels. `goto` may still be the name of a variable. | LuaJIT |
| `\x41`, `\u{48}` and `\z` in texts | LuaJIT |
| `yield` inside `pcall`, metamethods and iterators | LuaJIT |
| The library `bit`, for numbers of 32 bits | LuaJIT |
| `load(text, name, mode, environment)`, `xpcall(f, handler, ...)` | LuaJIT |
| `string.rep` with a separator, `math.log` with a base, `table.move`, `coroutine.isyieldable`, `debug.upvalueid`, `debug.upvaluejoin` | LuaJIT |
| `%s` in `string.format` takes any value; `%a` | LuaJIT |
| `table.pack`, `table.unpack`, `rawlen` | 5.2 |
| `__len`, `__pairs` and `__ipairs` on tables | 5.2 |
| `break` in the middle of a block, and `;` on its own | 5.2 |
| `//`, which divides and rounds down, with `__idiv` | 5.3 |
| The library `utf8` | 5.3 |

[dialect_tests.blood](../luna/library/dialect_tests.blood) tests most of these.

`yield` is still an error inside a comparison function of `table.sort`, a function for `gsub`, and a `__tostring` that `print` calls. That is so in
5.1 and LuaJIT too.

## What is not there

| What | Why | Instead |
|---|---|---|
| Whole numbers as a type of their own, `math.type` | It changes what old scripts print. | Numbers are exact up to 2^53. |
| `&`, `\|`, `~`, `<<`, `>>` | In 5.3 they work on 64 bits, which these numbers don't have. | `bit.band`, `bit.lshift` and so on |
| `_ENV`, `<const>`, `<close>`, `0b101` | They belong to later versions, or to LuaJIT. | For `_ENV`: `setfenv` |
| `ffi`, `jit`, libraries written in C | They give scripts the memory of your program. | [Give scripts a function](embedding.md#your-own-functions) |
| `string.dump`, and loading compiled scripts | A made-up one could do anything. | Load the source. |
| `__gc`: functions that run when something is freed | Not made yet. Files of `luna_os` are closed when nobody has them. | Close things yourself. |
| `debug.sethook`, `debug.debug` | Hooks would make every instruction slower. `sethook` is an error, `gethook` gives nil. | `vm.go_on` in Blood |
| `os.execute`, `io.popen` | luna starts no programs. `os.execute()` gives 0, as if there is no shell, and `os.execute("ls")` gives -1. `popen` is an error. | Give scripts a function |
| `os.setlocale` for anything but `"C"` | Blood has no locales. It gives nil. | |
| `table.setn` | It is also only an error in 5.1. | |

Without the package `luna_os` there is no `io`, `os`, `dofile` or `loadfile` at all.

## What is different

### In the language

| Here | In Lua 5.1 | Why |
|---|---|---|
| A `(` on a new line goes on with the call: `f` newline `(g)` is `f(g)`. | An error, "ambiguous syntax" | As in 5.2 and later |
| A function with `...` has no hidden table `arg`. | It has one. | It costs time in each call. LuaJIT doesn't have it either. Use `{...}` or `select`. |
| A name has only the letters A to Z, large or small, digits and `_`. | The same, unless the computer has another locale. | LuaJIT also allows letters such as `é`. |
| The message for the 201st local variable is `too many local variables (limit is 200) in main function near ..`. | `main function has more than 200 local variables` | It is the text of later versions, and has the place. |
| A function may use 255 variables from outside. | 60 | As in 5.2 and later |
| At most 2,000 operators, calls or fields in one chain, such as `a + a + a ..` | No limit | The tree would get too deep for Blood's stack. |
| `load(f)` calls `f` until it has the whole script. | It stops at the first mistake. | The script is compiled as a whole. |

As in LuaJIT, `goto` can't jump into a block, out of a function, or past a `local` that the code after the label could still see. At the end of
a block, luna allows it also if a `;` comes after the label.

### In tables

| Here | In Lua 5.1 | Why |
|---|---|---|
| `#t` for a list with holes may be another of the possible answers. | Lua promises only that `t[#t]` is not nil and `t[#t + 1]` is. | Keep a count, or use `table.pack`. |
| `table.sort` never says "invalid order function for sorting". | It may. | A comparison that contradicts itself gives some order, and no error. |
| `table.sort` keeps equal items in the order that they had. | It doesn't. | It is another way of sorting. |
| If the comparison fails, the list is as it was before `table.sort`. | It is half sorted. | |
| `table.insert(t, -5000000, x)` is the error "position out of bounds". | It moves millions of empty places. | It would take forever. Positions a little below 1 work. |
| `unpack` gives up to 250,000 values. | About 8,000 | |
| `newproxy(true)` makes a metatable that is never freed. | It is freed. | Make few of them. |
| Userdata as a key or value in a weak table stays there. | It goes when nobody else has it. | luna can't know what your program still has. |

### In texts and numbers

| Here | In Lua 5.1 | Why |
|---|---|---|
| `s:sub(2, math.huge)` gives the rest of the text. | An empty text | In C, the result of such a conversion is not defined. |
| `tonumber("inf")` and `tonumber("nan")` are nil. | Numbers | As in 5.2 and later |
| The last of 17 digits of `math.sin`, `cos`, `tan`, `log`, `exp` and `^` may differ. | | Blood has its own functions for these. With the 14 digits that `print` shows, at most 2 in 1,000 differ. |
| `math.random` gives other numbers for the same seed. | | No two versions of Lua agree here. |
| `tostring` of a table is `table: 0x00000014`: a small number, not an address. | An address | It tells tables apart, but a later table may get the number of a freed one. |

### In errors and the `debug` library

| Here | In Lua 5.1 | Why |
|---|---|---|
| `pcall` can't catch "too many steps" and "not enough memory". It can catch "stack overflow". | It catches every error. | Otherwise nobody could stop a script that calls `pcall` in a loop. |
| The error for a wrong argument always has the name of the function: `bad argument #1 to 'rep'`. | It is `'?'` if `pcall` called the function. | |
| Bytes in a message that are not valid UTF-8 show as `�` in Blood and on the screen. | The bytes themselves | Text in Blood is UTF-8. In the script, the message has the right bytes. |
| `return f(x)` leaves nothing in a traceback. | `(tail call): ?` | LuaJIT does the same. |
| `debug.getlocal` leaves out variables without a name, such as `(for index)`. | It shows them. | |
| `error({})` that nobody catches shows `table: 0x..` in the command `luna`. | `(error object is not a string)` | |

### In `io` and `os`, from the package `luna_os`

| Here | In Lua 5.1 | Why |
|---|---|---|
| `os.clock()` is the time on a clock, since some moment in the past. | Time that the processor worked for the program | Subtract two of them, as always. |
| `os.date("%Z")` gives an offset such as `+0100`, or `UTC`. | A name such as `CET` | Blood knows no names of time zones. |
| The path of a file must be valid UTF-8. | Any bytes | |

## The garbage collector

`collectgarbage` takes the options of 5.1:

| Option | What it does |
|---|---|
| `"collect"`, or none | Collects now, and gives 0. |
| `"count"` | How many kilobytes are in use, about. |
| `"step"` | Collects all, not a small part, and gives true. |
| `"stop"`, `"restart"` | Stops it and starts it again. At the memory limit it runs in any case. |
| `"setpause"`, `"setstepmul"` | Do nothing, and give 200. |

The script stands still while garbage is collected. That takes longer when more is in use.

## How to report a difference

If a script gives another answer than `lua5.1`, and it isn't on this page, it is a mistake in luna.
