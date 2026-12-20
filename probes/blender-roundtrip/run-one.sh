#!/usr/bin/env bash
set -Eeuo pipefail
name="$1" blob="$2" source_sha="$3" converted_sha="$4"
work="$RUNNER_TEMP/blender-roundtrip"; log="$work/logs/$name"; mkdir -p "$log" "$work/files/$name" "$work/projects/$name"
files="$work/files/$name"; project="$work/projects/$name"; scripts="$GITHUB_WORKSPACE/probes"
announce_failure() { echo "::error::$name round-trip stopped; see diagnostic logs for the failing command."; }
trap announce_failure ERR
curl --fail --location --show-error --silent --header "Authorization: Bearer $GH_TOKEN" "https://api.github.com/repos/kblood/CharacterCreator/git/blobs/$blob" | python3 -c 'import sys,json,base64; sys.stdout.buffer.write(base64.b64decode(json.load(sys.stdin)["content"]))' > "$files/original.glb"
test "$(git hash-object "$files/original.glb")" = "$blob"
echo "$source_sha  $files/original.glb" | sha256sum --check --strict | tee "$log/original-check.log"
"$RUNNER_TEMP/roundtrip-tools/node_modules/.bin/gltf-transform" dequantize "$files/original.glb" "$files/dequantized.glb" > "$log/dequantize.log" 2>&1
echo "$converted_sha  $files/dequantized.glb" | sha256sum --check --strict | tee "$log/dequantize-check.log"
python3 "$scripts/charactercreator/verify_glb.py" "$files/original.glb" "$files/dequantized.glb" > "$log/dequantize-compare.log" 2>&1
python3 "$scripts/blender-roundtrip/glb_stats.py" "$files/dequantized.glb" "$log/before-glb.json" > "$log/before-glb.log" 2>&1
blender --background --factory-startup --python-exit-code 1 --python "$scripts/blender-roundtrip/roundtrip.py" -- "$files/dequantized.glb" "$files/roundtrip.glb" "$log/blender-report.json" > "$log/blender.log" 2>&1
sha256sum "$files/roundtrip.glb" | tee "$log/roundtrip-sha256.txt"
echo "::notice::ROUNDTRIP $name sha256=$(sha256sum "$files/roundtrip.glb" | cut -d' ' -f1)"
python3 "$scripts/blender-roundtrip/glb_stats.py" "$files/roundtrip.glb" "$log/after-glb.json" > "$log/after-glb.log" 2>&1
python3 "$scripts/charactercreator/sparse_report.py" "$files/roundtrip.glb" "$log/sparse.json" > "$log/sparse.log" 2>&1
VALIDATOR_PATH="$RUNNER_TEMP/roundtrip-tools/node_modules/gltf-validator" node "$scripts/charactercreator/validate.cjs" "$files/roundtrip.glb" "$log/validator.json" > "$log/validator.log" 2>&1
cat "$log/validator.log"; echo "::notice::VALIDATOR $name $(cat "$log/validator.log")"
cp "$files/roundtrip.glb" "$project/asset.glb"
cp "$scripts/charactercreator/load_single.gd" "$project/load_single.gd"
printf 'config_version=5\n[application]\nconfig/name="Blender round-trip test"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$project/project.godot"
godot="$work/godot/Godot_v4.8-stable_linux.x86_64"
set +e
"$godot" --headless --path "$project" --editor --import > "$log/godot-import.log" 2>&1; import_rc=$?
"$godot" --headless --path "$project" --script res://load_single.gd > "$log/godot-load.log" 2>&1; load_rc=$?
python3 "$scripts/blender-roundtrip/preservation.py" "$log/before-glb.json" "$log/after-glb.json" "$log/blender-report.json" > "$log/preservation.log" 2>&1; preservation_rc=$?
set -e
printf 'import_exit=%s\nload_exit=%s\npreservation_exit=%s\n' "$import_rc" "$load_rc" "$preservation_rc" | tee "$log/status.txt"
grep -E 'LOAD |^ERROR:|SCRIPT ERROR' "$log/godot-import.log" "$log/godot-load.log" | head -20 || true
python3 - "$name" "$log" "$import_rc" "$load_rc" "$preservation_rc" <<'PY'
import json,pathlib,sys
name,log,irc,lrc,prc=sys.argv[1:]; log=pathlib.Path(log); v=json.loads((log/'validator.json').read_text()); b=json.loads((log/'blender-report.json').read_text()); s=json.loads((log/'sparse.json').read_text()); text=(log/'godot-import.log').read_text(errors='replace')+'\n'+(log/'godot-load.log').read_text(errors='replace')
ok=irc==lrc==prc=='0' and v['issues']['numErrors']==0 and 'LOAD PASS' in text and not any(x in text for x in ('ERROR:', 'SCRIPT ERROR','LOAD FAILED'))
for stage in ('before','after'):
 m=b[stage]; print(f"::notice::BLENDER {name} {stage} meshes={m['meshes']} vertices={m['vertices']} materials={len(m['materials'])} bones={m['bones']} actions={m['action_count']} morphs={m['morph_count']}")
print(f"::notice::RESULT {name} clean={ok} godot_import_exit={irc} load_exit={lrc} validation_errors={v['issues']['numErrors']} validation_warnings={v['issues']['numWarnings']} sparse_size_mismatches={s['godot_exact_size_mismatch_count']} preservation_exit={prc}")
print('::notice::'+(log/'preservation.log').read_text()[:500].replace('\n',' '))
sys.exit(0 if ok else 1)
PY
