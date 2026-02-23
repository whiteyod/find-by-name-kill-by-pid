#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 [--dry-run] [-s SIGNAL] <pattern_or_screen_name>"
  exit 1
}

DRY_RUN=0
SIGNAL=""  # empty => plain `kill <pid>`

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    -s) shift; [[ $# -gt 0 ]] || usage; SIGNAL="$1"; shift ;;
    -h|--help) usage ;;
    *) PATTERN="$1"; shift ;;
  esac
done

: "${PATTERN:?Missing pattern. Try: $0 --help}"

echo "Target: ${PATTERN}"

# 1) If a screen session with this name exists, stop it.
if command -v screen >/dev/null 2>&1; then
  if screen -ls | grep -qE "[0-9]+\.${PATTERN}[[:space:]]"; then
    echo "Found screen session '${PATTERN}'."
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "Dry run: would run: screen -S '${PATTERN}' -X quit"
    else
      screen -S "${PATTERN}" -X quit || true
      echo "Requested screen session '${PATTERN}' to quit."
    fi
  fi
fi

# 2) Kill processes matching PATTERN (full command line match).
mapfile -t PIDS < <(pgrep -f "${PATTERN}" || true)

if [[ ${#PIDS[@]} -eq 0 ]]; then
  echo "No processes matched pattern via pgrep: ${PATTERN}"
  exit 0
fi

echo "Matched PIDs:"
for pid in "${PIDS[@]}"; do
  ps -p "$pid" -o pid=,command=
done

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "Dry run: no processes killed."
  exit 0
fi

for pid in "${PIDS[@]}"; do
  if [[ -n "$SIGNAL" ]]; then
    echo "kill -${SIGNAL} ${pid}"
    kill "-${SIGNAL}" "${pid}"
  else
    echo "kill ${pid}"
    kill "${pid}"
  fi
done

echo "Done."
