"""Model the original Haven V0.2 furniture and generate local audio fixtures."""

import math
from pathlib import Path
import random
import struct
import sys
import wave

import bpy
from mathutils import Euler, Vector

sys.path.insert(0, str(Path(__file__).parent))
from build_assets import box, cords, material, reset_scene, smooth_mesh, upholstered, write_asset


def position(x, height, z):
    return x, -z, height


def board(name, x, y, z, width, height, depth, surface, bevel=0.015):
    return box(name, position(x, y, z), (width, depth, height), surface, bevel)


def cylinder(name, x, y, z, radius, height, surface, taper=1.0, oval=1.0, bevel=0.009):
    sides = 96 if radius > 0.5 else (48 if radius > 0.05 else 24)
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius * taper, radius2=radius,
                                   depth=height, location=position(x, y, z), end_fill_type='NGON')
    obj = bpy.context.object
    obj.name = name
    obj.scale.y = oval
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(surface)
    for face in obj.data.polygons:
        face.use_smooth = len(face.vertices) == 4
    if bevel:
        rounding = obj.modifiers.new('Finished edge', 'BEVEL')
        rounding.width = bevel
        rounding.segments = 3
    return obj


def turned(name, x, y, z, profile, surface, sides=48):
    """Turn a radial section around the vertical axis. Profiles include the inner wall."""
    points, faces = [], []
    for radius, height in profile:
        base = len(points)
        for i in range(sides):
            t = math.tau * i / sides
            points.append((radius * math.cos(t), radius * math.sin(t), height))
        if base:
            for i in range(sides):
                a, b = base + i, base + (i + 1) % sides
                faces.append((a - sides, b - sides, b, a))
    faces.extend([tuple(reversed(range(sides))), tuple(range(len(points) - sides, len(points)))])
    part = smooth_mesh(name, points, faces, surface, position(x, y, z))
    for cap in list(part.data.polygons)[-2:]:
        cap.use_smooth = False
    return part


class Accents:
    """Batch repeated small, crisp edges by surface within one movable prop."""
    def __init__(self, name, x, y, z):
        self.name = name
        self.center = Vector(position(x, y, z))
        self.groups = {}

    def block(self, x, y, z, width, height, depth, surface, rotation=(0, 0, 0)):
        vertices, faces = self.groups.setdefault(surface, ([], []))
        start = len(vertices)
        center = Vector(position(x, y, z)) - self.center
        basis = Euler(rotation).to_matrix()
        for h in (-1, 1):
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                vertices.append(center + basis @ Vector((a * width / 2, b * depth / 2, h * height / 2)))
        for f in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5),
                  (2, 3, 7, 6), (3, 0, 4, 7)):
            faces.append(tuple(start + i for i in f))

    def finish(self):
        for surface, (vertices, faces) in self.groups.items():
            part = smooth_mesh(self.name + "_" + surface.name, vertices, faces, surface, self.center)
            for face in part.data.polygons:
                face.use_smooth = False


def rod(name, start, end, radius, surface):
    source, target = Vector(position(*start)), Vector(position(*end))
    axis = target - source
    midpoint = (source + target) / 2
    obj = cylinder(name, midpoint.x, midpoint.z, -midpoint.y, radius, axis.length, surface, bevel=0.002)
    obj.rotation_euler = axis.to_track_quat('Z', 'Y').to_euler()
    return obj


