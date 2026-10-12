"""TROLL Ragdoll Tower live link for Blender.

Open Blender with it running:  blender.exe --python tools/blender/live_link.py
(or open this file in Blender's Scripting tab and press Run Script).

- Every model script in tools/blender/models/ (not starting with "_") is built into its own collection in the
  "TROLL Ragdoll Tower" scene. Saving a model script (or models/_kit.py) rebuilds it live in the open window.
- After each build it writes tools/blender/out/<model>_mechanics.json (moving parts spun a full turn: what they hit),
  tools/blender/out/<model>_report.json (objects, sizes, triangle counts, errors) and
  preview pictures out/<model>_side.png, _front.png, _back.png, _fit.png (side view with the physics parts),
  _rider_front.png / _rider_side.png (with the stand-in rider, if the model has one).
- One-off scripts dropped in tools/blender/cmd/*.py are run once (output in out/<name>.log) and deleted.
In background mode (blender -b --python live_link.py) it builds and renders everything once and exits.
"""
import contextlib
import importlib
import io
import json
import math
import os
import runpy
import sys
import time
import traceback

import bpy
from mathutils import Vector

_here = globals().get("__file__", "")
ROOT = os.path.dirname(os.path.abspath(_here)) if _here and os.path.isfile(_here) else \
    os.environ.get("TRT_BLENDER_ROOT", r"C:\Users\Brice\Documents\TROLLRagdollTower\tools\blender")
MODELS, OUT, CMD = (os.path.join(ROOT, d) for d in ("models", "out", "cmd"))
for d in (OUT, CMD):
    os.makedirs(d, exist_ok=True)
if MODELS not in sys.path:
    sys.path.insert(0, MODELS)

MAIN_SCENE, PREVIEW_SCENE = "TROLL Ragdoll Tower", "TRT Preview"
STATE = bpy.app.driver_namespace.setdefault("trt_live_link", {"mtimes": {}, "last": None, "framed": False})
STATE["busy"] = False


def log(msg):
    print("[live link]", msg)


def _scene(name):
    return bpy.data.scenes.get(name) or bpy.data.scenes.new(name)


def _collection(name, parent):
    coll = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if coll.name not in parent.children:
        parent.children.link(coll)
    return coll


def _clear(coll):
    for ob in list(coll.objects):
        data = ob.data
        bpy.data.objects.remove(ob, do_unlink=True)
        if data is not None and data.users == 0:
            bpy.data.meshes.remove(data)


def _model_files():
    return sorted(f[:-3] for f in os.listdir(MODELS) if f.endswith(".py") and not f.startswith("_"))


def _report(name, coll, ghosts, error=None):
    rep = {"model": name, "time": time.strftime("%H:%M:%S"), "error": error, "objects": {}}
    deps = bpy.context.evaluated_depsgraph_get()
    total = 0
    for ob in coll.objects:
        ev = ob.evaluated_get(deps)
        me = ev.to_mesh()
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        pts = [ob.matrix_basis @ v.co for v in me.vertices]
        ev.to_mesh_clear()
        total += tris
        lo = [round(min(p[i] for p in pts), 3) for i in range(3)] if pts else None
        hi = [round(max(p[i] for p in pts), 3) for i in range(3)] if pts else None
        rep["objects"][ob.name] = {"tris": tris, "min": lo, "max": hi}
    rep["total_tris"] = total
    with open(os.path.join(OUT, f"{name}_report.json"), "w", encoding="utf-8") as f:
        json.dump(rep, f, indent=1)
    return rep


def _world_mesh(ob, deps):
    ev = ob.evaluated_get(deps)
    me = ev.to_mesh()
    mw = ob.matrix_basis  # objects have no parents: basis = world, and it's valid even before a depsgraph update
    verts = [mw @ v.co for v in me.vertices]
    polys = [tuple(p.vertices) for p in me.polygons]
    ev.to_mesh_clear()
    return verts, polys


