#!/usr/bin/env python3
"""Run in Blender: blender -b -t 4 -P build_blender_scene.py -- --mesh-dir DIR --out FILE.blend"""
import argparse, json, sys, math
from pathlib import Path
import bpy
import numpy as np
from mathutils import Euler

p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--mesh-dir',required=True,type=Path)
p.add_argument('--out',required=True,type=Path)
p.add_argument('--layers',default='all')
p.add_argument('--tile',help='Optional tile x,y for a regional study scene')
a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
assert not a.out.exists(), f'Output exists: {a.out}'
manifest=json.loads((a.mesh_dir/'manifest.json').read_text())
layers=set(manifest['selected_layers']) if a.layers=='all' else set(a.layers.split(','))
assert layers <= set(manifest['selected_layers'])
tile=None if a.tile is None else [int(x) for x in a.tile.split(',')]
records=[r for r in manifest['meshes'] if r['layer'] in layers and (tile is None or r['tile']==tile)]
assert records
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.unit_settings.system='METRIC'; scene.unit_settings.scale_length=manifest['um_per_unit']*1e-6
scene['source_gds_sha256']=manifest['sha256']; scene['source_gds']=manifest['source']; scene['visualization_limitations']=manifest['limitations']
scene['source_bbox_um']=manifest['bbox_um']; scene['um_per_blender_unit']=manifest['um_per_unit']
root=bpy.data.collections.new('AUDIOGUARD drawing geometry'); scene.collection.children.link(root)
collections={}; materials={}
for r in records:
    name=r['layer']
    if name not in collections:
        c=bpy.data.collections.new(name); root.children.link(c); collections[name]=c
        m=bpy.data.materials.new(name); m.diffuse_color=(*r['color'],1); m.use_nodes=True
        node=m.node_tree.nodes.get('Principled BSDF'); node.inputs['Base Color'].default_value=(*r['color'],1)
        node.inputs['Roughness'].default_value=.42
        materials[name]=m
    with np.load(a.mesh_dir/r['file'],allow_pickle=False) as data:
        v=np.ascontiguousarray(data['vertices'],dtype=np.float32)
        f=np.ascontiguousarray(data['triangles'],dtype=np.int32)
    assert len(v)==r['vertices'] and len(f)==r['triangles']
    assert f.min()>=0 and f.max()<len(v)
    mesh=bpy.data.meshes.new(Path(r['file']).stem)
    mesh.vertices.add(len(v)); mesh.vertices.foreach_set('co',v.ravel())
    mesh.loops.add(f.size); mesh.loops.foreach_set('vertex_index',f.ravel())
    mesh.polygons.add(len(f)); mesh.polygons.foreach_set('loop_start',np.arange(0,f.size,3,dtype=np.int32)); mesh.polygons.foreach_set('loop_total',np.full(len(f),3,dtype=np.int32))
    mesh.update(calc_edges=True)
    mesh.materials.append(materials[name]); obj=bpy.data.objects.new(mesh.name,mesh); collections[name].objects.link(obj)
    obj['gds_tile']=r['tile']; obj['gds_layer']=name
    print(f'IMPORTED={obj.name} TRIANGLES={len(f)}',flush=True)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            sp=area.spaces.active; sp.shading.type='SOLID'; sp.shading.color_type='MATERIAL'
            sp.clip_start=.00001; sp.clip_end=10000
            sp.region_3d.view_rotation=Euler((math.radians(55),0,math.radians(35)),'XYZ').to_quaternion()
            sp.region_3d.view_distance=32
            sp.region_3d.view_location=(0,0,0)
            sp.region_3d.view_perspective='ORTHO'
            sp.overlay.show_floor=False
            sp.overlay.show_axis_x=False; sp.overlay.show_axis_y=False
assert len([o for o in scene.objects if o.type=='MESH'])==len(records)
a.out.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(a.out.resolve()),compress=True)
print(f'BLENDER_MESH_OBJECTS={len(records)}\nBLENDER_SCENE_SAVED={a.out}',flush=True)