def torus(name, x, y, z, radius, thickness, surface, tilt=0.0):
    bpy.ops.mesh.primitive_torus_add(major_segments=48, minor_segments=8, major_radius=radius,
                                    minor_radius=thickness, location=position(x, y, z), rotation=(tilt, 0, 0))
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(surface)
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def plant(x, base, z, size, clay, soil, leaves):
    section = [(0.142, 0), (0.15, 0.009), (0.15, 0.028), (0.164, 0.032),
               (0.174, 0.049), (0.197, 0.285), (0.194, 0.309), (0.184, 0.32),
               (0.176, 0.32), (0.172, 0.31), (0.167, 0.25)]
    turned('ceramic_planter', x, base, z, [(a*size, b*size) for a, b in section], clay)
    cylinder('planter_soil', x, base + size * 0.278, z, size * 0.17, size * 0.015, soil, bevel=0)
    rng = random.Random(3206 + int(x * 10))
    origin = Vector(position(x, base, z))
    stems, veins, vertices, faces, colors = [], [], [], [], []
    # Stagger each stem and let the tip fall under its own weight. Narrow plants
    # by the glass stay on the room side of the window even at their widest.
    for index in range(34 if size > 1 else 21):
        angle = index * 2.39996
        age = index / (34 if size > 1 else 21)
        reach = size * (0.33 + 0.19 * age + rng.uniform(-0.10, 0.07))
        radial = Vector((math.cos(angle), math.sin(angle) * 0.49, 0))
        side = Vector((-math.sin(angle), math.cos(angle), rng.uniform(-0.55, 0.55)))
        up = Vector((0, 0, size))
        width = size * rng.uniform(0.048, 0.082)
        root = radial * size * 0.07 + up * 0.28
        height = 0.49 + (1 - age) * 0.61 + rng.uniform(-0.07, 0.07)
        start = radial * reach * 0.35 + up * height
        stems.append([root, root.lerp(start, 0.65) - radial * size * 0.043, start])
        vein = []
        for row in range(9):
            f = row / 8
            lift = (0.31 - age * 0.50) * f + 0.094 * math.sin(math.pi * f)
            p = start + radial * (0.65 * reach * f) + up * lift
            vein.append(p + up * 0.001)
            extent = (0.028 + math.sin(math.pi * f) ** 0.78)
            for k in (-1, 0, 1):
                vertices.append(p + side * (extent * width * k) - up * (0.023 * extent * k * k))
            if row:
                i = len(vertices) - 6
                faces.extend(((i, i+3, i+4, i+1), (i+1, i+4, i+5, i+2)))
                colors.extend([index % len(leaves)] * 2)
        veins.append(vein)
    cords('plant_stem', stems, leaves[2], 0.004 * size).location = origin
    cords('plant_stem_veins', veins, leaves[1], 0.0015 * size).location = origin
    mesh = smooth_mesh('botanical_foliage', vertices, faces, leaves[0], origin).data
    for tone in leaves[1:]:
        mesh.materials.append(tone)
    for face, color in zip(mesh.polygons, colors):
        face.material_index = color


def ikebana(clay, twig, paper):
    # A narrow-necked, thrown stoneware vase with a spray of dried yarrow.
    x, y, z = 0.62, 0.4565, -0.99
    turned('ceramic_vase', x, y, z, [(0.031, 0), (0.035, 0.003), (0.035, 0.010),
           (0.050, 0.023), (0.054, 0.044), (0.053, 0.074), (0.046, 0.096),
           (0.025, 0.115), (0.021, 0.123), (0.021, 0.138), (0.023, 0.142),
           (0.022, 0.145), (0.018, 0.145), (0.016, 0.138), (0.016, 0.092)], clay)
    torus("ceramic_vase_rim", x, y + 0.136, z, 0.021, 0.0016, twig)
    rng = random.Random(6531)
    stalks, sprigs = [], []
    gold = material("straw_flower", (0.734, 0.368, 0.050), 0.91)
    clusters = {gold: ([], []), paper: ([], [])}
    for i in range(8):
        angle = i * 2.399
        direction = Vector((math.cos(angle), math.sin(angle) * 0.55, 0))
        height = rng.uniform(0.322, 0.45)
        up = Vector((0, 0, 1))
        start = up * 0.143 + direction * 0.012
        tip = up * height + direction * rng.uniform(0.044, 0.112)
        stalks.append([up * 0.108, start, start.lerp(tip, 0.55) - direction * 0.012, tip])
        for branch in range(6):
            a = angle + branch * 2.4
            p = start.lerp(tip, 0.49 + 0.10 * branch) - direction * (0.012 * (5 - branch) / 5)
            offset = Vector((math.cos(a), math.sin(a) * 0.6, 0.92))
            end = p + (0.037 - 0.005 * branch) * offset
            sprigs.append([p, end])
            vertices, faces = clusters[paper if (i + branch * 2) % 5 == 0 else gold]
            for petal in range(5):
                t = petal * 2.513
                center = end + Vector((math.cos(t) * 0.005, math.sin(t) * 0.005, rng.uniform(0, 0.005)))
                base = len(vertices)
                r = rng.uniform(0.0023, 0.0049)
                vertices.extend(center + r * Vector(d) for d in
                                ((1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)))
                for k in range(4):
                    n = (k + 1) % 4
                    faces.extend(((base+k, base+n, base+4), (base+n, base+k, base+5)))
    for branches, radius in ((stalks, 0.0017), (sprigs, 0.0008)):
        cords("dried_stem", branches, twig, radius).location = position(x, y, z)
    for tone, (vertices, faces) in clusters.items():
        smooth_mesh("dried_bud", vertices, faces, tone, position(x, y, z))


