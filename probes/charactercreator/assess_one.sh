#!/usr/bin/env bash
# Diagnostics continue for every file; the caller decides final success.
set -uo pipefail
mode="$1"; work="$2"; godot="$3"; validator="$4"; scripts="$5"
mkdir -p "$work/logs/$mode" "$work/projects/$mode"
for input in "$work/$mode"/*.glb; do
 [ -f "$input" ] || continue
 name=$(basename "$input" .glb); log="$work/logs/$mode/$name"; mkdir -p "$log"
 sha256sum "$input" > "$log/sha256.txt"
 VALIDATOR_PATH="$validator" node "$scripts/validate.cjs" "$input" "$log/validator.json" > "$log/validator.log" 2>&1
 echo "$?" > "$log/validator.exit"
 python3 "$scripts/sparse_report.py" "$input" "$log/sparse.json" > "$log/sparse.log" 2>&1
 echo "$?" > "$log/sparse.exit"
 project="$work/projects/$mode/$name"; mkdir -p "$project"
 cp "$input" "$project/asset.glb"
 cp "$scripts/load_single.gd" "$project/load_single.gd"
 printf 'config_version=5\n[application]\nconfig/name="Isolated GLB check"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$project/project.godot"
 "$godot" --headless --path "$project" --editor --import > "$log/import.log" 2>&1
 echo "$?" > "$log/import.exit"
 "$godot" --headless --path "$project" --script res://load_single.gd > "$log/load.log" 2>&1
 echo "$?" > "$log/load.exit"
 python3 "$scripts/summarize_one.py" "$mode" "$name" "$log" | tee "$log/summary.txt"
 echo "::notice::$(cat "$log/summary.txt")"
done
