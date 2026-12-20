import json,pathlib,sys
work=pathlib.Path(sys.argv[1]); wanted=[x.split()[1][:-4] for x in pathlib.Path(sys.argv[2]).read_text().splitlines()]
failed=[]
for mode in ('original','converted'):
 for name in wanted:
  p=work/'logs'/mode/name/'summary.json'
  if not p.exists(): failed.append(f'{mode}/{name}: no result'); continue
  s=json.loads(p.read_text())
  if s['validator_exit']!='0' or s['validator_errors'] is None: failed.append(f'{mode}/{name}: validator unavailable')
  if s['validator_errors'] != 0: failed.append(f"{mode}/{name}: validator errors={s['validator_errors']}")
  if not s['editor_ok'] or not s['resource_ok']: failed.append(f'{mode}/{name}: Godot import or resource load failed')
  if mode=='converted':
   cp=work/'logs'/'conversion'/f'{name}.compare.exit'
   if not cp.exists() or cp.read_text().strip()!='0': failed.append(f'{mode}/{name}: conversion preservation check failed')
# Originals are expected to fail for unsupported quantization. The gate requires
# original validation, and converted validation + converted Godot loading.
blocking=[x for x in failed if not (x.startswith('original/') and 'Godot import' in x)]
(work/'logs'/'gate.txt').write_text('\n'.join(failed)+'\n')
print('\n'.join(failed) if failed else 'All validation and import checks passed.')
if blocking:
 for x in blocking[:9]: print('::error::'+x)
 sys.exit(1)
