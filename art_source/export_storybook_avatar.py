"""Export the editable Storybook Blender source as Godot's modular avatar.

Run from the project root with Blender in background mode, opening
art_source/kai_storybook_realism_eye_swap.blend before running this script.
"""
from collections import defaultdict
from math import sqrt, tau
from pathlib import Path

import bpy
from mathutils import Vector
import numpy as np

ROOT = Path.cwd()
scene = bpy.context.scene
anchors = {
    "EyeLeft": (-.178, -.375, 2.287),
    "EyeRight": (.178, -.375, 2.287),
    "LidsLeft": (-.178, -.375, 2.287),
    "LidsRight": (.178, -.375, 2.287),
    "LashesLeft": (-.178, -.375, 2.287),
    "LashesRight": (.178, -.375, 2.287),
    "ShineLeft": (-.178, -.375, 2.287),
    "ShineRight": (.178, -.375, 2.287),
    "Smile": (0, -.36, 2.05),
}
groups = defaultdict(list)

for collection in scene.collection.children:
    for obj in collection.objects:
        name = obj.name
        if obj.type not in {"MESH", "CURVE"} or collection.name.startswith("05"):
            continue
        if collection.name.startswith("02"):
            if " | strand" not in name:
                groups["PlumBuns"].append(obj)
        elif collection.name.startswith("03"):
            groups["Uniform"].append(obj)
        elif collection.name.startswith("04"):
            slot = ("CrescentClip" if name.startswith("Crescent") else
                    "StarSticker" if name.startswith("Gold cheek") else
                    "GoldGlasses" if name.startswith(("Gold wire","Eyeglass","Wire nose")) else "CarvedWand")
            groups[slot].append(obj)
        elif collection.name.startswith("01"):
            slot = None
            for prefix, group in (
                ("Soft almond eye ", "Eye"),
                ("Upper blended eyelid ", "Lids"), ("Lower blended eyelid ", "Lids"),
                ("Soft upper lash line ", "Lashes"), ("Fine swept eyelash ", "Lashes"),
                ("Small corneal reflection ", "Shine"),
            ):
                if name.startswith(prefix):
                    slot = group + ("Left" if name[len(prefix)] == "L" else "Right")
                    break
            if slot is None:
                slot = ("Head" if name.startswith("Kai |") else "Brows" if "brow " in name else
                        "Smile" if name.lower().startswith(("closed smile","soft closed smile","lower lip")) else
                        "Nostrils" if name.startswith("Subtle nostril") else "Skin")
            groups[slot].append(obj)

output = bpy.data.collections.new("Game avatar")
scene.collection.children.link(output)
bpy.context.view_layer.update()
depsgraph = bpy.context.evaluated_depsgraph_get()
objects = {}
for slot, parts in groups.items():
    joined = []
    for obj in parts:
        evaluated = obj.evaluated_get(depsgraph)
        geometry = bpy.data.meshes.new_from_object(evaluated, preserve_all_data_layers=True, depsgraph=depsgraph)
        if not geometry.polygons:
            bpy.data.meshes.remove(geometry)
            continue
        geometry.transform(obj.matrix_world)
        copy = bpy.data.objects.new(slot + " part", geometry)
        output.objects.link(copy)
        joined.append(copy)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in joined:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = joined[0]
    bpy.ops.object.join()
    mesh = bpy.context.object
    mesh.name = slot
    origin = Vector(anchors.get(slot, (0, 0, 0)))
    for point in mesh.data.vertices:
        point.co -= origin
    mesh.location = origin
    objects[slot] = mesh
    if slot.startswith(("Eye", "Lids")) or slot == "Head":
        color = mesh.data.color_attributes.get("Iris and sclera") or mesh.data.color_attributes.get("SkinTint")
        if color:
            mesh.data.color_attributes.active_color = color

assert {"Head","EyeLeft","EyeRight","PlumBuns","GoldGlasses","Uniform","Smile","CarvedWand"} <= objects.keys()

# Remove procedural nodes. The renderer-compatible materials use base color,
# existing vertex paint, and small repeatable textures for cloth and hair.
neutral = set()
for name in ("Head", "EyeLeft", "EyeRight", "LidsLeft", "LidsRight"):
    neutral.update(objects[name].data.materials)
active_materials = {m for obj in objects.values() for m in obj.data.materials if m}
settings = {}
for mat in active_materials:
    principal = next((n for n in mat.node_tree.nodes if n.type=="BSDF_PRINCIPLED"),None)
    if principal:
        settings[mat] = (tuple(mat.diffuse_color),principal.inputs["Roughness"].default_value,
                         principal.inputs["Metallic"].default_value)
        mat.node_tree.nodes.clear()
        out = mat.node_tree.nodes.new("ShaderNodeOutputMaterial")
        bsdf = mat.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
        mat.node_tree.links.new(bsdf.outputs[0],out.inputs[0])
        tint,rough,metal = settings[mat]
        bsdf.inputs["Base Color"].default_value = (1,1,1,1) if mat in neutral else tint
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal

def texture(name, pattern, color):
    values = np.ones((pattern.shape[0], pattern.shape[1], 4), dtype=np.float32)
    values[:,:,:3] = pattern[:,:,None]*np.asarray(color[:3])
    tile = bpy.data.images.new(name, width=pattern.shape[1],height=pattern.shape[0],alpha=True)
    tile.pixels.foreach_set(values.ravel())
    tile.update()
    tile.pack()
    return tile

def attach_texture(mat, image):
    node = mat.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    mat.node_tree.links.new(node.outputs["Color"],mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"])

size=128
y,x=np.mgrid[0:size,0:size].astype(np.float32)/size
height=np.zeros((size,size),dtype=np.float32)
for yy in (-1,0,1):
    for xx in (-1,0,1):
        for t in np.linspace(0,1,24):
            for sign in (-1,1):
                u=.5+sign*(.32*np.sin(t*np.pi*.72)+t*.015)
                v=.15+.78*t
                height=np.maximum(height,np.exp(-((x-xx-u)**2+(y-yy-v)**2*1.14)/.009))
tile = texture("Knit repeat", .48+.50*height, (1,1,1))
uniform=objects["Uniform"]
knit_layers = [layer for layer in uniform.data.uv_layers if layer.name.startswith("Knit on")]
uniform_uv = uniform.data.uv_layers[0]
for mat in uniform.data.materials:
    if mat.name.startswith(("House | burgundy","House | antique")):
        mat.name = "HousePrimary" if "burgundy" in mat.name else "HouseAccent"
        for poly in uniform.data.polygons:
            if uniform.data.materials[poly.material_index]==mat:
                for i in poly.loop_indices:
                    u,v=next((layer.data[i].uv for layer in knit_layers if layer.data[i].uv.length_squared > 0),
                             uniform_uv.data[i].uv)
                    uniform_uv.data[i].uv=(u*54,v*59)
        attach_texture(mat,tile)

wave=(.83 + .055*np.sin(tau*(x*9+.22*np.sin(y*tau))) +
      .053*np.sin(tau*(x*19+.041*np.sin(y*tau*2))) +
      .034*np.cos(tau*(x*41-y*.13)))
for mat in objects["PlumBuns"].data.materials:
    if mat.name.startswith("Hair | plum lock"):
        attach_texture(mat,texture(mat.name+" grooves",wave,settings[mat][0]))
if objects["PlumBuns"].data.uv_layers:
    layer=objects["PlumBuns"].data.uv_layers.get("Direction along each lock")
    if layer:
        objects["PlumBuns"].data.uv_layers.active=layer
        layer.active_render=True

# Eye UV.x is the distance through the painted iris. In Godot it masks iris
# color changes away from the whites, pupil and separate catchlights.
for name in ("EyeLeft","EyeRight"):
    eye=objects[name]
    uv=eye.data.uv_layers.new(name="IrisMask")
    side=-1 if name.endswith("Left") else 1
    for loop in eye.data.loops:
        vec=eye.data.vertices[loop.vertex_index].co
        r=sqrt(((vec.x-.006+side*.003)/.091)**2+((vec.z-.014)/.097)**2)
        uv.data[loop.index].uv=(min(r/2,1),.5)

# Preserve the approved nose in Basis. These morphs change only the small
# nose area and share the fitted cheeks and head mesh.
head=objects["Head"]
head.shape_key_add(name="Basis")
for name,amount,width,height in (
    ("petite",-.022,.050,.039), ("oval",.023,.038,.075),
    ("upturned",.022,.049,.026), ("wide",.023,.085,.032), ("none",-.071,.069,.058),
):
    key=head.shape_key_add(name=name,from_mix=False)
    for v,point in zip(head.data.vertices,key.data):
        x,y,z=v.co
        center=2.198 if name=="upturned" else 2.173
        if y<-.31:
            weight=np.exp(-((x/width)**2+((z-center)/height)**2))
            point.co.y-=amount*weight

bpy.ops.object.select_all(action="DESELECT")
reduction = {"PlumBuns":0.37, "Skin":0.46, "LashesLeft":0.55,
             "LashesRight":0.55, "GoldGlasses":0.66, "CarvedWand":0.62}
for name, ratio in reduction.items():
    obj=objects[name]
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    decimate=obj.modifiers.new("Runtime mesh reduction","DECIMATE")
    decimate.ratio=ratio
    bpy.ops.object.modifier_apply(modifier=decimate.name)
    obj.select_set(False)
for obj in objects.values():
    obj.select_set(True)
directory=ROOT/"assets"/"models"/"character"
directory.mkdir(parents=True,exist_ok=True)
path=directory/"storybook_avatar.glb"
bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",use_selection=True,
    export_texcoords=True, export_normals=True, export_materials="EXPORT",
    export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_morph=True,
    export_morph_normal=True, export_yup=True)
print("Exported",len(objects),"editable avatar parts to",path,flush=True)
