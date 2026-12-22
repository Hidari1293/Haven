"""Build Haven's original sofa and the calibration fixtures."""

import argparse
import math
from pathlib import Path
import struct
import sys
import wave

import bpy
from mathutils import Vector


def material(name, color, roughness):
    result = bpy.data.materials.new(name)
    if result.node_tree is None:
        result.use_nodes = True
    bsdf = result.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = roughness
    return result


def box(name, location, size, surface, bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    model = bpy.context.object
    model.name = name
    model.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    model.data.materials.append(surface)
    if bevel:
        for face in model.data.polygons:
            face.use_smooth = True
        edge = model.modifiers.new("Rounded edges", "BEVEL")
        edge.width = bevel
        edge.segments = 4
        normal = model.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
        normal.keep_sharp = True
    return model


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def write_asset(asset_name, source_dir, asset_dir):
    bpy.ops.wm.save_as_mainfile(filepath=str(source_dir / (asset_name + ".blend")))
    bpy.ops.export_scene.gltf(
        filepath=str(asset_dir / (asset_name + ".glb")),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
    )


def smooth_mesh(name, vertices, faces, surface, center=(0, 0, 0)):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    mesh.materials.append(surface)
    for face in mesh.polygons:
        face.use_smooth = True
    instance = bpy.data.objects.new(name, mesh)
    instance.location = center
    bpy.context.collection.objects.link(instance)
    return instance


def cords(name, paths, surface, radius, closed=False):
    """Keep many short, round strands in one mesh."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = 1
    curve.use_fill_caps = True
    for path in paths:
        outline = curve.splines.new("POLY")
        outline.points.add(len(path) - 1)
        for point, xyz in zip(outline.points, path):
            point.co = (*xyz, 1.0)
        outline.use_cyclic_u = closed
    trim = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(trim)
    trim.data.materials.append(surface)
    bpy.ops.object.select_all(action="DESELECT")
    trim.select_set(True)
    bpy.context.view_layer.objects.active = trim
    bpy.ops.object.convert(target="MESH")
    return trim


def upholstered(name, location, angles, size, surface, piping, phase, loose=False):
    """Padded superellipses. Each ring goes round the cushion parallel to its seam."""
    segments = 88
    a, b, c = (v * 0.5 for v in size)
    power = 8 if loose else 10
    profile = ([(0.20, 0.99), (0.40, 0.93), (0.58, 0.82), (0.71, 0.71),
                (0.81, 0.57), (0.90, 0.38), (0.96, 0.21), (0.985, 0.08)]
               if loose else
               [(0.22, 1.00), (0.45, 0.995), (0.62, 0.976), (0.75, 0.939),
                (0.85, 0.867), (0.92, 0.767), (0.963, 0.627), (0.99, 0.422), (1.0, 0.19)])
    rings = [(r, -h) for r, h in profile] + [(1 if loose else 0.997, 0)] + profile[::-1]
    vertices, faces = [], []
    for r, h in rings:
        for i in range(segments):
            t = math.tau * i / segments
            u, v = math.cos(t), math.sin(t)
            d = (abs(u) ** power + abs(v) ** power) ** (-1 / power)
            u, v = u * d, v * d
            # Stitches pull the corners outwards, while short creases gather
            # towards the piping. A small phase shift varies each cushion.
            corner = (u * v) ** 4
            waviness = math.sin(t * 3 + phase) + 0.5 * math.sin(t * 5 + 2 * phase)
            tension = (0.14 if loose else 0.021) * corner
            radius = r * (1 + (tension + (0.018 if loose else 0.006) * waviness) * r ** 2)
            wave = 19 * t + 2.3 * math.sin(t * 7 + phase) + phase + (1 - r) * 3.0
            crease = (0.5 + 0.5 * math.cos(wave)) ** 4 * (0.46 + 0.54 * math.sin(7 * t + phase))
            pinch = math.exp(-((r - 0.90) / 0.16) ** 2) * crease
            lift = c * (0.12 if loose else 0.035) * r ** 2 * waviness
            depth = h * c * (1 - (0.33 if loose else 0.10) * pinch - tension)
            if name.startswith("seat_") and h > 0:
                depth -= 0.010 * (1 - r * r) ** 2
            if loose:
                lift += 0.017 * u * v * r ** 2
            vertices.append((radius * a * u, radius * b * v, depth + lift))
    for k in range(len(rings) - 1):
        for i in range(segments):
            j = (i + 1) % segments
            a0, a1 = k * segments + i, k * segments + j
            faces.append((a0, a1, a1 + segments, a0 + segments))
    for side, z in ((0, -c), (len(rings) - 1, c - (0.010 if name.startswith("seat_") else 0.0))):
        center = len(vertices)
        vertices.append((0, 0, z))
        for i in range(segments):
            tri = (center, side * segments + i, side * segments + (i + 1) % segments)
            faces.append(tri if side else tri[::-1])
    pad = smooth_mesh(name, vertices, faces, surface, location)
    pad.rotation_euler = tuple(math.radians(angle) for angle in angles)
    seam = len(profile) * segments
    welt_name = name.replace("seat_", "seat_welt_") if name.startswith("seat_") else name + "_welt"
    trim = cords(welt_name, [vertices[seam:seam + segments]], piping, 0.0043, True)
    trim.location = location
    trim.rotation_euler = pad.rotation_euler


def drape_throw():
    """A cotton throw follows the seat, crests the back cushion and falls free."""
    wool = material("throw_moss", (0.084, 0.139, 0.115), 0.97)
    flax = material("throw_flax", (0.52, 0.426, 0.292), 0.97)
    border = material("throw_selvedge", (0.197, 0.244, 0.166), 0.96)
    # Catmull-Rom control points in the sofa's depth/height plane.
    knots = [Vector(p) for p in (
        (-0.582, 0.16), (-0.582, 0.27), (-0.565, 0.45), (-0.555, 0.64),
        (-0.552, 0.836), (-0.528, 0.90), (-0.475, 0.930), (-0.395, 0.945),
        (-0.335, 0.999), (-0.256, 1.013), (-0.175, 1.004), (-0.116, 0.948),
        (-0.076, 0.855), (-0.046, 0.711), (-0.007, 0.592), (0.076, 0.541),
        (0.154, 0.536), (0.243, 0.536), (0.33, 0.539))]
    columns, rows = 65, (len(knots) - 3) * 4
    vertices = []
    for row in range(rows + 1):
        seg = min(row // 4, len(knots) - 4)
        t = row / 4 - seg
        a, b, c, d = knots[seg:seg + 4]
        p = b + 0.5 * t * ((c - a) + t * ((2*a - 5*b + 4*c - d) + t * (3*b - a - 3*c + d)))
        normal = Vector((b.y - c.y, c.x - b.x)).normalized()
        v = row / rows
        for col in range(columns):
            u = col / (columns - 1)
            folds = u * 5.5 + 0.18 * math.sin(u * 9.8 + v * 4) + 0.14 * math.sin(v * 8)
            bend = 0.5 + 0.5 * math.sin(math.tau * folds)
            ripple = 0.006 * math.sin(12 * math.pi * u + 7 * v) + 0.004 * math.cos(73 * u - 12 * v)
            distance = ripple + (0.012 + 0.032 * abs(2*v-1)) * bend ** 2 * (1 - 0.5 * v ** 6)
            if col in (0, columns - 1):
                distance += 0.007
            y, z = p + normal * distance
            x = 0.354 + (0.762 - 0.08 * v) * u + 0.055 * math.sin(4 * v + u * 0.83)
            z += (1 - v) ** 4 * (0.056 * math.sin(6 * u + 1) + 0.076 * u)
            y += v ** 5 * (0.046 * math.cos(9 * u) - 0.09 * u)
            vertices.append((x, y, z))
    # Each mesh has a single finish as the game assigns one fabric per mesh.
    for thread in (wool, border, flax):
        faces = []
        for row in range(rows):
            stripe = flax if row in (1, 4, rows - 2) else (border if row in (0, 2, 3, rows - 1) else wool)
            if stripe != thread:
                continue
            for col in range(columns - 1):
                i = row * columns + col
                faces.append((i, i + 1, i + columns + 1, i + columns))
        # Add the underside once, sharing the front edge positions across bands.
        used = sorted({i for f in faces for i in f})
        remap = {old: new for new, old in enumerate(used)}
        cloth = smooth_mesh(thread.name, [vertices[i] for i in used],
                            [tuple(remap[i] for i in f) for f in faces], thread)
        back = cloth.modifiers.new("Folded edge", "SOLIDIFY")
        back.thickness = 0.005
        back.offset = -1
    tassels = []
    for col in range(0, columns, 2):
        end = Vector(vertices[col])
        for j in (-1, 0, 1):
            length = 0.052 + 0.013 * math.sin(0.78 * col + j * 1.3)
            tassels.append([end + Vector((j * 0.003, 0, 0)),
                            end + Vector((j * 0.002, -0.003, -0.017)),
                            end + Vector((0.009 * math.sin(col) + 0.003 * j, -0.006 + j * 0.002, -length))])
    cords("throw_fringe", tassels, flax, 0.0021)


def build_sofa(source_dir, asset_dir):
    reset_scene()
    cloth = material("warm_oat_cloth", (0.275, 0.202, 0.144), 0.92)
    cushion = material("soft_oat_cushion", (0.421, 0.331, 0.242), 0.93)
    wood = material("walnut_base", (0.16, 0.078, 0.037), 0.62)
    olive = material("muted_olive", (0.105, 0.136, 0.075), 0.97)
    terracotta = material("muted_terracotta", (0.32, 0.124, 0.065), 0.94)
    welt = material("oat_welt", (0.28, 0.213, 0.15), 0.94)
    box("walnut_plinth", (0, 0, 0.072), (2.59, 0.99, 0.144), wood, 0.029)
    box("upholstered_base", (0, 0, 0.242), (2.75, 1.06, 0.266), cloth, 0.065)
    box("backrest", (0, -0.41, 0.60), (2.68, 0.25, 0.635), cloth, 0.084)
    for index, x in enumerate((-0.772, 0, 0.772), 1):
        upholstered(f"seat_{index}", (x, 0.115, 0.443), (0, 0, 0),
                    (0.772, 0.797, 0.174), cushion, welt, index + 0.4)
        upholstered(f"back_cushion_{index}", (x, -0.221, 0.739), (-78, (index - 2) * 0.8, 0),
                    (0.78, 0.515, 0.237), cushion, welt, index * 1.69)
    for index, x in enumerate((-1.262, 1.262), 1):
        upholstered(f"arm_{index}", (x, 0.022, 0.516), (0, 90, 0),
                    (0.373, 0.978, 0.253), cloth, welt, index + 0.2)
    upholstered("olive_pillow", (-0.921, 0.070, 0.728), (-69, -13, -22),
                (0.472, 0.406, 0.198), olive, olive, 2.1, True)
    upholstered("clay_pillow", (0.922, 0.126, 0.718), (-67, 12, 25),
                (0.488, 0.360, 0.204), terracotta, terracotta, 3.2, True)
    drape_throw()
    write_asset("haven_sofa", source_dir, asset_dir)


def build_marker(source_dir, asset_dir):
    reset_scene()
    blue = material("calibration_blue", (0.05, 0.34, 0.58), 0.48)
    gold = material("calibration_gold", (0.65, 0.28, 0.055), 0.42)
    box("one_meter_cube", (0, 0, 0.5), (1, 1, 1), blue)
    marker = box("forward_marker", (0, 0.75, 0.2), (0.2, 0.2, 0.2), gold)
    bpy.context.scene.frame_end = 25
    for frame, height in ((1, 0.2), (13, 0.6), (25, 0.2)):
        marker.location.z = height
        marker.keyframe_insert(data_path="location", frame=frame)
    marker.animation_data.action.name = "marker_pulse"
    bpy.context.scene.frame_set(1)
    write_asset("import_marker", source_dir, asset_dir)


def build_chime(path):
    sample_rate = 22050
    frames = bytearray()
    for index in range(int(sample_rate * 0.32)):
        time = index / sample_rate
        envelope = min(1.0, time * 180) * (1 - time / 0.32) ** 3
        value = sum(math.sin(math.tau * frequency * time) for frequency in (523.25, 659.25, 783.99))
        frames.extend(struct.pack("<h", int(2200 * value * envelope)))
    with wave.open(str(path), "wb") as clip:
        clip.setparams((1, 2, sample_rate, 0, "NONE", "not compressed"))
        clip.writeframes(frames)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("root", type=Path)
    parser.add_argument("--sofa-only", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    source_dir = args.root / "art" / "source"
    asset_dir = args.root / "game" / "assets"
    source_dir.mkdir(parents=True, exist_ok=True)
    asset_dir.mkdir(parents=True, exist_ok=True)
    build_sofa(source_dir, asset_dir)
    if args.sofa_only:
        return
    build_marker(source_dir, asset_dir)
    build_chime(asset_dir / "lamp_chime.wav")


if __name__ == "__main__":
    main()
