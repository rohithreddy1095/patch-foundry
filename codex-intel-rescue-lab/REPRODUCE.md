# Reproduce / Rebuild (From Scratch)

This guide is for an agent/operator who wants to recreate the Intel workaround locally from a user-owned Codex install.

## Scope

This process was validated against the observed Codex Desktop build:

- Codex Desktop `26.224.1209` (`CFBundleVersion=697`)
- Intel macOS host (`x86_64`)
- Electron runtime donor version `40.0.0`

If upstream versions change, treat the version numbers below as a starting point and re-check all native module versions inside `app.asar`.

## Prerequisites

- Intel Mac (`x86_64`)
- Xcode Command Line Tools
- `node` + `npm`
- `python3` (for `node-gyp`, depending on env)
- `codesign`
- `open`, `file`, `PlistBuddy`

## High-level flow

1. Install Codex Desktop (`codex app`) and confirm it is `arm64` only.
2. Create a hacked app copy and transplant x64 Electron runtime/frameworks/helpers.
3. Replace x64 native addons and helper binaries (`better-sqlite3`, `node-pty`, `sparkle.node`, `codex`, `rg`).
4. Patch `app.asar` main bundle (`before-quit` guard, local show, startup activate).
5. Repack, re-sign, and launch via `open -a`.
6. If needed, use delayed AppleScript `activate`.

## Step 1: Confirm failure on Intel

```bash
uname -m
file /Applications/Codex.app/Contents/MacOS/Codex
open -a /Applications/Codex.app
/Applications/Codex.app/Contents/MacOS/Codex
```

## Step 2: Create working copy and x64 Electron donor

```bash
cp -R /Applications/Codex.app /tmp/Codex-x86-hack.app
mkdir -p /tmp/codex-electron40-test
cd /tmp/codex-electron40-test
npm init -y
npm install electron@40.0.0
```

Use the donor app:

- `/tmp/codex-electron40-test/node_modules/electron/dist/Electron.app`

Transplant runtime/frameworks/helpers into `/tmp/Codex-x86-hack.app`:

- `Contents/MacOS/Codex`
- `Contents/Frameworks/Electron Framework.framework`
- `Contents/Frameworks/Codex Helper.app`
- `Contents/Frameworks/Codex Helper (Renderer).app`
- `Contents/Frameworks/Codex Helper (GPU).app`
- `Contents/Frameworks/Codex Helper (Plugin).app`
- `Contents/Frameworks/Mantle.framework`
- `Contents/Frameworks/ReactiveObjC.framework`
- `Contents/Frameworks/Squirrel.framework`

## Step 3: Inspect and extract `app.asar`

Install `@electron/asar` tool:

```bash
mkdir -p /tmp/asar-tool
cd /tmp/asar-tool
npm init -y
npm install @electron/asar
```

Extract app bundle:

```bash
node /tmp/asar-tool/node_modules/@electron/asar/bin/asar.js extract \
  /tmp/Codex-x86-hack.app/Contents/Resources/app.asar \
  /tmp/codex-asar-inspect
```

Find the minified main bundle and module versions:

```bash
rg -n "better-sqlite3|node-pty" /tmp/codex-asar-inspect/.vite/build/main-*.js
cat /tmp/codex-asar-inspect/node_modules/better-sqlite3/package.json | rg '"version"'
cat /tmp/codex-asar-inspect/node_modules/node-pty/package.json | rg '"version"'
```

Observed versions during this experiment:

- `better-sqlite3`: `12.5.0`
- `node-pty`: `1.1.0`

## Step 4: Build/prepare x64 native replacements

### 4a) `better-sqlite3` for Electron 40 x64

```bash
mkdir -p /tmp/codex-better-sqlite3-electronx64
cd /tmp/codex-better-sqlite3-electronx64
npm init -y
npm install better-sqlite3@12.5.0

# Rebuild for Electron 40 x64
npm_config_runtime=electron \
npm_config_target=40.0.0 \
npm_config_arch=x64 \
npm_config_disturl=https://electronjs.org/headers \
npm_config_build_from_source=true \
npm rebuild better-sqlite3
```

Expected output binary:

- `/tmp/codex-better-sqlite3-electronx64/node_modules/better-sqlite3/build/Release/better_sqlite3.node`

### 4b) `node-pty` for Electron 40 x64

```bash
mkdir -p /tmp/codex-node-pty-electronx64
cd /tmp/codex-node-pty-electronx64
npm init -y
npm install node-pty@1.1.0
```

