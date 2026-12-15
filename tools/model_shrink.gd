extends SceneTree
# Reduz as texturas de um modelo (para no máximo 1024) e salva como .glb.
# Uso: godot --headless --path . -s res://tools/model_shrink.gd -- <entrada.fbx> <saida.glb>
const MAX_SIDE := 1024

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var root := (load(args[0]) as PackedScene).instantiate()
	get_root().add_child(root)
	var done := {}
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s) as BaseMaterial3D
			if mat == null:
				continue
			print("material ", mat.resource_name, " albedo=", _info(mat.albedo_texture), " normal=", _info(mat.normal_texture), " orm=", _info(mat.orm_texture), " emission=", _info(mat.emission_texture))
			for prop in ["albedo_texture", "normal_texture", "orm_texture", "emission_texture", "roughness_texture", "metallic_texture", "ao_texture"]:
				var t = mat.get(prop)
				if t is Texture2D and not done.has(t):
					var img := (t as Texture2D).get_image()
					if img.is_compressed():
						img.decompress()
					if max(img.get_width(), img.get_height()) > MAX_SIDE:
						img.resize(MAX_SIDE, MAX_SIDE, Image.INTERPOLATE_LANCZOS)
					var nt := ImageTexture.create_from_image(img)
					done[t] = nt
				if done.has(t):
					mat.set(prop, done[t])
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_scene(root, st)
	print("append: ", err)
	err = doc.write_to_filesystem(st, args[1])
	print("write: ", err)
	quit()

func _info(t) -> String:
	return "%dx%d" % [t.get_width(), t.get_height()] if t is Texture2D else "-"
