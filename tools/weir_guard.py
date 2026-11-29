"""Render the imported CC0 base and export a narrower, still-skinned variant."""
from pathlib import Path

import bpy
from mathutils import Vector

review = Path("review").resolve()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(review / "original.glb"))
model = list(bpy.context.scene.objects)
meshes = [obj for obj in model if obj.type == "MESH"]
rigs = [obj for obj in model if obj.type == "ARMATURE"]
if not meshes or not rigs:
    raise RuntimeError("Expected a skinned Quaternius model")
points = [obj.matrix_world @ vertex.co for obj in meshes for vertex in obj.data.vertices]
bottom = min(point.z for point in points)
top = max(point.z for point in points)
height = top - bottom
center_x = (min(point.x for point in points) + max(point.x for point in points)) / 2
center_y = (min(point.y for point in points) + max(point.y for point in points)) / 2
target = Vector((center_x, center_y, bottom + height * .53))

def aim(obj, point):
    obj.rotation_euler = (point - obj.location).to_track_quat("-Z", "Y").to_euler()

bpy.ops.object.camera_add(location=target + Vector((2.0, -4.9, .8)) * height)
camera = bpy.context.object
camera.data.type = "ORTHO"
camera.data.ortho_scale = height * 1.2
aim(camera, target)
scene = bpy.context.scene
scene.camera = camera
scene.world = bpy.data.worlds.new("Review background")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.17, .20, .24, 1)
for position, power, size in [((2,-3,4), 550, 3), ((-3,-1,2), 230, 4), ((0,3,3), 370, 2)]:
    bpy.ops.object.light_add(type="AREA", location=target + Vector(position) * height)
    light = bpy.context.object
    light.data.energy = power * height ** 2
    light.data.size = size * height
    aim(light, target)
scene.render.engine = "CYCLES"
scene.cycles.samples = 32
scene.cycles.use_denoising = False
scene.render.resolution_x = 720
scene.render.resolution_y = 720
scene.render.resolution_percentage = 100

def render(name):
    scene.render.filepath = str(review / name)
    bpy.ops.render.render(write_still=True)

render("original.png")

def deform(point):
    fraction = (point.z - bottom) / height
    # Smoothly reduce the upper-body width and depth, leaving the face and legs alone.
    lower = max(0, min(1, (fraction - .43) / .15))
    upper = max(0, min(1, (.91 - fraction) / .13))
    weight = lower * lower * (3 - 2 * lower) * upper * upper * (3 - 2 * upper)
    return Vector((center_x + (point.x - center_x) * (1 - .14 * weight),
                   center_y + (point.y - center_y) * (1 - .10 * weight), point.z))

for obj in meshes:
    world = obj.matrix_world.copy()
    inverse = world.inverted()
    if obj.data.users > 1:
        obj.data = obj.data.copy()
    for vertex in obj.data.vertices:
        vertex.co = inverse @ deform(world @ vertex.co)
    obj.data.update()

for rig in rigs:
    world = rig.matrix_world.copy()
    inverse = world.inverted()
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = [(bone, bone.head.copy(), bone.tail.copy()) for bone in rig.data.edit_bones]
    for bone, head, tail in bones:
        bone.head = inverse @ deform(world @ head)
        bone.tail = inverse @ deform(world @ tail)
    bpy.ops.object.mode_set(mode="OBJECT")

render("adjusted.png")
bpy.ops.wm.save_as_mainfile(filepath=str(review / "weir_guard_base.blend"))
bpy.ops.object.select_all(action="DESELECT")
for obj in model:
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(review / "weir_guard_base.glb"), use_selection=True)
(review / "SOURCE.txt").write_text(
    "Quaternius Universal Base Characters, Superhero Male (CC0 1.0).\n"
    "https://quaternius.com/packs/universalbasecharacters.html\n"
    "Original packaged GLB: https://github.com/programasweights/avatar/blob/main/public/assets/character.glb\n"
    "Adjusted model preserves bone names, topology, and skin weights. Animation retargeting needs review.\n"
)
