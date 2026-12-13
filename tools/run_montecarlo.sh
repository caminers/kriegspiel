#!/bin/sh
# Run a Monte Carlo batch of the scripted Königgrätz on every core and print the report.
#   tools/run_montecarlo.sh [runs] [output folder] [extra options for tests/montecarlo.gd]
#   GODOT=/path/to/godot tools/run_montecarlo.sh 100 /tmp/mc --set=fire.prussia=0.5
# Run `godot --headless --path . --import` once first.
set -e
GODOT="${GODOT:-godot}"
RUNS="${1:-40}"
OUT="${2:-/tmp/kriegspiel-mc}"
[ $# -gt 0 ] && shift
[ $# -gt 0 ] && shift
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
JOBS="$(nproc 2>/dev/null || echo 2)"
PER=$(( (RUNS + JOBS - 1) / JOBS ))
mkdir -p "$OUT"
rm -f "$OUT"/runs_*.jsonl
i=0
while [ "$i" -lt "$JOBS" ]; do
	first=$(( i * PER + 1 ))
	last=$(( first + PER - 1 ))
	[ "$last" -gt "$RUNS" ] && last="$RUNS"
	if [ "$first" -le "$RUNS" ]; then
		"$GODOT" --headless --path "$ROOT" --script res://tests/montecarlo.gd -- \
			--seeds="$first-$last" --out="$OUT/runs_$i.jsonl" "$@" > "$OUT/log_$i.txt" 2>&1 &
	fi
	i=$(( i + 1 ))
done
wait
grep -h "ERROR" "$OUT"/log_*.txt && echo "Script errors above: see $OUT/log_*.txt" >&2
python3 "$ROOT/tools/montecarlo_report.py" "$ROOT/tests/history/koniggratz_1866.json" "$OUT"/runs_*.jsonl
