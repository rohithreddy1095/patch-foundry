# Patch Foundry

A local monorepo for unsupported experiments, binary workarounds, and one-off repair labs.

## Labs

- `codex-intel-rescue-lab`
  - Intel (`x86_64`) workaround experiment for Codex Desktop when the installer delivers an `arm64` app bundle.

## Conventions

- Each lab should be self-contained (docs + scripts + reproducible steps).
- Do not commit proprietary binaries, app bundles, or local caches.
- Prefer sharing patchers/process over redistributing rebuilt software.
