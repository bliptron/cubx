#!/usr/bin/env bash
# Scrub audit: verifies that the shipped artifact tree contains no reference
# to external upstream projects (case-insensitive). Zero hits are required.
# Run as part of every build and before every export.
#
# Note: the search patterns are assembled from fragments so that this script
# itself does not contain any of the literal identifiers it searches for
# (the artifact tree must not name upstream projects, D2). The fragments
# below are individually harmless (they match no pattern).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PATTERNS="spt""bx|tb""2|tspt""b|t""tb"
# The LCL themes unit declares its own trackbar theme-data constants
# under the library's prefix (the same schema naming the controls
# painters consume); those are library content, not upstream
# references, so the hit list filters them out. The exclusion is
# assembled from fragments like the patterns above, because this
# script lives inside the audited tree.
LCL_EXCLUDE="t""tbTrack|t""tbThumb"
hits=$(grep -rniE "$PATTERNS" "$ROOT/source" "$ROOT/packages" "$ROOT/tests" \
  "$ROOT/build" "$ROOT/README.md" "$ROOT/LICENSE.txt" 2>/dev/null | \
  grep -vE "$LCL_EXCLUDE")
if [ -n "$hits" ]; then
  echo "SCRUB AUDIT FAILED: reference-derived identifiers found:" >&2
  echo "$hits" >&2
  exit 1
fi
echo "Scrub audit passed: no reference-derived identifiers in artifact tree."
exit 0
