#!/bin/bash
# Runs the headless rule tests with an isolated APPDATA (logs in build/). Usage: tests/run_tests.sh [test ...]
# Set GODOT to the console binary if it is not in the default download folder.
cd "$(dirname "$0")/.."
export APPDATA="$(pwd -W)/.runtime"
G="${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
mkdir -p build .runtime
tests=("$@"); [ ${#tests[@]} -eq 0 ] && tests=(suite expansion residents_test endless_test phase2_test phase4_test society_test umgebung_test projekte_test mitte_test wetter_test leitfaden_test bilanz_test feste_test nachbarn_test familien_test alter_test campaign runtime perf licenses)
fail=0
for t in "${tests[@]}"; do
  "$G" --headless --path . --script res://tests/$t.gd > build/$t.log 2>&1; rc=$?
  if [ $rc -ne 0 ] || grep -qE 'SCRIPT ERROR|Parse Error' build/$t.log; then echo "FAIL $t (rc=$rc)"; grep -E 'SCRIPT ERROR|Parse Error|FAIL|FEHL' build/$t.log | head -15; fail=1; else echo "ok   $t: $(tail -1 build/$t.log)"; fi
done
exit $fail
