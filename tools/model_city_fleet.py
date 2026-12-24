"""Generate original low-poly Bharat Drive road-car meshes.

Run from the repository root: blender --background --python tools/model_city_fleet.py
Axes in the table follow the game. Blender uses +Y as vehicle forward.
"""
from math import copysign, cos, pi, sin
from pathlib import Path

import sys

import bpy


def sculpt(name, sections, exponent, sides=16):
    verts = []
    for z, width, low, high in sections:
        for i in range(sides):
            angle = i * 2 * pi / sides
            x, y = cos(angle), sin(angle)
            crown = copysign(abs(y) ** exponent, y)
            verts.append((width * copysign(abs(x) ** exponent, x), -z,
                          (low + high + (high - low) * crown) / 2))
    faces = [tuple(range(sides - 1, -1, -1))]
    for step in range(len(sections) - 1):
        a = step * sides
        b = a + sides
        for i in range(sides):
            j = (i + 1) % sides
            faces.append((a + i, a + j, b + j, b + i))
    tail = (len(sections) - 1) * sides
    faces.append(tuple(tail + i for i in range(sides)))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for face in mesh.polygons:
        face.use_smooth = len(face.vertices) == 4
    obj.select_set(False)


# Each tuple sets wheel-to-wheel proportions, stance and greenhouse positions.
FLEET = {
    "compact": (1.75, 1.55, 3.60, 0.60, -0.18, 0.51, 0.84, 0.37),
    "terrain": (2.10, 1.95, 4.80, 0.66, -0.28, 0.61, 0.87, 0.26),
    "sedan": (1.92, 1.60, 4.80, 0.59, -0.18, 0.34, 0.62, 0.38),
    "swiftback": (1.79, 1.50, 3.86, 0.61, -0.13, 0.47, 0.76, 0.32),
    "metro": (1.66, 1.50, 3.45, 0.57, -0.25, 0.43, 0.86, 0.43),
}


def model(name, profile):
    width, h, length, shoulder, screen, rear_roof, hatch, shape = profile
    w, l = width / 2, length / 2
    belt = h * shoulder
    sculpt("PaintedBody", [(l*z, w*x, y, belt*t) for z,x,y,t in [
        (-1, .66, .44, .70), (-.985, .81, .34, .81), (-.94, .94, .28, .88),
        (-.84, .98, .26, .92), (-.66, 1, .27, 1),
        (-.35, .99, .27, 1), (.24, .98, .27, .995), (.62, 1, .27, 1),
        (.85, .97, .28, .99), (.96, .86, .32, .93), (1, .75, .41, .85)
    ]], shape)
    sculpt("Glazing", [(l*z, w*x, belt + lo, h*top) for z,x,lo,top in [
        (-.65, .76, -.03, shoulder+.035), (screen-.11, .78, -.025, .81),
        (screen, .75, -.01, .92), (screen+.12, .74, -.01, .94),
        (rear_roof, .73, -.015, .93), (hatch-.10, .75, -.025, .82),
        (hatch, .78, -.035, shoulder+.02)
    ]], shape * .8)
    sculpt("RoofSkin", [(l*z, w*x, h*lo, h*top) for z,x,lo,top in [
        (screen-.025,.73,.89,.922), (screen+.12,.752,.91,.98),
        (screen+.28,.75,.92,1), (rear_roof-.10,.745,.92,.986),
        (rear_roof+.02,.71,.905,.942)
    ]], .37)


def model_van():
    # Rounded, high cargo roof, sloped cab glass and a short cab-over bonnet.
    sculpt("PaintedBody", [
        (-2.50, .68, .47, 1.15), (-2.42, .85, .38, 1.24),
        (-2.23, .93, .34, 1.40), (-1.89, .967, .33, 1.52),
        (-1.42, .97, .33, 1.53), (-.78, .97, .33, 2.26),
        (-.38, .97, .33, 2.35), (1.87, .97, .33, 2.35),
        (2.28, .94, .34, 2.31), (2.46, .87, .38, 2.22),
        (2.50, .73, .45, 2.14),
    ], .20)
    sculpt("Glazing", [
        (-1.92, .73, 1.46, 1.54), (-1.76, .84, 1.46, 1.69),
        (-1.18, .88, 1.48, 2.13), (-.77, .89, 1.51, 2.15),
        (-.65, .82, 1.53, 2.13),
    ], .26)


def model_apex():
    sculpt("PaintedBody", [
        (-2.35, .62, .36, .57), (-2.26, .87, .28, .65),
        (-2.06, .98, .23, .68), (-1.60, 1.025, .20, .74),
        (-1.10, .98, .22, .77), (-.42, .90, .23, .69),
        (.35, .93, .23, .69), (.87, 1.02, .23, .77),
        (1.53, 1.025, .24, .79), (2.13, .99, .28, .70),
        (2.31, .86, .34, .64), (2.35, .70, .40, .60),
    ], .30)
    sculpt("Glazing", [
        (-1.39, .68, .71, .78), (-.86, .72, .66, 1.10),
        (-.43, .73, .64, 1.19), (.16, .71, .63, 1.22),
        (.63, .74, .64, 1.13), (1.26, .79, .68, .76),
    ], .40)
    sculpt("RoofSkin", [
        (-.52, .62, 1.102, 1.16), (-.18, .68, 1.13, 1.235),
        (.20, .67, 1.13, 1.26), (.56, .61, 1.047, 1.15),
    ], .39)


