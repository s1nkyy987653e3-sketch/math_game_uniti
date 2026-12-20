import bpy, json, os, sys, traceback
args=sys.argv[sys.argv.index('--')+1:]
source, output, report = args

def props(op):
    result={}
    for p in op.get_rna_type().properties:
        if p.identifier == 'rna_type': continue
        item={'type': p.type, 'default': str(getattr(p,'default',None))}
        if p.type == 'ENUM': item['enum']=[e.identifier for e in p.enum_items]
        result[p.identifier]=item
    return result

def metrics():
    objs=list(bpy.context.scene.objects)
    meshes=[o for o in objs if o.type=='MESH']
    arms=[o for o in objs if o.type=='ARMATURE']
    return {'objects':len(objs),'meshes':len(meshes), 'vertices':sum(len(o.data.vertices) for o in meshes),
      'mesh_info':[{'name':o.name,'vertices':len(o.data.vertices),'materials':[s.material.name if s.material else None for s in o.material_slots],
        'morphs':[k.name for k in o.data.shape_keys.key_blocks if k.name != 'Basis'] if o.data.shape_keys else [],
        'vertex_groups':[g.name for g in o.vertex_groups], 'weighted_vertices':sum(1 for v in o.data.vertices if v.groups)} for o in meshes],
      'materials':sorted(m.name for m in bpy.data.materials if m.users),
      'armatures':len(arms),'bones':sum(len(o.data.bones) for o in arms),
      'bone_info':[{ 'name':b.name,'parent':b.parent.name if b.parent else None} for o in arms for b in o.data.bones],
      'actions':sorted(a.name for a in bpy.data.actions), 'action_count':len(bpy.data.actions),
      'morph_count':sum(max(0,len(o.data.shape_keys.key_blocks)-1) for o in meshes if o.data.shape_keys)}

out={'blender_version':bpy.app.version_string,'import_properties':props(bpy.ops.import_scene.gltf),'export_properties':props(bpy.ops.export_scene.gltf)}
with open(report,'w') as f: json.dump(out,f,indent=2)
try:
    for op in ('filepath',):
        assert op in out['import_properties'] and op in out['export_properties'], 'required operator option absent: '+op
    assert 'export_format' in out['export_properties'] and 'GLB' in out['export_properties']['export_format']['enum']
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    print('BLENDER IMPORT START',flush=True)
    result=bpy.ops.import_scene.gltf(filepath=source)
    assert 'FINISHED' in result, str(result)
    out['before']=metrics()
    print('BLENDER BEFORE '+json.dumps(out['before']),flush=True)
    assert out['before']['meshes'] and out['before']['armatures'] and out['before']['bones'], 'no mesh or skeleton'
    print('BLENDER EXPORT START',flush=True)
    result=bpy.ops.export_scene.gltf(filepath=output,export_format='GLB')
    assert 'FINISHED' in result and os.path.getsize(output)>0, str(result)
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    # Remove stale Blender datablocks before measuring a fresh import.
    bpy.ops.wm.read_factory_settings(use_empty=True)
    result=bpy.ops.import_scene.gltf(filepath=output)
    assert 'FINISHED' in result, str(result)
    out['after']=metrics()
    print('BLENDER AFTER '+json.dumps(out['after']),flush=True)
    for key in ('meshes','vertices','armatures','bones','action_count','morph_count'):
        if out['before'][key]!=out['after'][key]: print('PRESERVATION DIFFERENCE',key,out['before'][key],out['after'][key],flush=True)
    out['completed']=True
except BaseException as e:
    out['error']=repr(e); traceback.print_exc(); out['completed']=False
finally:
    with open(report,'w') as f: json.dump(out,f,indent=2)
if not out['completed']: sys.exit(1)
