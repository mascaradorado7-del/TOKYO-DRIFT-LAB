"""Independent GLB import test. blender -b -P tools/check_model.py -- /path/to/Silvia_S15.glb"""
import bpy
import sys
from mathutils import Vector
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
path=Path(sys.argv[-1])
if path.suffix=='.glb':
    bpy.ops.import_scene.gltf(filepath=str(path))
else:
    bpy.ops.wm.open_mainfile(filepath=str(path))
scene=bpy.context.scene
bpy.context.view_layer.update()
print("FILE",path.name)
for label in ("DoorR","DoorL","Hood","FrontBumper","RearBumper","Trunk","Roof","SR20DET","Exhaust","Windshield","Backlight","SteeringWheel","Dashboard","ClutchPedal","BrakePedal","ThrottlePedal"):
    assert scene.objects.get(label) is not None, label
for tag in ("FL","FR","RL","RR"):
    for name in ("Wheel","Spring","Damper","Piston"):
        assert scene.objects.get(name+tag) is not None
    wheel=scene.objects['Wheel'+tag]
    loc=wheel.matrix_world.translation
    print("Wheel",tag,loc[:])
    assert abs(loc.z-.31595)<.001
    assert abs(loc.y-(1.2625 if tag.startswith("F") else -1.2625))<.001
    assert len(wheel.children)==4
    assert abs(abs(loc.x)-(.735 if tag.startswith("F") else .73))<.001
objects=[o for o in scene.objects if o.type=='MESH' and o.name!='Cyclorama']
print("Mesh objects",len(objects),"triangles",sum(sum(len(f.vertices)-2 for f in m.data.polygons) for m in objects))
points=[obj.matrix_world@p.co for obj in objects for p in obj.data.vertices]
extent=[max(p[i] for p in points)-min(p[i] for p in points) for i in range(3)]
print("Outer envelope m (including mirrors, front plate, exhaust)",extent)
shell=[obj.matrix_world@p.co for obj in objects if obj.name.startswith(('Fender','Door','FrontBumper','RearBumper','Roof','Quarter')) for p in obj.data.vertices]
width=max(p.x for p in shell)-min(p.x for p in shell)
length=max(p.y for p in shell)-min(p.y for p in shell)
print("Shell m",length,width,extent[2])
assert abs(width-1.695)<.015 and abs(length-4.445)<.009 and abs(extent[1]-4.445)<.011 and abs(extent[2]-1.285)<.014
print("Model validated")
