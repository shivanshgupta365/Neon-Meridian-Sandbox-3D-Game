#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TICKS=108000

case "${1:-}" in
	"")
		;;
	--diagnostic)
		# A short lifecycle probe for local and CI diagnosis; the full soak remains opt-in.
		TICKS=600
		;;
	--ticks=*)
		TICKS=${1#--ticks=}
		;;
	*)
		echo "Usage: $0 [--diagnostic|--ticks=N]" >&2
		exit 64
		;;
esac

case "$TICKS" in
	*[!0-9]*|"")
		echo "--ticks must be a positive integer" >&2
		exit 64
		;;
esac

if [ "$TICKS" -le 0 ]; then
	echo "--ticks must be a positive integer" >&2
	exit 64
fi

LOG_FILE=$(mktemp "${TMPDIR:-/tmp}/neon-meridian-traffic-soak.XXXXXX")
trap 'rm -f "$LOG_FILE"' EXIT HUP INT TERM

# This is deliberately separate from the release gate: Godot physics advances
# at real time, so a genuine 30-minute traffic soak must retain its process for
# 30 minutes rather than being cut off by a short packaging job.
if ! godot --headless --path "$ROOT_DIR/godot" --script res://tests/test_traffic_soak_30m.gd -- "--ticks=$TICKS" >"$LOG_FILE" 2>&1; then
	cat "$LOG_FILE"
	exit 1
fi

cat "$LOG_FILE"
ERROR_LINES=$(grep -E -c '^(ERROR|SCRIPT ERROR):' "$LOG_FILE" || true)
echo "SOAK_ENGINE_ERROR_LINES=$ERROR_LINES"
if [ "$ERROR_LINES" -ne 0 ]; then
	echo "FAIL: Godot reported engine errors during the traffic soak" >&2
	exit 1
fi
