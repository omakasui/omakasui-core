// Checks where worker.js redirects, without deploying it: node worker/test.js
import assert from "node:assert/strict";

import worker from "./worker.js";

const CORE = "https://core.omakasui.org";
const RELEASES = "https://github.com/omakasui/omakasui-core/releases/download";

const redirects = [
  [
    "/omabuntu/pool/configs/v0.4.0/omakub-configs_0.4.0+noble_all.deb",
    `${RELEASES}/configs/v0.4.0/omakub-configs_0.4.0+noble_all.deb`,
  ],
  [
    "/omabuntu/pool/omakasui-packages/configs/v0.3.0/omakub-configs_0.3.0%2bnoble_all.deb",
    `${RELEASES}/configs/v0.3.0/omakub-configs_0.3.0%2bnoble_all.deb`,
  ],
  [
    "/omadeb/pool/omakasui-nvim-0.0.4/omadeb-nvim_0.0.4-1+trixie_all.deb",
    `${RELEASES}/omakasui-nvim-0.0.4/omadeb-nvim_0.0.4-1+trixie_all.deb`,
  ],
  [
    "/pool/omakasui-nvim-0.0.3/omakub-nvim_0.0.3-1+noble_all.deb",
    `${RELEASES}/omakasui-nvim-0.0.3/omakub-nvim_0.0.3-1+noble_all.deb`,
  ],
  [
    "/omakasui-core-archive-keyring/trixie.deb",
    `${RELEASES}/omakasui-core-archive-keyring-1.2.1/keyring_1.2.1_all.deb`,
  ],
];

const passed = [
  "/",
  "/omabuntu/dists/noble/InRelease",
  "/omabuntu/dists/noble/main/binary-amd64/Packages.xz",
];

// GitHub Pages: only Omadeb has trixie, and its index lists the keyring.
globalThis.fetch = async (input) => {
  const { pathname } = new URL(input.url ?? input);

  if (pathname === "/omadeb/dists/trixie/main/binary-amd64/Packages") {
    return new Response(
      "Package: omadeb-nvim\nFilename: pool/x-1/y.deb\n\n" +
        "Package: omakasui-core-archive-keyring\n" +
        "Filename: pool/omakasui-core-archive-keyring-1.2.1/keyring_1.2.1_all.deb\n\n",
    );
  }

  const found = passed.includes(pathname);
  return new Response(found ? "page" : "missing", { status: found ? 200 : 404 });
};

for (const [path, expected] of redirects) {
  const response = await worker.fetch(new Request(CORE + path));
  assert.equal(response.status, 302, path);
  assert.equal(response.headers.get("location"), expected, path);
}

for (const path of passed) {
  const response = await worker.fetch(new Request(CORE + path));
  assert.equal(await response.text(), "page", path);
}

const unknownSuite = await worker.fetch(new Request(`${CORE}/omakasui-core-archive-keyring/sid.deb`));
assert.equal(unknownSuite.status, 404);

console.log("worker: ok");
