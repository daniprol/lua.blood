#!/bin/sh
# Installs the version of Blood that workspace.blood asks for, in ~/.blood.
set -eu
cd "$(dirname "$0")/.."
version=$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' workspace.blood)
installer=$(mktemp)
trap 'rm -f "$installer"' EXIT
curl -fsSL "https://raw.githubusercontent.com/anomalyco/blood/v$version/tools/install/install.sh" -o "$installer"
sh "$installer" --version "$version"
