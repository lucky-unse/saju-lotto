#!/usr/bin/env bash
# SelectionPlanner 로직을 리눅스 Swift로 실제 컴파일·실행해 검증합니다.
#
#   SWIFTC=/path/to/swiftc SWIFT=/path/to/swift ./tools/verify/run.sh
#
# iOS 소스(Models.swift, SelectionPlanner.swift)에서 import 두 줄만 떼고,
# Foundation의 Date/UUID 대신 최소 셰임을 붙여 하나의 스크립트로 만듭니다.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SWIFTC="${SWIFTC:-swiftc}"
SWIFT="${SWIFT:-swift}"
OUT="${OUT:-/tmp/planner-check.swift}"

{
  cat "$ROOT/tools/verify/Shims.swift"
  sed -e '/^import Foundation$/d' -e '/^import Photos$/d' "$ROOT/ios/PhotoAlbum/PhotoAlbum/Models.swift"
  sed -e '/^import Foundation$/d' "$ROOT/ios/PhotoAlbum/PhotoAlbum/SelectionPlanner.swift"
  cat "$ROOT/tools/verify/PlannerTests.swift"
} > "$OUT"

echo "== typecheck =="
"$SWIFTC" -typecheck "$OUT"

echo "== run =="
"$SWIFT" "$OUT"