def model_aero_coupe():
    # The low nose feeds into narrow door sills, then broad rear haunches.
    sculpt("PaintedBody", [
        (-2.20, .52, .30, .48), (-2.13, .74, .27, .54),
        (-1.98, .86, .25, .60), (-1.64, .95, .24, .75),
        (-1.15, .93, .23, .79), (-.57, .86, .22, .73),
        (.06, .84, .22, .71), (.61, .90, .23, .76),
        (1.01, .96, .23, .81), (1.55, .965, .24, .78),
        (1.89, .90, .25, .70), (2.15, .80, .28, .65),
        (2.20, .70, .34, .61),
    ], .28, sides=12)
    sculpt("Glazing", [
        (-1.17, .66, .716, .79), (-.94, .68, .70, .92),
        (-.59, .67, .69, 1.10), (-.26, .66, .69, 1.18),
        (.18, .65, .69, 1.18), (.59, .67, .70, 1.06),
        (.92, .68, .72, .91), (1.34, .74, .75, .79),
    ], .38, sides=12)
    sculpt("RoofSkin", [
        (-.58, .57, 1.065, 1.107), (-.32, .61, 1.12, 1.188),
        (.03, .63, 1.12, 1.21), (.32, .61, 1.09, 1.16),
        (.57, .57, 1.02, 1.066),
    ], .40, sides=12)


def model_auto():
    sculpt("PaintedBody", [
        (-1.40,.19,.52,.73), (-1.33,.28,.46,.86),
        (-1.19,.37,.38,1.00), (-.96,.48,.32,1.06),
        (-.58,.59,.28,.97), (-.23,.67,.27,.85),
        (.22,.69,.27,.88), (.67,.72,.25,.96),
        (1.20,.71,.27,1.02), (1.37,.64,.32,.95), (1.40,.59,.39,.88),
    ], .43)
    sculpt("RoofSkin", [
        (-1.00,.40,1.60,1.65), (-.83,.49,1.66,1.72),
        (-.57,.57,1.69,1.79), (-.14,.64,1.72,1.83),
        (.65,.69,1.73,1.85), (1.14,.68,1.68,1.81),
        (1.36,.60,1.61,1.72),
    ], .52)
    # Swept laminated screen with an open passenger compartment behind it.
    vertices = []
    for x in (-1, -.67, -.33, 0, .33, .67, 1):
        vertices.extend([
            (.435*x, 1.135-.083*x*x, 1.022+.04*x*x),
            (.432*x, .875-.053*x*x, 1.64-.042*x*x),
        ])
    faces = [(i, i+1, i+3, i+2) for i in range(0, 12, 2)]
    mesh = bpy.data.meshes.new("Glazing")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    screen = bpy.data.objects.new("Glazing", mesh)
    bpy.context.collection.objects.link(screen)


def model_pickup():
    sculpt("PaintedBody", [
        (-2.625,.72,.51,.91), (-2.56,.88,.37,1.07),
        (-2.40,.98,.34,1.15), (-2.06,1.023,.34,1.18),
        (-1.64,1.01,.33,1.17), (-1.13,.96,.32,1.18),
        (-.37,.97,.31,1.13), (.62,1.018,.32,1.06),
        (1.13,1.025,.34,1.08), (2.29,1.014,.34,1.08),
        (2.57,.91,.40,1.03), (2.625,.82,.46,.98),
    ], .21)
    sculpt("Glazing", [
        (-1.69,.78,1.125,1.16), (-1.42,.85,1.12,1.49),
        (-1.04,.86,1.10,1.78), (-.74,.87,1.10,1.82),
        (.23,.88,1.10,1.82), (.56,.87,1.10,1.76), (.68,.90,1.10,1.25),
    ], .23)
    sculpt("RoofSkin", [
        (-1.16,.79,1.68,1.73), (-.94,.85,1.74,1.85),
        (-.58,.87,1.76,1.90), (.28,.88,1.75,1.90), (.59,.80,1.69,1.80),
    ], .30)


def main():
    out = Path("assets/garage").resolve()
    out.mkdir(parents=True, exist_ok=True)
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [*FLEET, "van", "apex", "aero_coupe", "city_auto", "ridge_pickup"]
    for name in names:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        if name == "van":
            model_van()
        elif name == "apex":
            model_apex()
        elif name == "aero_coupe":
            model_aero_coupe()
        elif name == "city_auto":
            model_auto()
        elif name == "ridge_pickup":
            model_pickup()
        else:
            model(name, FLEET[name])
        bpy.ops.export_scene.gltf(filepath=str(out / f"{name}.glb"),
                                  export_format="GLB", export_materials="NONE")


if __name__ == "__main__":
    main()
