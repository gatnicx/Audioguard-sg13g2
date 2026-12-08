#!/usr/bin/env python3
"""Export full-die GDS drawing-layer meshes in bounded spatial batches.
Run in the existing KLayout Python environment. No original layout writes.
"""
import argparse, hashlib, json, math
from array import array
from pathlib import Path

# GDS layer, datatype, bottom/top Z in nm, RGB; supplied visualization stack.
STACK = {
    'Activ': (1,0,0,400,(.20,.75,.25)),
    'GatPoly': (5,0,402.5,562.5,(.20,.65,.90)),
    'ContactActive': (6,0,400,1040,(.70,.70,.70)),
    'ContactPoly': (6,0,562.5,1040,(.70,.70,.70)),
    'Metal1': (8,0,1040,1460,(.85,.48,.12)),
    'Via1': (19,0,1460,2000,(.75,.75,.75)),
    'Metal2': (10,0,2000,2490,(.15,.65,.85)),
    'Via2': (29,0,2490,3030,(.75,.75,.75)),
    'Metal3': (30,0,3030,3520,(.85,.72,.15)),
    'Via3': (49,0,3520,4060,(.75,.75,.75)),
    'Metal4': (50,0,4060,4550,(.55,.35,.85)),
    'Via4': (66,0,4550,5090,(.75,.75,.75)),
    'Metal5': (67,0,5090,5580,(.90,.35,.18)),
    'TopVia1': (125,0,5580,6430,(.75,.75,.75)),
    'TopMetal1': (126,0,6430,8430,(.95,.65,.12)),
    'TopVia2': (133,0,8430,11230,(.75,.75,.75)),
    'TopMetal2': (134,0,11230,14230,(.70,.78,.85)),
}
UM_PER_UNIT = 100.0

def sha(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f,'sha256').hexdigest()

def signed_area2(points):
    return sum(x*v-y*u for (x,y),(u,v) in zip(points, points[1:]+points[:1]))

def prism(points, bottom, top, cx, cy, scale, vertices, triangles):
    # Trapezoid caps are convex. Orient CCW, remove collinear vertices.
    points = list(dict.fromkeys(points))
    if len(points)<3: return 0
    a2 = signed_area2(points)
    if not a2: return 0
    if a2<0: points.reverse(); a2=-a2
    clean=[]
    for i,p in enumerate(points):
        a=points[i-1]; b=points[(i+1)%len(points)]
        if (p[0]-a[0])*(b[1]-p[1]) != (p[1]-a[1])*(b[0]-p[0]):
            clean.append(p)
    points=clean; n=len(points)
    if n<3: return 0
    assert all((points[i][0]-points[i-1][0])*(points[(i+1)%n][1]-points[i][1])-(points[i][1]-points[i-1][1])*(points[(i+1)%n][0]-points[i][0])>0 for i in range(n)), 'Non-convex decomposition piece'
    base=len(vertices)//3
    for z in (bottom,top):
        for x,y in points:
            vertices.extend(((x-cx)*scale,(y-cy)*scale,z))
    for i in range(1,n-1):
        triangles.extend((base,base+i+1,base+i,base+n,base+n+i,base+n+i+1))
    for i in range(n):
        j=(i+1)%n
        triangles.extend((base+i,base+j,base+n+j,base+i,base+n+j,base+n+i))
    return a2

