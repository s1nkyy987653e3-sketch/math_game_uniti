import json,pathlib,struct,sys
p=pathlib.Path(sys.argv[1]); d=p.read_bytes(); magic,version,total=struct.unpack_from('<4sII',d); assert (magic,version,total)==(b'glTF',2,len(d))
n,kind=struct.unpack_from('<I4s',d,12); assert kind==b'JSON'; g=json.loads(d[20:20+n]); meshes=g.get('meshes',[]); accessors=g.get('accessors',[])
morphs=[]
for mesh in meshes:
 names=mesh.get('extras',{}).get('targetNames',[])
 morphs.append({'mesh':mesh.get('name'),'target_names':names,'primitive_target_counts':[len(p.get('targets',[])) for p in mesh.get('primitives',[])]})
res={'meshes':len(meshes),'primitives':sum(len(m.get('primitives',[])) for m in meshes),'position_accessor_vertex_count':sum(accessors[p['attributes']['POSITION']]['count'] for m in meshes for p in m.get('primitives',[]) if 'POSITION' in p.get('attributes',{})),
'materials':sorted(m.get('name','') for m in g.get('materials',[])), 'skin_joint_names':[[g['nodes'][i].get('name','') for i in s['joints']] for s in g.get('skins',[])],
'animations':[{'name':a.get('name',''),'channels':len(a.get('channels',[]))} for a in g.get('animations',[])], 'morphs':morphs}
pathlib.Path(sys.argv[2]).write_text(json.dumps(res,indent=2)); print('GLB_STATS '+json.dumps(res))
