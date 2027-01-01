# A tour of luna

This walk goes through the interpreter in the order in which a script does. We follow six lines of Lua from text to output, and then
look at the parts one by one. The links are in reading order. If Blood is new to you, read
[blood-in-10-minutes.md](blood-in-10-minutes.md) first.

```text
 text ──> tokens ──> tree ──> instructions ──> run loop ──> results
    lexer      parser    compiler                 │  ^
                                                  v  │
                                heap: texts, tables, functions
```

Each step is a folder: [luna/syntax/](../luna/syntax), [luna/compile/](../luna/compile), [luna/run/](../luna/run). Two more folders
are around them: Lua's own functions in [luna/library/](../luna/library), and what your program uses in [luna/api/](../luna/api).

Every file starts with what it is for. So if you are lost, go to the top of the file.

## The script

```lua
local function hurt(target, damage)
    target.hp = target.hp - damage
end
local orc = { hp = 20 }
hurt(orc, 5)
print(orc.hp)
```

```text
15
```

## 1. Text becomes tokens

Read: [token.blood](../luna/syntax/token.blood), [lexer.blood](../luna/syntax/lexer.blood),
[number.blood](../luna/syntax/number.blood).

The lexer cuts the text into tokens: words, numbers, texts and signs. Line 4 becomes these eight:

```text
local   orc    =        {           hp     =        20       }
Local   Name   Assign   OpenBrace   Name   Assign   Number   CloseBrace
```

A token knows its line, for error messages, and where it is in the text. Spaces and comments are gone. The parser asks for one token at
a time, so there is never a list of all of them.

## 2. Tokens become a tree

Read: [tree.blood](../luna/syntax/tree.blood), [parser.blood](../luna/syntax/parser.blood),
[parse_statement.blood](../luna/syntax/parse_statement.blood), [parse_expression.blood](../luna/syntax/parse_expression.blood),
[scope.blood](../luna/syntax/scope.blood). Only for `goto`: [label.blood](../luna/syntax/label.blood). The words of the error messages
are in [syntax_error.blood](../luna/syntax/syntax_error.blood).

The parser finds out what belongs together. Line 2, `target.hp = target.hp - damage`, becomes:

```text
Assign
  target:  Index
             object: Local 1  (target)
             key:    Text "hp"
  value:   Binary Subtract
             left:   Index
                       object: Local 1  (target)
                       key:    Text "hp"
             right:  Local 2  (damage)
```

Two things to notice:

- `target.hp` and `target["hp"]` give the same tree. After this step nobody has to know that there are two ways to write it.
- The names are gone. `Scopes` has looked up which variable each name means, and gives it a number, a `LocalId`. A name that is no local
  variable is a global one, such as `print`.

There is one function for each thing in the language: `parse_while` reads a `while`. They call each other as these things contain each
other. A script could use that to fill up Blood's stack, with ten thousand `(` in a row. So the parser counts how deep it is, and stops
at 200.

## 3. The tree becomes instructions

Read: [instruction.blood](../luna/compile/instruction.blood), [compiler.blood](../luna/compile/compiler.blood),
[registers.blood](../luna/compile/registers.blood), [emitter.blood](../luna/compile/emitter.blood),
[operands.blood](../luna/compile/operands.blood). Then whichever you want to know about:

| File | What it compiles |
|---|---|
| [statements.blood](../luna/compile/statements.blood), [assignment.blood](../luna/compile/assignment.blood), [loops.blood](../luna/compile/loops.blood) | Everything that does something |
| [expressions.blood](../luna/compile/expressions.blood), [arithmetic.blood](../luna/compile/arithmetic.blood) | Everything that has a value |
| [calls.blood](../luna/compile/calls.blood) | `f(x)`, `object:f(x)`, and lists of values |
| [constructors.blood](../luna/compile/constructors.blood) | `{ 10, 20, x = 30 }` |
| [conditions.blood](../luna/compile/conditions.blood) | `if`, `and`, `or` and comparisons |
| [listing.blood](../luna/compile/listing.blood), [explain.blood](../luna/compile/explain.blood) | Nothing: they print the result |

