extends SceneTree
# Reduz imagens soltas (texturas baixadas) e salva como .png dentro do projeto.
# Uso: godot --headless --path . -s res://tools/texture_shrink.gd -- <lado> <pasta_de_saida> <entrada1> <entrada2> ...
# Exemplo: ... -- 1024 res://assets/models/guns/r870 C:/temp/R870_BaseColor.png

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var side := int(args[0])
	var out_dir: String = args[1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	for i in range(2, args.size()):
		var path: String = args[i]
		var img := Image.load_from_file(path)
		if img == null:
			printerr("não consegui abrir: " + path)
			continue
		if img.is_compressed():
			img.decompress()
		if maxi(img.get_width(), img.get_height()) > side:
			img.resize(side, side, Image.INTERPOLATE_LANCZOS)
		var out: String = out_dir.path_join(path.get_file().get_basename() + ".png")
		var err := img.save_png(out)
		print("%s -> %s (%dx%d) err=%d" % [path.get_file(), out, img.get_width(), img.get_height(), err])
	quit()
