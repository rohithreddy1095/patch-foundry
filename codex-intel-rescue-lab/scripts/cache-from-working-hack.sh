#!/usr/bin/env bash
set -euo pipefail

SOURCE_APP="${1:-$HOME/Applications/Codex-x86-hack.app}"
CACHE_ROOT="${CODEX_X86_HACK_CACHE:-$HOME/.codex-x86-hack-cache}"
ASAR_TOOL_NODE_MODULES_SOURCE="${ASAR_TOOL_NODE_MODULES_SOURCE:-/tmp/asar-tool/node_modules}"

if [[ ! -d "$SOURCE_APP" ]]; then
  echo "Working hacked app not found: $SOURCE_APP" >&2
  exit 1
fi
if [[ ! -d "$ASAR_TOOL_NODE_MODULES_SOURCE" ]]; then
  echo "Missing asar tool node_modules source: $ASAR_TOOL_NODE_MODULES_SOURCE" >&2
  echo "Create it with: npm install @electron/asar (for example under /tmp/asar-tool)" >&2
  exit 1
fi

mkdir -p "$CACHE_ROOT/runtime-overlay/Contents/Frameworks" \
         "$CACHE_ROOT/runtime-overlay/Contents/MacOS" \
         "$CACHE_ROOT/native-overlays" \
         "$CACHE_ROOT/bin" \
         "$CACHE_ROOT/tools"

/usr/bin/ditto "$SOURCE_APP/Contents/MacOS/Codex" "$CACHE_ROOT/runtime-overlay/Contents/MacOS/Codex"
for framework in "Electron Framework.framework" "Mantle.framework" "ReactiveObjC.framework" "Squirrel.framework"; do
  /usr/bin/ditto "$SOURCE_APP/Contents/Frameworks/$framework" "$CACHE_ROOT/runtime-overlay/Contents/Frameworks/$framework"
done
for helper in "Codex Helper.app" "Codex Helper (GPU).app" "Codex Helper (Renderer).app" "Codex Helper (Plugin).app"; do
  /usr/bin/ditto "$SOURCE_APP/Contents/Frameworks/$helper" "$CACHE_ROOT/runtime-overlay/Contents/Frameworks/$helper"
done

cp "$SOURCE_APP/Contents/Resources/native/sparkle.node" "$CACHE_ROOT/native-overlays/sparkle.node"
cp "$SOURCE_APP/Contents/Resources/app.asar.unpacked/node_modules/better-sqlite3/build/Release/better_sqlite3.node" "$CACHE_ROOT/native-overlays/better_sqlite3.node"
cp "$SOURCE_APP/Contents/Resources/app.asar.unpacked/node_modules/node-pty/build/Release/pty.node" "$CACHE_ROOT/native-overlays/pty.node"
cp "$SOURCE_APP/Contents/Resources/app.asar.unpacked/node_modules/node-pty/build/Release/spawn-helper" "$CACHE_ROOT/native-overlays/spawn-helper"
cp "$SOURCE_APP/Contents/Resources/codex" "$CACHE_ROOT/bin/codex"
cp "$SOURCE_APP/Contents/Resources/rg" "$CACHE_ROOT/bin/rg"
chmod +x "$CACHE_ROOT/bin/codex" "$CACHE_ROOT/bin/rg" "$CACHE_ROOT/native-overlays/spawn-helper"

if [[ -d "$CACHE_ROOT/tools/node_modules" ]]; then
  mv "$CACHE_ROOT/tools/node_modules" "$CACHE_ROOT/tools/node_modules.bak.$(date +%Y%m%d-%H%M%S)"
fi
/usr/bin/ditto "$ASAR_TOOL_NODE_MODULES_SOURCE" "$CACHE_ROOT/tools/node_modules"

cat > "$CACHE_ROOT/metadata.txt" <<META
created_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
host_arch=$(uname -m)
source_app=$SOURCE_APP
asar_tool_node_modules_source=$ASAR_TOOL_NODE_MODULES_SOURCE
META

echo "Wrote cache to $CACHE_ROOT"
file \
  "$CACHE_ROOT/runtime-overlay/Contents/MacOS/Codex" \
  "$CACHE_ROOT/native-overlays/sparkle.node" \
  "$CACHE_ROOT/native-overlays/better_sqlite3.node" \
  "$CACHE_ROOT/native-overlays/pty.node" \
  "$CACHE_ROOT/native-overlays/spawn-helper"
