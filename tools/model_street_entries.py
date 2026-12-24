"""Build Bharat Drive's original sandstone and steel street-entry GLBs."""
from math import cos, pi, sin
from pathlib import Path
import sys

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


def sector_four():
    brick = material("Buff brick", (.55, .35, .24), .92)
    steel = material("Green painted steel", (.095, .19, .145), .65)
    panel("Low perimeter wall", -2.1, 2.1, 0.0, .44, -.68, -.39, brick)
    for x in (-1.9, -.91, .91, 1.9):
        panel("Gate pier", x-.10, x+.10, .0, 1.71, -.73, -.30, brick)
        panel("Pier coping", x-.16, x+.16, 1.65, 1.76, -.79, -.26, brick)
    for x in (-.73, -.48, -.24, 0.0, .24, .48, .73):
        panel("Gate bar", x-.035, x+.035, .37, 1.48, -.55, -.50, steel)
    panel("Gate cross rail", -.91, .91, 1.25, 1.32, -.57, -.48, steel)


def sector_seven():
    plaster = material("Mustard painted plaster", (.68, .42, .21), .87)
    glass = material("Green display glazing", (.09, .23, .22), .39)
    panel("Shop sill", -2.1, 2.1, .0, .18, -.56, .30, plaster)
    for x in (-1.34, 1.34):
        panel("Shop display", x-.62, x+.62, .47, 2.43, .18, .31, glass)
        panel("Recessed display sill", x-.67, x+.67, .37, .52, -.30, .35, plaster)
    for x in (-2.13, -.64, .64, 2.13):
        panel("Storefront jamb", x-.11, x+.11, .14, 2.53, -.28, .32, plaster)
    panel("Canopy", -2.27, 2.27, 2.57, 2.74, -.82, .26, plaster)
    panel("Recessed shop fascia", -2.2, 2.2, 2.27, 2.58, -.23, .32, glass)


def new_colony():
    plaster = material("Painted red oxide", (.48, .14, .085), .91)
    timber = material("Teal painted timber", (.08, .22, .205), .69)
    for x in (-1.31, 1.31):
        panel("Market terrace pier", x-.11, x+.11, .06, 2.55, -.33, .30, plaster)
    panel("Recessed double shutter", -1.16, 1.16, .18, 2.15, .19, .34, timber)
    for x in (-.76, 0.0, .76):
        panel("Shutter frame", x-.035, x+.035, .2, 2.28, .09, .30, plaster)
    panel("Projected floor slab", -1.53, 1.53, 2.37, 2.54, -.83, .32, plaster)
    panel("Terrace top rail", -1.43, 1.43, 3.21, 3.28, -.71, -.57, timber)
    for x in (-1.34, -1.0, -.67, -.34, 0.0, .34, .67, 1.0, 1.34):
        panel("Terrace railing", x-.035, x+.035, 2.51, 3.23, -.68, -.60, timber)


def cyber_station():
    roof = material("Pale standing-seam roof", (.58, .63, .63), .48, .38)
    steel = material("Dark coated station steel", (.12, .22, .26), .66)
    glass = material("Blue platform screens", (.12, .26, .31), .42, .22)
    outer = [(x, 2.65 + 1.65 * sin(pi * (x + 5.0) / 10.0)) for x in
             (-5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5)]
    inner = [(x, height - .17) for x, height in reversed(outer)]
    prism("Curved station canopy", outer + inner, -18.0, 18.0, roof)
    for x in (-4.55, 4.55):
        for centre in (-14.5, -7.25, 0.0, 7.25, 14.5):
            panel("Platform column", x-.105, x+.105, .0, 3.04, centre-.11, centre+.11, steel)
        for span in (-10.6, -.5, 9.6):
            panel("Platform safety screen", x-.065, x+.065, .18, 1.40, span-4.1, span+4.1, glass)
        panel("Platform edge beam", x-.14, x+.14, .0, .20, -17.7, 17.7, steel)
    for centre in (-14.5, -7.25, 0.0, 7.25, 14.5):
        prism("Station transverse truss", [(x, y-.19) for x,y in outer] +
              [(x,y-.34) for x,y in reversed(outer)], centre-.14, centre+.14, steel)


