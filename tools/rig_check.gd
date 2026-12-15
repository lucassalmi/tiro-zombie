extends SceneTree
# Confere se um modelo tem os ossos e animações que o jogo usa.
# Uso: godot --headless --path . -s res://tools/rig_check.gd -- <soldier|zombie> <caminho_do_modelo>
# Saída: 0 = compatível, 2 = incompatível, 1 = erro de uso / não abriu.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not (args[0] in ["soldier", "zombie"]):
		printerr("uso: -s res://tools/rig_check.gd -- <soldier|zombie> <caminho_do_modelo>")
		quit(1)
		return
	var model := RigRequirements.load_model(args[1])
	if model == null:
		printerr("não consegui abrir: " + args[1])
		quit(1)
		return
	var r := RigRequirements.missing(model, args[0])
	var ok: bool = r["bones"].is_empty() and r["anims"].is_empty()
	print("modelo: %s (%s)" % [args[1], args[0]])
	print("  prefixos de animação: %s" % (", ".join(r["prefixes"]) if not r["prefixes"].is_empty() else "nenhum"))
	print("  ossos faltando: %s" % (", ".join(r["bones"]) if not r["bones"].is_empty() else "nenhum"))
	print("  animações faltando: %s" % (", ".join(r["anims"]) if not r["anims"].is_empty() else "nenhuma"))
	print("  COMPATÍVEL" if ok else "  INCOMPATÍVEL")
	model.free()
	quit(0 if ok else 2)