def _mechanics(name, coll, moving):
    """Spin every moving part a full turn (15 degree steps) about its pivot and list what it would pass through:
    out/<model>_mechanics.json = {body: {"<part> x <other>": [angles]}}. Empty lists everywhere = all clear."""
    from mathutils import Matrix
    from mathutils.bvhtree import BVHTree
    deps = bpy.context.evaluated_depsgraph_get()
    meshes = {ob.name: _world_mesh(ob, deps) for ob in coll.objects}

    def body_of(n):
        return next((pre for pre in moving if n.startswith(pre)), None)

    trees = {n: BVHTree.FromPolygons(v, p) for n, (v, p) in meshes.items()}
    result = {}
    for pre, (pivot, axis) in moving.items():
        pivot = Vector(pivot)
        mine = [n for n in meshes if body_of(n) == pre]
        others = {n: t for n, t in trees.items() if body_of(n) != pre}
        hits = {}
        for step in range(24):
            ang = step * 15
            rot = Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(ang), 4, Vector(axis)) @ Matrix.Translation(-pivot)
            for n in mine:
                v, p = meshes[n]
                t = BVHTree.FromPolygons([rot @ x for x in v], p)
                for on, ot in others.items():
                    if t.overlap(ot):
                        hits.setdefault(f"{n} x {on}", []).append(ang)
        result[pre] = hits
    with open(os.path.join(OUT, f"{name}_mechanics.json"), "w", encoding="utf-8") as f:
        json.dump(result, f, indent=1)
    return result


