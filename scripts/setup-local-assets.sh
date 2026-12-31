#!/usr/bin/env bash
# Downloads pinned versions of Three.js and MediaPipe tasks-vision from npm,
# copies the runtime files into vendor/, and downloads the gesture model into models/.
# Run by GitHub Actions (see .github/workflows/setup-local-assets.yml) or locally.
set -euo pipefail

THREE_VER="0.160.0"
MP_VER="0.10.14"
MODEL_URL="https://storage.googleapis.com/mediapipe-models/gesture_recognizer/gesture_recognizer/float16/latest/gesture_recognizer.task"
MODEL_SHA256="97952348cf6a6a4915c2ea1496b4b37ebabc50cbbf80571435643c455f2b0482"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"

echo "== Downloading npm packages (pinned)"
npm pack "three@${THREE_VER}" "@mediapipe/tasks-vision@${MP_VER}" --silent >/dev/null
mkdir -p three mp
tar -xzf "three-${THREE_VER}.tgz" -C three
tar -xzf "mediapipe-tasks-vision-${MP_VER}.tgz" -C mp

DEST="$ROOT/vendor"
rm -rf "$DEST"
mkdir -p "$DEST/three" "$DEST/mediapipe/wasm" "$DEST/licenses" "$ROOT/models"

echo "== Copying runtime files"
cp three/package/build/three.module.js "$DEST/three/three.module.js"
cp mp/package/vision_bundle.mjs "$DEST/mediapipe/vision_bundle.mjs"
cp mp/package/wasm/* "$DEST/mediapipe/wasm/"
[ -f three/package/LICENSE ] && cp three/package/LICENSE "$DEST/licenses/THREE-LICENSE.txt"
[ -f mp/package/LICENSE ] && cp mp/package/LICENSE "$DEST/licenses/MEDIAPIPE-LICENSE.txt"
cat > "$DEST/licenses/NOTICE.txt" <<NOTICE
three.js ${THREE_VER} - MIT License (https://github.com/mrdoob/three.js)
@mediapipe/tasks-vision ${MP_VER} - Apache-2.0 (https://www.npmjs.com/package/@mediapipe/tasks-vision)
gesture_recognizer.task - Apache-2.0, Copyright Google LLC (MediaPipe model)
NOTICE

echo "== Downloading gesture model"
curl -fL --retry 3 --retry-delay 5 -o "$ROOT/models/gesture_recognizer.task" "$MODEL_URL"
echo "${MODEL_SHA256}  $ROOT/models/gesture_recognizer.task" | sha256sum -c -

echo "== Writing manifest"
( cd "$ROOT" && find vendor models -type f ! -name MANIFEST.txt -print0 | sort -z | xargs -0 sha256sum ) > "$DEST/MANIFEST.txt"
echo "Done. Files:"
cat "$DEST/MANIFEST.txt"
