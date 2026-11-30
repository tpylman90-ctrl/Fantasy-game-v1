"""Dress the approved Weir Guard base and bake a reusable spear-ready pose."""
from pathlib import Path
from math import radians
import bpy
from mathutils import Vector, Quaternion

out = Path("review").resolve()
bpy.ops.wm.open_mainfile(filepath=str(out / "weir_guard_base.blend"))
scene = bpy.context.scene
rig = next(o for o in scene.objects if o.type == "ARMATURE")
body = bpy.data.objects["SuperHero_Male"]

def material(name, color, metal=0.0, rough=.72):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    return mat

linen = material("Ochre padded linen", (.43,.28,.12))
seam = material("Linen seam", (.34,.207,.084))
wool = material("River slate wool", (.07,.11,.13))
leather = material("Dark saddle leather", (.095,.048,.025))
skin = material("Weathered skin", (.40,.23,.14), rough=.55)
steel = material("Hammered spear steel", (.27,.34,.37), .66, .36)
wood = material("Ash shaft", (.22,.115,.049))
bronze = material("Bronze fittings", (.41,.23,.07), .54, .42)
cap = material("Dull teal cap", (.065,.17,.18))

body.data.materials.clear()
for mat in (skin,linen,seam,wool,leather,cap):
    body.data.materials.append(mat)
for face in body.data.polygons:
    x,y,z = body.matrix_world @ face.center
    if z < .25:
        slot = 4
    elif z < .96:
        slot = 3
    elif z < 1.105:
        slot = 4
    elif z < 1.52 and abs(x) < .29:
        slot = 2 if abs(x) < .018 else 1
    elif z > 1.745:
        slot = 5
    else:
        slot = 0
    face.material_index = slot

def attach(obj, name, mat, bone):
    obj.name = name
    obj.data.materials.append(mat)
    world = obj.matrix_world.copy()
    obj.parent = rig
    obj.parent_type = "BONE"
    obj.parent_bone = bone
    obj.matrix_world = world
    return obj

def box(name, at, scale, mat, bone):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    obj = bpy.context.object
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bevel = obj.modifiers.new("Soft edge","BEVEL")
    bevel.width = .008
    bevel.segments = 2
    return attach(obj,name,mat,bone)

def cylinder(name, a, b, radius1, radius2, mat, bone, sides=10):
    a,b = Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=sides,radius1=radius1,radius2=radius2,
                                  depth=(b-a).length,location=(a+b)*.5)
    obj = bpy.context.object
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = (b-a).to_track_quat("Z","Y")
    bpy.context.view_layer.update()
    return attach(obj,name,mat,bone)

box("Square belt clasp",(0,-.127,1.067),(.092,.035,.061),bronze,"spine_01")
box("Belt pouch",(.154,-.077,1.025),(.105,.085,.13),leather,"spine_01")
for i in range(3):
    box("Tunic clasp",(0,-.156,1.20+.074*i),(.044,.025,.015),bronze,"spine_02")

def ellipsoid(name, at, scale, mat, bone):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,location=at)
    obj = bpy.context.object
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    for face in obj.data.polygons:
        face.use_smooth = True
    return attach(obj,name,mat,bone)

ellipsoid("Padded cap",(0,.017,1.766),(.105,.112,.091),cap,"Head")
for side, sign in (("l",1), ("r",-1)):
    name = next(b.name for b in rig.data.bones if b.name.lower() == "foot_"+side)
    joint = rig.matrix_world @ rig.data.bones[name].head_local
    ellipsoid("Leather boot "+side,(joint.x,-.067,.048),(.067,.139,.049),leather,name)
    ellipsoid("Boot cuff "+side,(joint.x,.003,.228),(.053,.052,.018),leather,name)

def turn(name, axis, degrees):
    bone = rig.pose.bones[name]
    basis = (rig.matrix_world @ bone.bone.matrix_local).to_quaternion()
    bone.rotation_mode = "QUATERNION"
    bone.rotation_quaternion = basis.inverted() @ Quaternion(Vector(axis),radians(degrees)) @ basis

turn("upperarm_r",(0,1,0),-59)
turn("upperarm_l",(0,1,0),58)
turn("lowerarm_r",(0,0,1),45)
turn("lowerarm_l",(0,0,1),-25)
bpy.context.view_layer.update()
grip = rig.matrix_world @ rig.pose.bones["hand_r"].head
grip += Vector((-.013,-.025,-.022))
shaft = Vector((.17,-.19,1)).normalized()
heel = grip-shaft*.91
tip = grip+shaft*1.10
cylinder("Ash spear",heel,tip,.017,.015,wood,"hand_r")
cylinder("Leather grip",grip-shaft*.10,grip+shaft*.11,.023,.023,leather,"hand_r")
cylinder("Spear collar",tip-shaft*.07,tip+shaft*.085,.024,.027,bronze,"hand_r")
cylinder("Leaf spearhead",tip+shaft*.07,tip+shaft*.17,.025,.060,steel,"hand_r",4)
cylinder("Leaf spear point",tip+shaft*.17,tip+shaft*.37,.060,0,steel,"hand_r",4)
cylinder("Butt cap",heel-shaft*.045,heel+shaft*.055,.019,.021,steel,"hand_r")

for bone in rig.pose.bones:
    bone.keyframe_insert(data_path="rotation_quaternion",frame=1,group=bone.name)
rig.animation_data.action.name = "SpearReady"
scene.frame_set(1)
target = Vector((-.14,0,1.20))
camera = scene.camera

def render(name, relative, scale):
    camera.location = target + Vector(relative)
    camera.rotation_euler = (target-camera.location).to_track_quat("-Z","Y").to_euler()
    camera.data.ortho_scale = scale
    scene.render.filepath = str(out / name)
    bpy.ops.render.render(write_still=True)

render("spearman.png",(1.6,-4.3,.60),2.88)
render("gameplay_distance.png",(3,-7,3.2),7.0)
bpy.ops.wm.save_as_mainfile(filepath=str(out / "weir_guard_spearman.blend"))
bpy.ops.object.select_all(action="DESELECT")
for obj in scene.objects:
    if obj.type in {"MESH","ARMATURE","EMPTY"}:
        obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(out/"weir_guard_spearman.glb"),use_selection=True)