A tree is slow to run, because you have to walk over it again and again. So the compiler makes a flat list of small steps. Each function
gets a row of numbered boxes to work with, its registers. An instruction reads some of them and writes others.

`luna --listing orc.lua` prints what the compiler made of our script. [README.md](../README.md#the-command-line) says how to build `luna`.

```text
r1 means register 1. A register that holds a local variable has the name of the variable.
A > before the number says that some jump goes there.

main function of orc.lua
5 registers, 4 constants

  line     at  instruction             operands                                  meaning
     1      0  MakeClosure             to 0, function 0                          hurt = function hurt
     4      1  NewTable                to 1, items 0, fields 1                   r1 = {}
            2  LoadConstant            to 2, constant 1                          r2 = 20
            3  SetField                table 1, name 0, from 2                   r1.hp = r2
     5      4  Move                    to 2, from 0                              r2 = hurt
            5  Move                    to 3, from 1                              r3 = orc
            6  LoadConstant            to 4, constant 2                          r4 = 5
            7  Call                    function 2, arguments 2, results 0        r2(r3, r4)
     6      8  GetGlobal               to 2, name 3                              r2 = global print
            9  GetField                to 3, table 1, name 0                     r3 = orc.hp
           10  Call                    function 2, arguments 1, results 0        r2(r3)
     7     11  Return                  first 0, count 0                          return

function hurt(target, damage), lines 1 to 3 of orc.lua
3 registers, 1 constant

  line     at  instruction             operands                                  meaning
     2      0  GetField                to 2, table 0, name 0                     r2 = target.hp
            1  Subtract                to 2, left 2, right 1                     r2 = r2 - damage
            2  SetField                table 0, name 0, from 2                   target.hp = r2
     3      3  Return                  first 0, count 0                          return
```

- Local variables live in the lowest registers: `hurt` in 0, `orc` in 1. Above them are scratch values, which each statement uses again.
- In lines 1 to 3 the table is still `r1` and not `orc`. In Lua a variable exists only after its value is complete.
- Constants, such as `20` and `"hp"`, are in a list beside the instructions. `constant 1` is a place in that list.
- For a call, the function and its arguments must be side by side, on top. You will see in step 5 why.

A compiled function is called a `Prototype`. The compiler works without the heap, and hands over everything at the end. So a script with
a mistake leaves nothing behind.

## 4. The instructions run

Read: [state.blood](../luna/run/state.blood), [loop.blood](../luna/run/loop.blood), then [slow.blood](../luna/run/slow.blood).

`State` is the whole interpreter as one struct: the heap, the compiled functions, the running thread, and some counters.
`State.execute` in `loop.blood` is one long `match` with an arm for each instruction. This is the arm for `r2 = r2 - damage`:

```blood
                .Subtract { to, left, right } => {
                    if registers[left] is .Number(x) && registers[right] is .Number(y) { registers[to] = .Number(x - y); continue }
                }
```

If both values are numbers, it subtracts, and `continue` goes to the next instruction. If not, the arm does nothing. Then the code after
the `match` calls `run_slowly`, which does the same instruction with all of Lua's rules: a text such as `"10"` counts as a number, and a
table may have a function for `-`. If nothing helps, it is an error.

This split is all over the interpreter. The loop has the common case, short and fast. `slow.blood` has the complete rules, and need not
be fast. [lookup.blood](../luna/run/lookup.blood) is in between, for fields that a table inherits from another.

## 5. Values, ids and pools

Read: [value.blood](../luna/run/value.blood), [pool.blood](../luna/run/pool.blood), [heap.blood](../luna/run/heap.blood),
[text.blood](../luna/run/text.blood).

A register holds a `Value`, which is 16 bytes. Numbers and booleans are right in it. Texts, tables and functions are too big for that.
They live in the heap, and the value only has an id: the place in a list.

```text
 registers of main                heap.tables.items
 0  .Function(FunctionId 1)       ...
 1  .Table(TableId 15)  ───────>  15  { hp = 20 }
 2  .Function(FunctionId 1)
 3  .Table(TableId 15)  ───────>  the same one
```

So `hurt(orc, 5)` copies 16 bytes, and `target` and `orc` are the same table.

Why ids, and not references as in Python? In Blood each value has one owner, but Lua tables may refer to each other in circles. Here one
`Pool` owns all tables, and everybody else has a number. There is a pool for each kind of object. A freed place is used again.

Lua strings are called texts here, to tell them from Blood's `str`. Each text is stored once. If a script makes `"hp"` a thousand times,
it gets the same id each time. So comparing two texts is comparing two numbers.

## 6. Tables

Read: [table.blood](../luna/run/table.blood), [event.blood](../luna/run/event.blood).

A `Table` has two parts. The keys 1, 2, 3 and so on are places in a list. All other keys are in a hash part: a number computed from the
key says where to look first.

```text
 { 10, 20, hp = 15 }

 list:   [ 10 ][ 20 ]
 slots:  [ - ][ "hp": 15 ][ - ][ - ]
```

`table.blood` knows nothing about metatables. Those come in one level higher: `event.blood` has the names, such as `__index` and `__add`,
and `lookup.blood` and `slow.blood` ask for them when a plain lookup finds nothing.

## 7. Calls and frames

Read: [thread.blood](../luna/run/thread.blood), [call.blood](../luna/run/call.blood).

A `Thread` has one long list of values, the stack, and a list of `Frame`s, one for each call that is going on. The registers of a
function are a part of the stack. This is the stack while `hurt(orc, 5)` runs:

```text
 stack              0      1      2      3      4      5      6
                    main   hurt   orc    hurt   orc    5      ...
 registers of main         0      1      2      3      4
 registers of hurt                              0      1      2
```

The arguments lie exactly where `hurt` has its first registers. So passing them costs nothing. That is why a call wants the function and
the arguments side by side on top.

The important rule: **a Lua call never makes Blood call itself.** It adds a frame, and the loop goes on with that one. `return` takes the
frame away. So the state of a script is plain data, and that is what makes the next three parts simple.

### `Then`: what happens with the results

Each frame says what to do when its function is done. `Then` in `thread.blood` has the possibilities:

| `Then` | When | What happens with the results |
|---|---|---|
| `Store` | An ordinary call | They go in registers of the caller. |
| `Branch` | `a < b`, where a function of the metatable compares | The first one decides whether the caller jumps. |
| `Concat` | `a .. b .. c`, where a function joins two of them | It takes their place, and the rest is joined. |
| `Discard` | `t.x = 1`, where a function does the assignment | Nobody wants them. |
| `Pass` | `pcall(f)`, a coroutine, a call from Blood | They are also the results of the frame below. |
| `Handled` | The function that `xpcall` calls for an error | They are the message. |

A metamethod is therefore nothing special. For `v = a + b`, where `a` has an `__add`, `slow.blood` calls that function with
`Store { v }`, and the loop runs it like any other. `State.finish` in `call.blood` is where all of this is carried out.

### Functions that remember variables

In this script the inner function uses `n` after `counter` has returned, so `n` can't stay in a register:

```lua
local function counter()
    local n = 0
    return function() n = n + 1 return n end
end
local next = counter()
print(next(), next())
```

```text
1	2
```

The parser noticed that `n` is captured. So the compiler emits `NewCell` after `n = 0`. That moves the value to a cell in the heap, and the
register holds the cell. A `Closure` in the heap is a prototype and its list of cells. Look at it with `--listing`.

## 8. Coroutines

Read: [coroutine.blood](../luna/run/coroutine.blood).

A coroutine is a function that can pause. It has a `Thread` of its own. To resume it, `switch_to` swaps `state.thread` for that thread, and
the loop goes on with its topmost frame. `yield` swaps back. This needs no special trick, because everything about a running function is in
its thread.

One thing can't be put aside: a Blood function that waits for a Lua function, such as `table.sort` with a comparison function. Blood's own
stack can't be swapped. A `Boundary` frame marks such a place, and while there is one, `yield` is an error.

A function of your program can pause a script too, with `Vm.yields`. Then the script waits for the program, and not for the script that
resumed it. So `wait_for_program` puts all coroutines aside, down to the one that the program itself has resumed.

## 9. Errors

Read: [errors.blood](../luna/run/errors.blood), [unwind.blood](../luna/run/unwind.blood).

Inside luna an error in a script is an ordinary Blood failure, `fail state.error("..")`, which goes up with `?`. In `State.run` it is
caught. `unwind` then looks for the nearest `Protected` frame, which is what `pcall` leaves on the list:

```text
 frames:   main | pcall | f | g         g fails
 after:    main                         gets false and the message
```

Taking away the frames above it is one line, since they are only a list.

`errors.blood` also finds the name in `attempt to index field 'weapon' (a nil value)`. The value doesn't know its name. But the
instruction that put it in the register does: it was `GetField .. name "weapon"`.

## 10. Garbage collection

Read: [collect.blood](../luna/run/collect.blood).

Nobody says when a table is no longer needed. So when the heap has doubled, the script stands still for a moment. The collector starts
from what is surely in use, follows every id from there, and marks what it reaches. Then it frees the rest.

It starts from the stack, the global variables and a few more places, but it can't see the local variables of Blood functions. This gives
one rule for everybody who writes Blood code here:

> When Lua code runs, an id that is only in a local variable of Blood may become the id of something else.

Ways to keep it: `state.kept_alive` inside the interpreter, `vm.pin` in your program. The fourth exercise below shows what happens without.

[work.blood](../luna/run/work.blood) is about another kind of counting: how much a script did, for `Limits.steps`. It also looks at the clock,
for `Limits.milliseconds`.

## 11. Library functions

Read: [builtin.blood](../luna/library/builtin.blood), [arguments.blood](../luna/library/arguments.blood),
[math_functions.blood](../luna/library/math_functions.blood). There are three sorts:

| Sort | Example | Where |
|---|---|---|
| It does its work and gives results. | `math.floor`, `string.sub` | An enum for each library, such as `MathFunction`, and one `run` with a `match` |
| It decides what runs next. | `pcall`, `coroutine.resume` | [control.blood](../luna/library/control.blood) |
| It calls the script and waits. | `table.sort`, `print` | [callback.blood](../luna/library/callback.blood) |

`math.floor(2.5)` is a value `.Native(id)`. In the heap this id has the kind `.Builtin(.Math(.Floor))`. So a call ends up in
`MathFunction.run`, at the arm `.Floor`. It reads its argument with `state.number(1)?`, and `state.give_number(..)` hands over the result.

<details><summary>The files of the library</summary>

| Lua | Files |
|---|---|
| `type`, `setmetatable`, `tonumber` | [base.blood](../luna/library/base.blood) |
| `string` | [string_functions.blood](../luna/library/string_functions.blood), [pattern.blood](../luna/library/pattern.blood) for `find` and `match`, [replace.blood](../luna/library/replace.blood) for `gsub`, [format.blood](../luna/library/format.blood) and [format_number.blood](../luna/library/format_number.blood) for `format` |
| Numbers as text | [number_text.blood](../luna/library/number_text.blood), [decimal.blood](../luna/library/decimal.blood) |
| `table` | [table_functions.blood](../luna/library/table_functions.blood), [sort.blood](../luna/library/sort.blood) |
| `math`, `bit`, `utf8` | [math_functions.blood](../luna/library/math_functions.blood), [bit_functions.blood](../luna/library/bit_functions.blood), [utf8_functions.blood](../luna/library/utf8_functions.blood) |
| `coroutine` | [coroutine_functions.blood](../luna/library/coroutine_functions.blood), [control.blood](../luna/library/control.blood) |
| `debug` | [debug_functions.blood](../luna/library/debug_functions.blood), [traceback.blood](../luna/library/traceback.blood) |
| `require`, `load`, `module` | [modules.blood](../luna/library/modules.blood) |
| `io`, `os`, `dofile` | [luna_os/luna_os.blood](../luna_os/luna_os.blood), another package |

</details>

## 12. Calls from Blood and to Blood

Read: [vm.blood](../luna/api/vm.blood), [run.blood](../luna/api/run.blood), [call_script.blood](../luna/api/call_script.blood),
[host_function.blood](../luna/api/host_function.blood).

Your program uses a `Vm`. That is a `State`, your own `World`, and the functions that you registered. Everything up to here knows only
the `State`. So when a script calls one of your functions, the loop stops and answers `.CallHost`. `drive` in `call_script.blood` calls the
function, and starts the loop again:

```text
 vm.call("update")
     drive ──> run loop      the script calls add_score(5)
           <── .CallHost
           ──> your function
           ──> run loop      on with the script
           <── .Finished
```

If your function calls Lua too, a second `drive` runs inside the first one, on Blood's own stack. That can overflow, so there is a limit
of 200.

The other files: [convert.blood](../luna/api/convert.blood) and [tuples.blood](../luna/api/tuples.blood) turn Blood values into Lua values
and back, and [derive.blood](../luna/api/derive.blood) writes such code for your own types.
[objects.blood](../luna/api/objects.blood), [pin.blood](../luna/api/pin.blood), [wait.blood](../luna/api/wait.blood) and
[limits.blood](../luna/api/limits.blood) each have one feature, which [embedding.md](embedding.md) explains.
[stream.blood](../luna/api/stream.blood) has the buffers of open files for `luna_os`.

## Try it yourself

After each change, build the command again and run your script with it:

```sh
blood build luna_cli.main -o target/luna && target/luna try.lua
```

### 1. Add a library function: `math.clamp`

`math.clamp(15, 0, 10)` should give 10. In [math_functions.blood](../luna/library/math_functions.blood):

1. Add `Clamp` to `enum MathFunction`, and run `blood check`. It names the `match` that doesn't know `Clamp` yet.
2. Add an arm to that `match`:

   ```blood
        .Clamp => std.num.min(std.num.max(x, state.number(2)?), state.number(3)?)
   ```

3. Add `("clamp", .Clamp)` to the list in `install_math`.

Then try `print(math.clamp(15, 0, 10))`, and see what `math.clamp(1)` says: the message comes for free.

### 2. Allow `!=` for `~=`

Everybody who comes from another language writes `!=`. Look for `NotEqual` in `Lexer.sign` in [lexer.blood](../luna/syntax/lexer.blood), and
add one line below it:

```blood
        '!' if second == '=' => (.NotEqual, 2)
```

The parser and everything after it need no change, because they only see the token. Try `print(1 != 2)`.

### 3. Add an instruction

`x ^ 2` loads the constant 2 in a register, and then uses `Power`. `x * 2` needs one instruction, `MultiplyConstant`. Give `^` one too:

1. Add `PowerConstant { to: u16, left: u16, constant: u16 }` to the enum in [instruction.blood](../luna/compile/instruction.blood).
2. Let `with_constant` in [arithmetic.blood](../luna/compile/arithmetic.blood) answer it for `.Power`.
3. Run `blood check`. It names two places that have to know it: the loop and `slow.blood`. Do there what `ModuloConstant` does, with
   `power(x, y)`.
4. Two more places have a `_` in their `match`, so the compiler can't warn you. Without a line in `Instruction.writes` in
   [errors.blood](../luna/run/errors.blood), error messages may blame the wrong variable. Without one in
   [explain.blood](../luna/compile/explain.blood), the listing has no meaning for it.

Look at the listing of `local x = 3 print(x ^ 2)` before and after. Then run `blood test`. One test fails: it has the old instructions for
`a ^ 2` in it. Read what it expects, and change that.

### 4. Lose a table

This is the rule from part 10. Put it in [examples/hello/hello.blood](../examples/hello/hello.blood) in the place of `main`, and run it with
`blood run examples.hello.main`:

```blood
pub fn main() needs { std.sys.Stdio } fails { luna.Error, std.sys.IoError } {
    let vm = luna.Vm.new(())
    vm.run("function make() return { 1, 2, 3 } end", "make.lua")?
    let list: luna.Value = vm.call("make", ())?

    vm.run("collectgarbage() other = { 'somebody else' }", "other.lua")?

    vm.set_global("list", list)?
    vm.run("print(#list, list[1])", "look.lua")?
    std.sys.Stdio.write_out(vm.take_output())?
}
```

```text
1	somebody else
```

The list was garbage, since only Blood knew about it. Its place went to the next table. Now add `let pin = vm.pin(list)` after the call of
`make`, and use `vm.pinned(pin)` instead of `list` in `set_global`. Then it prints `3	1`.
