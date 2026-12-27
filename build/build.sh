#!/usr/bin/env bash
# One-command build for the Cubx library (Lazarus 4.8 / FPC 3.2.2, Win64).
# Usage: build.sh [--tests]
#   --tests  additionally build the test programs
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
if [ -z "${LAZBUILD:-}" ]; then
  if command -v lazbuild >/dev/null 2>&1; then
    LAZBUILD="$(command -v lazbuild)"
  elif [ -n "${LOCALAPPDATA:-}" ] && \
       [ -f "${LOCALAPPDATA//\\//}/Lazarus/lazbuild.exe" ]; then
    LAZBUILD="${LOCALAPPDATA//\\//}/Lazarus/lazbuild.exe"
  else
    echo "BUILD FAILED: lazbuild not found; set LAZBUILD=/path/to/lazbuild" >&2
    exit 1
  fi
fi
if command -v cygpath >/dev/null 2>&1; then
  LAZARUSDIR="$(cygpath -m "$(dirname "$(cygpath -u "$LAZBUILD")")")"
else
  LAZARUSDIR="$(dirname "$LAZBUILD")"
fi
TARGET="x86_64-win64"
LB() { "$LAZBUILD" --lazarusdir="$LAZARUSDIR" "$@"; }

fail() { echo "BUILD FAILED: $*" >&2; exit 1; }

# 1. Scrub audit must pass before anything ships/builds.
bash "$HERE/scrub_audit.sh" || fail "scrub audit"

# 2. Build the runtime package.
LB --build-mode=Default "$ROOT/packages/cubx.lpk" || fail "cubx.lpk"
echo "cubx.lpk built OK."

# 3. Build the design-time package when present (best-effort).
if [ -f "$ROOT/packages/cubxdsgn.lpk" ]; then
  LB --build-mode=Default "$ROOT/packages/cubxdsgn.lpk" \
    && echo "cubxdsgn.lpk built OK." \
    || echo "NOTE: cubxdsgn.lpk build failed (design-time package is best-effort)."
fi

# 4. Optional: build tests.
if [ "${1:-}" = "--tests" ]; then
  for t in SmokeTests DpiScalingTests DockPersistenceTests DockNCProbe DockPanelsProbe; do
    LB --widgetset=win32 -B --build-mode=Default "$ROOT/tests/$t.lpi" \
      || fail "test $t"
    echo "test $t built OK."
  done
fi

echo "All builds green."
exit 0