"""Haven reading lounge proposal. Metres, +Y towards the backrest."""
import bpy, math, random, sys
from math import sin, cos, pi, copysign
from mathutils import Vector as V, Euler
from pathlib import Path
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(75)
palette={}
for key,h in dict(Tweed='a09083',Edge='847367',Wheat='ecd0a1',Spice='a95134',Walnut='93603e',Oak='ab754a',Feet='66402b',Cream='fff0d8',Wine='73362c',Rust='a3573e',Flax='dfa775',Rug='c7a887',Page='dfca9d',Book='435956',Leather='803e31',Light='ffd792',Stem='656939',Gold='c99045',Basket='b18359',Tea='492b1e').items():
    mat=bpy.data.materials.new(key)
    mat.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(h))+(1,)
    bs=mat.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=mat.diffuse_color
    bs.inputs['Roughness'].default_value=.82 if key not in ('Cream','Gold','Tea') else .31
    palette[key]=mat

def surface(name,rows,color,wrap=True):
    n=len(rows[0])
    faces=[]
    for j in range(len(rows)-1):
        for k in range(n if wrap else n-1):
            a=j*n+k
            b=j*n+(k+1)%n
            faces.append((a,b,b+n,a+n))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([p for r in rows for p in r],[],faces)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(palette[color])
    for f in mesh.polygons:
        f.use_smooth=True
    return obj

def cord(name,points,r,color):
    c=bpy.data.curves.new(name,'CURVE')
    c.dimensions='3D'
    c.bevel_depth=r
    c.bevel_resolution=2
    s=c.splines.new('POLY')
    s.points.add(len(points)-1)
    for p,v in zip(s.points,points):
        p.co=(*v,1)
    obj=bpy.data.objects.new(name,c)
    bpy.context.collection.objects.link(obj)
    c.materials.append(palette[color])

def power(x,e):
    return copysign(abs(x)**e,x)

def soft(name,p,size,color,e=.33,rot=(0,0,0),seam=False):
    w,d,h=[x/2 for x in size]
    matrix=Euler(rot).to_matrix()
    def pt(u,v):
        x=power(cos(u)*cos(v),e)
        y=power(sin(u)*cos(v),e)
        z=power(sin(v),e)
        return V(p)+matrix@V((w*x,d*y,h*z))
    surface(name,[[pt(i*pi/32,pi*(j/38-.5)) for i in range(64)] for j in range(39)],color)
    if seam:
        cord(name+' piping',[pt(i*pi/64,0) for i in range(129)],.002,'Edge')

def lathe(name,p,profile,color,ratio=1,n=64):
    return surface(name,[[V(p)+V((r*cos(i*2*pi/n),ratio*r*sin(i*2*pi/n),z)) for i in range(n)] for z,r in profile],color)

def disc(name,p,r,h,c,ratio=1):
    b=min(h*.2,.006,r*.18)
    return lathe(name,p,[(0,0),(0,r-b),(b*.25,r-b*.25),(b,r),(h-b,r),(h-b*.25,r-b*.25),(h,r-b),(h,0)],c,ratio,112)

def foot(p,q,r1,r2):
    v=V(q)-V(p)
    obj=lathe('Tapered leg',(0,0,0),[(0,0),(0,r1),(v.length,r2),(v.length,0)],'Feet')
    obj.location=p
    obj.rotation_euler=v.to_track_quat('Z','Y').to_euler()

cafe = "--cafe" in sys.argv
# Rounded two-seat settee
for s in [-1,1]:
    for t in [-1,1]:
        foot((s*.606,t*.315,.016),(s*.586,t*.302,.166),.028,.043)
    soft('Rolled arm',(s*.647,.012,.4),(.198,.89,.557),'Tweed',.41,(-.06,0,0))
soft('Rail',(0,0,.172),(1.418,.855,.145),'Edge',.3)
soft('Back frame',(0,.329,.442),(1.427,.24,.64),'Tweed',.42,(-.12,0,0))
soft('Feather back',(0,.232,.657),(1.273,.259,.499),'Tweed',.47,(-.19,0,0))
soft('Seat',(0,-.102,.34),(1.176,.708,.237),'Tweed',.33,seam=True)
for x,w,h,c,ang in [(-.292,.432,.346,'Wheat',-.14),(.014,.312,.29,'Spice',.14)]:
    soft('Pillow',(x,.012,.46+h*.43),(w,.188,h),c,.58,(-.33,ang,.03))
cord('Diamond', [(-.296+.04*power(cos(i*pi/32),1.6),-.091+.014*sin(i*pi/32),.61+.039*power(sin(i*pi/32),1.6)) for i in range(65)],.0036,'Wine')

# Woven plaid over seat and arm. Stripes follow the folds.
def throw(u,v):
    x=.19+.53*u
    a=min(1,max(0,(u-.61)/.27))
    height=.483+.224*a*a*(3-2*a)
    height+=.009*sin(28*u+3*v)+.004*sin(62*u+2*v)+.012*sin(10*u+v)
    if v<.61:
        return (x,.03-v*.74,height+.018*(1-v/.61)**3)
    t=(v-.61)/.39
    return (x+.015*t*sin(7*u),-.442-.066*sin(min(t*4,pi/2))-.012*sin(31*u)*t,height-.172*t**1.5)
cloth=surface('Plaid',[[throw(i/96,j/128) for i in range(97)] for j in range(129)],'Wine',False)
cloth.data.flip_normals()
for c in ['Rust','Flax','Wheat']:
    cloth.data.materials.append(palette[c])
for f in cloth.data.polygons:
    j,i=divmod(f.index,96)
    a,b=i%24,j%32
    f.material_index=3 if a<5 and b<6 else 2 if a<5 or b<6 else 1 if a<11 or b<15 else 0
