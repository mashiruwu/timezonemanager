#!/bin/bash
# Draws the App Store images (iPhone 6.9", 1320 x 2868) from the photos capture.sh took.
# Usage: compose.sh <screens-dir> <out-dir>
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
# The mascot is the app's own drawing, held still.
{ echo 'import SwiftUI'
  awk '/^struct TZMascot/,/^}/' "$here/../../timezonemanager/TZArtwork.swift" \
    | sed -E 's/let t = context.date.timeIntervalSinceReferenceDate/let t = 1.0/'
} > "$work/Mascot.swift"
grep -q 'let t = 1.0' "$work/Mascot.swift"
xcrun swiftc -parse-as-library -O "$here/Artwork.swift" "$work/Mascot.swift" -o "$work/compose"
"$work/compose" "$here/content.json" "$@"
