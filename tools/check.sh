#!/bin/sh
# Everything that must pass before a change is merged, apart from compat/run.sh, which needs the network.
set -eu
cd "$(dirname "$0")/.."
blood check
blood lint
blood test
# `blood check` alone misses some errors.
mkdir -p target
blood build luna_cli.main -o target/luna
test "$(target/luna -e 'print(1 + 2)')" = 3
