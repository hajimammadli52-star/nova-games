"""Build and bake the original Duman Limanı miniatures with Blender 4.3.

blender -b -t 4 -P art/characters/source/build.py
"""
from pathlib import Path
from math import radians

import bpy
from mathutils import Matrix, Vector

SOURCE = Path(__file__).resolve().parent
OUT = SOURCE.parent
CELL = 144
COLS = 8
ROWS = 5
KINDS = ("spear", "archer", "bandit", "ranger", "mistling", "warden")
SKIN = "#b47d59"
INK = "#182c30"
LEATHER = "#42302b"
STEEL = "#80a19f"
GOLD = "#e0ad64"
PALE = "#f3db9a"
MATERIALS = {}


def color(hex_code):
    srgb = [int(hex_code[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(value / 12.92 if value < 0.04045 else ((value + 0.055) / 1.055) ** 2.4 for value in srgb) + (1,)


def material(hex_code):
    if hex_code not in MATERIALS:
        entry = bpy.data.materials.new(hex_code)
        entry.diffuse_color = color(hex_code)
        MATERIALS[hex_code] = entry
    return MATERIALS[hex_code]


def place(obj, name, target, at, paint=None):
    obj.name = name
    obj.parent = target
    obj.location = at
    if paint:
        obj.data.materials.append(material(paint))
    return obj


def pivot(name, target, at):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.empty_display_size = 0.12
    return place(obj, name, target, at)


def orb(name, target, at, scale, paint, detail=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail)
    obj = place(bpy.context.object, name, target, at, paint)
    obj.scale = scale
    return obj


def block(name, target, at, scale, paint, bevel=0.03):
    bpy.ops.mesh.primitive_cube_add(size=1)
    obj = bpy.context.object
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    place(obj, name, target, at, paint)
    modifier = obj.modifiers.new("Bevelled edges", "BEVEL")
    modifier.width = bevel
    modifier.segments = 1
    return obj


def shaft(name, target, first, last, radius, paint, tip=None, sides=8):
    line = Vector(last) - Vector(first)
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=radius if tip is None else tip, depth=line.length)
    obj = place(bpy.context.object, name, target, (Vector(first) + Vector(last)) / 2, paint)
    obj.rotation_euler = line.to_track_quat("Z", "Y").to_euler()
    return obj


def plate(name, target, contour, near, far, paint):
    count = len(contour)
    verts = [(x, y, z) for y in (near, far) for x, z in contour]
    faces = [tuple(reversed(range(count))), tuple(range(count, count * 2))]
    for i in range(count):
        j = (i + 1) % count
        faces.append((i, j, j + count, i + count))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material(paint))
    obj.parent = target
    return obj


def bow(target, paint, longbow):
    scale = 1.15 if longbow else 1.0
    points = [(0.11, -0.02, value * scale - 0.45) for value in (-0.61, -0.53, 0.53, 0.61)]
    points[1] = (0.28, -0.02, points[1][2])
    points[2] = (0.28, -0.02, points[2][2])
    arc = [points[0], points[1], (0.43, -0.02, -0.45), points[2], points[3]]
    for first, last in zip(arc, arc[1:]):
        shaft("Laminated bow", target, first, last, 0.048, paint, sides=6)
    shaft("Bowstring", target, arc[0], arc[-1], 0.012, PALE)
    shaft("Wrapped bow grip", target, (0.42, -0.02, -0.56), (0.42, -0.02, -0.34), 0.058, LEATHER)


def make(kind, index):
    colors = {
        "spear": ("#397b75", "#235050", "#f2be77"), "archer": ("#376c7d", "#234555", "#f0ce86"),
        "bandit": ("#a34836", "#5f2c29", "#ffad75"), "ranger": ("#60874e", "#294f42", "#e5cf91"),
        "mistling": ("#8366b1", "#3c345f", "#b9f4e7"), "warden": ("#63798e", "#2c3c53", "#f2be77"),
    }
    cloth, shade, trim = colors[kind]
    caster = kind == "mistling"
    armored = kind in ("spear", "warden")
    heavy = kind == "warden"
    root = pivot(kind, None, (index * 3.4, 0, 0))
    torso = pivot("Torso", root, (0, 0, 1.18))
    head = pivot("Head", torso, (0, -0.025, 0.72))
    arms = [pivot(label, torso, (x, 0, 0.45)) for label, x in (("Shield arm", -0.35), ("Weapon arm", 0.35))]
    legs = [pivot(label, root, (x, 0, 1.12)) for label, x in (("Left leg", -0.17), ("Right leg", 0.17))]
    for leg in legs:
        shaft("Breeches", leg, (0, 0, -0.05), (0, 0, -0.53), 0.154, shade, 0.126)
        shaft("Greave" if armored else "Bound leather", leg, (0, 0, -0.52), (0, 0, -0.94), 0.122, STEEL if armored else LEATHER, 0.112)
        block("Boot", leg, (0, -0.07, -0.992), (0.25, 0.38, 0.22), INK, 0.04)
        shaft("Boot binding", leg, (-0.11, -0.112, -0.73), (0.11, -0.112, -0.73), 0.032, trim)
    if kind in ("ranger", "bandit"):
        plate("Weather cape", torso, [(-.38,.44),(.30,.52),(.33,-.69),(.02,-.60),(-.37,-.75)], .17,.24,shade)
        orb("Cloak clasp", torso, (-.22,-.28,.43), (.088,.04,.085), trim)
    if caster:
        for i, x in enumerate((-0.25, 0, 0.25)):
            shaft("Frayed shroud", torso, (x * .8, .14, .05), (x * 1.35, .24, -.74 - i % 2 * .17), .20, shade if i % 2 else cloth, 0.02, 4)
        orb("Moonstone", torso, (0, -0.265, .28), (.155, .11, .17), trim)
    shaft("Brigandine" if armored else "Tunic", torso, (0, 0, -0.12), (0, 0, 0.58), .32, cloth, .414 if heavy else .36, 8)
    if armored:
        for layer in range(3):
            z = 0.08 + layer * 0.13
            plate("Overlapping breastplate", torso,
                  [(-.28,z+.09),(.28,z+.09),(.24,z-.035),(0,z-.08),(-.24,z-.035)],
                  -.335 - layer * .015, -.28, STEEL if layer != 1 else shade)
            for side in (-1, 1):
                orb("Breastplate rivet",torso,(side*.205,-.36-layer*.015,z+.016),(.031,.026,.033),trim)
    elif not caster:
        block("Leather belt pouch",torso,(-.29,-.223,-.23),(.215,.17,.25),LEATHER,.034)
        orb("Pouch clasp",torso,(-.29,-.324,-.19),(.042,.022,.034),trim)
    block("Belt", torso, (0, 0, -0.04), (0.64, 0.55, 0.11), LEATHER)
    block("Clasp", torso, (0, -.29, -.03), (0.16, 0.08, .125), trim)
    shaft("Collar", torso, (-.21, -.18, .57), (.21, -.18, .57), .092, trim)
    sash = block("Diagonal strap", torso, (0, -.288, 0.28), (.095, .063, .59), trim if armored else LEATHER)
    sash.rotation_euler.y = radians(-39)
    for side, arm in enumerate(arms):
        orb("Segmented shoulder", arm, (0, 0, 0), (.224 if heavy else .166, .20, .18), STEEL if armored else shade, 2)
        shaft("Sleeve", arm, (0, 0, -0.04), (0, 0, -.28), .117, cloth)
        shaft("Bracer", arm, (0, 0, -.27), (0, -.12, -.46), .115, LEATHER if not armored else STEEL, 0.092)
        orb("Glove", arm, (0, -.15, -.48), (.101, .098, .126), trim if armored else LEATHER)
    orb("Hood" if not armored else "Helmet", head, (0, .012, .205), (.285, .264, .33 if heavy else .293), shade if not armored else STEEL, 2)
    face = trim if caster else SKIN
    orb("Face", head, (0, -.198, .166), (.185, .126, .187), face, 2)
    if not caster:
        orb("Nose", head, (0, -.302, .156), (.057, .05, .061), SKIN)
    for x in (-.072, .072):
        orb("Eye", head, (x, -.309, .207), (.026, .018, .018), INK if not caster else PALE)
    if armored:
        shaft("Nasal bar", head, (0, -.310, .31), (0, -.334, .105), .04, trim, .033, 6)
        shaft("Helmet crest", head, (0, -.28, .306), (0, -.14, .47 if heavy else .42), .077, trim, 0.042)
        if heavy:
            shaft("Harbor guard plume", head, (0,-.08,.42),(0,.20,.59),.124,"#963d49",.054,6)
        for x in (-.20, .20):
            orb("Cheek guard", head, (x, -.16, .12), (.075, .104, .147), STEEL)
    elif kind == "bandit":
        block("Lower face-wrap", head, (0, -.263, .085), (.319, .129, .154), cloth, .04)
        shaft("Crimson head-wrap", head, (-.24, -.13, .328), (.22, -.17, .324), .072, trim, 0.04)
    elif caster:
        shaft("Pointed veil", head, (0, .05, .2), (-.11, .24, .575), .28, shade, 0.02, 6)
    else:
        shaft("Hood peak", head, (0, .04, .275), (-.12, .32, .39), .204, cloth, 0.025, 6)
        shaft("Quiver", torso, (-.15, .22, -.13), (.17, .29, .68), .142, LEATHER)
        for x in (.071, .155, .231):
            shaft("Quiver arrow", torso, (x, .27, .44), (x+.075, .29, .94), .018, PALE, sides=5)
            orb("Fletching", torso, (x+.065, .29, .88), (.057, .026, .083), trim)
    left, right = arms
    if kind == "spear" or heavy:
        outline = [(-.30,-.11),(-.245,.19),(.235,.19),(.30,-.11),(.19,-.42),(0,-.55),(-.19,-.42)]
        if heavy:
            outline = [(-.32,.18),(.28,.18),(.30,-.25),(.16,-.55),(0,-.62),(-.19,-.56),(-.32,-.26)]
        plate("Seagate shield rim", left, outline, -.33, -.22, trim)
        plate("Seagate shield", left, [(x * .83, (z+.13)*.83-.13) for x,z in outline], -.366, -.334, shade)
        shaft("Shield mast", left, (0,-.394,.13),(0,-.394,-.43),.028,trim)
        shaft("Shield crosspiece", left, (-.14,-.394,-.07),(.14,-.394,-.07),.024,trim)
        orb("Shield boss", left, (0,-.4,-.08), (.085,.04,.089), PALE)
    if kind == "spear":
        shaft("Ash spear", right, (.14,-.15,-1.00),(.14,-.15,.76),.043,"#876346")
        shaft("Spearhead socket", right, (.14,-.15,.65),(.14,-.15,.83),.075,trim,.068)
        shaft("Leaf spearhead", right, (.14,-.15,.83),(.14,-.15,1.17),.104,STEEL,.008,4)
    elif kind in ("archer", "ranger"):
        bow(left, trim, kind == "ranger")
    elif caster:
        for arm in arms:
            for x in (-.065, 0.0, .065):
                shaft("Fog talon",arm,(x,-.17,-.49),(x*1.5,-.31,-.69-abs(x)),.034,trim,.005,5)
    else:
        blade = STEEL if heavy else "#d4aaa0"
        shaft("Blade grip", right, (0,-.15,-.65),(0,-.15,-.31),.068,LEATHER)
        shaft("Crossguard", right, (-.185,-.15,-.36),(.185,-.15,-.36),.049,trim)
        shaft("Blade", right, (0,-.15,-.38),(0,-.17,-1.18 if heavy else -1.02),.12,blade,.01,4)
    return root, torso, head, arms, legs


def animate(kind, rig):
    from math import sin, tau
    root, torso, head, arms, legs = rig
    base_x = root.location.x
    ranged = kind in ("archer", "ranger")
    caster = kind == "mistling"
    for row in range(ROWS):
        for pose in range(COLS):
            phase = pose / (COLS - 1)
            sway = sin(pose * tau / COLS)
            exertion = (0.06, .23, .52, .82, 1.0, .63, .32, .12)[pose]
            root.rotation_euler = torso.rotation_euler = head.rotation_euler = (0, 0, 0)
            root.location = (base_x, 0, 0)
            torso.location.z = 1.18
            for index, arm in enumerate(arms):
                arm.rotation_euler = (radians(-10), radians(-14 if index == 0 else 14), 0)
            for leg in legs:
                leg.rotation_euler = (0, 0, 0)
            if row == 0:
                torso.rotation_euler.y = radians(sway * 4)
                torso.location.z += 0.028 * (1 + sway)
                head.rotation_euler.z = radians(sway * 7)
                arms[1].rotation_euler.x += radians(3 * sin(pose * tau / COLS + .6))
            elif row == 1:
                if caster:
                    torso.location.z += .11 + .07 * sin(pose * tau / COLS + .6)
                    torso.rotation_euler.x = radians(sway * 7)
                for index in (0, 1):
                    direction = 1 if index == 0 else -1
                    stride = 14 if caster else 24 if kind == "warden" else 35
                    legs[index].rotation_euler.x = radians(direction * sway * stride)
                    arms[index].rotation_euler.x += radians(-direction * sway * 21)
                root.location.z = 0.07 * abs(sway)
                torso.rotation_euler.y = radians(4 * sin(pose * tau / COLS + .7))
                torso.rotation_euler.z = radians(10 * sway)
            elif row == 2:
                torso.rotation_euler = (radians(exertion * 11),radians(exertion * 12),radians(-exertion * 18))
                if ranged:
                    arms[0].rotation_euler = (radians(-70 * exertion),radians(28 * exertion),radians(22 * exertion))
                    arms[1].rotation_euler = (radians(-98 * exertion),radians(-41 * exertion),radians(-24 * exertion))
                elif caster:
                    for side, arm in enumerate(arms):
                        arm.rotation_euler = (radians(-108 * exertion), radians((-24 if side == 0 else 24) * exertion),0)
                    torso.location.z += .14 * exertion
                else:
                    swing = (-44, -79, -111, -149, -208, -176, -112, -49)
                    thrust = (-30, -48, -72, -94, -114, -94, -63, -36)
                    arms[1].rotation_euler.x = radians((thrust if kind == "spear" else swing)[pose])
                    arms[1].rotation_euler.y += radians(18 * exertion)
                    legs[1].rotation_euler.x = radians(-16 * exertion)
            elif row == 3:
                recoil = (.28, .73, 1.0, .86, .65, .47, .30, .14)[pose]
                torso.rotation_euler = (radians(-26 * recoil), radians(-24 * recoil), 0)
                head.rotation_euler.x = radians(-16 * recoil)
                arms[0].rotation_euler.x = radians(-37 * recoil)
            elif row == 4:
                fall = phase * phase * (3 - 2 * phase)
                root.rotation_euler.y = radians(-68 * fall)
                root.rotation_euler.x = radians(-28 * fall)
                root.location.z = .025 + phase * .14
                torso.location.z -= .18 * phase
                arms[1].rotation_euler.x -= radians(52 * phase)
                legs[0].rotation_euler.x += radians(30 * phase)
            frame = row * COLS + pose + 1
            for piece in (root, torso, head, *arms, *legs):
                piece.keyframe_insert("rotation_euler", frame=frame)
                piece.keyframe_insert("location", frame=frame)


def configure(scene, columns, rows):
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = CELL * columns
    scene.render.resolution_y = CELL * rows
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    shading = scene.display.shading
    shading.light = "STUDIO"
    shading.studio_light = "paint.sl"
    shading.color_type = "MATERIAL"
    shading.show_shadows = True
    shading.show_cavity = True
    shading.cavity_type = "BOTH"
    shading.curvature_ridge_factor = 1.35
    shading.curvature_valley_factor = 1.25
    shading.show_specular_highlight = True


def bake(source, kind, root):
    render = bpy.data.scenes.new(kind + " baked")
    configure(render, COLS, ROWS)
    camera_data = bpy.data.cameras.new(kind + " camera")
    camera = bpy.data.objects.new("Orthographic camera", camera_data)
    render.collection.objects.link(camera)
    render.camera = camera
    direction = Vector((4.25, -8.5, 3.8))
    rotation = direction.to_track_quat("Z", "Y").to_matrix()
    camera.location = direction.normalized() * 25
    camera.rotation_euler = rotation.to_euler()
    camera_data.type = "ORTHO"
    step = 3.42
    camera_data.ortho_scale = step * max(COLS, ROWS)
    right, up = rotation.col[0], rotation.col[1]
    parts = [piece for piece in root.children_recursive if piece.type == "MESH"]
    for row in range(ROWS):
        for col in range(COLS):
            source.frame_set(row * COLS + col + 1)
            center = right * ((col - (COLS - 1) / 2) * step) + up * (((ROWS - 1) / 2 - row) * step)
            offset = center - Vector((root.location.x, 0, 1.22))
            for piece in parts:
                copy = piece.copy()
                render.collection.objects.link(copy)
                copy.parent = None
                copy.animation_data_clear()
                copy.matrix_world = Matrix.Translation(offset) @ piece.matrix_world
    render.render.filepath = str(OUT / (kind + "_atlas.png"))
    bpy.ops.render.render(write_still=True, scene=render.name)
    for piece in list(render.objects):
        bpy.data.objects.remove(piece, do_unlink=True)
    bpy.data.scenes.remove(render)
    bpy.data.cameras.remove(camera_data)


def main():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    scene = bpy.context.scene
    scene.name = "Duman Limanı · Döyüş vahidləri"
    scene.frame_start, scene.frame_end = 1, ROWS * COLS
    for index, name in enumerate(("Sakit", "Hərəkət", "Hücum", "Zədə", "Məğlubiyyət")):
        scene.timeline_markers.new(name, frame=index * COLS + 1)
    models = {}
    for index, kind in enumerate(KINDS):
        rig = make(kind, index)
        animate(kind, rig)
        models[kind] = rig[0]
    scene.frame_set(1)
    configure(scene, COLS, ROWS)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / "harbor-units.blend"), compress=True)
    for kind, root in models.items():
        bake(scene, kind, root)


if __name__ == "__main__":
    main()
