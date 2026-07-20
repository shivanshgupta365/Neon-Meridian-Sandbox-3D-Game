class_name MeridianMaterials
extends RefCounted

const TEXTURE_ROOT := "res://assets/textures/polyhaven/"


static func pbr(texture_set: String, tint: Color, tile_meters: float, normal_strength := 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = load(TEXTURE_ROOT + texture_set + "_diff_1k.jpg") as Texture2D
	material.normal_enabled = true
	material.normal_texture = load(TEXTURE_ROOT + texture_set + "_nor_gl_1k.jpg") as Texture2D
	material.normal_scale = normal_strength
	material.orm_texture = load(TEXTURE_ROOT + texture_set + "_arm_1k.jpg") as Texture2D
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / maxf(tile_meters, 0.1)
	return material


static func surface(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


static func glass(color: Color, emission_energy := 0.18) -> StandardMaterial3D:
	var material := surface(color, 0.08, 0.42)
	material.emission_enabled = true
	material.emission = color.lightened(0.2)
	material.emission_energy_multiplier = emission_energy
	material.clearcoat_enabled = true
	material.clearcoat = 0.85
	material.clearcoat_roughness = 0.08
	return material


static func emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := surface(color, 0.22)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func ocean() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.008, 0.075, 0.12);
uniform vec3 shallow_color : source_color = vec3(0.02, 0.38, 0.47);
uniform vec3 horizon_color : source_color = vec3(0.18, 0.62, 0.64);

void fragment() {
	float wave_a = sin(UV.x * 92.0 + TIME * 0.55) * 0.5 + 0.5;
	float wave_b = sin((UV.x + UV.y) * 137.0 - TIME * 0.34) * 0.5 + 0.5;
	float bands = smoothstep(0.68, 1.0, wave_a * 0.58 + wave_b * 0.42);
	float depth_mix = smoothstep(0.05, 0.92, UV.x);
	ALBEDO = mix(deep_color, shallow_color, depth_mix) + horizon_color * bands * 0.08;
	METALLIC = 0.16;
	ROUGHNESS = mix(0.11, 0.26, bands);
	NORMAL_MAP = normalize(vec3(0.5 + (wave_a - 0.5) * 0.18, 0.5 + (wave_b - 0.5) * 0.14, 1.0));
	NORMAL_MAP_DEPTH = 0.55;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
