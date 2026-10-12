"""Export every model's game pieces for Roblox (does not touch the game).

Run:  blender -b --factory-startup --python tools/blender/export.py [-- model ...]
Writes tools/blender/export/ (git-ignored):
  <model>.fbx / <model>.obj  - every piece as its own mesh (Ctx_*, physics ghosts, the stand-in rider and the
                               model's EXPORT_SKIP list are left out; export_extras() adds export-only pieces)
  <model>_manifest.json      - per piece, in Roblox vehicle/hazard-local studs (x fwd, y up, z depth): bounding box
                               centre + size, pivot (object origin), colour (sRGB 0-255), suggested Material,
                               triangle count. Place each imported MeshPart by its box centre relative to the
                               model origin, then check its Size against the manifest.
Units: 1 Blender unit = 1 stud. In Studio's 3D importer pick file units = studs and compare a size with the
manifest (each model's notes name one size to check).
"""
import importlib
import json
import os
import runpy
import sys

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.join(ROOT, "models")
OUT = os.path.join(ROOT, "export")
os.makedirs(OUT, exist_ok=True)
sys.path.insert(0, MODELS)
import _kit  # noqa: E402

NEON = ("Glow", "Button")


def srgb255(c):
    def enc(v):
        v = max(0.0, min(1.0, v))
        return v * 12.92 if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055
    return [round(enc(c[i]) * 255) for i in range(3)]


def to_rbx(v):
    return [round(v.x, 4), round(v.z, 4), round(-v.y, 4)]


def clear(coll):
    for ob in list(coll.all_objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for child in list(coll.children):
        bpy.data.collections.remove(child)
    bpy.data.collections.remove(coll)


def export_model(name):
    importlib.reload(_kit)
    mod = runpy.run_path(os.path.join(MODELS, f"{name}.py"), run_name=f"trt_export_{name}")
    scene = bpy.context.scene
    coll = bpy.data.collections.new(f"EXP_{name}")
    scene.collection.children.link(coll)
    ghosts = bpy.data.collections.new(f"EXP_{name}_ghosts")
    coll.children.link(ghosts)
    mod["build"](_kit, coll, ghosts)
    if "export_extras" in mod:
        mod["export_extras"](_kit, coll)
    skip = set(mod.get("EXPORT_SKIP", []))
    pieces = [ob for ob in coll.objects if ob.type == "MESH" and not ob.name.startswith("Ctx_") and ob.name not in skip]
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    manifest = {}
    for ob in pieces:
        ev = ob.evaluated_get(deps)
        me = ev.to_mesh()
        pts = [ob.matrix_world @ v.co for v in me.vertices]
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        ev.to_mesh_clear()
        lo = Vector([min(p[i] for p in pts) for i in range(3)])
        hi = Vector([max(p[i] for p in pts) for i in range(3)])
        size = hi - lo
        mat = ob.data.materials[0] if ob.data.materials else None
        manifest[ob.name] = {
            "centre": to_rbx((lo + hi) / 2),
            "size": [round(size.x, 4), round(size.z, 4), round(size.y, 4)],
            "pivot": to_rbx(ob.matrix_world.translation),
            "color": srgb255(mat.diffuse_color) if mat else None,
            "material": "Neon" if any(k in ob.name for k in NEON) else "SmoothPlastic",
            "tris": tris,
        }
    for ob in bpy.context.view_layer.objects:
        ob.select_set(False)
    for ob in pieces:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    base = os.path.join(OUT, name)
    bpy.ops.export_scene.fbx(filepath=base + ".fbx", use_selection=True, object_types={"MESH"}, use_mesh_modifiers=True,
                             mesh_smooth_type="FACE", apply_unit_scale=True, apply_scale_options="FBX_SCALE_ALL",
                             axis_forward="-Z", axis_up="Y", add_leaf_bones=False, bake_anim=False)
    bpy.ops.wm.obj_export(filepath=base + ".obj", export_selected_objects=True, apply_modifiers=True,
                          export_materials=True, forward_axis="NEGATIVE_Z", up_axis="Y", export_triangulated_mesh=True)
    with open(base + "_manifest.json", "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=1)
    clear(coll)
    print(f"[export] {name}: {len(pieces)} pieces, {sum(m['tris'] for m in manifest.values())} triangles")


argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
names = argv or sorted(f[:-3] for f in os.listdir(MODELS) if f.endswith(".py") and not f.startswith("_"))
for ob in list(bpy.data.objects):  # factory scene: drop the default cube / camera / light
    bpy.data.objects.remove(ob, do_unlink=True)
for n in names:
    export_model(n)