def _setup_preview(name, coll, ghosts):
    sc = _scene(PREVIEW_SCENE)
    for child in list(sc.collection.children):
        if child.name.startswith("TRT_"):
            sc.collection.children.unlink(child)
    sc.collection.children.link(coll)
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1100, 800, 100
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "Standard"
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.color_type = "MATERIAL"
    sh.show_cavity = False  # plain plastic look, like Roblox
    sh.show_object_outline = False
    sh.show_specular_highlight = True
    sc.world = sc.world or bpy.data.worlds.new("TRT Preview World")
    sc.world.color = (0.82, 0.86, 0.92)
    cam = bpy.data.objects.get("TRT_PreviewCam")
    if cam is None:
        cam = bpy.data.objects.new("TRT_PreviewCam", bpy.data.cameras.new("TRT_PreviewCam"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    sc.camera = cam
    return sc, cam


def _ghost_visible(obname, view):
    """Ground and Scale_* (stand-in character for size) always; the stand-in rider in the fit and rider views;
    physics outlines only in the fit view."""
    if obname.startswith(("Ground", "Scale")):
        return True
    if obname.startswith("Rider"):
        return view in ("fit", "rider_front", "rider_side")
    return view == "fit"


def _render(name, coll, ghosts, preview):
    sc, cam = _setup_preview(name, coll, ghosts)
    target = Vector(preview.get("target", (0, 0, 0)))
    views = {
        "side": ("ORTHO", 90, 0, 40),
        "fit": ("ORTHO", 90, 0, 40),
        "front": ("PERSP", 52, 16, preview.get("angle_dist", 10)),
        "back": ("PERSP", 140, 22, preview.get("angle_dist", 10)),
        "rider_front": ("PERSP", 52, 16, preview.get("angle_dist", 10) * 1.15),
        "rider_side": ("ORTHO", 90, 0, 40),
    }
    for cname, ctarget, caz, cel, cdist in preview.get("closeups", []):  # extra close views (name, target, az, el, dist)
        views[cname] = ("PERSP", caz, cel, cdist, Vector(ctarget))
    files = []
    for view, spec in views.items():
        kind, az, el, dist = spec[:4]
        view_target = spec[4] if len(spec) > 4 else target
        for ob in ghosts.objects:
            ob.hide_render = not _ghost_visible(ob.name, view)
        a, e = math.radians(az), math.radians(el)
        cam.location = view_target + Vector((math.cos(e) * math.cos(a), -math.cos(e) * math.sin(a), math.sin(e))) * dist
        cam.rotation_euler = (view_target - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam.data.type = kind
        cam.data.ortho_scale = preview.get("side_scale", 6)
        cam.data.lens = 50
        sc.render.filepath = os.path.join(OUT, f"{name}_{view}.png")
        bpy.ops.render.render(write_still=True, scene=sc.name)
        files.append(sc.render.filepath)
    return files


def _show_in_viewport(target):
    for win in bpy.context.window_manager.windows:
        for area in win.screen.areas:
            if area.type != "VIEW_3D":
                continue
            space = area.spaces.active
            space.shading.type = "SOLID"
            space.shading.color_type = "MATERIAL"
            space.shading.show_cavity = False
            if not STATE["framed"]:
                r3d = space.region_3d
                r3d.view_perspective = "PERSP"
                r3d.view_location = target
                r3d.view_distance = 9 if target.length < 1.5 else 12
                r3d.view_rotation = (Vector((math.cos(math.radians(16)) * math.cos(math.radians(52)),
                                             -math.cos(math.radians(16)) * math.sin(math.radians(52)),
                                             math.sin(math.radians(16))))).to_track_quat("Z", "Y")
    STATE["framed"] = True


def _main_scene():
    # background runs build into the default scene so modifiers evaluate; the GUI uses its own scene
    if bpy.app.background:
        return bpy.context.scene
    main = _scene(MAIN_SCENE)
    for win in bpy.context.window_manager.windows:
        if win.scene != main:
            win.scene = main
    return main


LAYOUT_GAP = 3.0


def _layout(main):
    """Every model side by side along +X in the main scene, in name order, LAYOUT_GAP apart (stand-ins included).
    A model's objects are moved by its collection's `trt_offset`; reports, spin tests and preview pictures are made
    before that (at the model's own origin) and export.py builds from the scripts, so none of them see the offset.
    One-off cmd scripts reading the window's objects do: subtract the offset."""
    main.view_layers[0].update()
    names = set(_model_files())
    cursor = 0.0
    for c in sorted(main.collection.children, key=lambda c: c.name):
        if not c.name.startswith("TRT_") or c.name == "TRT_Scale":
            continue
        if c.name[4:] not in names:  # its script was deleted
            c.hide_viewport = True
            continue
        c.hide_viewport = False
        old = Vector(c.get("trt_offset", (0.0, 0.0, 0.0)))
        xs = [(ob.matrix_world @ Vector(corner)).x - old.x for ob in c.all_objects for corner in ob.bound_box]
        if not xs:
            continue
        new = Vector((cursor - min(xs), 0.0, 0.0))
        for ob in c.all_objects:
            ob.location += new - old
        c["trt_offset"] = tuple(new)
        cursor = new.x + max(xs) + LAYOUT_GAP


def build(name):
    main = _main_scene()
    coll = _collection(f"TRT_{name}", main.collection)
    ghosts = _collection(f"TRT_{name}_physics", coll)
    coll.hide_viewport = False  # hidden collections aren't evaluated (no modifiers in the report / spin test)
    _clear(coll)
    _clear(ghosts)
    coll["trt_offset"] = (0.0, 0.0, 0.0)  # built at its own origin; _layout moves it into its slot afterwards
    error, preview, moving = None, {}, {}
    try:
        import _kit
        importlib.reload(_kit)
        mod = runpy.run_path(os.path.join(MODELS, f"{name}.py"), run_name=f"trt_{name}")
        preview = mod.get("PREVIEW", {})
        moving = mod.get("MOVING", {})
        mod["build"](_kit, coll, ghosts)
        for ob in ghosts.objects:
            if not ob.name.startswith(("Ground", "Scale")):
                ob.hide_viewport = True  # physics outlines and the stand-in rider only show in the pictures
    except Exception:
        error = traceback.format_exc()
        log(error)
    try:
        main.view_layers[0].update()
    except Exception:
        pass
    rep = _report(name, coll, ghosts, error)
    if error is None and moving:
        try:
            _mechanics(name, coll, moving)
        except Exception:
            log("mechanics: " + traceback.format_exc())
    if error is None:
        try:
            _render(name, coll, ghosts, preview)
        except Exception:
            rep["error"] = "render: " + traceback.format_exc()
            with open(os.path.join(OUT, f"{name}_report.json"), "w", encoding="utf-8") as f:
                json.dump(rep, f, indent=1)
            log(rep["error"])
    if not bpy.app.background:
        # the window shows every model side by side (Brice looks at all of them); the view goes to the one built
        scale = main.collection.children.get("TRT_Scale")
        if scale:
            scale.hide_viewport = True
        try:
            _layout(main)
        except Exception:
            log("layout: " + traceback.format_exc())
        if STATE.get("shown") != name:
            STATE["framed"] = False
            STATE["shown"] = name
        try:
            _show_in_viewport(Vector(preview.get("target", (0, 0, 0))) + Vector(coll["trt_offset"]))
        except Exception:
            log(traceback.format_exc())
    STATE["last"] = name
    log(f"built {name}: {rep.get('total_tris')} tris" + (" (ERROR)" if rep.get("error") else ""))
    return rep


def run_commands():
    for f in sorted(os.listdir(CMD)):
        if not f.endswith(".py"):
            continue
        path = os.path.join(CMD, f)
        buf = io.StringIO()
        try:
            with contextlib.redirect_stdout(buf):
                runpy.run_path(path, init_globals={"build": build, "OUT": OUT}, run_name="trt_cmd")
        except Exception:
            buf.write(traceback.format_exc())
        with open(os.path.join(OUT, f[:-3] + ".log"), "w", encoding="utf-8") as out:
            out.write(buf.getvalue())
        os.remove(path)


def tick():
    if STATE["busy"]:
        return 0.5
    STATE["busy"] = True
    try:
        kit_path = os.path.join(MODELS, "_kit.py")
        kit_changed = False
        if os.path.exists(kit_path):
            m = os.path.getmtime(kit_path)
            kit_changed = STATE["mtimes"].get("_kit") not in (None, m)
            STATE["mtimes"]["_kit"] = m
        for name in _model_files():
            m = os.path.getmtime(os.path.join(MODELS, f"{name}.py"))
            if STATE["mtimes"].get(name) != m or (kit_changed and name == STATE["last"]):
                STATE["mtimes"][name] = m
                build(name)
        run_commands()
        with open(os.path.join(OUT, "status.json"), "w", encoding="utf-8") as f:
            json.dump({"alive": time.time(), "last": STATE["last"]}, f)
    except Exception:
        log(traceback.format_exc())
    finally:
        STATE["busy"] = False
    return 0.5


def show_ready():
    """Until the first model is built: the main scene with a stand-in character for scale (hidden by the first
    build, like every other collection that isn't the model being worked on)."""
    try:
        import _kit
        importlib.reload(_kit)
        coll = _collection("TRT_Scale", _main_scene().collection)
        _clear(coll)
        _kit.robloxian("Scale_Robloxian", coll)
        _show_in_viewport(Vector((0, 0, 2.6)))
        log("ready (stand-in character = scale)")
    except Exception:
        log(traceback.format_exc())
    return None


if bpy.app.background:
    for n in _model_files():
        build(n)
else:
    if not _model_files():
        bpy.app.timers.register(show_ready, first_interval=0.3)
    old = STATE.get("timer")
    if old and bpy.app.timers.is_registered(old):
        bpy.app.timers.unregister(old)
    STATE["timer"] = tick
    STATE["mtimes"] = {}
    bpy.app.timers.register(tick, first_interval=0.5, persistent=True)
    log(f"running; watching {MODELS}")
