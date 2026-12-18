extends "res://tools/tests/test_base.gd"
## Confere a letra e o estilo do HUD "quarentena".

func _initialize() -> void:
	check(FileAccess.file_exists("res://assets/fonts/BlackOpsOne-Regular.ttf"), "a letra Black Ops One está em assets/fonts")
	check(FileAccess.file_exists("res://assets/fonts/OFL.txt"), "a licença OFL está junto da letra")
	var st: Font = HudStyle.stencil()
	check(st is FontFile, "stencil() é a letra Black Ops One (FontFile)")
	check(st.fallbacks.size() >= 1, "stencil() tem letra reserva para símbolos que faltam")
	for ch in "VOCÊMUNIÇÃOINFECTADOSMÁXIMORECOMEÇAR·∞×ÓÉ":
		check(st.has_char(ch.unicode_at(0)), "a letra tem o caractere '%s'" % ch)
	var lb: Font = HudStyle.label()
	check(lb is FontVariation, "label() é uma FontVariation")
	check(lb.spacing_glyph == 2, "label() tem espaço de 2 entre as letras")
	check(is_equal_approx(HudStyle.scale_for(Vector2(1600, 900)), 1.0), "escala 1,0 em 1600x900")
	check(is_equal_approx(HudStyle.scale_for(Vector2(1280, 720)), 0.8), "escala 0,8 em 1280x720")
	check(is_equal_approx(HudStyle.scale_for(Vector2(3840, 2160)), 1.6), "escala limitada a 1,6 em 4K")
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.txt")
	check(credits.contains("Black Ops One"), "créditos citam Black Ops One")
	check(credits.contains("OFL"), "créditos citam a licença OFL")
	finish()
