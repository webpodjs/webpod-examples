#!/bin/sh
# Uploads site/dist/r2 (build.sh) to the R2 bucket, then deploys the Worker with site/dist/public as its static assets.
# The objects are under webpod/v<version>/ and never change: a version's are uploaded once, the node image's
# boot/boot.json last, whose presence in the bucket means they all are there.
# Usage: site/deploy.sh [--local] [<wrangler deploy options>...]   (npm run deploy; webpod.top: CLOUDFLARE_ENV=production)
#   --local: into the local R2 that `wrangler dev` uses (.wrangler/state), without deploying.
# Needs `npx wrangler login` (or CLOUDFLARE_API_TOKEN, which Workers Builds provides: its token needs R2 edit too),
# and the bucket: npx wrangler r2 bucket create webpod-demo (the Deploy to Cloudflare button makes it).
set -eu
cd "$(dirname "$0")/.."
bucket=$(sed -n 's/^bucket_name = "\(.*\)"/\1/p' wrangler.toml | head -n 1)
where=--remote
if [ "${1:-}" = --local ]; then where=--local; shift; fi
d=site/dist
[ -d $d/r2 ] && [ -d $d/public ] && [ -f $d/version ] || { echo "run site/build.sh first (npm run build)" >&2; exit 1; }
sentinel="webpod/v$(cat $d/version)/images/node/boot/boot.json"
ctype() {
  case "$1" in
    *.json) echo application/json ;;
    *.wasm) echo application/wasm ;;
    *.js) echo "text/javascript; charset=utf-8" ;;
    *) echo application/octet-stream ;;
  esac
}
if [ "$where" = --remote ] && npx wrangler r2 object get "$bucket/$sentinel" --pipe --remote > /dev/null 2>&1; then
  echo "== r2 $bucket: v$(cat $d/version)'s objects are there"
else
  (cd $d/r2 && find . -type f | sed 's|^\./||' | sort) | { grep -vx "$sentinel" || true; [ -f "$d/r2/$sentinel" ] && echo "$sentinel"; } | while read -r key; do
    echo "== r2 $bucket/$key ($(du -h "$d/r2/$key" | cut -f1))"
    npx wrangler r2 object put "$bucket/$key" --file "$d/r2/$key" --content-type "$(ctype "$key")" $where
  done
fi
[ "$where" = --local ] && exit 0
npx wrangler deploy "$@"
