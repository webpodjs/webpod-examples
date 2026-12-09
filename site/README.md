# The mini IDE demo

Formerly webpod.top, which is now WebCode (webpodjs/webcode): this Worker no longer has that domain. The demo:
`mini-ide` (editor, terminal and live preview on a node pod) on a Cloudflare Worker. Workers static assets serve the
page, without running the Worker; an R2 bucket serves the pod image, through the Worker. Every response has the
cross-origin isolation headers.

From 0.2.0 the demo opens in the fast mode (`node-fast`, `hostExec`: node and npm as host processes,
webpod's `docs/host-exec.md`), whose pods run in the shared execution origin `https://webpodexec.top/webpod/v<version>/`
([webpodjs/webpod-exec](https://github.com/webpodjs/webpod-exec)): the engine, the Workers, host-exec, npm's tree and the `node-fast` image come from
there. `?mode=guest` is the regular mode, in the demo's own page with the files below.

| What | Where | Why |
|---|---|---|
| `index.html`, `webpod-sw.js` (preview service worker) | static assets | revalidated with the ETag (the static assets' default `Cache-Control`) |
| `assets/*` (Vite, hashed names) | static assets | cached for a year |
| `webpod/v<version>/engine/`, `fs-worker/`, `net-worker/` | static assets | the regular mode's; every file is under 25 MiB (largest: `webpod-guest.data`, 21 MB); cached for a year |
| `webpod/v<version>/images/node/` (`root.erofs`, `.wpim`, `.wpz`, `boot/`) | R2 `webpod-demo`, key = URL path | the regular mode's image; the FS Worker reads it with Range requests; `root.erofs` is 175 MB; cached for a year |
| any other file over 25 MiB | R2 | the static assets limit (`build.sh` moves it there) |

The webpod assets live under `webpod/v<version>/` (the Vite plugin's `path`, `WEBPOD_PATH` in
`mini-ide/vite.config.js`), so a new engine or image gets new URLs and the year-long cache
is safe. Deploy them as a whole with a new version: a boot snapshot only resumes on the engine
it was made with.

Static assets are answered before the Worker runs, so they cost no Worker request; their headers
come from `_headers` (`build.sh` copies it into `dist/public`): `Cross-Origin-Opener-Policy:
same-origin`, `Cross-Origin-Embedder-Policy: require-corp` and `Cross-Origin-Resource-Policy:
same-origin` on every file, a year of cache under `assets/` and `webpod/`. The Worker
(`src/worker.js`) only sees the paths that are not a file there: it handles GET and HEAD, serves
them from R2 with the same headers, and answers 404 otherwise. R2 objects are served with single
`bytes=` ranges (206 with `Content-Range`, or 416), `Accept-Ranges`, `ETag` and `Last-Modified`,
conditional requests (304), and a `Content-Type` taken from the file extension. No relay or CORS proxy is configured: guest HTTP(S) goes through the browser's
`fetch()` and reaches only servers that allow the page's origin (npm and PyPI do).

## Build

From the repository root, with the `@webpodjs/*` version of the examples' `package.json` installed (the SDK names its
execution origin by its version):

```sh
npm install
npm run build   # site/build.sh: scripts/fetch.sh (that version's engine and node, node-fast images), then the build
# site/dist/public: 36 files, 58 MB; site/dist/r2: 11 objects, 252 MB
```

`site/build.sh <engine> <node image> <node-fast image> <version>` builds from other files (a release not out yet).
The fast mode boots in `https://webpodexec.top/webpod/v<version>/` with that site's engine and its `node-fast`
boot snapshot, so `build.sh` checks that the images' boot snapshots are bound to the given engine and that
node-fast's is the one webpodexec.top serves for the version (its `boot/boot.json`), and with
`WEBPOD_RELEASE_JSON=<images.json>` that both are the release's. `node-fast` itself is not deployed here.

**Deploy order**: webpodexec.top's `v<version>` first (webpodjs/webpod-exec), then the demo; `build.sh` refuses
to build while webpodexec.top does not serve the version.

## Deploy

[![Deploy to Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/webpodjs/webpod-examples)

```sh
npx wrangler login                          # or CLOUDFLARE_API_TOKEN
npx wrangler r2 bucket create webpod-demo   # once
CLOUDFLARE_ENV=production npm run deploy    # site/deploy.sh: site/dist/r2, then wrangler deploy (workers.dev)
```

`site/deploy.sh` uploads every object in `site/dist/r2` unless the version's are there already (its node image's
`boot/boot.json`, uploaded last), then deploys the Worker with `site/dist/public` as its static assets
(`wrangler.toml`; `[env.production]`: workers.dev, bucket `webpod-demo`; no route: webpod.top is WebCode's).
`wrangler r2 object put` takes files up to 300 MiB, enough for `root.erofs`.
`wrangler.toml`'s top level deploys anywhere (workers.dev): the Deploy to Cloudflare button.

### Cloudflare Workers Builds

The repository deploys itself on Cloudflare (Workers & Pages, the Worker, Settings, Build), connected to
`webpodjs/webpod-examples`:

| Setting | Value |
|---|---|
| Build command | `npm run build` |
| Deploy command | `npm run deploy` |
| Root directory | `/` |
| Build variables | `CLOUDFLARE_ENV=production` (the account's deploy; not for a deploy of your own) |
| Production branch | `main` |

The build's API token must be able to write to R2 (Workers R2 Storage: Edit). A new version of the demo is a commit
that moves the examples' `@webpodjs/*` dependencies (and `package-lock.json`) to it, once webpodexec.top serves it.

## Local check

```sh
npm run deploy -- --local                   # the R2 objects into wrangler dev's local bucket
npx wrangler dev                            # http://localhost:8787
npm test                                    # the Worker's ranges, headers and errors
```

The whole demo with a local execution origin instead of webpodexec.top: build the mini IDE once with its
`dist-exec/` (`mini-ide/README.md`, "Test") and serve it on 127.0.0.1:4175, then build and serve
this site against it:

```sh
(cd mini-ide && WEBPOD_EXEC_URL=http://127.0.0.1:4175/ WEBPOD_EXEC_HOSTS=http://localhost:4173 WEBPOD_COPY_IMAGES=1 npx vite build)
WEBPOD_EXEC_URL=http://127.0.0.1:4175/ sh site/build.sh .webpod/engine .webpod/images/node .webpod/images/node-fast <version>
cd mini-ide && node test/serve-build.mjs ../site/dist/public,../site/dist/r2 dist-exec &
node test/e2e.mjs http://localhost:4173/ chromium && node test/e2e.mjs "http://localhost:4173/?mode=guest" webkit
```

Checked with `wrangler dev` 4.169.1 and Playwright, headless. Chromium 159: pod up from the boot
snapshot in 4.5 s, preview at 15.9 s, `node` in the terminal at 20.6 s. Firefox 159: 6.1 s, 20.7 s
and 27.0 s.
