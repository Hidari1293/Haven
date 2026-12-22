"""Blender 5.2, metres. Design coordinates face the viewer, +Y towards the window."""
from math import pi, sin, cos, sqrt, exp, copysign
from pathlib import Path
import sys
import bpy
import bmesh
from mathutils import Vector, Euler
from mathutils.bvhtree import BVHTree

root = Path(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
palette = {}


def cloth(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = tuple((c / 255.0) ** 2.2 for c in bytes.fromhex(rgb)) + (1,)
    mat.roughness = .93
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs['Base Color'].default_value = mat.diffuse_color
    shader.inputs['Roughness'].default_value = .93
    palette[name] = mat


for name, rgb in (("Boucle", "eaceac"), ("Welt", "d9ba93"), ("Cinnamon", "ad613e"),
                  ("Moss", "737047"), ("Flax", "e8cea7"), ("Chestnut", "925236"),
                  ("Tassel", "814329"), ("Plinth", "382119")):
    cloth(name, rgb)


def power(x, e):
    return copysign(abs(x) ** e, x)


def sofa_x(x):
    # Extend the long seat without displacing the chaise or the side table.
    t = max(0,min(1,(-x-.04)/1.26))
    return .23 - 1.078*x + .207*t*t*(3-2*t)


def mesh(name, rows, dye, wrap=True, caps=True, thick=0):
    m, n = len(rows), len(rows[0])
    data = bpy.data.meshes.new(name)
    vertices = [(sofa_x(x), y, z) for row in rows for x, y, z in row]
    faces = []
    for j in range(m - 1):
        for i in range(n if wrap else n - 1):
            a, b = j * n + i, j * n + (i + 1) % n
            faces.append((a, b, b + n, a + n))
    if caps:
        faces += [tuple(reversed(range(n))), tuple(range(n * (m - 1), n * m))]
    data.from_pydata(vertices, [], faces)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.00001)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if caps and bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bm.to_mesh(data)
    bm.free()
    data.materials.append(palette[dye])
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    for f in data.polygons:
        f.use_smooth = True
    if thick:
        mod = obj.modifiers.new('Double cloth', 'SOLIDIFY')
        mod.thickness = thick
        mod.offset = 0
    return obj


def cord(name, points, dye, radius=.0017, closed=False):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions = '3D'
    curve.bevel_depth = radius
    curve.bevel_resolution = 1
    curve.use_fill_caps = True
    line = curve.splines.new('POLY')
    line.points.add(len(points)-1)
    for p, (x, y, z) in zip(line.points, points):
        p.co = (sofa_x(x), y, z, 1)
    line.use_cyclic_u = closed
    curve.materials.append(palette[dye])
    bpy.context.collection.objects.link(bpy.data.objects.new(name, curve))


def bezier(path, samples=22):
    out = []
    for i in range(0, len(path) - 1, 3):
        a, b, c, d = map(Vector, path[i:i+4])
        for k in range(samples):
            t = k/samples
            out.append(a*(1-t)**3 + b*3*t*(1-t)**2 + c*3*t*t*(1-t) + d*t**3)
    return out + [Vector(path[-1])]


def cushion(name, outline, center):
    rim = bezier(outline)[:-1]
    def ring(a, h, crown=0):
        row = []
        for point in rim:
            x, y = Vector(center).lerp(point, a)
            z = h + crown * (.004*sin(6*x+4*y) - .013*exp(-((x+.49)**2+y*y)/.15))
            z += .006*sin(x*6-2*y)*a*sin(h*7.4)
            row.append((x,y,z))
        return row
    profile = [(0,.031),(.78,.031),(.86,.039),(.91,.049),(.95,.069),
               (.975,.094),(.992,.14),(1,.196),(.997,.241),(.986,.287),
               (.966,.328),(.940,.357),(.911,.378),(.870,.397),(.815,.407),
               (.72,.416),(.61,.421),(.50,.423),(.40,.425),(.30,.426),(.20,.427),(.10,.427),(0,.427)]
    rows = [ring(a,h,min(1,max(0,(h-.3)*10))) for a,h in profile]
    mesh(name, rows, 'Boucle')
    cord(name+'_piping', rows[10], 'Welt', .00086, True)
    mesh(name+'_recessed_base', [ring(.823,.004),ring(.841,.021),ring(.841,.044)],'Plinth')


cushion('Daybed', [(-1.407,.093),(-1.421,-.31),(-1.03,-.415),(-.53,-.418),
    (-.10,-.42),(.345,-.41),(.385,-.241),(.407,-.063),(.41,.321),(.412,.419),
    (.417,.534),(.299,.497),(.079,.497),(-.386,.497),(-.767,.791),(-1.146,.657),
    (-1.374,.576),(-1.423,.411),(-1.407,.093)],(-.55,.111))
cushion('Chaise', [(.373,-.241),(.382,-.474),(1.106,-.437),(1.344,-.172),
    (1.536,.031),(1.607,.445),(1.729,.813),(1.866,1.226),(1.578,1.46),(1.259,1.46),
    (1.015,1.46),(.614,1.146),(.467,.842),(.355,.614),(.376,.543),(.373,.334),
    (.371,.113),(.372,-.071),(.373,-.241)],(.96,.40))

# Tapered, curved back. Each station has its own section width and crest height.
def bolster(name, path):
    spine = bezier(path, 32)
    rows = []
    for i,(x,y,width,h) in enumerate(spine):
        d = spine[min(i+1,len(spine)-1)] - spine[max(0,i-1)]
        tangent = Vector((d.x,d.y)).normalized()
        normal = Vector((-tangent.y,tangent.x))
        # Pinch the knuckle where the adjoining back sections meet.
        s = min(i,len(spine)-1-i)
        inner = (name.endswith('left') and i>len(spine)//2) or (name.endswith('right') and i<len(spine)//2)
        cap = sqrt(max(0,1-(1-min(s/(9 if inner else 13),1))**2))
        row=[]
        for k in range(64):
            a = 2*pi*k/64
            height = power(sin(a),.71) * cap
            r = width * (power(cos(a),.82)*cap - .05*height)
            pos = Vector((x,y)) + normal*r
            row.append((pos.x,pos.y,.027 + (h-.027)*(.5+.5*height)))
        rows.append(row)
    mesh(name,rows,'Boucle')
    cord(name+'_selvedge',[row[24] for row in rows],'Welt',.00094)
    cord(name+'_side_seam',rows[30],'Welt',.00088,True)


bolster('Crescent_left',[(-1.447,.53,.145,.457),(-1.518,.314,.162,.466),(-1.449,-.138,.183,.626),(-1.187,-.287,.178,.704),
    (-.913,-.441,.186,.789),(-.63,-.485,.19,.814),(-.37,-.472,.194,.785),
    (-.102,-.46,.178,.756),(.131,-.418,.184,.673),(.46,-.414,.184,.746)])
bolster('Crescent_right',[(.225,-.416,.177,.681),(.54,-.444,.195,.883),(.988,-.426,.201,.854),(1.249,-.252,.173,.765),
    (1.47,-.106,.165,.683),(1.411,.268,.149,.598),(1.486,.538,.106,.427)])

# Bias-cut covers with an inflated centre, compressed hem, and puckering at the stitch.
def pillow(name, center, size, angles, dye):
    rot = Euler(angles).to_matrix()
    def point(u,v,side):
        w,d,h = size
        edge=(1-u*u)*(1-v*v)
        ripple=.002*sin(19*u+v*3)*exp(-10*(1-abs(v)))+.002*sin(23*v+u*2)*exp(-8*(1-abs(u)))
        pleats = .012*sin(37*u+sin(8*v))*exp(-5*(1-abs(v)))*(.6+.4*cos(u*16))
        pleats += .008*sin(v*38+u*11)*exp(-6*(1-abs(u)))
        ripple -= .014*exp(-((u-.13)/.129)**2)*max(v,0)**3
        p = Vector((u*w*(.46+.04*v*v),ripple+side*(d*.50*edge**.52+pleats*edge**.2),
                    v*h*(.451+.049*u*u) + ripple))
        return Vector(center)+rot@p
    steps=40
    samples = [sin(pi*(i/steps-.5)) for i in range(steps+1)]
    edges=[(u,-1) for u in samples[:-1]]+[(1,u) for u in samples[:-1]]+[(-u,1) for u in samples[:-1]]+[(-1,-u) for u in samples[:-1]]
    rows = [[point(u*r,v*r,side) for u,v in edges] for side in (-1,1)
            for i in range(steps//2+(side==1)) for r in [sin(pi*(i if side<0 else steps//2-i)/steps)]]
    mesh(name,rows,dye)
    cord(name+'_welt',[point(u,v,1) for u,v in edges],dye,.0025,True)


pillow('Linen',(-1.189,.092,.563),(.353,.183,.363),(.28,.123,-.83),'Flax')
pillow('Sienna',(-.839,.008,.62),(.454,.227,.463),(.31,-.096,-.254),'Cinnamon')
pillow('Olive',(-.423,-.042,.561),(.512,.185,.329),(.30,.058,-.03),'Moss')
pillow('Amber',(.979,.015,.607),(.476,.249,.447),(.43,.136,.46),'Cinnamon')
mesh('Round_boucle',[[(-.436+.138*cos(a)*cos(b),.169+.126*sin(a)*cos(b),.542+.123*sin(b))
     for i in range(56) for a in [2*pi*i/56]] for j in range(33) for b in [pi*(j/32-.5)]],'Flax')

# Hand-shaped drape across the inner edge, pooling on the rug.
def drape(u):
    ridge = .017*cos(9*pi*u+.6)+.006*cos(17*pi*u+1)+.009*sin(5*pi*u)
    def pt(x,y,z,dx=0,dz=1):
        ripple = ridge+.012*sin(6*x+21*u)+.008*sin(18*x+13*u)
        ripple *= min(1,.03+u*8,(1-u)*8+.03)
        if z > .42:
            ripple = max(.428-z, ripple)
        if z < .06:
            ripple = max(.025-z, ripple)
        across = .46+.135*(1-x)+.028*max(0,1-z*7)
        return (x+dx*ripple,y+across*(u-.5)+.017*sin(x*12+u*7),z+dz*ripple)
    return bezier([pt(1.176+.052*sin(8*u),.355,.426),pt(1.047,.396,.478),pt(.744,.523,.438),pt(.608,.636,.431),
            pt(.516,.70,.427),pt(.47,.774,.405,-.55,.8),pt(.444,.83,.314,-1,.18),
            pt(.399,.844,.213,-1,0),pt(.399,.866,.056,-1,.38),pt(.294,.884,.047,-.3,.8),
            pt(.226,.901,.036),pt(.216,.92,.049),pt(.134+.035*sin(9*u),.934,.034)],24)


chaise = bpy.data.objects["Chaise"]
support = BVHTree.FromPolygons([p.co for p in chaise.data.vertices],
                               [f.vertices[:] for f in chaise.data.polygons])
folds=[drape(i/120) for i in range(121)]
# Rest the cloth on the actual cushion. Roll the hem down, leaving
# the loose folds raised between hems and over the rounded drop.
for i, section in enumerate(folds):
    u = i/120
    for j, (x,y,z) in enumerate(section):
        p = Vector((.23-1.078*x,y,z))
        if j < 32:
            q = support.find_nearest(p)[0]
            ridge = .024*(.5+.5*sin(32*u+3*x))**2+.009*(1+cos(64*u-8*x))
            p.z = q.z+.006+ridge*min(1,j/7,u*18,(1-u)*18)
        elif j < 52:
            p.x += .007*cos(51*u+j*.08)
        q,n,_,distance = support.find_nearest(p)
        if (p-q).dot(n) < .007:
            p = q + n*.007
        section[j] = Vector(((.23-p.x)/1.078,p.y,max(.024,p.z)))

mesh('Russet_throw',folds,'Chestnut',False,False,.009)
for edge in (folds[0],folds[-1],[f[-1] for f in folds]):
    cord('Bound_hem',edge,'Tassel',.004)
for i,f in enumerate(folds[::2]):
    x,y,z=f[-1]
    cord('Twisted_fringe',[(x-t*(.068+.012*sin(i*7)),y+.009*t*sin(i)+.002*sin(t*9),max(.021,z-.023*t+.003*sin(8*t+i))) for k in range(9) for t in [k/8]],'Chestnut',.0023)

bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=bpy.context.scene.objects[0]
bpy.ops.object.convert(target='MESH')
# Merge the numerous threads into one draw per material.
for material in palette.values():
    parts = [ob for ob in bpy.context.scene.objects if ob.active_material == material]
    if len(parts)>1 and material.name in ('Chestnut','Welt','Tassel'):
        bpy.ops.object.select_all(action='DESELECT')
        for ob in parts:
            ob.select_set(True)
        bpy.context.view_layer.objects.active=parts[0]
        bpy.ops.object.join()
        parts[0].name=material.name+'_detail'
# Bake short-range ambient occlusion into the upholstery, independent of room lighting.
vertices, polygons = [], []
for ob in bpy.context.scene.objects:
    offset = len(vertices)
    vertices.extend(p.co for p in ob.data.vertices)
    polygons.extend([offset+i for i in f.vertices] for f in ob.data.polygons)
tree = BVHTree.FromPolygons(vertices, polygons)
samples = []
for i in range(44):
    r = sqrt((i+.5)/44)
    samples.append(Vector((r*cos(i*2.39996),r*sin(i*2.39996),sqrt(1-r*r))))
for ob in bpy.context.scene.objects:
    data = ob.data
    ao = data.color_attributes.new(name='Occlusion',type='FLOAT_COLOR',domain='POINT')
    for i,p in enumerate(data.vertices):
        n = p.normal
        origin = p.co+n*.001
        rotation = n.to_track_quat('Z','Y')
        dark = 0
        for direction in samples:
            distance = tree.ray_cast(origin,rotation@direction,.226)[3]
            if distance is not None:
                dark += 1-distance/.226
        value = max(.16,1-dark*1.13/len(samples))
        ao.data[i].color=(value,value,value,1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/source/cloud_sofa.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/'game/assets/cloud_sofa.glb'), export_format='GLB', export_yup=True,export_animations=False,export_vertex_color='ACTIVE')
