import json,pathlib,sys
mode,name,log=sys.argv[1],sys.argv[2],pathlib.Path(sys.argv[3])
def text(name):
 p=log/name
 return p.read_text(errors='replace').strip() if p.exists() else 'missing'
def load(name):
 try: return json.loads((log/name).read_text())
 except Exception: return {}
v=load('validator.json').get('issues',{}); sparse=load('sparse.json'); matches=[a for a in sparse.get('accessors',[]) if a.get('godot_exact_size_mismatch')]
imp=text('import.log'); run=text('load.log')
import_ok=text('import.exit')=='0' and not any(x in imp for x in ('ERROR:', 'SCRIPT ERROR'))
load_ok=text('load.exit')=='0' and 'LOAD PASS' in run and not any(x in run for x in ('ERROR:', 'SCRIPT ERROR', 'LOAD FAILED'))
sha=text('sha256.txt').split()[0]
first='none'
if matches:
 a=matches[0]; first=f"acc={a['accessor_index']},idxComponent={a['indices_component_type']},sparseCount={a['sparse_count']},view={a['indices_buffer_view']},offset={a['indices_offset']},viewOffset={a['indices_buffer_view_offset']},viewLength={a['indices_buffer_view_length']},expectedEnd={a['indices_expected_end']}"
summary={'mode':mode,'name':name,'sha256':sha,'validator_exit':text('validator.exit'),'validator_errors':v.get('numErrors'),'validator_warnings':v.get('numWarnings'), 'editor_exit':text('import.exit'),'editor_ok':import_ok,'resource_exit':text('load.exit'),'resource_ok':load_ok,'godot_sparse_error':'Sparse indices buffer view size did not exactly match the expected size' in imp or 'Sparse indices buffer view size did not exactly match the expected size' in run,'sparse_mismatches':sparse.get('godot_exact_size_mismatch_count'),'first_sparse':matches[0] if matches else None}
(log/'summary.json').write_text(json.dumps(summary,indent=2))
print(f"RESULT {mode} {name} sha256={sha} validator_exit={summary['validator_exit']} errors={summary['validator_errors']} warnings={summary['validator_warnings']} editor_ok={import_ok} load_ok={load_ok} sparse_error={summary['godot_sparse_error']} mismatch_count={summary['sparse_mismatches']} first=[{first}]")
