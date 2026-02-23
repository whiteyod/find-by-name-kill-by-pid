#!/usr/bin/env bash
set -euo pipefail

# Kill processes matching a pattern (full command line).
# Also supports killing a GNU screen session by name.
#
# Examples:
#   ./killp.sh mybot
#   ./killp.sh "python3 main.py"
#   ./killp.sh -s TERM "uvicorn api:app"
#   ./killp.sh --dry-run mybot
#
# Notes:
# - `pgrep -f` matches the full command line (works for "python3 main.py").
# - If a screen session with the given name exists, it will be terminated via `screen -S ... -X quit`.

usage() {
  echo "Usage: $0 [--dry-run] [-s SIGNAL] <pattern_or_screen_name>"
  exit 1
}

DRY_RUN=0
SIGNAL="KILL"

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

# 1) If this looks like a screen session name, try to stop it.
# `screen -ls` prints sessions like: "1234.mybot (Detached)"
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

# 2) Kill any processes whose full command line matches PATTERN.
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

echo "Sending SIG${SIGNAL}..."
kill "-${SIGNAL}" "${PIDS[@]}"
echo "Done."
