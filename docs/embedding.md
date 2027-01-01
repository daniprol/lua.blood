# Using luna in your program

Every piece of code here works. For whole programs, see [examples/](../examples). [api_tests.blood](../examples/api_tests.blood) has one
short test for each feature, to copy from.

| You want to | Go to | Example |
|---|---|---|
| Run a script and call its functions | [Run and call](#run-and-call) | [hello](../examples/hello/hello.blood) |
| Read settings from a Lua file | [Values](#values) | [config](../examples/config/config.blood) |
| Give scripts functions and objects | [Your own functions](#your-own-functions), [Objects](#objects) | [game](../examples/game/game.blood) |
| Let a script save a file | [Functions that need files](#functions-that-need-files) | [api_tests](../examples/api_tests.blood), number 6 |
| Call a function of the script later | [Keep a Lua value](#keep-a-lua-value) | |
| Write `wait(2)` in a script | [Scripts that wait](#scripts-that-wait) | [waiting](../examples/waiting/waiting.blood) |
| Show a picture while a long script runs | [Scripts in parts](#scripts-in-parts) | [api_tests](../examples/api_tests.blood), number 9 |
| Run scripts that you don't trust | [Scripts of strangers](#scripts-of-strangers) | [sandbox](../examples/sandbox/sandbox.blood) |
| Give scripts `io` and `os` | [Files and the clock](#files-and-the-clock) | [luna_os.blood](../luna_os/luna_os.blood) |
| Change a script while the program runs | [Modules and reloading](#modules-and-reloading) | [reload](../examples/reload/reload.blood) |

[README.md](../README.md#add-it-to-your-project) says how to add the package.

## Run and call

A `luna.Vm` is one interpreter. It owns your `World`: a struct with everything that scripts may touch. Without one, write
`luna.Vm.new(())`. The pieces of code below use this world:

```blood
struct Enemy { name: str, hp: f64 }

struct World {
    score: f64 = 0.0
    enemies: Vec<Enemy> = []
    enemy_kind: u32 = 0
    on_hit: Option<luna.Pin> = Option.None
}
```

```blood
let vm = luna.Vm.new(World {})
vm.run("
    lives = 3
    function damage(base, weapon) return base * 2, weapon .. '!' end
    print('ready')
", "rules.lua")?

let (hit, shout): (f64, str) = vm.call("damage", (12.0f64, "sword"))?
let lives: u32 = vm.global("lives")?
vm.set_global("difficulty", 3u32)?
std.sys.Stdio.write_out("${vm.take_output()}$hit $shout $lives\n")?
```

```text
ready
24.0 sword! 3
```

- The second argument of `run` is what error messages call the script. Take the name of the file.
- Several arguments or results are a tuple. No argument is `()`, and so is a result that you don't want:
  `let _: () = vm.call("update", ())?`.
- You have to write the type of a result, since only you know what you expect. If the script answers something else, you get an error with
  a clear message.
- `12.0f64` and `3u32` say which sort of number it is. Blood can't guess that here.
- Everything stays in the `Vm`: global variables, functions, output. You can run as many scripts in it as you like. For a clean start,
  make a new one, which takes about 20 millionths of a second.

`print` fills a buffer. If nobody takes the output it counts for the memory limit, so take it now and then.

Now and then luna looks for values that no script can reach any more, and frees them. For each megabyte in use that takes about half a
thousandth of a second. In a program that should answer at once, call `vm.tidy()` while nobody waits. It does this work early, if there is
enough of it.

## Values

| Blood | Lua |
|---|---|
| `bool`, `str` | boolean, string |
| `f64`, `u8` to `u64`, `i8` to `i64` | number |
| `Vec<T>` | table with 1, 2, 3 and so on |
| `Map<str, T>` | table with names |
| `Option<T>` | nil, or what `T` is |
| A struct with `@derive(luna.FromLua, luna.ToLua)` | table with the names of its fields |
| A tuple, up to five parts | several arguments or results; inside a table, a list |
| `luna.Object` | an object of yours, see [Objects](#objects) |
| `std.bytes.Bytes` | string that need not be valid UTF-8 |
| `luna.Value` | anything, as it is |

Nothing is rounded or cut off. For a `u32`, the numbers 1.5 and -1 are errors. So is a whole number beyond 2^53 on its way to Lua, because
a Lua number can't hold all of those.

The most common use of a struct is a file with settings:

```blood
@derive(luna.FromLua)
struct Settings { title: str, width: u32, language: Option<str>, levels: Vec<str> }
```

```blood
let vm = luna.Vm.new(())
let file = vm.load("return { title = 'Orcs', width = 640 * 2, levels = { 'cave', 'tower' } }", "settings.lua")?
let settings: Settings = vm.call_value(file, ())?
assert settings.width == 1280 && settings.language is .None && settings.levels.len() == 2
```

`load` compiles a script and gives you its main function, and `call_value` calls a function that you have as a value. If the file has
`width = "wide"`, the error is `bad result (field 'width': number expected, got string)`.

For a type that the derive can't do, such as an enum, write `luna.ToLua` and `luna.FromLua` yourself.
[convert.blood](../luna/api/convert.blood) has many of them to look at.

## Your own functions

```blood
let vm = luna.Vm.new(World {})
vm.register("add_score") { mut vm => try {
    let points: f64 = vm.arg(1)?
    let reason: Option<str> = vm.arg(2)?
    if points < 0.0 { fail vm.fault("can't add $points points") }
    vm.world.score += points
    vm.give("${vm.world.score} for ${reason ?? "nothing"}")?
} }
vm.run("text = add_score(10, 'courage')", "game.lua")?
let text: str = vm.global("text")?
assert text == "10.0 for courage" && vm.world.score == 10.0
```

- `vm.arg(1)?` reads an argument. If it has the wrong type, your function ends there, and the script gets
  `game.lua:1: bad argument #1 to 'add_score' (number expected, got table)`. As everywhere in Lua, `"10"` is accepted for a number.
- `vm.give(x)?` gives a result. Call it twice for two results, or give a tuple.
- `fail vm.fault("..")` is an error in the script, at the line that called you. The script can catch it with `pcall`.
- If the name is `game.add_score`, scripts find the function in the table `game`.

If the arguments and the result have simple types, let the compiler write that part:

```blood
@derive(luna.Function)
fn award(mut world: World, points: f64, reason: Option<str>) -> str fails { luna.Wrong } {
    if points < 0.0 { fail luna.Wrong { text: "can't add $points points" } }
    world.score += points
    "${world.score} for ${reason ?? "nothing"}"
}
```

```blood
let vm = luna.Vm.new(World {})
vm.register("award", Function_for_award)
vm.run("assert(award(10) == '10.0 for nothing')", "game.lua")?
```

The first parameter has to be `mut world: World`, also if the function doesn't use it.

Such a function is stored in the `Vm`, and Blood has two rules for that:

- It can't use variables from around it. What it needs goes in your `World`. Otherwise the compiler says `unsupported closure`.
- It can't use files, the clock or other services. For those, see [below](#functions-that-need-files).

A function of yours may call Lua too, with `vm.call` or `vm.call_value`. Blood and Lua can do that 200 times inside each other.

## Objects

A script never gets a thing of yours itself. It gets a `luna.Object`, which is two numbers: a kind, and an id that you choose. Mostly the
id is a place in a `Vec`.

```blood
let vm = luna.Vm.new(World {})
let enemy = vm.new_kind("Enemy")
vm.world.enemy_kind = enemy

vm.register("spawn") { mut vm => try {
    let id = vm.world.enemies.len().to_u32()
    vm.world.enemies.push(Enemy { name: vm.arg(1)?, hp: 100.0 })
    vm.give(luna.Object { kind: vm.world.enemy_kind, id })?
} }
vm.method(enemy, "hurt") { mut vm => try {
    let id = vm.this()?
    vm.world.enemies[id].hp -= vm.arg(2)?
} }
vm.method(enemy, "__tostring") { mut vm => try {
    let id = vm.this()?
    vm.give("${vm.world.enemies[id].name} (${vm.world.enemies[id].hp})")?
} }
vm.run("orc = spawn('orc') orc:hurt(30) print(orc)", "game.lua")?
assert vm.take_output() == "orc (70.0)\n"
```

- `vm.this()?` is the id of the object before the colon. It also checks the kind, so `orc.hurt("hello", 5)` is an error and not a crash.
- The object is argument 1, so the first one in the parentheses is `vm.arg(2)`.
- `vm.object_arg(2, kind)?` reads an object as an argument, as in `orc:attack(goblin)`.
- Names with two underscores are the usual ones of Lua's metatables: `__eq`, `__lt`, `__add`, `__index` and so on.
- **A script may keep an object longer than you do.** Then it calls you with an old id. Mark things as gone instead of removing them from
  the `Vec`, or look the id up in a `Map`, and answer with `vm.fault`. An index that is too large ends your program.

## Functions that need files

A stored function can't use services. So you only announce the name, with `allow`, and do the work in a block that you pass to `run_with`:

```blood
fn run_with_save(source: str) needs { std.sys.Fs } fails { luna.Error } {
    let vm = luna.Vm.new(())
    vm.allow("save")
    vm.run_with(source, "game.lua") { mut vm => try {
        match vm.called() {
            "save" => {
                let (path, text): (str, str) = (vm.arg(1)?, vm.arg(2)?)
                try { std.sys.Fs.write_atomic(path, text)? } catch { e => fail vm.fault("$e") }
            }
            name => fail vm.fault("no function '$name'")
        }
    } }?
}
```

The block is called for each function from `allow`. `vm.called()` is the name. The rest is as in a registered function. Everything that runs
Lua has such a form: `call_with`, `resume_with`, `go_on_with`. For methods there is `allow_method`.

A script passes the path here, so it can write any file that your program can. Better let it pass a name, and make the path yourself.

Two rules:

- The block can't be reached while Lua runs inside another stored function. So `save` in a comparison function for `table.sort` is an error
  that says so.
- The block may change a variable from around it, but only in the function that made the `Vm`. Elsewhere Blood refuses with `view_escapes`.
  Use `vm.world` there.

## Keep a Lua value

A `luna.Value` can hold a table or a function, but then it is only a number that says where that is. The garbage collector looks through
what scripts can reach, and it doesn't know about your variables.

**The rule: a `luna.Value` is good until Lua runs again.** That is the next `run`, `call`, `resume` or `go_on`, also inside your own
function. To keep it longer, pin it:

```blood
let vm = luna.Vm.new(World {})
vm.register("on_hit") { mut vm => try {
    let function: luna.Value = vm.arg(1)?
    if vm.world.on_hit is .Some(old) { vm.unpin(old) }
    vm.world.on_hit = .Some(vm.pin(function))
} }
vm.run("on_hit(function(points) print('ouch, ' .. points) end)", "game.lua")?

if vm.world.on_hit is .Some(pin) { let _: () = vm.call_value(vm.pinned(pin), 5.0f64)? }
assert vm.take_output() == "ouch, 5\n"
```

What you pin stays in memory until `unpin`. Numbers and booleans need no pin, and neither does anything that you convert to a Blood type.
[pin.blood](../luna/api/pin.blood) explains why.

## Scripts that wait

In a script, `wait(2)` looks as if it stops the world for two seconds. In fact your function pauses the script, and your program goes on:

```blood
let vm = luna.Vm.new(())
vm.register("wait") { mut vm => try {
    let seconds: f64 = vm.arg(1)?
    vm.yields()
    vm.give(seconds)?
} }
vm.run("function guard() print('Halt!') wait(2) print('Pass.') end", "guard.lua")?

let guard = vm.spawn("guard")?
let first = vm.resume(guard, ())?
assert first == .Yielded(.Number(2.0))
let second = vm.resume(guard, ())?
assert second == .Done(.Nil)
assert vm.take_output() == "Halt!\nPass.\n"
```

`vm.yields()` pauses the script when your function is done. What you give goes to `resume`. What you pass to the next `resume` is the
result of `wait` in the script. When to resume is up to you: after two seconds, after a click, or when the network has answered.

- A script may call `wait` inside coroutines of its own. Then all of them pause together, and `resume` goes on in the innermost one.
- It can't wait inside a function that `table.sort` or `string.gsub` calls, or outside of a coroutine, as in `vm.run("wait(1)", ..)`. That is
  an error for the script. If you want to say it in your own words, ask `vm.can_wait()` first.

`spawn` keeps the coroutine until its function returns. If you don't want it to finish, `unpin` it.

## Scripts in parts

`start` and `go_on` run a script some steps at a time. A step is a call or a turn of a loop.

```blood
let vm = luna.Vm.new(())
vm.start("local sum = 0 for i = 1, 100000 do sum = sum + i end print(sum)", "long.lua")?
let parts: u64 = 0
while !vm.go_on(10_000)? {
    parts += 1
    if parts > 1_000 { vm.abandon(); break }
}
assert parts > 5 && vm.take_output() == "5000050000\n"
```

In the loop you can draw a picture, or look at the clock. There can be one such script in a `Vm` at a time.

## Scripts of strangers

Without a limit, a script may run forever and fill the memory. So for scripts that you didn't write:

```blood
fn run_guarded(source: str) -> str needs { std.sys.Random } {
    let seed: u64 = 0
    for byte in std.sys.Random.bytes(8) ?? [] { seed = (seed << 8) | byte.to_u64() }
    let limits = luna.Limits { steps: 1_000_000, memory: 10_000_000 }
    let vm = luna.Vm.with_options((), luna.Options { seed, limits })
    try {
        vm.run(source, "guest.lua")?
        vm.take_output()
    } catch {
        error => "${if error.limit.is_some() { "stopped" } else { "failed" }}: ${vm.explain(error)}\n"
    }
}
```

`run_guarded("while true do end")` answers `stopped: guest.lua:1: too many steps`. `error.limit` says which limit it was, such as
`.Some(.Steps)`.

| Limit | What it counts | Default | Can `pcall` catch it? |
|---|---|---|---|
| `steps` | Calls and turns of loops, for each `run`, `call` or `resume`. Long library calls count as many. | no limit | No |
| `milliseconds` | The time for each `run`, `call` or `resume`, with the time that your functions take meanwhile | no limit | No |
| `memory` | Bytes of all values of the script, roughly | 1 GB | No |
| `depth` | Lua functions that wait for each other | 200,000 | Yes, as `stack overflow` |
| `nesting` | Blood and Lua that call each other in turn | 200, which is also the most | Yes |

`vm.limit_time(200)` and `vm.limit_steps(10_000_000)` change these limits for the calls that come after it. So the same `Vm` can give a
settings file more time than a key press. What runs already keeps what it has.

Limit the time if somebody waits for the script, and the steps if a script should get equally far on every computer. You can also set both.
A script stops within a few milliseconds after its time is over. Two things can take longer: a function of yours, and sorting a list of
hundreds of thousands of items.

What is safe without any limit: a script can't reach files, the network, the clock or the environment, unless you hand it a function that
does. It can't load machine code, and it can't see the memory of your program.

What a hostile script can still do:

- **Use up what you allow.** One million steps can take a few milliseconds, or a quarter of a second if each one does much work. The memory
  limit doesn't count everything at once: with large texts and output, a script can bring the whole program to about three times that.
- **Call your functions** in any order, with any arguments, as often as its steps allow. The work inside your functions is not counted.
  Check numbers that come from a script before you use them as an index, a size or a path.
- **Change everything that is Lua** in its `Vm`: replace `print`, change methods of your objects with the `debug` library, remove a
  function that you want to call later. So give each stranger a `Vm` of their own.
- **Choose what it prints and what its errors say.** That can be long, and it can contain HTML or control characters for a terminal.
- **Slow down tables**, if it can guess `seed`. The default is always 0, so pass a random number.
- **Find a mistake in luna.** A trap ends the whole program, and nobody can catch it. If that is not acceptable, run strangers in a process
  of their own.

## Errors

Everything that runs Lua may fail with a `luna.Error`. `vm.explain` makes a message of it, and `vm.traceback` says how the script got there:

```blood
let vm = luna.Vm.new(())
try {
    vm.run("local function open(door)\n    return door.key.name\nend\nprint(open({}))", "door.lua")?
} catch {
    error => std.sys.Stdio.write_out("${vm.explain(error)}\n${vm.traceback()}\n")?
}
```

```text
door.lua:2: attempt to index field 'key' (a nil value)
stack traceback:
	door.lua:2: in function 'open'
	door.lua:4: in main chunk
	[C]: ?
```

After an error the `Vm` is as good as before. You can go on with other calls.

If a function has several kinds of failure, name each in the `catch`:

```blood
fn load_rules(mut vm: luna.Vm<()>, path: str) -> bool needs { std.sys.Fs, std.sys.Stdio } {
    try {
        vm.run(std.sys.Fs.read(path)?, path)?
        true
    } catch {
        luna.Error { value, limit } => {
            std.sys.Stdio.eprintln(vm.explain(luna.Error { value, limit }))
            false
        }
        std.sys.IoError { kind, .. } => { std.sys.Stdio.eprintln("$path: ${kind.message()}"); false }
    }
}
```

## Files and the clock

The package in the folder `luna_os` has `io`, `os`, `dofile`, `loadfile` and `require` for files. You opt in at four places: `caps` in your
`package.blood`, `install`, `answer` in the block, and `luna_os.Files.Live`. That last one keeps the files that scripts open.

```blood
pub fn main() fails { luna.Error } {
    provide { std.sys.Host, luna_os.Files.Live } { run_trusted("beep() print(os.date())")? }
}

fn run_trusted(source: str)
    needs { luna_os.Files, std.sys.Fs, std.sys.Stdio, std.sys.Clock, std.sys.Env } fails { luna.Error }
{
    let vm = luna.Vm.new(())
    luna_os.install(mut vm)
    vm.allow("beep")
    vm.run_with(source, "main.lua") { mut vm => match vm.called() {
        "beep" => { std.sys.Stdio.write_out("\x07") ?? (); .Ok(()) }
        _ => luna_os.answer(mut vm)
    } }?
}
```

- At the end of the block with `luna_os.Files.Live`, files that scripts left open are closed. Put it around everything that runs scripts, and
  make one for each thread: while one script waits for a pipe, the others with the same `Files` wait too.
- With `install`, `print` writes to the screen by itself, through the block. Use the `_with` forms everywhere.
- A script then has the same rights as your program. There is no way to allow only some files. For that, write functions of your own.
- `os.exit` can't be caught by the script, and it does not end your program. It is a `luna.Error`, and `luna_os.exit_code(mut vm)` tells you
  the code. `os.execute` and `io.popen` don't run anything.

## Modules and reloading

`require("weapons")` finds modules that you add yourself:

```blood
let vm = luna.Vm.new(())
vm.add_module("weapons", "return { sword = 12 }")?
vm.run("local weapons = require('weapons') print(weapons.sword)", "game.lua")?
assert vm.take_output() == "12\n"
```

With `luna_os` it also looks for files, in the places that `package.path` lists.

To reload a script, run its new text in the same `Vm`. Functions are replaced, and other global variables stay. A script can keep its state
like this:

```lua
state = state or { count = 0 }

function tick()
    state.count = state.count + 1
    print("tick number " .. state.count)
end
```

If the new text has a mistake in its grammar, nothing of it runs, and the old functions go on working. `require` remembers modules. To load
one again, a script sets `package.loaded.weapons = nil` first.

## More

[vm.blood](../luna/api/vm.blood) and [host_function.blood](../luna/api/host_function.blood) have a few functions more: `bind` for functions
that remember something, `then_call` for passing the work on to another function, and `stream_output`.
