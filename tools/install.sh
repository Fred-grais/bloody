#!/bin/sh
# Build bloody and install it as a command, in BLOODY_BIN or ~/.local/bin.
# Run it again to upgrade. To uninstall, delete that one file.
set -eu
die() { echo "install: $*" >&2; exit 1; }

# Relative to where we were called from, not to the repository.
bin=${BLOODY_BIN:-"${HOME:?}/.local/bin"}
mkdir -p "$bin"
bin=$(cd "$bin" && pwd)
target=$bin/bloody
cd "$(dirname "$0")/.."

# The pinned compiler, whichever one is the default.
version=$(sed -n 's/^ *toolchain: *"\([0-9.]*\)".*/\1/p' package.blood)
blood=${HOME:?}/.blood/toolchains/v$version/blood
[ -x "$blood" ] || die "Blood $version is missing. Run: sh tools/setup.sh"

[ ! -d "$target" ] || die "$target is a folder"
if [ -e "$target" ] || [ -L "$target" ]; then
  # Someone else's program could have the same name.
  case $("$target" --version 2>/dev/null < /dev/null || true) in
    "bloody "[0-9]*) ;;
    *) die "$target exists and doesn't look like this program. Move it away, or set BLOODY_BIN to another folder" ;;
  esac
fi

# Built next to its place, then renamed over it: consoles that are open keep the old program, and a
# failed build changes nothing.
new=$(mktemp -d "$bin/.bloody-XXXXXX")
trap 'rm -rf "$new"' EXIT
trap 'exit 1' HUP INT TERM
echo "building bloody, which takes about a minute the first time"
# A fresh clone doesn't have the packages in package.lock yet.
"$blood" pkg fetch > "$new/log" 2>&1 || { cat "$new/log" >&2; die "couldn't fetch the packages, so nothing was installed"; }
"$blood" build bloody.main -o "$new/bloody" > "$new/log" 2>&1 || { cat "$new/log" >&2; die "the build failed, so nothing was installed"; }
said=$("$new/bloody" --version)
mv -f "$new/bloody" "$target"
echo "installed $said in $target"

# What the command needs once it runs.
found=$(command -v bloody || true)
if [ -z "$found" ]; then
  echo "To find it, add this to your shell's startup file: export PATH=\"$bin:\$PATH\""
elif [ "$found" != "$target" ]; then
  echo "note: \`bloody\` currently runs $found, which comes first on your PATH"
fi
command -v blood > /dev/null || echo "It also needs \`blood\`: export PATH=\"\$HOME/.blood/bin:\$PATH\""
