# `sparkle.node` No-Op Stub

This is a minimal N-API addon used as a local replacement for Codex Desktop's `sparkle.node` during the Intel (`x86_64`) hack experiment.

Why it exists:

- The bundled `sparkle.node` addon was `arm64` and failed to load on Intel.
- For the experiment, auto-update functionality was not required.
- Codex Desktop expects certain exported methods to exist.

Exports implemented (no-op):

- `setLogSink(fn)`
- `setUpdateReadySink(fn)`
- `init(feedUrl)`
- `checkForUpdates()`
- `checkForUpdatesInBackground()`
- `installUpdatesIfAvailable()`

Important behavior:

- The stub does **not** synchronously invoke callbacks during registration or init.
- Avoiding synchronous callback invocation reduced early main-process initialization ordering issues in this experiment.

Build:

```bash
npm install
npm run build
```

Output:

- `build/Release/sparkle.node`
