# Process Log (Red/Green)

This log records the full debugging path used to get a local Codex Desktop app running on an Intel Mac from an `arm64`-only installer output.

## Environment (observed on 2026-02-25)

- Host architecture: `x86_64`
- macOS: `15.7.4` (`24G517`)
- Installed Codex app version: `26.224.1209` (`CFBundleVersion=697`)

Evidence:

```bash
uname -m
# x86_64

file /Applications/Codex.app/Contents/MacOS/Codex
# Mach-O 64-bit executable arm64

open -a /Applications/Codex.app
# The application /Applications/Codex.app cannot be opened because it has an incorrect executable format.

/Applications/Codex.app/Contents/MacOS/Codex
# bad CPU type in executable
```

## Goal

Get a local Intel-compatible Codex Desktop build running **without** source code access by patching the installed app bundle using:

- x64 Electron runtime/frameworks/helpers
- x64 replacements for native addons and helper binaries
- minimal `app.asar` runtime patches

## Red/Green Timeline

### Red 1: Installed app is `arm64` only

Problem:

- `codex app` installs an app that cannot execute on Intel.

Green:

- Create a separate hacked app bundle (`/tmp/Codex-x86-hack.app`) instead of modifying the official app in place.

### Red 2: Electron runtime is wrong architecture

Problem:

- Main executable and helper apps/frameworks are `arm64`.

Green:

- Transplant x64 Electron runtime components from an x64 Electron 40 donor app.
- Replace:
  - `Contents/MacOS/Codex`
  - `Electron Framework.framework`
  - Helper apps (`Codex Helper*`)
  - `Mantle.framework`, `ReactiveObjC.framework`, `Squirrel.framework`

Notes:

- `Sparkle.framework/Sparkle` was already universal in the observed build.

### Red 3: Native addon architecture mismatch (`better-sqlite3`)

Observed error (main-process JS):

- `dlopen(... better_sqlite3.node ... incompatible architecture have 'arm64', need 'x86_64')`

Green:

- Build/replace `better-sqlite3` native module for Electron 40 x64.
- Replace:
  - `Contents/Resources/app.asar.unpacked/node_modules/better-sqlite3/build/Release/better_sqlite3.node`

### Red 4: Native addon / helper mismatch (`node-pty`)

Problem:

- `node-pty` native module and `spawn-helper` were `arm64`.

Green:

- Install `node-pty@1.1.0` targeting Electron 40 x64.
- Use the Electron ABI prebuild (`electron.abi143.node`) and replace:
  - `.../node-pty/build/Release/pty.node`
  - `.../node-pty/build/Release/spawn-helper`

### Red 5: `sparkle.node` incompatible / unneeded updater functionality

Problem:

- Bundled `sparkle.node` addon incompatible on Intel.

Green:

- Build a no-op x64 N-API stub addon that exports the expected functions:
  - `setLogSink`
  - `setUpdateReadySink`
  - `init`
  - `checkForUpdates`
  - `checkForUpdatesInBackground`
  - `installUpdatesIfAvailable`
- Replace:
  - `Contents/Resources/native/sparkle.node`
  - `Contents/Resources/app.asar.unpacked/native/sparkle.node`

Important lesson:

- Do **not** call the update-ready callback synchronously from the stub. Early synchronous callbacks contributed to main-process ordering/initialization issues.

### Red 6: Bundled `codex` and `rg` in app resources are `arm64`

Problem:

- Desktop app spawns bundled `Resources/codex` and uses `Resources/rg`.

Green:

- Replace with x64 binaries from installed Codex CLI vendor payload (when available), or cached x64 copies.
- Replace:
  - `Contents/Resources/codex`
  - `Contents/Resources/rg`

### Red 7: Direct binary launch crashes in AppKit (`_RegisterApplication`)

Problem:

- Launching `/tmp/Codex-x86-hack.app/Contents/MacOS/Codex` directly caused a native AppKit crash.

Green:

- Launch via Launch Services instead:

```bash
open -a /tmp/Codex-x86-hack.app /path/to/workspace
```

Lesson:

- For the hacked bundle, `open -a` is the correct launch path.

### Red 8: Quit-time JS error (`Cannot access 'mt' before initialization`)

Observed error:

- `ReferenceError: Cannot access 'mt' before initialization`
- Triggered in `before-quit` handler (`mt.markAppQuitting()`)

Green:

- Patch minified `app.asar` main bundle (`main-*.js`) to guard `mt.markAppQuitting()` with `try/catch` in both branches of the `before-quit` handler.

### Red 9: App processes run, renderer ready, but no visible window

Symptoms:

- Main process + renderer + app-server running
- Desktop logs show renderer `Handled 'ready' message...`
- `System Events` reports `0` windows initially
- Manually running `tell application "Codex" to activate` makes the window appear

Green (partial):

- Patch startup to create the local primary window with `show: true`.

Green (more reliable):

- Patch startup sequence to call `R.app.activate()` after `await eu(ft)`.

Still observed:

- The stable hacked app under `~/Applications` can still sometimes launch hidden.

Final workaround:

- Launcher script performs delayed AppleScript activation:

```bash
osascript -e 'tell application "Codex" to activate'
```

This is what made launches reliably visible.

## Verification checklist used

- Binary architectures:

```bash
file ~/Applications/Codex-x86-hack.app/Contents/MacOS/Codex
file ~/Applications/Codex-x86-hack.app/Contents/Resources/native/sparkle.node
file ~/Applications/Codex-x86-hack.app/Contents/Resources/app.asar.unpacked/node_modules/better-sqlite3/build/Release/better_sqlite3.node
file ~/Applications/Codex-x86-hack.app/Contents/Resources/app.asar.unpacked/node_modules/node-pty/build/Release/pty.node
file ~/Applications/Codex-x86-hack.app/Contents/Resources/app.asar.unpacked/node_modules/node-pty/build/Release/spawn-helper
```

- Launch and window visibility:

```bash
scripts/codex-x86-hack-open /path/to/workspace
osascript -e 'tell application "System Events" to tell process "Codex" to get {count of windows, visible, frontmost}'
```

Expected after delayed activation:

- `1, true, true` (or at least visible/frontmost with one window)

## Main challenges and lessons

- Architecture fixes were not limited to the top-level app binary; native Node addons and helper executables were also blockers.
- `app.asar` patching is fragile because minified strings change across versions.
- “Process running” was not enough; renderer `ready` and window visibility had to be checked separately.
- Launching via Launch Services (`open -a`) mattered for this hacked bundle.
- Sharing should focus on scripts/process, not rebuilt app binaries.
