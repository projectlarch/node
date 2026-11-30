# Node.js AppImage

[Node.js](https://nodejs.org) (current LTS) as a single AppImage, with npm and npx inside.
It is built from the official nodejs.org Linux binaries; nothing is recompiled.

One file provides several commands. The command that runs depends on the name the
AppImage is started as, so you link it under each name you want.

## Commands

| Name it is started as | Runs |
|---|---|
| `node` | node |
| `npm` | npm |
| `npx` | npx |
| `corepack` | corepack, if this Node version bundles it (Node ≤ 24); otherwise node |
| anything else, e.g. `Node-26.13.1-x86_64.AppImage` | node |

All arguments are passed through unchanged.

<!-- Exposed commands, one per line, for app managers such as Sawmill: -->
Exposed commands:

```
node
npm
npx
corepack
```

## Install (direct download)

1. Download `Node-<version>-<arch>.AppImage` for your machine (`x86_64` or `aarch64`) from the
   [latest release](https://github.com/projectlarch/node/releases/latest).
   Optionally check it against `SHA256SUMS` from the same release:

   ```sh
   sha256sum --ignore-missing -c SHA256SUMS
   ```

2. Put it somewhere permanent and make it executable:

   ```sh
   mkdir -p ~/.local/share/appimages ~/.local/bin
   mv ~/Downloads/Node-*-x86_64.AppImage ~/.local/share/appimages/Node.AppImage
   chmod +x ~/.local/share/appimages/Node.AppImage
   ```

3. Link it under each command name:

   ```sh
   for cmd in node npm npx corepack; do
     ln -sf ~/.local/share/appimages/Node.AppImage ~/.local/bin/$cmd
   done
   ```

4. Make sure `~/.local/bin` is on your `PATH` (it is on most distributions; open a new
   terminal after creating it). Then check:

   ```sh
   node --version
   npm --version
   ```

To update, replace the file in `~/.local/share/appimages/`. The links keep working.
To uninstall, delete the file and the four links.

Leave out `corepack` if you don't need it. On Node versions without corepack, that link just runs node.

## Global packages (`npm install -g`)

The AppImage is read-only, so npm's global prefix defaults to `~/.local`:

- package files go to `~/.local/lib/node_modules/<package>/`
- their commands are symlinked into `~/.local/bin/`

This default is npm's lowest-priority config, so a `prefix` set in `~/.npmrc`, the
`npm_config_prefix` environment variable or `--prefix` all override it.

Globally installed commands start with `#!/usr/bin/env node`, so they use whatever `node`
is first on your `PATH`. With the links above, that is this AppImage.

## Notes

- **PATH is not modified.** npm scripts and package commands find `node` through your `PATH`,
  so link `node` (step 3) before running the AppImage as `npm`/`npx`.
- **`corepack enable` doesn't work** when corepack is bundled: it tries to write links next to
  the read-only node binary. Use `corepack enable --install-directory ~/.local/bin` instead.
- **Requirements:** x86_64 or aarch64 Linux with glibc 2.28 or newer. FUSE is needed to mount the
  AppImage. Without it, set `APPIMAGE_EXTRACT_AND_RUN=1`. `libatomic`, which Node 25+ needs, is
  bundled.

## Releases

A daily workflow checks nodejs.org for the newest LTS. If it is newer than this repo's
latest release, the workflow builds both architectures and publishes release `v<node version>`
(e.g. `v26.13.1`) with the AppImages, their `.zsync` files and `SHA256SUMS`. If they match,
nothing is built. Packaging fixes are published by running the workflow by hand with **force**,
which overwrites the current release's assets.

The AppImages carry update information
(`gh-releases-zsync|projectlarch|node|latest|Node-*-<arch>.AppImage.zsync`) for AppImage updaters.

## Building locally

```sh
./build.sh                         # latest LTS, this machine's architecture
NODE_VERSION=v26.13.1 ./build.sh   # a specific version
```

Needs `curl`, `tar`, `xz`, `sha256sum`, `python3`, `patchelf`, `rsvg-convert` and `libatomic1` (or
`LIBATOMIC=/path/to/libatomic.so.1`). The script downloads the nodejs.org tarball, checks it against
the release's `SHASUMS256.txt`, and packs it with
[appimagetool](https://github.com/AppImage/appimagetool). The output goes to `dist/`.

| File | Purpose |
|---|---|
| `appdir/AppRun` | entry point; picks node/npm/npx/corepack from argv[0] |
| `appdir/npmrc` | npm builtin config (global prefix `~/.local`) |
| `appdir/nodejs.desktop`, `appdir/nodejs.svg` | AppImage metadata and icon |
| `build.sh` | builds the AppImage |
| `latest-lts.sh` | prints the newest LTS version |
| `.github/workflows/build.yml` | daily check, build and release |

## License

The packaging in this repository is MIT licensed (see `LICENSE`). Node.js and npm keep their own licenses,
included inside the AppImage (`usr/LICENSE`). The bundled `libatomic` is part of GCC's runtime
libraries (GPLv3 with the GCC Runtime Library Exception). The Node.js logo is a trademark of the OpenJS Foundation. This is an unofficial
build, not affiliated with or endorsed by the Node.js project.
