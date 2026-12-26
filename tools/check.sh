#!/usr/bin/env bash
# Headless project checks: import, tests, main-scene boot.
# Fails on a non-zero exit code or any script/parse error in the output.
# Usage: tools/check.sh   (set GODOT=/path/to/godot if it's not on PATH)
set -uo pipefail

cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
ERROR_PATTERN="SCRIPT ERROR|Parse Error|Failed to load|ERROR:"

# Godot's headless texture storage is not safe for threads: two pictures made
# at the same moment can fail there, and only there (the real renderer is
# safe). That one error, and the texture it leaks, are not the game's.
without_headless_race() {
	awk '
		/^ERROR: Parameter "t" is null\.$/ { held = $0; next }
		held != "" {
			if ($0 ~ /texture_2d_initialize \(.*rendering\/dummy\//) { raced = 1; held = ""; next }
			print held; held = ""
		}
		raced && /RID allocations of type .*DummyTexture.* were leaked at exit/ { next }
		{ print }
		END { if (held != "") print held }'
}

run_step() {
	local title="$1"
	shift
	echo "== $title =="
	local output status
	output="$("$GODOT" --headless --path . "$@" 2>&1)"
	status=$?
	grep -vE '^\[|^$' <<<"$output"
	if [[ $status -ne 0 ]] || without_headless_race <<<"$output" | grep -E "$ERROR_PATTERN" >/dev/null; then
		echo ">> $title FAILED (exit $status)" >&2
		exit 1
	fi
}

run_step "Importing project" --import
run_step "Running tests" --script res://tests/run_tests.gd
run_step "Booting main scene for 30 frames, then closing" --script res://tests/boot_check.gd

echo "All checks passed."
