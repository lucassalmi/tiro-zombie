extends "res://tools/tests/test_base.gd"
## Confere os arquivos de som: nomes, quantidade de variações, tamanho dos tiros e créditos.

const DIR := "res://assets/sounds"
const MIN_VARIATIONS := {
	"pistol": 2, "rifle": 3, "reload": 1, "click": 1, "explosion": 2, "hit": 3, "hurt": 2,
	"pickup": 1, "whoosh": 2, "groan": 4, "zombie_rise": 2, "zombie_attack": 2,
	"zombie_hurt": 3, "zombie_death": 3,
	"radio_click": 2, "radio_hiss": 1, "radio_crackle": 4, "radio_squelch": 3,
}

func _initialize() -> void:
	var files := ResourceLoader.list_directory(DIR)
	check(not files.is_empty(), "a pasta %s existe e tem arquivos" % DIR)

	# quantas variações existem de cada nome (nome_1.ogg, nome_2.ogg, ...)
	var found := {}
	for f in files:
		if not f.ends_with(".ogg"):
			check(false, "só arquivos .ogg na pasta de sons: " + f)
			continue
		var base := f.get_basename()
		var cut := base.rfind("_")
		var suffix := base.substr(cut + 1) if cut >= 0 else ""
		check(cut > 0 and suffix.is_valid_int(), "nome no formato <nome>_<n>.ogg: " + f)
		if cut > 0:
			var nm := base.substr(0, cut)
			found[nm] = int(found.get(nm, 0)) + 1
	for nm in MIN_VARIATIONS:
		var have: int = found.get(nm, 0)
		check(have >= MIN_VARIATIONS[nm], "'%s' tem pelo menos %d variações (tem %d)" % [nm, MIN_VARIATIONS[nm], have])

	# tiro de rifle curto, para não embolar no automático (11 tiros/s)
	for f in files:
		if f.begins_with("rifle_") and f.ends_with(".ogg"):
			var s := load(DIR.path_join(f)) as AudioStream
			check(s != null, "carrega " + f)
			if s != null:
				check(s.get_length() <= 1.0, "%s dura no máximo 1,0 s (dura %.2f s)" % [f, s.get_length()])

	# sons do rádio da abertura: estalo curto, squelch (kssh) médio, chiado de fundo longo
	var radio_len := {"radio_crackle_": [0.04, 0.2], "radio_squelch_": [0.15, 0.4], "radio_hiss_": [6.0, 12.0]}
	for f in files:
		for pre in radio_len:
			if f.begins_with(pre) and f.ends_with(".ogg"):
				var rs := load(DIR.path_join(f)) as AudioStream
				check(rs != null, "carrega " + f)
				if rs != null:
					var lim: Array = radio_len[pre]
					check(rs.get_length() >= lim[0] and rs.get_length() <= lim[1], "%s dura de %.2f a %.2f s (dura %.2f s)" % [f, lim[0], lim[1], rs.get_length()])

	# todo arquivo tem crédito
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.txt")
	for f in files:
		check(credits.contains(f), "crédito para " + f)

	finish()