def tea_set(cream, brass, clay):
    x, z = 0.46, -0.80
    tea = material("hojicha", (0.119, 0.038, 0.009), 0.114)
    turned("saucer", x, 0.464, z,
           [(0.049, 0), (0.054, 0.003), (0.081, 0.006), (0.103, 0.014), (0.105, 0.018),
            (0.103, 0.020), (0.096, 0.019), (0.081, 0.012), (0.054, 0.009), (0.045, 0.009)], clay)
    turned("tea_cup", x, 0.473, z,
           [(0.032, 0), (0.036, 0.001), (0.036, 0.007), (0.043, 0.011), (0.050, 0.023),
            (0.054, 0.046), (0.056, 0.081), (0.056, 0.095), (0.055, 0.097), (0.052, 0.097),
            (0.051, 0.094), (0.050, 0.052), (0.044, 0.027), (0.032, 0.016)], cream)
    turned("tea", x, 0.553, z, [(0.050, -0.012), (0.0515, 0.002), (0.0495, 0.0004), (0.047, 0)], tea)
    torus("tea_cup_rim", x, 0.568, z, 0.0555, 0.0011, brass)
    torus("tea_cup_glaze", x, 0.555, z, 0.056, 0.0014, clay)
    handle = [(0.049 + 0.039 * math.sin(math.pi * i/18), 0.0, 0.064 + 0.031 * math.cos(math.pi * i/18))
              for i in range(19)]
    grip = cords("cup_handle", [handle], cream, 0.0058)
    grip.rotation_euler.z = -0.58
    grip.location = position(x, 0.464, z)


def table_books(inks, paper, brass):
    x, z = -0.31, -0.67
    group = Accents("coffee_table_book", x, 0.4565, z)
    for i, angle in enumerate((0.12, -0.09, -0.24)):
        w, d = 0.31 - 0.024 * i, 0.22 - 0.01 * i
        h = 0.4565 + i * 0.026
        def book_part(dx, dy, dz, width, height, depth, finish):
            group.block(x + dx * math.cos(angle) + dz * math.sin(angle), h + dy,
                        z + dz * math.cos(angle) - dx * math.sin(angle), width, height, depth,
                        finish, (0, 0, angle))
        for offset in (0.0015, 0.0245):
            book_part(0, offset, 0, w, 0.003, d, inks[i])
        book_part(0, 0.013, 0, w - 0.008, 0.020, d - 0.010, paper)
        book_part(0, 0.013, d * 0.5 - 0.004, w, 0.022, 0.008, inks[i])
        for dx in (-0.40 * w, 0.40 * w):
            book_part(dx, 0.013, d * 0.5, 0.003, 0.022, 0.0008, brass)
        if i == 2:
            for k in (-1, 1):
                book_part(0, 0.0264, k * 0.078, 0.220, 0.0008, 0.002, brass)
                book_part(k * 0.109, 0.0264, 0, 0.002, 0.0008, 0.156, brass)
            for k, width in enumerate((0.092, 0.065, 0.047)):
                book_part(0, 0.0264, (k-1) * 0.015, width, 0.0008, 0.005, paper)
    group.finish()


