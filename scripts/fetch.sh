#!/bin/sh
# Downloads what the examples need besides their npm packages, from the releases of a webpod version (release.sh),
# into .webpod/ (WEBPOD_DIR):
#   engine/                 the engine (webpod-engine-qemu-wasm-<version>.tar.zst)
#   images/node/, images/node-fast/   the images with their boot snapshots (bound to that engine)
#   host-exec/              @webpodjs/host-exec's dist (host processes; not on npm, a release asset)
#   npm-tree.bin            npm's read-only tree for host processes
# Usage: scripts/fetch.sh [<version>]   (npm run fetch; default: the installed @webpodjs/sdk's version, which the
#   engine and the images must be of)
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
. "$repo/scripts/release.sh"
v=${1:-}
v=${v#v}
if [ -z "$v" ]; then
  [ -f "$repo/node_modules/@webpodjs/sdk/package.json" ] || { echo "npm install first, or give a version" >&2; exit 1; }
  v=$(node -p 'require(process.argv[1]).version' "$repo/node_modules/@webpodjs/sdk/package.json")
fi
is_version "$v" || { echo "not a version: $v" >&2; exit 1; }
out=${WEBPOD_DIR:-$repo/.webpod}
if [ "$(cat "$out/version" 2> /dev/null)" = "$v" ]; then echo "== $out: webpod $v"; exit 0; fi
d=$(fetch "$v" "webpod-engine-qemu-wasm-$v.tar.zst" "webpodjs-host-exec-$v.tgz" "webpod-npm-tree-$v.bin" \
  "webpod-image-node-$v.tar.zst" "webpod-image-node-fast-$v.tar.zst")
for a in "webpod-engine-qemu-wasm-$v.tar.zst" "webpod-image-node-$v.tar.zst" "webpod-image-node-fast-$v.tar.zst"; do
  [ -f "$d/$a" ] || { echo "no $a in webpod $v's releases" >&2; exit 1; }
done
rm -rf "$out"
mkdir -p "$out/engine" "$out/images/node" "$out/images/node-fast" "$out/host-exec"
unzstd "$d/webpod-engine-qemu-wasm-$v.tar.zst" | tar -x -C "$out/engine"
for name in node node-fast; do
  unzstd "$d/webpod-image-$name-$v.tar.zst" | tar -x -C "$out/images/$name"
done
if [ -f "$d/webpodjs-host-exec-$v.tgz" ]; then
  t=$(mktemp -d)
  tar -xzf "$d/webpodjs-host-exec-$v.tgz" -C "$t"
  cp -R "$t/package/dist/." "$out/host-exec/"
  rm -rf "$t"
fi
[ -f "$d/webpod-npm-tree-$v.bin" ] && cp "$d/webpod-npm-tree-$v.bin" "$out/npm-tree.bin"
echo "$v" > "$out/version"
echo "== $out: webpod $v ($(du -sh "$out" | cut -f1))"
