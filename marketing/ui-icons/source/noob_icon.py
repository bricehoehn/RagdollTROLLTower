# The Animations button's picture: a classic Roblox noob (R6 sizes in studs: torso 2 x 1 x 2, arms and legs 1 x 1 x 2,
# the classic round head) mid-dance, rendered soft and glossy like Microsoft's Fluent 3D emoji so it matches the other
# HUD pictures (Brice, 2026-10-14: "a roblox noob, same geometry as a real roblox person, but made ... to match all the
# existing ui vibe"). Then outline it like the rest: outline_emoji.py.
#   "C:\Program Files\Blender Foundation\Blender 5.1\blender.exe" -b --factory-startup -P noob_icon.py -- <out.png>
import math
import sys

import bpy
from mathutils import Vector

out = sys.argv[sys.argv.index("--") + 1]

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def rgb(r, g, b):
    # sRGB 0-255 -> linear
    def lin(c):
        c /= 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(r), lin(g), lin(b), 1)


def material(name, color, roughness=0.38, coat=0.35):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = color
    p.inputs["Roughness"].default_value = roughness
    p.inputs["Coat Weight"].default_value = coat
    p.inputs["Coat Roughness"].default_value = 0.25
    return m


YELLOW = material("Yellow", rgb(255, 208, 48))
BLUE = material("Blue", rgb(24, 112, 214))
GREEN = material("Green", rgb(150, 196, 64))
INK = material("Ink", rgb(28, 26, 40), roughness=0.3, coat=0.6)


def rounded_box(name, size, mat, bevel=0.16):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    mod = o.modifiers.new("Round", "BEVEL")
    mod.width = bevel
    mod.segments = 6
    mod.limit_method = "NONE"
    bpy.ops.object.shade_smooth()
    o.data.materials.append(mat)
    return o


def joint(name, at, child, child_center):
    # an empty at the joint; the part hangs from it (posing = turning the empty)
    e = bpy.data.objects.new(name, None)
    scene.collection.objects.link(e)
    e.location = at
    child.location = Vector(child_center) - Vector(at)
    child.parent = e
    return e


root = bpy.data.objects.new("Noob", None)
scene.collection.objects.link(root)

torso = rounded_box("Torso", (2, 1, 2), BLUE)
torso.location = (0, 0, 3)
torso.parent = root

# the classic head: a short round cylinder with soft edges (Roblox's Head mesh at 1.25)
bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.64, depth=1.22)
head = bpy.context.object
head.name = "Head"
mod = head.modifiers.new("Round", "BEVEL")
mod.width = 0.26
mod.segments = 8
mod.limit_method = "ANGLE"
bpy.ops.object.shade_smooth()
head.data.materials.append(YELLOW)
neck = joint("Neck", (0, 0, 4), head, (0, 0, 4.66))
neck.parent = root

# the face: two oval eyes and the classic smile, on the front of the head (-Y faces the camera)
face_parts = []
for x in (-0.21, 0.21):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=1)
    eye = bpy.context.object
    eye.scale = (0.085, 0.05, 0.13)
    eye.location = (x, -0.6, 4.78)
    bpy.ops.object.shade_smooth()
    eye.data.materials.append(INK)
    face_parts.append(eye)
curve = bpy.data.curves.new("Smile", "CURVE")
curve.dimensions = "3D"
curve.bevel_depth = 0.04
curve.bevel_resolution = 4
curve.use_fill_caps = True
spline = curve.splines.new("POLY")
points = []
for i in range(15):
    a = math.radians(205 + 130 * i / 14)
    x = 0.28 * math.cos(a)
    z = 4.66 + 0.06 + 0.28 * math.sin(a)
    y = -math.sqrt(max(0.0, 0.64 ** 2 - x ** 2)) - 0.005
    points.append((x, y, z))
spline.points.add(len(points) - 1)
for p, co in zip(spline.points, points):
    p.co = (*co, 1)
smile = bpy.data.objects.new("Smile", curve)
scene.collection.objects.link(smile)
smile.data.materials.append(INK)
face_parts.append(smile)
for part in face_parts:
    world = part.matrix_world.copy()
    part.parent = head
    part.matrix_world = world

# arms and legs, hung from their joints (R6: shoulders 0.5 below the torso's top, hips at its bottom)
right_arm = joint("RightShoulder", (-1.5, 0, 3.5), rounded_box("RightArm", (1, 1, 2), YELLOW), (-1.5, 0, 3))
left_arm = joint("LeftShoulder", (1.5, 0, 3.5), rounded_box("LeftArm", (1, 1, 2), YELLOW), (1.5, 0, 3))
right_leg = joint("RightHip", (-0.5, 0, 2), rounded_box("RightLeg", (1, 1, 2), GREEN), (-0.5, 0, 1))
left_leg = joint("LeftHip", (0.5, 0, 2), rounded_box("LeftLeg", (1, 1, 2), GREEN), (0.5, 0, 1))
for j in (right_arm, left_arm, right_leg, left_leg):
    j.parent = root

# the dance (like the dancing emoji): one arm thrown up, the other out, one leg kicked out
left_arm.rotation_euler = (0, math.radians(-166), 0)
right_arm.rotation_euler = (math.radians(-12), math.radians(52), 0)
right_leg.rotation_euler = (0, math.radians(30), 0)
left_leg.rotation_euler = (0, math.radians(-4), 0)
neck.rotation_euler = (0, math.radians(-10), 0)
root.rotation_euler = (0, math.radians(-7), math.radians(-14))

# light: soft and bright like the emoji (a big key top left, a fill right, a rim behind), white surroundings
world = bpy.data.worlds.new("World")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
scene.world = world


def area(name, location, power, size, color=(1, 1, 1)):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power
    data.size = size
    data.color = color
    o = bpy.data.objects.new(name, data)
    scene.collection.objects.link(o)
    o.location = location
    o.rotation_euler = (Vector((0, 0, 2.6)) - Vector(location)).to_track_quat("-Z", "Y").to_euler()


area("Key", (-7, -9, 11), 2200, 7)
area("Fill", (9, -7, 3), 700, 6, (0.95, 0.97, 1))
area("Rim", (3, 9, 9), 1400, 5)

# camera: orthographic, a little from above, framing everything with a margin
bpy.context.view_layer.update()
cam_data = bpy.data.cameras.new("Camera")
cam_data.type = "ORTHO"
cam = bpy.data.objects.new("Camera", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
target = Vector((0, 0, 2.6))
direction = Vector((0, math.cos(math.radians(10)), -math.sin(math.radians(10))))
cam.location = target - direction * 40
cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
bpy.context.view_layer.update()
right = cam.matrix_world.to_3x3() @ Vector((1, 0, 0))
up = cam.matrix_world.to_3x3() @ Vector((0, 1, 0))
xs, ys = [], []
for o in scene.objects:
    if o.type in ("MESH", "CURVE"):
        for corner in o.bound_box:
            p = o.matrix_world @ Vector(corner)
            xs.append(p.dot(right))
            ys.append(p.dot(up))
cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
cam_data.ortho_scale = max(max(xs) - min(xs), max(ys) - min(ys)) * 1.08
cam.location += right * (cx - cam.location.dot(right)) + up * (cy - cam.location.dot(up))

r = scene.render
r.engine = "CYCLES"
scene.cycles.samples = 128
scene.cycles.use_denoising = True
r.resolution_x = r.resolution_y = 512
r.film_transparent = True
scene.view_settings.view_transform = "Standard"
r.image_settings.file_format = "PNG"
r.image_settings.color_mode = "RGBA"
r.filepath = out
bpy.ops.render.render(write_still=True)
print("rendered", out)
