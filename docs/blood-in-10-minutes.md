# Blood in 10 minutes

Enough Blood to read this repository. Nearly every piece of Blood below is from its code, with a link to the file. After it comes the
same idea in Python or TypeScript, whichever is closer.

Blood is compiled, like Rust or Go. Types are checked before the program runs, there is no garbage collector, and no `null`.

## Functions, `let` and types

[luna/run/text.blood](../luna/run/text.blood)

```blood
priv fn is_less(a: [u8], b: [u8]) -> bool {
    let shorter = std.num.min(a.len(), b.len())
    for i in 0..shorter {
        if a[i] != b[i] { return a[i] < b[i] }
    }
    a.len() < b.len()
}
```

```python
def is_less(a: bytes, b: bytes) -> bool:
    shorter = min(len(a), len(b))
    for i in range(shorter):
        if a[i] != b[i]:
            return a[i] < b[i]
    return len(a) < len(b)
```

- The last expression is the result. `return` is only for leaving earlier.
- `let` makes a variable, and you may give it another value later. Blood works out its type, or you write it: `let total: u64 = 0`.
- `u8`, `u32`, `u64` are whole numbers from 0 up, with that many bits. `i64` may be negative. `f64` is what Python calls `float`
  and TypeScript `number`. Blood never changes one into another by itself: you write `x.to_f64()`.
- `str` is text. `Vec<T>` is a list, `Map<K, V>` a dictionary, `[u8]` a piece of a list of bytes that belongs to somebody else.
- There are no imports. A name is written in full, as `std.num.min`, unless it is in the same `namespace`. The whole package
  `luna` is one namespace, so its files use each other's functions directly.
- `pub` means that others may use it, `priv` that they may not.
- `"$name has ${enemy.hp} hp"` puts values in a text. More than a name needs the braces.
- `//` is a comment. `///` describes what comes after it.

## Structs

[examples/game/game.blood](../examples/game/game.blood)

```blood
struct Character { name: str, hp: f64, position: f64 }
```

```blood
    let hero = Character { name: "hero", hp: 40.0, position: 0.0 }
```

```typescript
type Character = { name: string; hp: number; position: number }

const hero: Character = { name: "hero", hp: 40, position: 0 }
```

A struct has no class behind it, and no inheritance. A field may have a default: `score: f64 = 0.0`.

## Enums and `match`

An enum value is exactly one of the listed cases, and a case may carry data.
[luna/syntax/tree.blood](../luna/syntax/tree.blood) has the two kinds of items in a Lua table such as `{ 10, x = 20 }`:

```blood
pub enum TableItem {
    /// `10`: gets the next number as its key.
    Positional(Expression)
    /// `x = 20` and `[f()] = 30`.
    Keyed { key: Expression, value: Expression }
}
```

```typescript
type TableItem =
  | { kind: "positional"; value: Expression }
  | { kind: "keyed"; key: Expression; value: Expression }
```

`match` finds out which case it is. [luna/run/value.blood](../luna/run/value.blood) says what counts as true in Lua:

```blood
pub fn Value.is_true(v: Value) -> bool {
    match v {
        .Nil => false
        .Bool(b) => b
        _ => true
    }
}
```

```typescript
function isTrue(v: Value): boolean {
  switch (v.kind) {
    case "nil": return false
    case "bool": return v.value
    default: return true
  }
}
```

- `.Nil` is short for `Value.Nil`. Blood knows from `v` which enum is meant.
- `_` stands for all other cases. Without it, `match` has to name every case, or the program doesn't compile. So when somebody adds
  an instruction to luna, the compiler lists the places that have to deal with it.
- To test for one case, write `if v is .Number(n) { .. }`. Inside the braces `n` is the number.
- `let .Number(n) = v else { .. }` is the other way round: leave if it is anything else, and go on with `n`.

## `Option`: a value or nothing

Blood has no `null`. A value that may be missing has the type `Option<T>`, and is `.Some(value)` or `.None`.

[luna/run/text.blood](../luna/run/text.blood)

```blood
pub fn Heap.find_text(heap: Heap, bytes: [u8]) -> Option<TextId> {
    let (id, _) = heap.search_text(bytes, heap.hash_text(bytes))
    if id == FREE_PLACE { .None } else { .Some(TextId { index: id }) }
}
```

```python
def find_text(heap: Heap, data: bytes) -> TextId | None:
    id, _ = heap.search_text(data, heap.hash_text(data))
    return None if id == FREE_PLACE else TextId(id)
```

You can't use the value inside without a look at which one it is. `??` gives a value for the other case, as in TypeScript:

[luna_os/os_library.blood](../luna_os/os_library.blood)

```blood
        let name = locale ?? "C"
```

## Failures: `fails`, `fail`, `?`, `try`, `catch`