for i in range(68):
    p=V(throw(i/67,1))
    cord('Fringe',[p,p+V((.003,-.005,-.027)),p+V((random.uniform(-.009,.009),-.008,-random.uniform(.049,.068)))],.0024,'Flax')

if cafe:
    # Keep the arm profiles, blanket weave and pillow sizes while extending the seat.
    for o in bpy.context.scene.objects:
        if o.name.startswith(('Rail','Seat','Back frame','Feather back')):
            o.scale.x=1.25
        else:
            o.location.x+=.15 if o.name.startswith(('Plaid','Fringe','Rolled arm.001')) or o.location.x>0 else -.15
# Coffee table and rug
disc('Wool rug',(0,-.576,.002),1.15,.016,'Rug')
for r in [1.105,1.113]:
    cord('Rug binding',[(r*cos(i*pi/128),-.576+r*sin(i*pi/128),.018) for i in range(257)],.002,'Wheat')
y=-1.112
disc('Oak top',(0,y,.344),.475,.046,'Oak',.79)
disc('Lower shelf',(0,y,.113),.382,.027,'Walnut',.79)
for s in [-1,1]:
    for t in [-1,1]:
        foot((s*.325,y+t*.256,.018),(s*.278,y+t*.209,.352),.025,.042)
def book(x,dy,z,c,angle):
    for dz,h,mat in [(.002,.004,c),(.018,.028,'Page'),(.034,.004,c)]:
        soft('Volume',(x,y+dy,z+dz),(.181,.127,h),mat,.12,(0,0,angle))
for i in range(2):
    book(-.266,-.024,.39+i*.036,['Leather','Book'][i],.11-i*.21)
    book(.124,-.054,.14+i*.036,['Book','Leather'][i],-.1)
soft('Basket',(-.113,y-.061,.19),(.192,.151,.098),'Basket',.18)
for j in range(6):
    soft('Wicker',(-.113,y-.061,.15+j*.014),(.195,.154,.008),'Walnut',.2)
soft('Linen lid',(-.113,y-.061,.239),(.204,.164,.027),'Rug',.24)
lathe('Porcelain',(-.13,y+.106,.39),[(0,0),(0,.042),(.01,.055),(.121,.055),(.147,.048),(.159,.031),(.18,.029),(.184,.033),(.184,.026),(.151,.024)],'Cream')
for j in range(11):
    a=j*2.4
    p=V((-.13,y+.106,.55))
    v=V((.121*cos(a),.083*sin(a),.123+random.random()*.15))
    cord('Sprig',[p,p+v*.42+V((-.012,0,.022)),p+v],.0013,'Stem')
    for i in range(5):
        u=i*pi*.4
        soft('Petal',p+v+V((.009*cos(u),0,.009*sin(u))),(.012,.008,.015),'Cream',1,(0,-u,0))
    soft('Pollen',p+v,(.012,.013,.012),'Gold',1)
disc('Coaster',(.226,y-.036,.39),.073,.008,'Walnut')
lathe('Mug',(.226,y-.036,.398),[(0,0),(0,.036),(.009,.044),(.096,.045),(.098,.043),(.097,.04),(.01,.038),(.01,0)],'Cream')
disc('Coffee',(.226,y-.036,.478),.04,.002,'Tea')
cord('Handle',[(.263+.032*sin(i*pi/24),y-.036,.447+.029*cos(i*pi/24)) for i in range(25)],.006,'Cream')
disc('Lamp base',(.098,y+.127,.39),.069,.016,'Walnut')
disc('Stem',(.098,y+.127,.406),.014,.103,'Gold')
lathe('Mushroom',(.098,y+.127,.494),[(0,0),(0,.078),(.006,.08),(.047,.072),(.074,.055),(.086,.03),(.088,0)],'Light')
disc('Candle base',(-.032,y-.158,.39),.061,.016,'Walnut')
disc('Lantern',(-.032,y-.158,.406),.054,.132,'Cream')
for j in range(9):
    a=2*pi*j/9
    for i in range(5):
        u=i*2*pi/5
        rr=.054
        s=.016*cos(u)
        soft('Leaf',(-.032+rr*cos(a)-s*sin(a),y-.158+rr*sin(a)+s*cos(a),.469+.021*sin(u)),(.009,.010,.025),'Light',1,(-u,0,a))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.convert(target='MESH')
if cafe:
    # Godot +X points east and -Z towards the glazing.
    for obj in list(bpy.context.scene.objects):
        obj.location.x=5.16-obj.location.x
        obj.location.y=-obj.location.y
        obj.rotation_euler.z+=pi
    from runpy import run_path
    run_path(str(root/'tools/cafe_joinery.py'), init_globals=globals())
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.convert(target='MESH')
    # Batch small fittings by material to keep draw calls bounded.
    for mat in palette.values():
        pieces=[o for o in bpy.context.scene.objects if len(o.data.materials)==1 and o.data.materials[0]==mat]
        if not pieces: continue
        bpy.ops.object.select_all(action='DESELECT')
        for obj in pieces: obj.select_set(True)
        bpy.context.view_layer.objects.active=pieces[0]
        if len(pieces)>1: bpy.ops.object.join()
        pieces[0].name='Cafe_'+mat.name
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/source/window_cafe.blend'))
    bpy.ops.export_scene.gltf(filepath=str(root/'game/assets/window_cafe.glb'),export_animations=False)
else:
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/source/lounge_study.blend'))
    bpy.ops.export_scene.gltf(filepath=str(root/'_local/lounge.glb'),export_animations=False)
