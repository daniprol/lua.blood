# Benchmarks

```sh
bench/run.sh                          # every script in bench/scripts, with every interpreter that is installed
bench/run.sh 20 fib sort              # only these two, 20 times each
blood run --release luna_bench.main   # what a call between Blood and Lua costs
```

## Results

Shortest of 7 runs in milliseconds, so less is better. Starting the interpreter and compiling the script is included.
Measured on 2026-12-25 with Blood 0.0.22, on a shared virtual machine with 4 cores (Intel, model 207). Such a machine is
not quiet: differences under about 10% mean nothing. `luajit -joff` is LuaJIT's interpreter, which is written in assembly.
`luajit` also compiles to machine code while the script runs.

| | luna | lua5.1 | luajit -joff | luajit | Blood's pkg/lua | What it does |
|---|---:|---:|---:|---:|---:|---|
| alloc | 313 | 435 | 156 | 121 | 682 | makes 1.3 million small tables |
| builtins | 471 | 357 | 179 | 55 | 3279 | short library functions, `pairs` |
| closures | 124 | 95 | 52 | 16 | 563 | makes and calls functions |
| coroutines | 264 | 151 | 70 | 105 | not supported | switches between coroutines |
| fib | 242 | 195 | 118 | 25 | 832 | 7 million calls of a small function |
| loop | 451 | 497 | 279 | 136 | 2715 | 50 million turns of a `for` loop |
| nbody | 303 | 407 | 139 | 29 | 3034 | arithmetic on fields of tables |
| oop | 746 | 763 | 414 | 40 | 6152 | 10 million method calls |
| sieve | 486 | 434 | 195 | 76 | 8438 | reads and writes long lists |
| sort | 974 | 408 | 329 | 309 | 2178 | `table.sort`, with and without a function |
| spectral | 154 | 154 | 86 | 7 | 831 | number loops with calls |
| strings | 365 | 608 | 445 | 303 | 1016 | `tostring`, `..`, `concat`, `gmatch` |
| words | 53 | 41 | 26 | 26 | 108 | splits, counts and formats text |

What to take from this:

- luna is about as fast as the original Lua 5.1, which is written in C. It wins with tables, fields and new texts. It loses
  with calls, most of all calls of library functions, and with coroutines.
- `sort` is its worst case. The list holds 200,000 tables in random order. luna keeps a table and its fields in two
  places, so each comparison waits longer for the memory. For numbers alone, `table.sort` is faster than Lua's.
- It is 2 to 17 times faster than `pkg/lua`, the interpreter that comes with Blood.
- LuaJIT is in another class. If a script does heavy arithmetic, do that part in Blood.

## Between Blood and Lua

| | Time |
|---|---:|
| Blood calls a Lua function with two numbers | 82 ns |
| Lua calls a Blood function (`@derive(luna.Function)`) | 53 ns |
| Lua calls a Lua function | 34 ns |
| `luna.Vm.new(())`, with all libraries | 20 µs |

So a game that calls 1,000 small scripts per frame spends less than 0.1 ms on the calls themselves.
