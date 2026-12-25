# The Phoebe icon. blender -b --factory-startup -P assets/brand/icon_blender.py -- metals OUT.png 1296 256

import bpy,sys,math
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; kind,out,res,spp=a[0],a[1],int(a[2]),int(a[3])
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.samples=spp; sc.cycles.use_denoising=True
try:
    p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='METAL'; p.get_devices()
    for d in p.devices: d.use=True
    sc.cycles.device='GPU'
except Exception as e: print('cpu',e)
sc.render.resolution_x=sc.render.resolution_y=res; sc.render.filepath=out
sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'
def mat(n,col,metal,rough,bump=0,scale=(1,1,1),coat=0,noise=60,aniso=0):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough
    b.inputs['Coat Weight'].default_value=coat; b.inputs['Anisotropic'].default_value=aniso
    if bump:
        c=t.nodes.new('ShaderNodeTexCoord'); mp=t.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=scale
        no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=noise; no.inputs['Detail'].default_value=8
        bu=t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=bump; bu.inputs['Distance'].default_value=.01
        t.links.new(c.outputs['Object'],mp.inputs[0]); t.links.new(mp.outputs[0],no.inputs['Vector']); t.links.new(no.outputs[0],bu.inputs['Height']); t.links.new(bu.outputs[0],b.inputs['Normal'])
    return m
silver=mat('silver',(.86,.87,.89),1,.17,.05,noise=9)
satin=mat('satin',(.80,.81,.83),1,.30,.10,scale=(1,60,1),noise=14)
black=mat('black',(.012,.012,.014),0,.42,.35,noise=110,coat=.15)
dark=mat('dark',(.045,.046,.05),1,.33)
floor=mat('floor',(.0035,.0035,.004),0,.75)
leather=mat('leather',(.030,.030,.033),0,.40,.45,noise=95,coat=.25)
cloth=mat('cloth',(.88,.89,.91),1,.27,.05,noise=170)
def lathe(prof,seg=360,ridge=None):
    v=[];f=[];n=len(prof)
    for i in range(seg):
        an=2*math.pi*i/seg
        for r,z,k in prof:
            rr=r-(ridge*k*(0.5-0.5*math.cos(an*84)) if ridge else 0)
            v.append((rr*math.cos(an),rr*math.sin(an),z))
    for i in range(seg):
        j=(i+1)%seg
        for q in range(n-1): f.append((i*n+q,j*n+q,j*n+q+1,i*n+q+1))
    v+= [(0,0,prof[0][1]),(0,0,prof[-1][1])]; b=len(v)-2
    for i in range(seg):
        j=(i+1)%seg; f.append((b,j*n,i*n)); f.append((b+1,i*n+n-1,j*n+n-1))
    m=bpy.data.meshes.new('l'); m.from_pydata(v,[],f); m.update(); o=bpy.data.objects.new('l',m); sc.collection.objects.link(o)
    for p in m.polygons: p.use_smooth=abs(p.normal.z)<.985
    return o
def coin(z,x=0,y=0,rot=0,mt=silver,h=.27,tilt=(0,0)):
    # raised rim, soft shoulders, reeded edge
    p=[(.0,.035,0),(.80,0.035,0),(.84,.03,0),(.86,.008,0),(.90,0,0),(.965,0,0),(.99,.012,0),(1.0,.035,.3),(1.0,.05,1),(1.0,h-.05,1),(1.0,h-.035,.3),(.99,h-.012,0),(.965,h,0),(.90,h,0),(.86,h-.008,0),(.84,h-.03,0),(.80,h-.045,0),(.655,h-.045,0),(.645,h-.030,0),(.0,h-.030,0)]
    o=lathe(p,1680,.030); o.location=(x,y,z); o.rotation_euler=(tilt[0],tilt[1],rot); o.data.materials.append(mt); return o
def slab(w,d,h,r,bev,mt,loc=(0,0,0),rot=(0,0,0)):
    pts=[]
    for cx,cy,s in((w/2-r,d/2-r,0),(-w/2+r,d/2-r,90),(-w/2+r,-d/2+r,180),(w/2-r,-d/2+r,270)):
        for i in range(25):
            an=math.radians(s+i*90/24); pts.append((cx+r*math.cos(an),cy+r*math.sin(an)))
    n=len(pts); v=[(x,y,-h/2) for x,y in pts]+[(x,y,h/2) for x,y in pts]
    f=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    m=bpy.data.meshes.new('s'); m.from_pydata(v,[],f); m.update(); o=bpy.data.objects.new('s',m); sc.collection.objects.link(o)
    b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=8; b.limit_method='ANGLE'; b.angle_limit=math.radians(40)
    for p in m.polygons: p.use_smooth=True
    o.modifiers.new('w','WEIGHTED_NORMAL'); o.data.materials.append(mt); o.location=loc; o.rotation_euler=rot; return o
def area(loc,size,power,target=(0,0,.3),sy=None):
    l=bpy.data.lights.new('a','AREA'); l.energy=power; l.size=size; 
    if sy: l.shape='RECTANGLE'; l.size_y=sy
    o=bpy.data.objects.new('a',l); sc.collection.objects.link(o); o.location=loc
    o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); return o
def cam(loc,target,lens):
    c=bpy.data.cameras.new('c'); c.lens=lens; o=bpy.data.objects.new('c',c); sc.collection.objects.link(o); o.location=loc
    o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); sc.camera=o
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.012,.013,.015,1)
def hexc(h):
    f=lambda c:(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4); return tuple(f(int(h[i:i+2],16)/255) for i in(0,2,4))
slab(40,40,.1,.5,.01,mat('fl',(.0025,.0025,.003),0,.80),(0,0,-.05))
M=lambda n,h,ro=.50: mat(n,hexc(h),1,ro,.12,noise=260)
sets={'app':[M('a','4E9A48'),M('b','8FD45E'),M('c','CBF59B')],'two':[M('a','C3F08F'),M('b','5A5E68'),M('c','C3F08F')],'metals':[M('a','CF8464'),M('b','CDD0D6'),M('c','EDBE68')]}[kind]
for (z,x,y,t),m in zip(((0,0,0,.1),(.345,.13,-.06,.5),(.69,-.05,.02,.9)),sets): coin(z,x,y,t,mt=m,h=.34)
def tint(o,h): o.data.color=hexc(h); return o
area((-2.6,7.5,5.6),6.0,430,(0,0,.9),sy=2.2)
area((-4.2,-4.6,3.0),3.4,640); area((4.0,-3.0,1.8),1.6,260,sy=3.5); area((.8,-7,1.2),4.0,170,sy=1.2)
w.node_tree.nodes['Background'].inputs[0].default_value=(.05,.052,.06,1)
cam((0,-8.2,4.3),(0.03,0,.42),104*1.06*72/108)
bpy.ops.render.render(write_still=True)
