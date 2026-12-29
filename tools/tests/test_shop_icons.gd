extends "res://tools/tests/test_base.gd"
## As fotos das armas da loja: uma por arma, deitada, com fundo transparente.

func _initialize() -> void:
	for id in Weapons.TABLE:
		var path := Shop.icon_path(id)
		var tex := load(path) as Texture2D if ResourceLoader.exists(path) else null
		check(tex != null, "%s: tem a foto (%s)" % [id, path])
		if tex == null:
			continue
		var img := tex.get_image()
		check(img.get_width() > img.get_height(), "%s: a foto é mais larga do que alta (%dx%d)" % [id, img.get_width(), img.get_height()])
		var right := img.get_width() - 1
		var bottom := img.get_height() - 1
		var corners := [Vector2i(0, 0), Vector2i(right, 0), Vector2i(0, bottom), Vector2i(right, bottom)]
		check(corners.all(func(c: Vector2i) -> bool: return img.get_pixelv(c).a < 0.05), "%s: os cantos são transparentes" % id)
	for id in Shop.GEAR:
		var path := Shop.icon_path(id)
		var tex := load(path) as Texture2D if ResourceLoader.exists(path) else null
		check(tex != null and tex.get_image().get_pixel(0, 0).a < 0.05, "%s: tem a foto, de fundo transparente" % id)
	finish()
