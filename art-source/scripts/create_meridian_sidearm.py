from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
BLEND_PATH = ROOT / "art-source" / "weapons" / "meridian_sidearm.blend"
GLB_PATH = ROOT / "godot" / "assets" / "models" / "meridian_sidearm.glb"


def material(name, color, metallic=0.0, roughness=0.5, emission=None):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1.0)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    if emission:
        shader.inputs["Emission Color"].default_value = (*emission[0], 1.0)
        shader.inputs["Emission Strength"].default_value = emission[1]
    return mat


def cube(name, location, scale, mat, bevel=0.025, parent=None):
    bpy.ops.mesh.primitive_cube_add(location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = Vector(scale) * 0.5
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        modifier = obj.modifiers.new("EdgeSoftening", "BEVEL")
        modifier.width = bevel
        modifier.segments = 2
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.materials.append(mat)
    obj.parent = parent
    return obj


def build():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

    gunmetal = material("Gunmetal", (0.035, 0.045, 0.065), 0.72, 0.24)
    brushed = material("BrushedSteel", (0.22, 0.3, 0.36), 0.86, 0.18)
    grip = material("TealGrip", (0.015, 0.24, 0.27), 0.28, 0.58)
    sight = material("NeonSight", (0.9, 0.12, 0.38), 0.05, 0.2, ((1.0, 0.03, 0.24), 3.5))

    root = bpy.data.objects.new("MeridianSidearmVisualMinusZForward", None)
    bpy.context.collection.objects.link(root)
    cube("Slide", (0, -0.22, 0.02), (0.16, 0.58, 0.14), gunmetal, 0.025, root)
    cube("Barrel", (0, -0.55, 0.015), (0.095, 0.18, 0.09), brushed, 0.016, root)
    cube("Frame", (0, -0.16, -0.09), (0.14, 0.38, 0.12), brushed, 0.022, root)
    grip_obj = cube("Grip", (0, 0.02, -0.25), (0.13, 0.2, 0.38), grip, 0.03, root)
    grip_obj.rotation_euler[0] = -0.22
    cube("RearSight", (0, -0.02, 0.11), (0.12, 0.045, 0.045), sight, 0.012, root)
    cube("FrontSight", (0, -0.46, 0.11), (0.055, 0.04, 0.045), sight, 0.01, root)

    muzzle = bpy.data.objects.new("Muzzle", None)
    muzzle.location = (0, -0.66, 0.015)
    muzzle.parent = root
    bpy.context.collection.objects.link(muzzle)
    root["canonical_forward"] = "-Z"
    root["world_units"] = "meters"

    BLEND_PATH.parent.mkdir(parents=True, exist_ok=True)
    GLB_PATH.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(GLB_PATH),
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_cameras=False,
        export_lights=False,
    )


if __name__ == "__main__":
    build()