def record_console(walnut, oak, brass, paper, inks):
    for x in (-4.56, -3.71):
        for z in (-2.07, -1.56):
            rod('record_cabinet_foot', (x, 0.0, z), (x, 0.13, z), 0.029, walnut)
    board('record_cabinet', -4.135, 0.808, -1.81, 1.18, 0.054, 0.63, walnut, 0.014)
    board('cabinet_plinth', -4.135, 0.224, -1.81, 1.15, 0.235, 0.61, walnut, 0.016)
    board('cabinet_back', -4.135, 0.56, -2.097, 1.13, 0.44, 0.033, walnut, 0.004)
    for x in (-4.684, -4.135, -3.586):
        board('cabinet_stile', x, 0.562, -1.81, 0.034, 0.445, 0.61, walnut, 0.005)
    for x in (-4.417, -3.853):
        board('drawer', x, 0.225, -1.497, 0.552, 0.186, 0.032, oak, 0.009)
        board('cabinet_pull', x, 0.262, -1.470, 0.134, 0.014, 0.026, brass, 0.003)
    jackets = Accents("album", -4.135, 0.344, -1.67)
    rng = random.Random(647)
    for left, lean in ((-4.661, 1), (-4.115, -1)):
        # A few records lean away from each stack. All spines share a shelf
        # plane and stay inside the side stiles, even with the cabinet rotated.
        x = left + (0.090 if lean < 0 else 0)
        for j in range(27):
            width = rng.uniform(0.010, 0.018)
            angle = 0.039 * (j - 21 if lean > 0 else j - 6)
            angle = max(0, angle) if lean > 0 else min(0, angle)
            height = rng.uniform(0.314, 0.334)
            z = -1.535 - rng.uniform(0, 0.031)
            x += width * 0.5
            y = 0.342 + math.sin(abs(angle)) * width * 0.5
            tone = rng.choice(inks + [paper, paper])
            jackets.block(x + math.sin(angle) * height / 2, y + math.cos(angle) * height / 2,
                          z - 0.16, width, height, 0.32, tone, (0, angle, 0))
            for offset, size in ((0.045, 0.007), (0.236, rng.uniform(0.026, 0.10))):
                jackets.block(x + math.sin(angle) * offset, y + math.cos(angle) * offset,
                              z, width * 0.48, size, 0.001, paper if tone != paper else inks[4], (0, angle, 0))
            x += width * 0.5 + 0.0016
    jackets.finish()


def fuji_print(walnut, paper):
    """Layered original block print in a thin recessed walnut frame."""
    board('print_frame', -4.816, 1.92, -1.03, 0.043, 1.02, 0.64, walnut, 0.014)
    board('print_border', -4.792, 1.92, -1.03, 0.009, 0.95, 0.57, paper, 0.001)
    colors = [(0.774, 0.522, 0.324), (0.623, 0.123, 0.047), (0.135, 0.210, 0.254),
              (0.085, 0.139, 0.145), (0.030, 0.070, 0.078), (0.018, 0.032, 0.053)]
    sky, sun, blue, mist, teal, ink = [material('pigment_%d' % i, c, 0.94) for i, c in enumerate(colors)]
    def layer(index, tone, path):
        area = sum(a[0]*b[1] - a[1]*b[0] for a, b in zip(path, path[1:] + path[:1]))
        ring = tuple(range(len(path)))
        smooth_mesh('print_layer', [(0, u, v) for u, v in path], [ring if area > 0 else ring[::-1]],
                    tone, position(-4.786 + index * 0.0009, 1.92, -1.03))
    layer(0, sky, [(-0.245, -0.415), (0.245, -0.415), (0.245, 0.415), (-0.245, 0.415)])
    layer(1, sun, [(0.066 + 0.118 * math.cos(k*math.tau/64), 0.182 + 0.118 * math.sin(k*math.tau/64))
                   for k in range(64)])
    layer(2, blue, [(-0.245, -0.06), (-0.14, 0.017), (-0.045, 0.125), (0.003, 0.125),
                    (0.123, -0.006), (0.245, -0.079), (0.245, -0.415), (-0.245, -0.415)])
    layer(3, paper, [(-0.112, 0.047), (-0.045, 0.125), (0.003, 0.125), (0.078, 0.041),
                     (0.018, 0.079), (0.009, 0.036), (-0.017, 0.088), (-0.036, 0.06),
                     (-0.040, 0.092), (-0.068, 0.039), (-0.059, 0.08)])
    rng = random.Random(131)
    for j, tone in enumerate((mist, teal, ink)):
        points = [(-0.245 + 0.49 * k / 80, -0.117 - 0.095*j + 0.064*math.cos(k/25 + 3*j)
                   + 0.012*math.sin(k/6) + rng.uniform(-0.012, 0.012)) for k in range(81)]
        layer(4+j, tone, points + [(0.245, -0.415), (-0.245, -0.415)])
    for u, v, w in ((-0.153, 0.227, 0.092), (-0.079, 0.212, 0.081), (0.17, 0.140, 0.075)):
        layer(7, paper, [(u-w, v), (u-0.023, v+0.007), (u+w, v), (u, v-0.004)])