def classic_arcade():
    stone = material("Honey sandstone", (.69, .40, .22), .86)
    timber = material("Deep indigo shutters", (.048, .115, .21), .75)
    brass = material("Aged bronze fittings", (.38, .21, .075), .54, .32)
    panel("Recessed paired doors", -1.53, 1.53, .34, 2.53, -.04, .10, timber)
    for x in (-1.73, 1.73):
        panel("Tall plinth pier", x-.21, x+.21, .16, 2.12, -.37, .09, stone)
        panel("Layered base", x-.29, x+.29, .12, .43, -.48, .09, stone)
        panel("Impost", x-.27, x+.27, 1.95, 2.18, -.46, .09, stone)
    for step in range(9):
        a = step * pi / 9
        b = (step + 1) * pi / 9
        points = [(r * cos(t), 1.98 + .51 * r * sin(t)) for r, t in (
            (1.51, a), (1.93, a+.006), (1.93, b-.006), (1.51, b)
        )]
        prism("Segmented sandstone arch", points, -.38, .08, stone)
    for x in (-.95, -.55, .55, .95):
        panel("Shutter slat", x-.028, x+.028, .55, 2.06, -.086, -.041, brass)
    panel("Central shutter seam", -.025, .025, .34, 2.30, -.079, -.040, brass)
    panel("Stone sill", -1.83, 1.83, .05, .22, -.48, .12, stone)


def colony_lattice():
    terracotta = material("Oxide plaster", (.54, .18, .105), .87)
    cream = material("Perforated limewash screen", (.77, .57, .35), .91)
    timber = material("Petrol-green window frame", (.10, .25, .23), .61)
    panel("Balcony base", -1.62, 1.62, 0.0, .16, -.91, .17, terracotta)
    panel("Folded projecting chajja", -1.70, 1.70, 1.77, 1.95, -1.04, .15, terracotta)
    for x in (-1.56, 1.56):
        panel("Balcony pier", x-.07, x+.07, .12, 1.82, -.86, .12, terracotta)
    for x in (-1.4, -.95, -.50, -.05, .40, .85, 1.30):
        panel("Vertical screen mullion", x-.038, x+.038, .17, 1.72, -.83, -.71, cream)
    for height in (.42, .73, 1.04, 1.35, 1.66):
        panel("Horizontal lattice bar", -1.53, 1.53, height-.038, height+.038, -.87, -.70, cream)
    panel("Recessed balcony glazing", -1.25, 1.25, .24, 1.62, -.12, -.06, timber)


def malviya_metro_gate():
    sandstone = material("Muted Delhi sandstone", (.53, .29, .19), .91)
    metal = material("Painted metro canopy steel", (.09, .20, .24), .46, .19)
    glass = material("Smoked blue entrance glazing", (.11, .27, .30), .38, .24)
    for side in (-1, 1):
        x = side * 2.30
        panel("Station stair parapet", x-.19, x+.19, .02, .73, -1.86, 1.70, sandstone)
        panel("Parapet cap", x-.24, x+.24, .70, .80, -1.91, 1.74, sandstone)
        for z in (-1.68, 1.45):
            panel("Steel entry post", x-.055, x+.055, .63, 3.02, z-.055, z+.055, metal)
        panel("Side screen", x-.026, x+.026, .78, 2.23, -.95, 1.42, glass)
        for z in (-.97, .20, 1.39):
            panel("Screen mullion", x-.057, x+.057, .72, 2.29, z-.038, z+.038, metal)
        panel("Side screen rail", x-.049, x+.049, 2.22, 2.30, -.98, 1.45, metal)
    for step in range(5):
        panel("Entrance tread", -2.08, 2.08, 0.0, .10 + step*.07,
              -1.68 + step*.35, 1.49, sandstone)
    panel("Landing backscreen", -2.27, 2.27, .43, 2.39, 1.38, 1.47, glass)
    width = 2.68
    arc = [(x, 2.76 + .84*cos((x/width)*pi*.5))
           for x in (-2.68, -2.3, -1.6, -.8, 0.0, .8, 1.6, 2.3, 2.68)]
    prism("Segmented arch canopy", arc + [(x, y-.13) for x, y in reversed(arc)],
          -2.03, 1.92, metal)
    for z in (-1.82, 1.72):
        prism("Canopy end rib", [(x, y-.1) for x, y in arc] +
              [(x, y-.22) for x, y in reversed(arc)], z-.04, z+.04, sandstone)
    panel("Fascia", -1.85, 1.85, 2.64, 3.02, -2.02, -1.94, metal)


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
    designs = {
        "delhi_portal": delhi,
        "gurugram_entry": gurugram,
        "sector_four": sector_four,
        "sector_seven": sector_seven,
        "new_colony": new_colony,
        "cyber_station": cyber_station,
        "classic_arcade": classic_arcade,
        "colony_lattice": colony_lattice,
        "malviya_metro_gate": malviya_metro_gate,
    }
    requested = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else designs
    for name in requested:
        build(folder / f"{name}.glb", designs[name])
