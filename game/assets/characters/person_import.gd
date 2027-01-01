@tool
extends EditorScenePostImport
## Runs when a character is imported: gives the brothers' skin its own shader, and softens hair and cloth.


func _post_import(scene: Node) -> Object:
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var s := m.mesh.surface_get_material(i) as StandardMaterial3D
			if s == null:
				continue
			match s.resource_name:
				"skin":
					var k := ShaderMaterial.new()
					k.resource_name = "skin"
					k.shader = load("res://shaders/skin.gdshader")
					k.set_shader_parameter("albedo_tex", s.albedo_texture)
					m.mesh.surface_set_material(i, k)
				"hair", "person", "bits":
					# the edge of each strand is smoothed by the multisampling instead of being cut
					s.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					s.alpha_antialiasing_edge = 0.25
					s.metallic_specular = 0.35
				"cloth":
					s.rim_enabled = true
					s.rim = 0.22
					s.rim_tint = 0.7
					s.metallic_specular = 0.35
	return scene
