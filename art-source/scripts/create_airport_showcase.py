"""Create original static airport showcase assets for Neon Meridian."""
import bpy
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot" / "assets" / "models" / "airport"
BLENDS = ROOT / "art-source" / "vehicles"
OUT.mkdir(parents=True, exist_ok=True)


def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def material(name, color, metallic=0.0):
    value = bpy.data.materials.new(name)
    value.diffuse_color = (*color, 1.0)
    value.metallic = metallic
    value.roughness = 0.34
    return value


WHITE = None
TEAL = None
DARK = None
CORAL = None


def cube(name, location, scale, mat):
    bpy.ops.mesh.primitive_cube_add(location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    return obj


def cylinder(name, location, radius, depth, mat, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=radius, depth=depth, location=location, rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def export(name):
    bpy.ops.wm.save_as_mainfile(filepath=str(BLENDS / f"{name}.blend"))
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_format="GLB", export_apply=True)


def build_plane():
    clear()
    global WHITE, TEAL, DARK, CORAL
    WHITE, TEAL, DARK, CORAL = material("Ivory", (0.84, 0.9, 0.92), 0.25), material("MeridianTeal", (0.03, 0.56, 0.64), 0.35), material("Window", (0.02, 0.08, 0.13), 0.4), material("Coral", (0.9, 0.2, 0.3), 0.15)
    root = bpy.data.objects.new("MeridianRegional", None)
    bpy.context.collection.objects.link(root)
    parts = [
        cylinder("Fuselage", (0, 1.9, 0), 0.78, 8.8, WHITE, (1.5708, 0, 0)),
        cube("Wing", (0, 1.9, 0.4), (6.0, 0.12, 0.86), WHITE),
        cube("TailPlane", (0, 3.1, 3.65), (2.1, 0.09, 0.35), TEAL),
        cube("VerticalTail", (0, 4.15, 3.7), (0.12, 1.35, 0.48), TEAL),
        cube("NoseStripe", (0, 1.9, -4.02), (0.8, 0.18, 0.22), CORAL),
    ]
    for side in (-1, 1):
        parts.append(cylinder("Engine", (side * 3.5, 1.55, 0.5), 0.48, 1.55, TEAL, (1.5708, 0, 0)))
        for index in range(5):
            parts.append(cube("Window", (side * 0.79, 2.25, -2.2 + index * 1.05), (0.05, 0.25, 0.3), DARK))
    for part in parts:
        part.parent = root
    export("meridian_regional")


def build_helicopter():
    clear()
    global WHITE, TEAL, DARK, CORAL
    WHITE, TEAL, DARK, CORAL = material("Ivory", (0.84, 0.9, 0.92), 0.25), material("MeridianTeal", (0.03, 0.56, 0.64), 0.35), material("Window", (0.02, 0.08, 0.13), 0.4), material("Coral", (0.9, 0.2, 0.3), 0.15)
    root = bpy.data.objects.new("HarborHelicopter", None)
    bpy.context.collection.objects.link(root)
    parts = [
        cube("Cabin", (0, 1.7, 0), (1.1, 0.65, 1.65), TEAL),
        cube("Windshield", (0, 1.85, -1.68), (0.78, 0.45, 0.06), DARK),
        cube("TailBoom", (0, 1.85, 3.2), (0.24, 0.2, 2.2), WHITE),
        cube("TailFin", (0, 2.55, 5.15), (0.08, 0.72, 0.42), CORAL),
        cylinder("Mast", (0, 2.75, 0), 0.08, 0.9, DARK),
        cube("RotorA", (0, 3.25, 0), (5.2, 0.05, 0.12), DARK),
        cube("RotorB", (0, 3.25, 0), (0.12, 0.05, 5.2), DARK),
        cube("SkidL", (-0.72, 0.5, 0), (0.08, 0.08, 1.55), DARK),
        cube("SkidR", (0.72, 0.5, 0), (0.08, 0.08, 1.55), DARK),
    ]
    for part in parts:
        part.parent = root
    export("harbor_helicopter")


build_plane()
build_helicopter()