def model_room(source_dir, assets_dir):
    reset_scene()
    oak = material('oiled_oak', (0.34, 0.202, 0.107), 0.5)
    walnut = material('walnut', (0.147, 0.079, 0.047), 0.57)
    charcoal = material('charcoal', (0.021, 0.026, 0.028), 0.53)
    brass = material('aged_brass', (0.51, 0.307, 0.105), 0.41)
    brass.node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value = 0.71
    paper = material('unbleached_paper', (0.73, 0.648, 0.453), 0.95)
    clay = material('warm_ceramic', (0.56, 0.338, 0.205), 0.37)
    cream = material('ceramic_cream', (0.76, 0.665, 0.472), 0.31)
    olive = material('olive_woven', (0.155, 0.177, 0.092), 0.88)
    inks = [material(f'cloth_spine_{i}', color, 0.86) for i, color in enumerate(
        ((0.23, 0.075, 0.043), (0.04, 0.131, 0.115), (0.23, 0.152, 0.08), (0.43, 0.327, 0.191), (0.08, 0.105, 0.162)))]
    greens = [material(f'leaf_{i}', color, 0.47) for i, color in enumerate(
        ((0.037, 0.123, 0.034), (0.109, 0.196, 0.052), (0.025, 0.075, 0.025)))]

    # Low oval table with tapered legs, books and a ceramic set.
    for label, height, radius, depth, tone, bevel in (
            ('oval_coffee_table', 0.427, 0.94, 0.059, oak, 0.018),
            ('table_reveal', 0.393, 0.925, 0.011, walnut, 0.003),
            ('table_apron', 0.369, 0.884, 0.040, walnut, 0.013)):
        table = cylinder(label, 0, height, -0.75, radius, depth, tone, oval=0.43, bevel=bevel)
        table.rotation_euler.z = math.radians(4)
    for x in (-0.63, 0.63):
        for z in (-0.97, -0.54):
            rod('table_leg', (x * 1.12, 0.035, z), (x * 0.94, 0.374, z), 0.038, walnut)
            cylinder('table_foot', x * 1.12, 0.021, z, 0.037, 0.020, brass, bevel=0.003)
    table_books(inks, paper, brass)
    tea_set(cream, brass, clay)
    ikebana(clay, walnut, paper)

    # Record cabinet, speakers, readable record and a tonearm.
    record_console(walnut, oak, brass, paper, inks)
    vinyl = material('ebony_vinyl', (0.007, 0.009, 0.013), 0.22)
    rubber = material('speaker_rubber', (0.006, 0.006, 0.007), 0.64)
    board('record_player', -4.17, 0.884, -1.78, 0.66, 0.092, 0.44, charcoal, 0.025)
    board('record_walnut_trim', -4.17, 0.857, -1.78, 0.686, 0.042, 0.466, oak, 0.014)
    cylinder('turntable_platter', -4.24, 0.946, -1.78, 0.172, 0.032, brass, bevel=0.003)
    torus('platter_trim', -4.24, 0.946, -1.78, 0.1719, 0.002, charcoal)
    cylinder('record_disc', -4.24, 0.967, -1.78, 0.166, 0.008, vinyl, bevel=0.001)
    cylinder('record_label', -4.24, 0.973, -1.78, 0.059, 0.004, inks[0], bevel=0)
    cylinder('turntable_hub', -4.24, 0.985, -1.78, 0.011, 0.031, brass)
    for radius in (0.066, 0.085, 0.103, 0.122, 0.14, 0.157):
        torus('vinyl_groove', -4.24, 0.971, -1.78, radius, 0.0008, charcoal)
    for x in (-3.975, -3.914):
        cylinder('turntable_dial', x, 0.94, -1.63, 0.022, 0.024, brass, bevel=0.003)
        board('turntable_mark', x, 0.952, -1.641, 0.002, 0.001, 0.013, charcoal, 0)
    cylinder('tonearm_pivot', -3.93, 0.956, -1.93, 0.041, 0.058, brass)
    rod('tonearm', (-3.93, 0.983, -1.93), (-4.07, 0.978, -1.69), 0.009, brass)
    board('headshell', -4.07, 0.976, -1.68, 0.037, 0.027, 0.055, charcoal, 0.004).rotation_euler.z = -0.49
    for x, z in ((-4.618, -1.996), (-3.658, -1.996)):
        board('speaker_case', x, 1.005, z, 0.181, 0.34, 0.22, walnut, 0.012)
        board('speaker_grille', x, 1.005, z + 0.111, 0.162, 0.317, 0.014, rubber, 0.006)
        for height, size in ((0.942, 0.061), (1.085, 0.033)):
            torus('speaker_ring', x, height, z + 0.122, size, 0.003, brass, math.pi / 2)
            cone = [(r*size, d*size) for r, d in
                    ((0.99, 0), (0.99, 0.072), (0.944, 0.131), (0.89, 0.165),
                     (0.82, 0.13), (0.73, 0.105), (0.42, 0.046), (0.39, 0.08),
                     (0.31, 0.163), (0.16, 0.216), (0.05, 0.229))]
            turned('speaker_cone', x, height, z + 0.118, cone, charcoal, 32).rotation_euler.x = math.pi/2
        board('speaker_badge', x, 0.863, z + 0.119, 0.034, 0.006, 0.002, brass, 0)

    # Study desk and upholstered swivel chair.
    board('oak_desk_top', 4.02, 0.74, -1.25, 1.43, 0.075, 0.69, oak, 0.029)
    for x in (3.43, 4.58):
        for z in (-1.49, -1.0):
            rod('desk_trestle', (x, 0.03, z), (x, 0.72, z), 0.035, walnut)
    board('desk_drawer', 4.40, 0.59, -1.13, 0.42, 0.22, 0.48, walnut)
    board('monitor_body', 4.08, 1.161, -1.51, 0.84, 0.467, 0.056, charcoal, 0.027)
    board('monitor_foot', 4.08, 0.79, -1.47, 0.26, 0.026, 0.206, charcoal, 0.014)
    rod('monitor_stand', (4.08, 0.79, -1.535), (4.08, 1.095, -1.566), 0.022, charcoal)
    board('monitor_rear_hinge', 4.08, 1.093, -1.554, 0.105, 0.073, 0.050, charcoal, 0.008)
    board('keyboard', 4.02, 0.791, -1.037, 0.48, 0.029, 0.154, charcoal, 0.012)
    keys = []
    for row in range(5):
        spans = [1] * 16
        if row == 2:
            spans = [1.5] + [1] * 12 + [2.5]
        elif row == 3:
            spans = [2] + [1] * 12 + [2]
        elif row == 4:
            spans = [1.5, 1, 1, 6, 1, 1, 1.5, 1, 1, 1]
        x = 3.796
        for index, span in enumerate(spans):
            finish = inks[0] if row == index == 0 else (olive if span != 1 or row == 0 else cream)
            keys.append(board('keycap', x + 0.014*span, 0.812, -1.093 + row*0.028,
                              0.028*span - 0.003, 0.013, 0.024, finish, 0.003))
            keys[-1].modifiers['Rounded edges'].segments = 2
            x += 0.028*span
    bpy.ops.object.select_all(action='DESELECT')
    for key in keys:
        bpy.context.view_layer.objects.active = key
        for modifier in list(key.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        key.select_set(True)
    # A plain ceramic material first avoids applying the cloth finish of Esc
    # to all surfaces of the merged keyboard on import.
    bpy.context.view_layer.objects.active = keys[16]
    bpy.ops.object.join()
    bpy.context.object.name = 'keyboard_keycaps'
    board('mouse_pad', 4.48, 0.783, -1.058, 0.207, 0.007, 0.226, olive, 0.003)
    board('mouse', 4.48, 0.81, -1.058, 0.074, 0.047, 0.121, charcoal, 0.016)
    board('mouse_wheel', 4.48, 0.835, -1.083, 0.010, 0.007, 0.029, brass, 0.003)
    upholstered('chair_seat', position(4.03, 0.48, -0.235), (0, 0, 0),
                (0.54, 0.48, 0.14), olive, olive, 1.2)
    upholstered('chair_backrest', position(4.03, 0.82, 0.013), (-82, 0, 0),
                (0.50, 0.44, 0.11), olive, olive, 2.4)
    for x in (3.765, 4.295):
        board('chair_arm', x, 0.676, -0.201, 0.051, 0.032, 0.272, walnut, 0.014)
        rod('chair_arm_support', (x, 0.669, -0.170), (x, 0.458, -0.193), 0.013, charcoal)
    for x in (3.84, 4.22):
        rod('chair_support', (x, 0.47, -0.14), (x, 0.83, 0.025), 0.02, charcoal)
    rod('chair_piston', (4.03, 0.1, -0.235), (4.03, 0.42, -0.235), 0.033, charcoal)
    for slot in range(5):
        angle = slot * math.tau / 5
        end = (4.03 + math.cos(angle) * 0.30, 0.036, -0.235 + math.sin(angle) * 0.30)
        rod('chair_base', (4.03, 0.114, -0.235), end, 0.018, charcoal)
        cylinder('chair_caster', *end, 0.036, 0.035, rubber).rotation_euler = (math.pi/2, 0, -angle)

    # Staggered heights and gilt rules, batched by finish across the bookcase.
    library = Accents('linen_book_spine', -4.51, 1.23, 0.84)
    rng = random.Random(912)
    for z in (-0.08, 1.76):
        board('collection_side', -4.54, 1.24, z, 0.43, 2.45, 0.052, walnut)
    board('collection_back', -4.75, 1.24, 0.84, 0.046, 2.45, 1.84, walnut)
    for shelf, height in enumerate((0.17, 0.67, 1.16, 1.66, 2.12, 2.45)):
        board('solid_oak_shelf', -4.50, height, 0.84, 0.48, 0.035, 1.87, oak, 0.009)
        if shelf == 5:
            continue
        z = (-0.04, 0.35, 0.06, 0.12, 0.04)[shelf]
        base = height + 0.0175
        for i in range((21, 17, 14, 19, 11)[shelf]):
            width = rng.uniform(0.026, 0.059)
            high = rng.uniform(0.188, 0.276) + (0.047 if shelf < 2 else 0)
            mid = z + width/2
            x = rng.uniform(-4.34, -4.298)
            tone = rng.choice(inks + [paper, walnut])
            library.block(x - 0.11, base + high/2, mid, 0.22, high, width, tone)
            for top, band in ((0.83, 0.005), (0.76, 0.013), (0.13, 0.005)):
                library.block(x, base + high*top, mid, 0.002, band, width*0.65,
                              brass if tone != paper else inks[4])
            z += width + 0.003
        if shelf in [0, 2, 4]:
            for j in range(3 + shelf // 2):
                library.block(-4.412, base + 0.022 + j*0.044, 1.144 + 0.011 * math.sin(j),
                              0.243, 0.044, 0.30, inks[(j+shelf)%5], (0, 0, 0.05 * math.sin(j)))
        radius = (0.085, 0.063, 0.069, 0.076, 0.063)[shelf]
        turned('collection_ceramic', -4.44, base, 1.528 if shelf != 1 else 0.097,
               [(radius*r, radius*h) for r, h in ((0.61,0), (0.67,0.11), (0.8,0.21),
                (1,0.77), (0.93,1.22), (0.46,1.75), (0.44,2.17), (0.52,2.22),
                (0.48,2.30), (0.36,2.30), (0.34,1.66))], cream if shelf%2 else clay, 32)
    library.finish()
    plant(-4.02, 0, -2.65, 1.22, clay, walnut, greens)
    plant(4.56, 0.788, -1.43, 0.37, cream, walnut, greens)
    plant(-4.31, 2.47, 1.53, 0.36, clay, walnut, greens)
    fuji_print(walnut, paper)
    write_asset('evening_room_furnishings', source_dir, assets_dir)


def samples_to_wav(path, samples, sample_rate):
    frames = bytearray()
    for sample in samples:
        frames.extend(struct.pack('<h', int(32767 * max(-0.98, min(0.98, sample)))))
    with wave.open(str(path), 'wb') as track:
        track.setparams((1, 2, sample_rate, 0, 'NONE', 'not compressed'))
        track.writeframes(frames)


def audio(assets):
    rate = 22050
    beat = 0.96
    total = round(48 * beat * rate)
    song = [0.0] * total
    harmony = [(48, 55, 59, 64), (45, 52, 55, 60), (41, 48, 52, 57), (43, 50, 55, 59)]
    melody = [(72, 76, 74, 71), (69, 72, 67, 64), (69, 72, 76, 69), (67, 71, 74, 71)]
    for bar in range(12):
        notes = harmony[bar % 4]
        events = [(0, notes[0], 0.14, 2.65), (0.52, notes[2], 0.10, 1.65), (1.5, notes[3], 0.09, 1.45)]
        events.extend((t, note, 0.093, 1.65) for t, note in zip((0.0, 1.0, 2.5, 3.1), melody[bar % 4]))
        for start, note, gain, length in events:
            freq = 440 * 2 ** ((note - 69) / 12)
            begin = int((bar * 4 + start) * beat * rate)
            for index in range(min(int(length * rate), total - begin)):
                t = index / rate
                envelope = min(t * 37, 1) * math.exp(-1.75 * t) * min((length - t) * 9, 1)
                phase = math.tau * freq * t
                tone = (math.sin(phase) + 0.26 * math.sin(phase * 2.003) + 0.085 * math.sin(phase * 3.01))
                value = tone * envelope * gain
                song[begin + index] += value
                echo = begin + index + 4139
                if echo < total:
                    song[echo] += value * 0.19
    for index in range(int(rate * 1.5)):
        song[-index - 1] *= index / (rate * 1.5)
    samples_to_wav(assets / 'after_the_last_train.wav', song, rate)
    rng = random.Random(21)
    for name, tone in (('step_oak', 115), ('step_rug', 70)):
        samples_to_wav(assets / (name + '.wav'),
                       (0.17 * (0.75 * rng.uniform(-1, 1) + math.sin(math.tau * tone * i / rate)) *
                        math.exp(-54 * i / rate) * min(1, i / 120) for i in range(rate // 7)), rate)


if __name__ == '__main__':
    root = Path(sys.argv[sys.argv.index('--') + 1])
    model_room(root / 'art' / 'source', root / 'game' / 'assets')
    if '--model-only' not in sys.argv:
        audio(root / 'game' / 'assets')
