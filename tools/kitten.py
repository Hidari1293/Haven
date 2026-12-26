"""Run with the portable Blender in factory startup, from the project root."""
import bpy, random, math
from math import pi, sin, cos
from mathutils import Vector as V
from pathlib import Path

root = Path(__file__).resolve().parents[1]
random.seed(17)
bpy.ops.wm.read_factory_settings(use_empty=True)
arm = bpy.data.armatures.new("Kitten")
rig = bpy.data.objects.new("KittenRig", arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.show_in_front = True
bpy.ops.object.mode_set(mode='EDIT')

def bone(name, point, parent=None):
    b = arm.edit_bones.new(name)
    b.head = point
    b.tail = V(point) + V((0,0,.022))
    if parent:
        b.parent = arm.edit_bones[parent]

bone("Spine",(0,0,.16))
bone("Head",(0,-.113,.19),"Spine")
for s,side in [(-1,"L"),(1,"R")]:
    bone("Ear"+side,(s*.05,-.158,.279),"Head")
    bone("Eye"+side,(s*.034,-.229,.247),"Head")
    for leg,y in [('Fore',-.106),('Hind',.137)]:
        key=leg+side
        bone(key,(s*.044,y,.186),"Spine")
        bone(key+"Knee",(s*.044,y+(.014 if leg=='Fore' else -.033),.116),key)
        bone(key+"Hock",(s*.044,y+(.001 if leg=='Fore' else .017),.057),key+"Knee")
        bone(key+"Paw",(s*.044,y,.025),key+"Hock")

def tail(t):
    return V((.068*sin(pi*t*.8),.173+.187*t+.046*sin(pi*t),.185+.152*t-.036*sin(2*pi*t)-.021*t**8))

for i in range(8):
    bone("Tail"+str(i),tail(i/8),"Spine" if not i else "Tail"+str(i-1))
bpy.ops.object.mode_set(mode='OBJECT')
verts,faces,colors,groups=[],[],[],{}
materials=[]
for name,h in zip(['Ivory','Biscuit','Blush','Ink','Ocean','Sky','Glint','Rose','Honey','Snow'],
                  ['fff2de','fce5c9','efa59d','171924','305575','6493ae','ffffff','cf7b74','dba87d','fffaf3']):
    m=bpy.data.materials.new(name)
    m.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(h))+(1,)
    m.roughness=.18 if 3<=len(materials)<=6 else .84
    shader=m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=m.diffuse_color
    shader.inputs["Roughness"].default_value=m.roughness
    materials.append(m)

def ring_mesh(key,rows,color):
    n=len(rows[0])
    start=len(verts)
    for row in rows:
        verts.extend(row)
    groups.setdefault(key,[]).extend(range(start,len(verts)))
    for j in range(len(rows)-1):
        for i in range(n):
            a=start+j*n+i
            b=start+j*n+(i+1)%n
            faces.append((a,b,b+n,a+n))
            colors.append(color)

def tube(key,points,radii,color=0,n=9):
    pts=list(map(V,points))
    rows=[]
    for i,(p,r) in enumerate(zip(pts,radii)):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        axis=V((1,0,0)) if abs(d.x)<.9 else V((0,1,0))
        a=d.cross(axis).normalized()
        b=d.cross(a)
        rows.append([p+r*(a*cos(2*pi*k/n)+b*sin(2*pi*k/n)) for k in range(n)])
    ring_mesh(key,rows,color)

