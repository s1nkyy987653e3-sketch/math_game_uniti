import json,pathlib,sys
before=json.loads(pathlib.Path(sys.argv[1]).read_text()); after=json.loads(pathlib.Path(sys.argv[2]).read_text()); blend=json.loads(pathlib.Path(sys.argv[3]).read_text()); problems=[]
for label,x,y in [('glb meshes',before['meshes'],after['meshes']),('glb primitive count',before['primitives'],after['primitives']),('glb vertices (primitive positions)',before['position_accessor_vertex_count'],after['position_accessor_vertex_count']),('materials',before['materials'],after['materials']),('animation names',sorted(a['name'] for a in before['animations']),sorted(a['name'] for a in after['animations'])),('morph names',sorted(n for m in before['morphs'] for n in m['target_names']),sorted(n for m in after['morphs'] for n in m['target_names'])),('skin bone names',sorted(n for s in before['skin_joint_names'] for n in s),sorted(n for s in after['skin_joint_names'] for n in s))]:
 if x!=y: problems.append(f'{label} changed: {x} -> {y}')
for key in ('meshes','vertices','armatures','bones','action_count','morph_count'):
 if blend['before'][key]!=blend['after'][key]: problems.append(f'Blender {key} changed: {blend["before"][key]} -> {blend["after"][key]}')
print('PRESERVATION '+ ('FAILED: '+'; '.join(problems) if problems else 'counts and names preserved; data values not fully verified'))
if problems: sys.exit(1)
