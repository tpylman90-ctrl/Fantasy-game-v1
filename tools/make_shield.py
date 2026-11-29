"""Run with blender -b -P tools/make_shield.py from the project root."""
from pathlib import Path
import bpy

ROOT = Path.cwd()
bpy.ops.wm.read_factory_settings(use_empty=True)

def plate(name, points, depth, offset, color):
    count = len(points)
    vertices = [(x, offset+y, z) for y in (0, depth) for x, z in points]
    faces = [tuple(reversed(range(count))), tuple(range(count, 2*count))]
    faces += [(i, (i+1)%count, (i+1)%count+count, i+count) for i in range(count)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    mesh.materials.append(material)
    bevel = obj.modifiers.new("Edge bevel", "BEVEL")
    bevel.width = .018
    bevel.segments = 2

outline = [(-.32,.35),(.32,.35),(.36,.17),(.26,-.25),(0,-.48),(-.26,-.25),(-.36,.17)]
plate("Brass edge", outline, .09, 0, (.64,.36,.09))
plate("Blue enamel", [(x*.84,z*.85) for x,z in outline], .04, -.02, (.075,.22,.33))
plate("Gate", [(-.13,-.2),(.13,-.2),(.13,.07),(0,.2),(-.13,.07)], .025, -.035, (.9,.65,.23))
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art/source/open_gate.blend"))
bpy.ops.export_scene.gltf(filepath=str(ROOT / "assets/weapons/open_gate.glb"))
