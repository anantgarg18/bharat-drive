"""Build Bharat Drive's original sandstone and steel street-entry GLBs."""
from math import cos, pi, sin
from pathlib import Path

import bpy


def material(name, color, roughness, metallic=0.0):
    surface = bpy.data.materials.new(name)
    surface.diffuse_color = (*color, 1.0)
    surface.roughness = roughness
    surface.metallic = metallic
    return surface


def prism(name, outline, from_depth, to_depth, surface):
    """Extrude an architectural section in metres. Negative Y faces the street."""
    count = len(outline)
    points = [(x, depth, height) for depth in (from_depth, to_depth) for x, height in outline]
    faces = [tuple(range(count - 1, -1, -1)), tuple(range(count, 2 * count))]
    for i in range(count):
        j = (i + 1) % count
        faces.append((i, j, j + count, i + count))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    mesh.materials.append(surface)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def panel(name, x1, x2, low, high, front, back, surface):
    return prism(name, [(x1, low), (x2, low), (x2, high), (x1, high)], front, back, surface)


def delhi():
    stone = material("Terracotta render", (.49, .24, .135), .91)
    wood = material("Dark timber", (.12, .071, .042), .77)
    for side in (-1, 1):
        x = side * 1.08
        panel("Pilaster", x - .16, x + .16, .12, 2.03, -.22, .29, stone)
        panel("Pier foot", x - .24, x + .24, .10, .34, -.42, .29, stone)
    for i in range(8):
        a = i * pi / 8
        b = (i + 1) * pi / 8
        outline = [(r * cos(t), 1.96 + .62 * r * sin(t)) for r, t in (
            (.91, a), (1.20, a + .010), (1.20, b - .010), (.91, b)
        )]
        prism("Arch voussoir", outline, -.28, .26, stone)
    panel("Recessed timber door", -.86, .86, .09, 2.04, .13, .26, wood)
    for i in range(7):
        x = (i - 3) * .22
        panel("Timber fanlight bar", x - .024, x + .024, 1.87, 2.32, .01, .14, wood)
    panel("Stone threshold", -1.28, 1.28, .0, .13, -.41, .28, stone)


def gurugram():
    steel = material("Dark aluminium", (.116, .144, .177), .46, .50)
    glazing = material("Blue-green entrance glazing", (.072, .23, .26), .28, .23)
    panel("Glazed lobby face", -2.0, 2.0, .14, 2.84, .02, .20, glazing)
    for i in range(6):
        x = (i - 2.5) * .80
        panel("Slender mullion", x - .026, x + .026, .12, 3.03, -.02, .15, steel)
    prism("Folded standing-seam canopy", [
        (-2.16, 2.76), (-1.31, 2.95), (1.25, 3.03), (2.14, 2.86),
        (2.14, 2.97), (1.25, 3.14), (-1.31, 3.06), (-2.16, 2.87),
    ], -.98, .17, steel)
    for x in (-1.76, 1.76):
        panel("Canopy post", x - .043, x + .043, .12, 2.92, -.76, -.68, steel)
    panel("Concrete plinth", -2.02, 2.02, .0, .13, -.82, .17, steel)


def build(output, builder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    builder()
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB")


if __name__ == "__main__":
    folder = Path("assets/architecture").resolve()
    folder.mkdir(parents=True, exist_ok=True)
    build(folder / "delhi_portal.glb", delhi)
    build(folder / "gurugram_entry.glb", gurugram)
