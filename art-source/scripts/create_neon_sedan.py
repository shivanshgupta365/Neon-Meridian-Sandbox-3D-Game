from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
BLEND_PATH = ROOT / "art-source" / "vehicles" / "neon_sedan.blend"
GLB_PATH = ROOT / "godot" / "assets" / "models" / "neon_sedan.glb"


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


def cube(name, location, scale, mat, bevel=0.08, parent=None):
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


def wheel(name, location, tire, rim, parent):
    root = bpy.data.objects.new(name + "Root", None)
    root.empty_display_type = "PLAIN_AXES"
    root.location = location
    root.parent = parent
    bpy.context.collection.objects.link(root)

    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.38, depth=0.25)
    tire_obj = bpy.context.object
    tire_obj.name = name
    tire_obj.rotation_euler[1] = 1.57079632679
    tire_obj.data.materials.append(tire)
    tire_obj.parent = root

    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.22, depth=0.27)
    rim_obj = bpy.context.object
    rim_obj.name = name + "Rim"
    rim_obj.rotation_euler[1] = 1.57079632679
    rim_obj.data.materials.append(rim)
    rim_obj.parent = root
    return root


def build():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)

    body = material("MagentaPearl", (0.62, 0.025, 0.21), 0.55, 0.24)
    secondary = material("MidnightTrim", (0.018, 0.028, 0.06), 0.3, 0.38)
    glass = material("BlueGlass", (0.025, 0.16, 0.25), 0.25, 0.08)
    chrome = material("BrushedChrome", (0.52, 0.6, 0.68), 0.85, 0.14)
    rubber = material("RoadRubber", (0.006, 0.007, 0.01), 0.0, 0.92)
    headlight = material("WarmHeadlight", (0.95, 0.73, 0.3), 0.0, 0.18, ((1.0, 0.76, 0.36), 1.6))
    tail = material("TailGlow", (0.6, 0.005, 0.025), 0.0, 0.2, ((1.0, 0.01, 0.04), 2.4))

    root = bpy.data.objects.new("NeonSedanVisualMinusZForward", None)
    bpy.context.collection.objects.link(root)

    cube("LowerBody", (0, 0, 0.42), (1.88, 4.45, 0.58), body, 0.14, root)
    # Blender +Y exports to Godot -Z. Keep the authored front on +Y so the
    # visible headlights and the controller's canonical forward always agree.
    cube("Hood", (0, 1.34, 0.78), (1.74, 1.36, 0.22), body, 0.1, root)
    cube("Cabin", (0, -0.26, 1.02), (1.55, 1.92, 0.72), glass, 0.16, root)
    cube("Roof", (0, -0.28, 1.42), (1.48, 1.5, 0.1), body, 0.04, root)
    cube("FrontBumper", (0, 2.27, 0.35), (1.9, 0.15, 0.18), chrome, 0.03, root)
    cube("RearBumper", (0, -2.27, 0.35), (1.9, 0.15, 0.18), chrome, 0.03, root)
    cube("Grille", (0, 2.24, 0.6), (0.84, 0.05, 0.19), secondary, 0.02, root)

    for x in (-0.62, 0.62):
        cube("Headlight", (x, 2.24, 0.74), (0.4, 0.06, 0.2), headlight, 0.025, root)
        cube("TailLight", (x, -2.24, 0.7), (0.38, 0.06, 0.17), tail, 0.025, root)

    wheel("WheelFL", (-0.94, 1.43, 0.34), rubber, chrome, root)
    wheel("WheelFR", (0.94, 1.43, 0.34), rubber, chrome, root)
    wheel("WheelRL", (-0.94, -1.43, 0.34), rubber, chrome, root)
    wheel("WheelRR", (0.94, -1.43, 0.34), rubber, chrome, root)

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
