"""The class bodies, staff and axe painted by gen_classes.py made solid: cut free, brightened (the model maker sees little in the dark), modelled (gen_3d.py).
Run from the project folder (ComfyUI on 127.0.0.1:8188): python tools/comfy/bodies3d.py hunter:2 staff:1 ...   <name>:<take> -> tools/_gen/m3d/cls_<name>.glb, w_<name>.glb
Then copy cls_<name>.glb to <name>.glb and run tools/rig3d.py <name>
"""
import sys; sys.path[:0]=['tools/comfy','tools']
import numpy as np, os
from PIL import Image
import sdxl, gen_3d
PICK=dict(a.split(':') for a in sys.argv[1:])
D='tools/_gen/classes/'
for n,t in PICK.items():
    c=f'{D}cut_{n}.png'; sdxl.cut_file(f'{D}{"held" if n in("staff","axe") else "body"}_{n}_{t}.png',c)
for n in PICK:
    a=np.asarray(Image.open(f'{D}cut_{n}.png').convert("RGBA")).astype(float)/255; a[...,:3]=.07+.93*a[...,:3]**.66
    Image.fromarray((a*255).clip(0,255).astype("uint8")).save(f'{D}bright_{n}.png')
    try: gen_3d.make(('w_' if n in('staff','axe') else 'cls_')+n,f'{D}bright_{n}.png',24000 if n in('staff','axe') else 40000); print('ok',n,flush=True)
    except BaseException as e: print('FAILED',n,repr(e)[:300],flush=True)
print('done')