coat={}
def strand(key,p,d,flow,length,color):
    # Tapered, curved filaments, with shading normals following the undercoat.
    start=len(verts)
    tangent=flow-d*d.dot(flow)
    if tangent.length < .001:
        return
    tangent.normalize()
    side=d.cross(tangent)
    bend=random.uniform(-.115,.115)
    w=random.uniform(.00016,.00037)
    axis=(side+d*random.uniform(-.7,.7)).normalized()*w
    mid=p+(d*.36+tangent*.41+side*bend*.24)*length
    end=p+(d*.47+tangent*.87+side*bend+V((0,0,-min(.22,length*3))))*length
    base=p-d*.0007
    verts.extend([base-axis,base+axis,mid-axis*.64,mid+axis*.64,end])
    groups.setdefault(key,[]).extend(range(start,start+5))
    faces.extend([(start+1,start,start+2,start+3),(start+3,start+2,start+4)])
    colors.extend([color,color])
    for i in range(start,start+5):
        coat[i]=(d+side*bend*.55).normalized()
    # Dense down under each long guard hair. Offset the roots across the grain.
    if length>.012:
        for sign in [-1,1]:
            offset=side*(sign*random.uniform(.0004,.0022))
            root=p+offset-d*.00035
            tip=p+offset+(d*.33+tangent*.59+side*bend)*length*random.uniform(.79,1.19)
            width=side*random.uniform(.00052,.00087)
            idx=len(verts)
            verts.extend([root+width,root-width,tip])
            groups[key].extend(range(idx,idx+3))
            faces.append((idx,idx+1,idx+2))
            colors.append(color)
            for k in range(idx,idx+3):
                coat[k]=d

