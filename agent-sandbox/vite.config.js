import { defineConfig } from "vite";
import webpod from "@webpodjs/vite-plugin";

// By default the release of the installed SDK's version, in ../.webpod (npm run fetch).
const fetched = new URL("../.webpod/", import.meta.url).pathname;
export default defineConfig({
  plugins: [
    webpod({
      engine: process.env.WEBPOD_ENGINE ?? fetched + "engine",
      images: { node: (process.env.WEBPOD_IMAGES ?? fetched + "images") + "/node" },
      copy: { images: process.env.WEBPOD_COPY_IMAGES === "1" },
      // vite dev only: tokens for a local webpod-relay (raw TCP, ?tcp=github.com:22; README).
      devRelay: { allow: (process.env.WEBPOD_RELAY_ALLOW ?? "github.com:22").split(",") },
    }),
  ],
});