A function that can go wrong says so in its first line. `fail` is `raise` or `throw`.

[luna/library/arguments.blood](../luna/library/arguments.blood)

```blood
pub fn State.table(mut state: State, i: u64) -> TableId fails { Error } {
    let .Table(id) = state.argument(i) else { fail state.wrong_type(i, "table") }
    id
}
```

```python
def table(state: State, i: int) -> TableId:
    value = state.argument(i)
    if not isinstance(value, TableId):
        raise state.wrong_type(i, "table")
    return value
```

In Python an exception passes through a function without a trace in the text. In Blood you see it: `?` after a call means "if this
fails, I fail with the same error". From [luna/library/base.blood](../luna/library/base.blood):

```blood
            let table = state.table(1)?
```

`try { .. } catch { .. }` handles it. The pattern after `catch` works as in `match`.
From [examples/game/game.blood](../examples/game/game.blood), where a mistake in a script should not end the game:

```blood
        try { play_turn(mut vm)? } catch { error => std.sys.Stdio.eprintln("${vm.explain(error)}\n${vm.traceback()}") }
```

```typescript
try { playTurn(vm) } catch (error) { console.error(explain(error)) }
```

`try` without `catch` turns the outcome into a value of the type `Result`: `.Ok(value)` or `.Err(error)`. That is how the run loop of
luna gets hold of errors, in [luna/run/loop.blood](../luna/run/loop.blood):

```blood
        let result = try state.execute_or_collect()
        let step = match result {
            .Ok(step) => step
            .Err(error) => state.unwind(error, .Discard)?
        }
```

There is one more kind of error, which is called a trap: a list index that is too large, a whole number that gets too large, or a
division of whole numbers by zero. Nothing can catch a trap, and the program ends. So luna checks every number that comes from a script
before it is used that way.

## One owner: `mut` and `move`

In Python and TypeScript, passing an object to a function shares it, and the function may change it behind your back. In Blood every
value has one owner, and the function says in its parameters what it wants:

| Parameter | Meaning | The call |
|---|---|---|
| `x: T` | It only looks. | `f(x)` |
| `mut x: T` | It may change your value. | `f(mut x)` |
| `move x: T` | It takes the value. You can't use it any more. | `f(move x)` |

All three are in [luna/run/pool.blood](../luna/run/pool.blood), a list whose places are used again:

```blood
pub fn Pool.count<T>(pool: Pool<T>) -> u64 { pool.items.len() - pool.free.len() }
```

```blood
pub fn Pool.release<T>(mut pool: Pool<T>, id: u64, move empty: T) {
    pool.items[id] = move empty
    pool.marks[id] = .Free
    pool.free.push(id.to_u32())
}
```

The word at the call is not decoration. In `play_turn(mut vm)?` above you can see that `vm` may be different afterwards.

An owner frees its value after the last use. That is why no garbage collector is needed.

`let b = a` never gives you two names for one thing that both can change. Numbers are copied, and so are small types marked
`@derive(Copy)`. A list moves to `b` if you change `b`, and if you still use `a` after that, Blood says
`use of moved value`. Then ask for a copy with `.clone()`:

```blood
test "two lists" {
    let first: Vec<u64> = [1, 2, 3]
    let second = first.clone()
    second.push(4)
    assert first.len() == 3 && second.len() == 4
}
```

To change something in a list, name the place itself: `rows[0].count = 5`. After `let row = rows[0]`, a change of `row` does not
reach the list.

## Looking without owning: views

A function may lend out a part of what it was given. That is a view: no copy is made, and it can only be read.

[luna/run/text.blood](../luna/run/text.blood)

```blood
pub fn Heap.text_bytes(heap: Heap, id: TextId) -> [u8] { heap.texts.items[id.index].bytes }
```

While you hold these bytes, Blood does not let you change the heap, because that could move them. You see the message
`cannot mutate or move .. while a view of it is still live`. Then either copy what you need with `.clone()` or `.to_vec()`, or do the
change first.

`view T` in a type says the same for one value: `-> view Prototype` lends a prototype.

## Ids instead of references

Lua tables point at each other freely, in circles too. With one owner for each value, that can't be written down directly. So luna
gives all tables to one owner, a `Pool` in the `Heap`. Everything else holds a number that says which table it is:

[luna/run/value.blood](../luna/run/value.blood)

```blood
@derive(Copy, Eq) pub struct TextId { pub index: u32 }
@derive(Copy, Eq) pub struct TableId { pub index: u32 }
```

```python
tables = [{"name": "orc"}, {"name": "elf"}]
friend = 1                      # not the table, but its place in the list
print(tables[friend]["name"])
```

Both ids are only a number inside. They have different types, so that nobody can use one for the other by mistake. You will see
`heap.tables.items[id.index]` very often: it is how to get from the id to the table.

