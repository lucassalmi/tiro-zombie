extends "res://tools/tests/test_base.gd"
## A loja pintada à mão: as peças e as fotos existem como imagem de tela, os botões continuam como antes
## e o fundo pintado só existe com a loja aberta.
## Rodar com: --fixed-fps 60

const PAINT := "res://scripts/shop/shop_paint.gd"

func _initialize() -> void:
	await process_frame
	if not ResourceLoader.exists(PAINT):
		check(false, "existe o scripts/shop/shop_paint.gd")
		finish()
		return
	var paint: GDScript = load(PAINT)
	var paths: Array = paint.PIECES.map(func(n: String) -> String: return paint.path(n))
	for id in Weapons.TABLE.keys() + Shop.GEAR.keys():
		paths.append(Shop.icon_path(id))
	for path: String in paths:
		var tex := load(path) as Texture2D if ResourceLoader.exists(path) else null
		check(tex != null, "existe " + path)
		if tex == null:
			continue
		var img := tex.get_image()
		check(img.has_mipmaps() and not img.is_compressed() and img.get_width() <= 1024,
			"%s: imagem de tela (mipmaps, sem VRAM, até 1024: %d)" % [path.get_file(), img.get_width()])

	load("res://scripts/main.gd").set("intro_done", true)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_loja_tinta.txt"
	root.add_child(main)
	current_scene = main
	await process_frame
	main.start_at_shop(4)
	for i in 60:
		if main.shop_open:
			break
		await process_frame
	main.shop.money = 900
	main.shop_changed.emit()
	await process_frame
	var view: ShopView = main.shop_view
	var buttons: Array = view.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text != "" and not b.is_queued_for_deletion())
	check(buttons.size() >= 7 and buttons.all(func(b: Button) -> bool: return b.focus_mode == Control.FOCUS_NONE and b.get_theme_stylebox("normal") is StyleBoxTexture),
		"botões pintados e sem pegar o teclado (%d)" % buttons.size())
	var lit: Button = buttons.filter(func(b: Button) -> bool: return not b.disabled)[0]
	check((lit.get_theme_stylebox("hover") as StyleBoxTexture).modulate_color.v > (lit.get_theme_stylebox("normal") as StyleBoxTexture).modulate_color.v
		or (lit.get_theme_stylebox("hover") as StyleBoxTexture).modulate_color.r > 1.0, "o botão clareia com o mouse")
	var dim: ColorRect = view.dim
	check(dim.material is ShaderMaterial and dim.is_visible_in_tree(), "o jogo atrás vira quadro pintado")
	check(RenderingServer.get_shader_parameter_list((dim.material as ShaderMaterial).shader.get_rid()).size() > 0, "o shader do fundo compila")
	main.close_shop()
	check(not dim.is_visible_in_tree(), "loja fechada não deixa o fundo ligado")
	DirAccess.remove_absolute("user://teste_loja_tinta.txt")
	finish()
