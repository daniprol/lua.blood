#!/bin/sh
# Runs Lua's own test suite, and the tests of some well-known libraries, with luna.
#
#     compat/run.sh                    fetches everything from GitHub
#     compat/run.sh ~/lua-tests        takes Lua's test suite from a folder; the libraries still come from GitHub
#
# All of it happens in a temporary folder. Two lists say what happens there:
#
#     skipped.txt      lines of Lua's test suite that are left out, each with its reason
#     libraries.txt    the libraries, and how to run their tests

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
luna=$work/luna
failures=0
# Where os.tmpname makes files.
mkdir "$work/tmp" && export TMPDIR="$work/tmp"

# check NAME COMMAND: runs a shell command here, and says how it went. Some tests only print that they failed.
check() {
    if (eval "$2") > "$work/output" 2>&1 < /dev/null && ! grep -qE 'FAIL|\[fail\]' "$work/output"; then
        echo "ok      $1"
    else
        echo "FAILED  $1"
        tail -n 20 "$work/output" | sed 's/^/        /'
        failures=$((failures + 1))
    fi
}

# fetch REPOSITORY WHAT FOLDER: one state of a repository, without its history.
fetch() {
    git init -q "$3" && git -C "$3" fetch -q --depth 1 "https://github.com/$1" "$2" && git -C "$3" checkout -q FETCH_HEAD
}

(cd "$here/.." && blood build luna_cli.main -o "$luna") || exit 1

# ---- Lua's own test suite ----

if [ -n "$1" ]; then cp -R "$1" "$work/tests"; else fetch lua/tests refs/tags/v5-1-3 "$work/tests"; fi
cd "$work/tests" || exit 1
mkdir -p libs/P1

# Empties the lines that are left out, so that the others keep their numbers. The files aren't valid UTF-8.
grep '|' "$here/skipped.txt" | grep -v '^#' | while IFS=' |' read -r file lines reason; do
    edits=$(for range in $(echo "$lines" | tr , ' '); do echo "${range%-*},${range#*-}s/.*//"; done)
    LC_ALL=C sed "$edits" "$file.lua" > patched && mv patched "$file.lua"
done

for file in *.lua; do
    case $file in
        all.lua) ;;     # only runs the others
        main.lua) ;;    # starts the program `lua` again and again, and luna has no os.execute
        big.lua) check "$file" '"$luna" -e "f = coroutine.wrap(assert(loadfile([[big.lua]]))) assert(f() == [[b]] and f() == [[a]])"' ;;
        *) check "$file" '"$luna" "$file"' ;;
    esac
done

# ---- Libraries ----

export LUA_PATH="./?.lua;./?/init.lua;./src/?.lua;./src/?/init.lua;./lua/?.lua;./lua/?/init.lua;../?.lua;$work/lua/?.lua;$work/lua/?/init.lua;;"
mkdir "$work/lua" && ln -s ../luassert/src "$work/lua/luassert" && ln -s ../say/src/say "$work/lua/say" && ln -s ../penlight/lua/pl "$work/lua/pl"
spec="$luna $here/spec.lua"

# Tests of luassert use Penlight. So first get them all.
libraries=$(grep -v '^#' "$here/libraries.txt" | grep .)
echo "$libraries" | while IFS=' |' read -r name repository commit commands; do fetch "$repository" "$commit" "$work/$name"; done
while IFS=' |' read -r name repository commit commands; do
    cd "$work/$name" && check "$name" "$commands"
done <<END
$libraries
END

echo
if [ $failures = 0 ]; then echo "Everything passed."; else echo "$failures failed."; exit 1; fi
