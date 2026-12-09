# webpod-examples

Example apps of [webpod](https://github.com/webpodjs/webpod), on its npm packages, and the mini IDE demo's site.
Paths in these documents that are not in this repository (`docs/`, `packages/`, `crates/`, ...) are webpod's.

| Directory | What |
|---|---|
| [`mini-ide/`](mini-ide/README.md) | Editor, terminal and live preview of a Node project in a pod (`@webpodjs/react`, host processes) |
| [`agent-sandbox/`](agent-sandbox/README.md) | A code execution sandbox for AI agents: runs, files, timeouts, a network allowlist |
| [`site/`](site/README.md) | the mini IDE demo on a Cloudflare Worker (static assets + R2), on workers.dev; [webpod.top](https://webpod.top) is now WebCode |

[![Deploy to Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/webpodjs/webpod-examples)

```sh
npm install        # the examples' @webpodjs/* packages (one version, lockstep)
npm run fetch      # .webpod/: that version's engine, node and node-fast images, host-exec and npm's tree (scripts/fetch.sh)
cd mini-ide && npx vite
```

The engine and the images are not npm packages: `scripts/fetch.sh` downloads them from the releases of the
installed `@webpodjs/sdk`'s version, webpodjs/webpod's `v<version>` (the engine, host-exec) and
webpodjs/webpod-images' `v<version>` (the images and their boot snapshots, which are bound to that engine; npm's
tree). A new webpod version is a commit that moves every `@webpodjs/*` dependency to it.

## License

Apache-2.0 (LICENSE).