## Methods

A method is a function whose name starts with the type. The first parameter is the value itself.

[luna/run/value.blood](../luna/run/value.blood)

```blood
pub fn Value.is_nil(v: Value) -> bool { v is .Nil }
```

You call it as `v.is_nil()`. In such a call, Blood adds `mut` to the value before the dot by itself: `vm.run(..)` may change `vm`.
A function without a value in front, such as `Vm.new(..)`, is what others call a static method.

Any file of a package can add methods to a type. `State` has some in almost every file of `luna/run` and `luna/library`.

## Generics: `Vm<World>`

`Pool<T>` works for any type of item, as `list[T]` does in Python and `Array<T>` in TypeScript. In the same way `Vm<World>` works for
any type that your program wants to share with its scripts.

[luna/api/vm.blood](../luna/api/vm.blood)

```blood
pub fn Vm.new<World>(move world: World) -> Vm<World> { Vm.with_options(move world, Options {}) }
```

`World` is only a name for "some type", like `T`. With `Vm.new(Game { .. })` you get a `Vm<Game>`, and `vm.world` is your `Game`.
`()` is the empty value, for programs that have nothing to share.

A type that must be able to do something is written `T: ToLua`. `ToLua` is a trait, which others call an interface.

## Closures

`{ x => x + 1 }` is a function without a name. TypeScript writes `x => x + 1`, Python `lambda x: x + 1`. If it is the last argument, it
goes after the parentheses.

[examples/game/game.blood](../examples/game/game.blood)

```blood
    vm.method(character, "hp") { mut vm => try {
        let id = vm.this()?
        vm.give(vm.world.characters[id].hp)?
    } }
```

```typescript
vm.method(character, "hp", (vm) => {
  const id = vm.this()
  vm.give(vm.world.characters[id].hp)
})
```

`mut vm` is its parameter. `try { .. }` collects failures in a `Result`, because this closure has to answer one.

Blood has a rule here that surprises everybody: a closure that uses variables from around it can be passed to a function, but not
stored. `vm.method` stores the function, so it can only use its parameter. That is why the `Vm` holds your `World`.

## `needs`, `provide` and `caps`

A function that touches the outside world says so. [examples/config/config.blood](../examples/config/config.blood) reads a file:

```blood
fn read_settings(path: str) -> Settings needs { std.sys.Fs } fails { std.sys.IoError, luna.Error } {
```

`Fs` is the file system, `Stdio` the screen and the keyboard, `Clock` the time. Whoever calls this function needs `Fs` too, and so on up
to `main`, which gets the real ones. Python and TypeScript have nothing like it: there any function may open a file.

In a test there is no `main`. There, `provide` says which file system the code inside gets: the real one, or one in memory. From
[examples/api_tests.blood](../examples/api_tests.blood), where `Host` is the real computer:

```blood
    provide { std.sys.Host } {
```

`caps` in a [package.blood](../luna/package.blood) is the limit for a whole package. For luna it is empty:

```blood
    caps: []
```

So no function in luna can open a file, on purpose or by mistake. The compiler checks that.

## `@derive`: code that the compiler writes

[examples/config/config.blood](../examples/config/config.blood)

```blood
@derive(Copy, luna.FromLua)
struct Window { width: u32, height: u32 }
```

`Eq` makes `==` work, `Show` makes `"$value"` work, and `Copy` was explained above. `luna.FromLua` is from luna itself: it writes the
function that reads this struct from a Lua table. A decorator such as `@dataclass` in Python is the closest thing.

## Tests

Tests are in files that end with `_tests.blood`, next to the code. The title is a sentence.

[luna/run/value_tests.blood](../luna/run/value_tests.blood)

```blood
test "values and instructions are small" {
    assert std.mem.size_of<Value>() == 16
    assert std.mem.size_of<Instruction>() == 8
}
```

`blood test` runs all of them, and `blood test -k "small"` those with that word in the title.

## Words that you may meet

| Blood | Meaning |
|---|---|
| `@inline`, `@cold`, `@inline(never)` | Hints for speed. They change nothing else. |
| `defer f()` | Do `f()` when this function ends, however it ends. Like `finally`. |
| `std.mem.replace(mut x, move y)` | Puts `y` in `x`, and gives you what was there. |
| `loop { .. }` | `while True:` |
| `0..n`, `0..=n` | 0 up to n without n, or with n |
| `(a, b)` | A tuple. `let (a, b) = pair` takes it apart. |
| `b"abc"` | Bytes, as in Python |
| `const NAME: u64 = 200` | A value that never changes, for the whole package |

Blood explains itself too: `blood guide language`, and `blood guide list` for the other topics.

Next: [tour.md](tour.md), the walk through the interpreter.
