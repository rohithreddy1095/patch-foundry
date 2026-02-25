# Codex Desktop Intel (`x86_64`) Hack Experiment

This folder captures an unsupported local workaround for running Codex Desktop on an Intel Mac when `codex app` installs an `arm64` app bundle.

This is an experiment log plus reproducible tooling. It does **not** include proprietary app binaries.

## Why this exists

On an Intel Mac (`x86_64`), `codex app` installed `/Applications/Codex.app` with an `arm64` main executable (`26.224.1209`, build `697` as observed on 2026-02-25), which cannot launch on Intel macOS.

Observed failures:

- `open -a /Applications/Codex.app` -> `incorrect executable format`
- `/Applications/Codex.app/Contents/MacOS/Codex` -> `bad CPU type in executable`

## What is in this experiment

- `PROCESS.md`
  - Full red/green debugging timeline, failures, and fixes.
- `REPRODUCE.md`
  - Step-by-step instructions to rebuild the workaround from a user-owned Codex install.
- `scripts/codex-x86-hack-rebuild`
  - Rebuilds a local Intel-compatible hacked app from `/Applications/Codex.app` plus a local cache.
- `scripts/codex-x86-hack-open`
  - Launch helper that opens the hacked app and forces delayed `activate` (window can start hidden).
- `scripts/cache-from-working-hack.sh`
  - Snapshots runtime/native overlays from a working hacked app into `~/.codex-x86-hack-cache`.
- `scripts/install-local.sh`
  - Installs symlinks into `~/.local/bin` for convenient reuse.
- `sparkle-noop-addon/`
  - Minimal N-API stub used to replace `sparkle.node` on Intel.

## What is intentionally *not* in git

Do not commit/distribute these:

- Rebuilt `Codex.app` bundles
- Cached copied frameworks/runtime binaries from Codex/Electron
- Codex app logs (`~/Library/Logs/com.openai.codex`) or `~/Library/Application Support/Codex`

Those contain proprietary software and/or local machine data.

## Quick start (if cache already exists)

If you already generated `~/.codex-x86-hack-cache` using the process in `REPRODUCE.md`:

```bash
scripts/codex-x86-hack-rebuild
scripts/codex-x86-hack-open /path/to/workspace
```

Optional local install (symlinks):

```bash
scripts/install-local.sh
```

Defaults:

- Source app: `/Applications/Codex.app`
- Target hacked app: `~/Applications/Codex-x86-hack.app`
- Cache root: `~/.codex-x86-hack-cache`

## Notes and constraints

- This is unsupported and may break on any Codex Desktop update.
- The rebuild script patches minified `app.asar` using exact string matches. If upstream minification changes, the script will fail with a clear patch error and must be updated.
- The launcher uses a delayed AppleScript `activate` because the app sometimes launches hidden even when the main window is created.

## Recommended sharing strategy

Share this folder (process + scripts), not rebuilt app bundles.

The correct distribution model is:

1. User installs their own `/Applications/Codex.app`
2. User runs the local rebuild script to patch their copy
3. User launches the local hacked app