Use the Electron prebuild when available:

- `node_modules/node-pty/prebuilds/darwin-x64/electron.abi143.node`

Also capture `spawn-helper` from the built package:

- `node_modules/node-pty/build/Release/spawn-helper`

### 4c) `sparkle.node` no-op stub

This repo includes a minimal stub source in `sparkle-noop-addon/`.

Build it:

```bash
cd sparkle-noop-addon
npm install
npm run build
```

Output binary:

- `build/Release/sparkle.node`

### 4d) x64 `codex` and `rg`

Use x64 binaries from the installed Codex CLI vendor payload (preferred), for example:

```bash
npm root -g
# .../@openai/codex/node_modules/@openai/codex-darwin-x64/vendor/x86_64-apple-darwin
```

Expected binaries:

- `.../codex/codex`
- `.../path/rg`

## Step 5: Replace native addons/binaries in hacked app

Replace in `/tmp/Codex-x86-hack.app`:

- `Contents/Resources/native/sparkle.node`
- `Contents/Resources/app.asar.unpacked/native/sparkle.node`
- `Contents/Resources/app.asar.unpacked/node_modules/better-sqlite3/build/Release/better_sqlite3.node`
- `Contents/Resources/app.asar.unpacked/node_modules/node-pty/build/Release/pty.node`
- `Contents/Resources/app.asar.unpacked/node_modules/node-pty/build/Release/spawn-helper`
- `Contents/Resources/codex`
- `Contents/Resources/rg`

## Step 6: Patch `app.asar` main bundle

Extract, patch, repack.

Required patches (exact intent):

1. Guard `mt.markAppQuitting()` in `before-quit` with `try/catch` in both branches.
2. Force local primary window startup path to use `show: true`.
3. Insert `R.app.activate()` after `await eu(ft)` in startup chain.

Use the in-repo rebuild script to automate this step (recommended):

```bash
scripts/codex-x86-hack-rebuild \
  --source /Applications/Codex.app \
  --target ~/Applications/Codex-x86-hack.app
```

The rebuild script assumes you already prepared `~/.codex-x86-hack-cache` with the x64 overlays/native binaries.

If you already have a working hacked app and want to snapshot the cache automatically:

```bash
scripts/cache-from-working-hack.sh \\
  ~/Applications/Codex-x86-hack.app
```

## Step 7: Re-sign and launch

```bash
codesign --force --deep --sign - ~/Applications/Codex-x86-hack.app
open -a ~/Applications/Codex-x86-hack.app /path/to/workspace
```

If the app launches hidden, activate it:

```bash
osascript -e 'tell application "Codex" to activate'
```

Or use the launcher helper:

```bash
scripts/codex-x86-hack-open /path/to/workspace
```

## Cache layout used by the rebuild script

Default cache root: `~/.codex-x86-hack-cache`

Expected contents:

- `runtime-overlay/Contents/MacOS/Codex`
- `runtime-overlay/Contents/Frameworks/Electron Framework.framework`
- `runtime-overlay/Contents/Frameworks/Mantle.framework`
- `runtime-overlay/Contents/Frameworks/ReactiveObjC.framework`
- `runtime-overlay/Contents/Frameworks/Squirrel.framework`
- `runtime-overlay/Contents/Frameworks/Codex Helper.app`
- `runtime-overlay/Contents/Frameworks/Codex Helper (GPU).app`
- `runtime-overlay/Contents/Frameworks/Codex Helper (Renderer).app`
- `runtime-overlay/Contents/Frameworks/Codex Helper (Plugin).app`
- `native-overlays/sparkle.node`
- `native-overlays/better_sqlite3.node`
- `native-overlays/pty.node`
- `native-overlays/spawn-helper`
- `bin/codex`
- `bin/rg`
- `tools/node_modules/@electron/asar/...`

## Failure modes to expect

- `Patch pattern not found`: upstream minified bundle changed; update string patches in `scripts/codex-x86-hack-rebuild`.
- `Cannot find module 'minimatch'` when running `asar`: cache only includes partial `@electron/asar`; copy full `node_modules` tree.
- `bad CPU type in executable`: missed one `arm64` binary replacement.
- `dlopen ... incompatible architecture`: missed native addon replacement.
- App runs but no visible window: use launcher with delayed `activate`.

## Optional local install of helper scripts

```bash
scripts/install-local.sh
codex-x86-hack-open /path/to/workspace
```
