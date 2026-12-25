# luna

luna runs Lua 5.1 scripts inside a Blood program. It is written in Blood only: no C code, and nothing that Blood marks as unsafe.
The code is also meant for reading, so that you can learn from it how an interpreter works, and what Blood looks like.

## A first program

```blood
namespace app

const RULES: str = "
    function damage(base, weapon)
        if weapon == 'sword' then return base * 2 end
        return base
    end
    print('The rules are loaded.')
"

pub fn main() needs { std.sys.Stdio } fails { luna.Error, std.sys.IoError } {
    let vm = luna.Vm.new(())
    vm.run(RULES, "rules.lua")?
    let hit: f64 = vm.call("damage", (12.0f64, "sword"))?
    std.sys.Stdio.write_out("${vm.take_output()}A sword does $hit damage.\n")?
}
```

```text
The rules are loaded.
A sword does 24.0 damage.
```

`print` in a script does not write to the screen. The text waits in the `Vm`, and `take_output` gives it to the program.
[docs/embedding.md](docs/embedding.md) shows everything else that a program can do with scripts.

## Add it to your project

Install Blood 0.0.22, on macOS or Linux. On Linux you also need Clang 16 or newer.

```sh
curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh --version 0.0.22
export PATH="$HOME/.blood/bin:$PATH"
```

Then make a project, and add the folder `luna` of this repository to it:

```sh
blood new app && cd app
blood pkg add github:daniprol/lua.blood@COMMIT --path luna
```

Put the program from above in `main.blood`, and start it with `blood run`.

`COMMIT` is the full id of the commit that you want, 40 characters, or the name of a tag. `blood pkg add` writes a line in
`package.blood`, and notes the exact contents in `package.lock`.

If your scripts may use files and the clock, you also need the package in the folder `luna_os`. Copy the folders `luna` and
`luna_os` into your project, and name them in a `workspace.blood`:

```blood
Workspace {
    members: ["app", "luna", "luna_os"]
    toolchain: "0.0.22"
}
```

In the `package.blood` of your program you say what each of them may touch. Then run `blood pkg lock` once.

```blood
Package {
    name: "app"
    entry: "app.main"
    deps: [
        Dep { name: "luna", caps: [] }
        Dep { name: "luna_os", caps: [.Fs, .Clock, .Stdio, .Env] }
    ]
}
```

## The command line

```sh
blood build luna_cli.main -o target/luna    # in the folder of this repository

target/luna script.lua a b                  # run a file; the script finds a and b in `...`
target/luna -e "print(1 + 2)"               # run a piece of text
target/luna                                 # type Lua line by line
target/luna --listing script.lua            # show the instructions that a script becomes
target/luna --help                          # everything else
```

## Which Lua

- Lua 5.1, the version that LuaJIT, Neovim and Redis use. `setfenv`, `unpack` and `module` are there.
- What LuaJIT adds without breaking old scripts: `goto`, the `bit` library, `\x41` in texts, `yield` inside `pcall`.
- A few safe parts of later versions: `//`, the `utf8` library, `table.pack`, `__len` and `__pairs` on tables.
- Not there: C modules, `ffi`, debug hooks, `__gc`, and starting other programs.
- It passes Lua's own 5.1 tests and those of 11 libraries, apart from the [lines that are listed](compat/skipped.txt) with a reason.

[docs/compatibility.md](docs/compatibility.md) has the complete list of differences.

## Speed

- About as fast as the original Lua 5.1, which is written in C: between 1.7 times faster and 2.4 times slower.
- It wins with tables, fields and making texts. It loses with calls of library functions and with coroutines.
- Its worst case is `table.sort` on a long list of tables: 974 ms, where Lua 5.1 takes 408.
- LuaJIT is in another class: with its compiler on, up to 22 times faster than luna on number loops.
- A call from Blood to Lua takes about 80 billionths of a second, and one from Lua to Blood about 50.

[bench/README.md](bench/README.md) has all numbers, and says how they were measured.

## What a script can't do

- It can't reach files, the network, the clock or the screen. The package `luna` has `caps: []` in its
  [package.blood](luna/package.blood), and Blood refuses to compile code that goes beyond that.
- It can't stop your program. A mistake in a script is an error that you can catch.
- With `luna.Limits` it can't run forever or fill the memory either. These are off, or very wide, until you set them.

[docs/embedding.md](docs/embedding.md#scripts-of-strangers) says what is still possible for a hostile script.

## Folders

| Folder | What is in it |
|---|---|
| [luna/](luna) | The interpreter, a package of its own |
| [luna/syntax/](luna/syntax) | From text to a syntax tree |
| [luna/compile/](luna/compile) | From the tree to instructions |
| [luna/run/](luna/run) | Running the instructions: values, tables, calls, errors, the garbage collector |
| [luna/library/](luna/library) | Lua's own functions, such as `string.format` |
| [luna/api/](luna/api) | What your program uses |
| [luna_os/](luna_os) | `io`, `os` and loading files, for programs that want scripts to have them |
| [cli/](cli) | The command `luna` |
| [examples/](examples) | Programs with luna in them, one idea in each |
| [compat/](compat) | Runs Lua's own tests, and those of well-known libraries |
| [bench/](bench) | Benchmarks |
| [docs/](docs) | The guides |

## Try and test it

```sh
blood test                            # all tests
blood run examples.hello.main         # also: config, game, sandbox, waiting, reload
compat/run.sh                         # Lua's own tests and 11 libraries; fetches them from GitHub
bench/run.sh                          # compares with lua5.1 and luajit, if they are installed
```

## Where to start reading

1. You never saw Blood: [docs/blood-in-10-minutes.md](docs/blood-in-10-minutes.md), with the Python and TypeScript for each idea.
2. You want to know how it works: [docs/tour.md](docs/tour.md) follows a small script through the whole interpreter.
3. You want to use it: [examples/hello/hello.blood](examples/hello/hello.blood), then [docs/embedding.md](docs/embedding.md).
