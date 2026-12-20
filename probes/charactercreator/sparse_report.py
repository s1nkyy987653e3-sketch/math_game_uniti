#!/usr/bin/env python3
"""Report all sparse index views and the exact size check in Godot 4.8."""
import json
import pathlib
import struct
import sys

p=pathlib.Path(sys.argv[1]); data=p.read_bytes()
magic,version,total=struct.unpack_from('<4sII',data)
assert (magic,version,total)==(b'glTF',2,len(data)), 'invalid GLB header'
length,chunk=struct.unpack_from('<I4s',data,12)
assert chunk==b'JSON'
g=json.loads(data[20:20+length])
width={5121:1,5123:2,5125:4}
entries=[]
for index, accessor in enumerate(g.get('accessors',[])):
 sparse=accessor.get('sparse')
 if not sparse: continue
 indices=sparse['indices']; values=sparse['values']; vi=indices['bufferView']; vv=values['bufferView']; view=g['bufferViews'][vi]; valueview=g['bufferViews'][vv]
 t=indices['componentType']; count=sparse['count']; offset=indices.get('byteOffset',0)
 end=offset+count*width[t]
 entries.append({'accessor_index':index,'accessor_component_type':accessor['componentType'],'accessor_count':accessor['count'],
  'sparse_count':count,'indices_component_type':t,'indices_component_bytes':width[t],
  'indices_buffer_view':vi,'indices_offset':offset,'buffer_index':view.get('buffer',0),
  'buffer_byte_length':g['buffers'][view.get('buffer',0)]['byteLength'],
  'indices_buffer_view_offset':view.get('byteOffset',0),'indices_buffer_view_length':view['byteLength'],
  'indices_expected_end':end,'indices_end_fits_view':end<=view['byteLength'],
  'godot_exact_size_mismatch':end!=view['byteLength'],
  'values_buffer_view':vv,'values_offset':values.get('byteOffset',0),
  'values_buffer_view_offset':valueview.get('byteOffset',0),'values_buffer_view_length':valueview['byteLength']})
result={'file':p.name,'extensionsUsed':g.get('extensionsUsed',[]),'extensionsRequired':g.get('extensionsRequired',[]),
 'sparse_count':len(entries),'godot_exact_size_mismatch_count':sum(e['godot_exact_size_mismatch'] for e in entries),'accessors':entries}
pathlib.Path(sys.argv[2]).write_text(json.dumps(result,indent=2))
print(f"{p.name}: sparse accessors={len(entries)}; Godot exact-size mismatches={result['godot_exact_size_mismatch_count']}")
