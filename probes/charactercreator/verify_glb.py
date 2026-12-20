#!/usr/bin/env python3
"""Check raw GLB manifests and sample real accessor data, including sparse data."""
import json
import math
import pathlib
import struct
import sys

COMPONENT = {5120: ('b', 1), 5121: ('B', 1), 5122: ('h', 2), 5123: ('H', 2), 5125: ('I', 4), 5126: ('f', 4)}
SIZES = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT2': 4, 'MAT3': 9, 'MAT4': 16}

class GLB:
 def __init__(self, path):
  data = pathlib.Path(path).read_bytes()
  magic, version, size = struct.unpack_from('<4sII', data)
  assert (magic, version, size) == (b'glTF', 2, len(data)), f'{path}: invalid GLB header'
  pos, chunks = 12, {}
  while pos < len(data):
   length, typ = struct.unpack_from('<I4s', data, pos); pos += 8
   chunks[typ] = data[pos:pos+length]; pos += length
  self.j = json.loads(chunks[b'JSON'])
  self.bin = chunks.get(b'BIN\0', b'')
 def name(self, section, index):
  return self.j[section][index].get('name', '')
 def values(self, idx):
  a = self.j['accessors'][idx]; count = a['count']; n = SIZES[a['type']]
  code, width = COMPONENT[a['componentType']]
  points = sorted({0, min(1,count-1), count//2, count-1}) if count else []
  def read(view, offset, fmt, num):
   v=self.j['bufferViews'][view]; assert v.get('buffer',0)==0
   return struct.unpack_from('<'+fmt*num,self.bin,v.get('byteOffset',0)+offset)
  vals = {}
  for p in points:
   if 'bufferView' in a:
    v=self.j['bufferViews'][a['bufferView']]
    vals[p]=read(a['bufferView'],a.get('byteOffset',0)+p*v.get('byteStride',n*width),code,n)
   else: vals[p]=(0,)*n
  if 'sparse' in a:
   sp=a['sparse']; ix=sp['indices']; vl=sp['values']; ic,iw=COMPONENT[ix['componentType']]
   for point in vals:
    lo,hi=0,sp['count']
    while lo < hi:
     mid=(lo+hi)//2
     key=read(ix['bufferView'],ix.get('byteOffset',0)+mid*iw,ic,1)[0]
     if key < point: lo=mid+1
     else: hi=mid
    if lo < sp['count'] and read(ix['bufferView'],ix.get('byteOffset',0)+lo*iw,ic,1)[0] == point:
     vals[point]=read(vl['bufferView'],vl.get('byteOffset',0)+lo*n*width,code,n)
  def norm(x):
   if not a.get('normalized') or code=='f': return float(x)
   return max(-1., x / {'b':127,'B':255,'h':32767,'H':65535,'I':4294967295}[code])
  return (count,a['type'], [[norm(x) for x in vals[p]] for p in points])

def close(before, after, context):
 assert before[:2] == after[:2], f'{context}: accessor shape changed: {before[:2]} vs {after[:2]}'
 for left,right in zip(before[2],after[2]):
  for a,b in zip(left,right):
   assert math.isclose(a,b,rel_tol=1e-5,abs_tol=1e-5), f'{context}: sampled value changed: {a} vs {b}'

def verify(before,after):
 a,b=GLB(before),GLB(after)
 assert 'KHR_mesh_quantization' in a.j.get('extensionsUsed',[]) and 'KHR_mesh_quantization' in a.j.get('extensionsRequired',[]), 'source does not declare quantization used and required'
 assert 'KHR_mesh_quantization' not in b.j.get('extensionsUsed',[]) and 'KHR_mesh_quantization' not in b.j.get('extensionsRequired',[]), 'quantization still declared'
 for section in ('meshes','materials','skins','animations'):
  x=sorted(z.get('name','') for z in a.j.get(section,[])); y=sorted(z.get('name','') for z in b.j.get(section,[]))
  assert x==y, f'{section} names changed: {x} vs {y}'
 meshes={x.get('name',''):x for x in b.j.get('meshes',[])}
 checks=0
 for m in a.j.get('meshes',[]):
  new=meshes[m.get('name','')]; assert len(m['primitives'])==len(new['primitives'])
  assert m.get('extras',{}).get('targetNames',[])==new.get('extras',{}).get('targetNames',[]), 'morph target names changed'
  for p,q in zip(m['primitives'],new['primitives']):
   for x,y in [(p['attributes'],q['attributes'])]+list(zip(p.get('targets',[]),q.get('targets',[]))):
    assert set(x)==set(y), f"{m.get('name')} attributes changed: {set(x)^set(y)}"
    for key in x:
     close(a.values(x[key]),b.values(y[key]),f"{m.get('name')} {key}"); checks+=1
   assert len(p.get('targets',[]))==len(q.get('targets',[])), 'morph target count changed'
   if 'indices' in p: close(a.values(p['indices']),b.values(q['indices']),'indices')
   if 'material' in p: assert a.name('materials',p['material'])==b.name('materials',q['material']), 'material changed'
 for s,t in zip(a.j.get('skins',[]),b.j.get('skins',[])):
  assert [a.name('nodes',i) for i in s['joints']]==[b.name('nodes',i) for i in t['joints']], 'joint names/order changed'
  if 'inverseBindMatrices' in s: close(a.values(s['inverseBindMatrices']),b.values(t['inverseBindMatrices']),'inverse bind matrices')
 for x,y in zip(a.j.get('animations',[]),b.j.get('animations',[])):
  assert x.get('name')==y.get('name') and len(x['channels'])==len(y['channels']), 'animation channels changed'
  for c,d in zip(x['channels'],y['channels']):
   assert c['target']['path']==d['target']['path'] and a.name('nodes',c['target']['node'])==b.name('nodes',d['target']['node']), 'animation target changed'
   sa=x['samplers'][c['sampler']]; sb=y['samplers'][d['sampler']]
   assert sa.get('interpolation','LINEAR')==sb.get('interpolation','LINEAR')
   for prop in ('input','output'): close(a.values(sa[prop]),b.values(sb[prop]),f"animation {x.get('name')} {prop}")
 print(f'COMPARE {pathlib.Path(before).name}: used/required removed; mesh/material/skin/animation manifests retained; {checks} accessors sampled')

if __name__=='__main__':
 try: verify(sys.argv[1],sys.argv[2])
 except Exception as ex:
  print(f'COMPARE ERROR {pathlib.Path(sys.argv[1]).name}: {type(ex).__name__}: {ex}',file=sys.stderr); sys.exit(1)