def oval(key,pos,size,color=0,fur=0,n=24):
    pos=V(pos)
    def surface(u,v):
        return V((cos(u)*cos(v),sin(u)*cos(v),sin(v)))
    ring_mesh(key,[[pos+V(size)*surface(2*pi*i/n,pi*(j/(n//2)-.5))
                    for i in range(n)] for j in range(n//2+1)],color)
    for _ in range(fur*12):
        d=surface(random.random()*2*pi,math.asin(random.uniform(-1,1)))
        p=pos+V(size)*d
        normal=V([a/b for a,b in zip(d,size)]).normalized()
        length=random.uniform(.012,.031)
        flow=V((d.x*.25,.86,-.75))
        if key=="Head":
            flow=V((d.x*1.3,.75,.8 if d.z>.28 else -.62))
            length*=.24+1.77*min(1,abs(d.x)**3+max(0,d.y))*(1-max(0,d.z))
            if d.y<-.62 and abs(abs(p.x)-.034)<.023 and abs(p.z-.245)<.02:
                continue
        elif key.startswith("Tail"):
            flow=V((.3,.34,.95))
            length*=1.3
        elif key!="Spine":
            flow=V((0,.14,-1))
            length*=.45
        elif pos.y<0:
            flow=V((d.x*.5,-.18,-1))
            length*=2.02
        strand(key,p,normal,flow,length,random.choice([color,color,color,0,9]))

def loft(key,sections,x=0,body=False):
    # Cubic sections (axis, centre, half width, half depth), in metres.
    rows=[]
    for j in range((len(sections)-1)*5+1):
        i=min(j//5,len(sections)-2)
        t=j/5-i
        a,b,c,d=[V(sections[max(0,min(k,len(sections)-1))]) for k in (i-1,i,i+1,i+2)]
        z,y,w,h=(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t*t*t)*.5
        row=[]
        for k in range(32):
            u=2*pi*k/32
            v=V((x+w*cos(u),y+h*sin(u),z))
            row.append(V((v.x,v.z,v.y)) if body else v)
        rows.append(row[::-1] if body else row)

    start=len(verts)
    ring_mesh(key,rows,0)
    if not body:
        groups[key]=[idx for idx in groups[key] if idx<start]
    def joint(p):
        return key if body or p.z>.116 else key+("Knee" if p.z>.057 else "Hock")
    for j,row in enumerate(rows):
        for k,p in enumerate(row):
            if not body:
                groups.setdefault(joint(p),[]).append(start+j*32+k)
            if j==0 or j==len(rows)-1:
                continue
            n=(row[(k+1)%32]-row[k-1]).cross(rows[j+1][k]-rows[j-1][k]).normalized()
            flow=V((n.x*.18,.69,-.93)) if body else V((0,.18,-1))
            for _ in range(10 if body else 3):
                q=p.lerp(row[(k+1)%32],random.random()).lerp(rows[j+1][k],random.random()*.65)
                length=random.uniform(.03,.052) if body else random.uniform(.009,.020)*min(1.85,q.z*17)
                strand(joint(q),q,n,flow,length,random.choice([0,0,0,9]))

# Shoulder, deep rib cage, tucked flank and rounded pelvis.
loft("Spine",[(-.165,.189,.002,.002),(-.144,.181,.045,.058),(-.104,.177,.061,.077),
              (-.053,.171,.066,.075),(.006,.17,.065,.069),(.077,.179,.056,.059),
              (.13,.181,.065,.067),(.166,.18,.05,.056),(.19,.18,.002,.002)],body=True)
oval("Spine",(0,-.126,.208),(.063,.074,.080),0,830)
head_start=len(verts)
oval("Head",(0,-.158,.242),(.096,.085,.078),0,1080,48)
for s,side in [(-1,"L"),(1,"R")]:
    ear="Ear"+side
    rows=[]
    for j in range(26):
        t=j/25
        w=.044*(1-t)**.76
        row=[]
        for i in range(48):
            u=i*pi/24
            x=cos(u)
            y=sin(u)*.58+max(0,-sin(u))**6*.37
            point=V((s*(.055+.042*t)+w*x,-.164+.014*t+w*(y+s*x*.23),.271+.087*t))
            row.append(point)
            if i>=24 and j<24:
                for _ in range(3):
                    strand(ear,point,V((0,-1,0)),V((-s,.2,.9)),random.uniform(.003,.013),0)
        rows.append(row)
    ring_mesh(ear,rows,1)
    for j in range(5,22):
        for i in range(30,42):
            colors[-1200+j*48+i]=2
    eye="Eye"+side
    first=len(verts)
    for y,z,r,c in [(-.231,.247,.020,3),(-.232,.246,.0189,4),(-.233,.245,.0178,5),
                    (-.236,.246,.0137,3),(-.242,.253,.00225,6),(-.242,.241,.00085,6)]:
        oval(eye,(s*.034+(-.005 if c==6 else 0),y,z),(r,r*.49,r*(1.1 if c==3 and r<.015 else .92)),c,0,32)
    for v in verts[first:]:
        v.y+=.001+s*.38*(v.x-s*.034)
        v.z+=s*.095*(v.x-s*.034)
    # Upper lid follows the eye dome, with a fine dark lash line.
    lid=[]
    for j in range(17):
        u=pi*j/16
        lid.append((s*(.034+.020*cos(u)),-.233+.0076*cos(u),.246+.017*sin(u)+.002*cos(u)))
    tube(eye,lid,[.0002+.0007*sin(pi*j/16) for j in range(17)],3,8)
    oval("Head",(s*.012,-.234,.219),(.026,.014,.016),9,38)
    tube("Head",[(0,-.249,.219),(s*.008,-.249,.215),(s*.014,-.248,.216)],[.0006,.00055,.0001],7)
    for j in range(4):
        tube("Head",[(s*.023,-.247,.221-j*.003),(s*.066,-.254,.226-j*.006),
                     (s*(.108+j*.004),-.245,.233-j*.012)],[.00032,.00018,.00002],9,6)
oval("Head",(0,-.227,.207),(.023,.017,.012),9)
ring_mesh("Head",[[(w*cos(i*pi/16),-.249+.004*sin(i*pi/16),z) for i in range(32)]
                  for w,z in [(0,.218),(.004,.22),(.008,.226),(.007,.228),(0,.229)]],7)
# Shape a shorter feline skull with projecting muzzle, lifted above the scapulae.
def skull(v):
    v.x*=.85
    v.y=-.191+(v.y+.158)*.86-.008*max(0,min(1,(.24-v.z)/.025))
    v.z=.261+(v.z-.242)*.91
for i in range(head_start,len(verts)):
    verts[i]=V(verts[i])
    skull(verts[i])
bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode="EDIT")
for name in ["Head","EyeL","EyeR","EarL","EarR"]:
    b=arm.edit_bones[name]
    point=b.head.copy()
    skull(point)
    b.head=point
    b.tail=point+V((0,0,.022))
bpy.ops.object.mode_set(mode="OBJECT")
for s,side in [(-1,"L"),(1,"R")]:
    for leg,y in [('Fore',-.106),('Hind',.137)]:
        key=leg+side
        x=s*.044
        if leg=="Fore":
            sections=[(.014,y,.018,.017),(.039,y,.016,.016),(.074,-.104,.016,.017),
                      (.114,-.092,.021,.022),(.151,-.104,.026,.029),(.185,y,.023,.032),(.222,-.098,.001,.001)]
        else:
            sections=[(.014,y,.018,.017),(.04,.146,.016,.016),(.064,.155,.016,.018),
                      (.083,.14,.019,.022),(.115,.112,.026,.034),(.15,.124,.033,.046),
                      (.187,.133,.027,.042),(.226,.135,.001,.001)]
        loft(key,[(z,y,w*1.12,h*1.1) for z,y,w,h in sections],x)
        oval(key+"Paw",(x,y-.009,.016),(.022,.028,.016),9)
        for j in [-1,0,1]:
            oval(key+"Paw",(x+j*.009,y-.026,.01),(.009,.012,.010),9,0,12)
# A continuous plume, with feathering directed from root towards the tip.
rows=[]
for j in range(65):
    t=j/64
    axis=(tail(t+.001)-tail(t-.001)).normalized()
    a=axis.cross(V((1,0,0))).normalized()
    b=axis.cross(a)
    radius=(.016+.016*sin(pi*t))*(1-t**14)**.5
    row=[]
    for k in range(24):
        u=2*pi*k/24
        d=a*cos(u)+b*sin(u)
        q=tail(t)+d*radius
        row.append(q)
        for _ in range(9):
            strand("Tail"+str(min(7,j//8)),q.lerp(tail(t+.012)+d*radius,random.random()),d,
                   axis+V((0,0,-.18)),random.uniform(.032,.068)*(1-.64*t**7),random.choice([0,0,1,9]))
    rows.append(row)
start=len(verts)
ring_mesh("Tail0",rows,0)
groups["Tail0"]=[i for i in groups["Tail0"] if i<start]
for i in range(start,len(verts)):
    groups["Tail"+str(min(7,(i-start)//192))].append(i)

mesh=bpy.data.meshes.new("Cream kitten")
mesh.from_pydata(verts,[],faces)
mesh.update()
shading=mesh.color_attributes.new(name="Coat",type="BYTE_COLOR",domain="POINT")
def clamp(t):
    return max(0,min(1,t))
for i,(x,y,z) in enumerate(verts):
    fade=clamp((z-.14)/.10)*clamp((y+.17)/.10)
    if y<-.13 and z>.21:
        fade=clamp((z-.245)/.085)
        if y<-.225:
            r=math.hypot(abs(x)-.028,z-.270)
            fade*=clamp((r-.019)/.01)
            fade+=.26*math.exp(-((abs(x)-.009-(z-.28)*.3)/.003)**2)*clamp((z-.28)/.012)
    shading.data[i].color=(1-.54*fade,1-.57*fade,1-.56*fade,1)
cat=bpy.data.objects.new("Cream kitten",mesh)
bpy.context.collection.objects.link(cat)
for m in materials:
    mesh.materials.append(m)
for f,c in zip(mesh.polygons,colors):
    f.material_index=c
    f.use_smooth=True
mesh.normals_split_custom_set_from_vertices([coat.get(i,(0,0,0)) for i in range(len(verts))])
for key,ids in groups.items():
    cat.vertex_groups.new(name=key).add(ids,1,'REPLACE')
cat.parent=rig
cat.modifiers.new("Kitten skin",'ARMATURE').object=rig
# Blend the elbow and hock loops. Keep each filament bound to its root.
for prefix in ("ForeL","ForeR","HindL","HindR"):
    for upper,lower,z in [(prefix,prefix+"Knee",.116),(prefix+"Knee",prefix+"Hock",.057)]:
        for i in groups[upper]+groups[lower]:
            if i in coat or abs(verts[i].z-z)>.022:
                continue
            w=clamp(.5+(verts[i].z-z)/.044)
            cat.vertex_groups[upper].add([i],w,'REPLACE')
            cat.vertex_groups[lower].add([i],1-w,'REPLACE')
# Keep the solid silhouette as shadow caster and the fine coat as a separate skin.
bpy.context.view_layer.objects.active=cat
cat.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='DESELECT')
bpy.ops.object.mode_set(mode='OBJECT')
for i in coat:
    mesh.vertices[i].select=True
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.separate(type='SELECTED')
bpy.ops.object.mode_set(mode='OBJECT')
for o in bpy.context.scene.objects:
    if o.type=='MESH' and o!=cat:
        o.name="Overcoat"
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/source/cream_kitten.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'game/assets/cream_kitten.glb'),export_animations=False,export_vertex_color='ACTIVE')