def main():
    import numpy as np
    import klayout.db as kdb
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--gds',required=True,type=Path)
    p.add_argument('--out',required=True,type=Path)
    p.add_argument('--top',default='audioguard_chip')
    p.add_argument('--tile-um',type=float,default=250)
    p.add_argument('--layers',default='all',help='all or comma-separated stack names')
    args=p.parse_args()
    assert args.tile_um>0
    selected=list(STACK) if args.layers=='all' else args.layers.split(',')
    assert selected and len(set(selected))==len(selected) and all(n in STACK for n in selected)
    args.out.mkdir(parents=True,exist_ok=True)
    assert not any(args.out.iterdir()), 'Output directory must be empty'
    before=sha(args.gds)
    layout=kdb.Layout(); layout.read(str(args.gds)); top=layout.cell(args.top)
    assert top is not None
    bbox=top.bbox(); dbu=layout.dbu; step=round(args.tile_um/dbu); assert step>0
    cx=(bbox.left+bbox.right)/2; cy=(bbox.bottom+bbox.top)/2
    scale=dbu/UM_PER_UNIT
    print(f'TOP={args.top} DBU_UM={dbu} DIE_UM={bbox.width()*dbu}x{bbox.height()*dbu}',flush=True)
    print('SOURCE_LAYER_INVENTORY=' + ','.join(f'{i.layer}/{i.datatype}' for i in layout.layer_infos()),flush=True)
    records=[]; stats={n:{'pieces':0,'triangles':0,'clipped_area_um2':0.0,'mesh_footprint_area_um2':0.0} for n in selected}
    for tx,x in enumerate(range(bbox.left,bbox.right,step)):
        for ty,y in enumerate(range(bbox.bottom,bbox.top,step)):
            box=kdb.Box(x,y,min(x+step,bbox.right),min(y+step,bbox.top))
            def region(layer,dt):
                idx=layout.find_layer(layer,dt)
                if idx is None or idx<0: return kdb.Region()
                r=kdb.Region(top.begin_shapes_rec_overlapping(idx,box)) & kdb.Region(box)
                r.merge(); return r
            for name in selected:
                l,d,z0,z1,color=STACK[name]
                r=region(l,d)
                if name=='ContactActive': r=r-region(5,0)
                elif name=='ContactPoly': r=r&region(5,0)
                if r.is_empty(): continue
                area=r.area()*dbu**2
                parts=r.decompose_trapezoids_to_region()
                verts=array('f'); tris=array('I'); pieces=0; area2=0
                for poly in parts.each():
                    assert poly.holes()==0, 'Unexpected hole in trapezoid'
                    points=[(q.x,q.y) for q in poly.each_point_hull()]
                    a=prism(points,z0/1000/UM_PER_UNIT,z1/1000/UM_PER_UNIT,cx,cy,scale,verts,tris)
                    if a: pieces+=1; area2+=a
                if not pieces: raise RuntimeError(f'Empty decomposition for {name} at {tx},{ty}')
                mesh_area=area2*dbu**2/2
                filename=f'{name}__{tx:03d}_{ty:03d}.npz'
                vv=np.asarray(verts,dtype=np.float32).reshape(-1,3)
                ff=np.asarray(tris,dtype=np.int32).reshape(-1,3)
                np.savez(args.out/filename,vertices=vv,triangles=ff)
                records.append({'file':filename,'layer':name,'tile':[tx,ty],'vertices':len(vv),'triangles':len(ff),'color':color,'clipped_area_um2':area,'mesh_footprint_area_um2':mesh_area})
                s=stats[name]; s['pieces']+=pieces; s['triangles']+=len(ff); s['clipped_area_um2']+=area; s['mesh_footprint_area_um2']+=mesh_area
            print(f'TILE_COMPLETE={tx},{ty} FILES={len(records)}',flush=True)
    assert records, 'No selected geometry'
    assert sha(args.gds)==before, 'Source GDS changed during export'
    manifest={'source':args.gds.name,'sha256':before,'top':args.top,'dbu_um':dbu,'bbox_um':[v*dbu for v in (bbox.left,bbox.bottom,bbox.right,bbox.top)],'um_per_unit':UM_PER_UNIT,'tile_um':args.tile_um,'selected_layers':selected,'layer_stack':{n:STACK[n] for n in selected},'statistics':stats,'meshes':records,'limitations':'Selected drawing datatypes only; clipped/decomposed visualization meshes; internal prism/tile boundaries; no signoff or watertight union; no density fill or process markers unless explicitly modeled.'}
    (args.out/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    for n,s in stats.items():
        print(n,json.dumps(s),flush=True)
    print(f'MESH_BATCHES={len(records)} TRIANGLES={sum(r["triangles"] for r in records)}')
    print('SOURCE_GDS_UNCHANGED=PASS\nFULL_DIE_MESH_EXPORT=COMPLETED')

if __name__=='__main__': main()
