#!/bin/sh
# Runs every script in bench/scripts with luna and with the other interpreters that are installed, and prints the
# shortest time of each in milliseconds.
#
#     bench/run.sh                    all scripts, 5 times each
#     bench/run.sh 20 fib sort        only these, 20 times each
#
# The interpreters take turns, so that a busy moment of the computer doesn't hit only one of them. Every output is
# compared with the one of luna: a fast wrong answer doesn't count.

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
times=${1:-5}
[ $# -gt 0 ] && shift
cd "$here/scripts" || exit 1
scripts=${*:-$(ls *.lua | sed 's/\.lua$//')}

(cd "$here/.." && blood build luna_cli.main -o "$work/luna") || exit 1
# Without pkg/lua, for example if there is no network, the others still run.
(cd "$here/pkg_lua" && blood build bench_pkg_lua.main -o "$work/pkg_lua")

# run NAME SCRIPT: the interpreters by the names in the table.
run() {
    case $1 in
        luna) "$work/luna" "$2" ;;
        lua5.1) lua5.1 "$2" ;;
        luajit-joff) luajit -joff "$2" ;;       # its interpreter, without compiling to machine code
        luajit) luajit "$2" ;;
        pkg/lua) timeout 60 "$work/pkg_lua" "$2" ;;
    esac
}

interpreters=luna
command -v lua5.1 > /dev/null && interpreters="$interpreters lua5.1"
command -v luajit > /dev/null && interpreters="$interpreters luajit-joff luajit"
[ -x "$work/pkg_lua" ] && interpreters="$interpreters pkg/lua"

printf '%-12s' ''; printf '%13s' $interpreters; echo
for script in $scripts; do
    run luna "$script.lua" > "$work/expected"
    rm -f "$work"/time.*
    for turn in $(seq "$times"); do
        for interpreter in $interpreters; do
            result="$work/time.$(echo "$interpreter" | tr / _)"
            # pkg/lua takes many times longer. Once is enough to see that, and more than a minute counts as failed.
            [ "$interpreter" = pkg/lua ] && [ "$turn" -gt 1 ] && continue
            start=$(date +%s%N)
            run "$interpreter" "$script.lua" > "$work/output" 2>&1
            end=$(date +%s%N)
            if cmp -s "$work/output" "$work/expected"; then echo $(((end - start) / 1000000)); else echo failed; fi >> "$result"
        done
    done
    printf '%-12s' "$script"
    for interpreter in $interpreters; do printf '%13s' "$(sort -n "$work/time.$(echo "$interpreter" | tr / _)" | head -1)"; done
    echo
done
