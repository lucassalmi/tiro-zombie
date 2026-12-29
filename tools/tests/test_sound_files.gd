extends "res://tools/tests/test_base.gd"
## Confere os arquivos de som: nomes, quantidade de variações, tamanho dos tiros e créditos.

const DIR := "res://assets/sounds"
const MIN_VARIATIONS := {
	"pistol": 2, "rifle": 3, "reload": 1, "click": 1, "explosion": 2, "hit": 3, "hurt": 2,
	"pickup": 1, "whoosh": 2, "groan": 4, "zombie_rise": 2, "zombie_attack": 2,
	"zombie_hurt": 3, "zombie_death": 3,
	"radio_click": 2, "radio_hiss": 1, "radio_crackle": 4, "radio_squelch": 3,
	"ak": 3, "shotgun": 3, "shotgun_combat": 3, "bullpup": 2, "bullpup_big": 2,
	"mag_out": 1, "mag_in": 1, "bolt": 1, "pistol_mag_out": 1, "pistol_mag_in": 1, "pistol_bolt": 1, "pump": 3, "shell": 1, "dry_fire": 1, "ammo_pickup": 1,
	"boss_roar_long": 1, "boss_roar": 6, "boss_hit": 1, "boss_pain": 3, "boss_death": 1, "boss_crash": 1,
	"ground_rumble": 1, "ground_burst": 1, "tunnel_groan": 4,
	"rei_scream_long": 1, "rei_scream": 3, "rei_pain": 3, "rei_death": 1, "rei_spit": 3, "rei_splat": 2, "spore_burst": 3,
	"step_concrete": 5, "step_grass": 5,
	"molotov_break": 2, "bottle_tap": 3, "mine_arm": 1, "fire_ignite": 1, "fire_loop": 1, "burster_swell": 2, "burster_pop": 2,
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

	# o gemido do túnel dura uns 4 s (o plano 8 conta 4,0 s entre um e outro)
	for f in files:
		if f.begins_with("tunnel_groan_") and f.ends_with(".ogg"):
			var tg := load(DIR.path_join(f)) as AudioStream
			check(tg != null and tg.get_length() >= 3.2 and tg.get_length() <= 4.2, "%s dura de 3,2 a 4,2 s (dura %.2f s)" % [f, tg.get_length() if tg != null else -1.0])

	# o inchar acompanha o aviso do estourador e não sobra por cima do estouro
	for f in files:
		if f.begins_with("burster_swell_") and f.ends_with(".ogg"):
			var sw := load(DIR.path_join(f)) as AudioStream
			check(sw != null and absf(sw.get_length() - Zombie.SWELL_TIME) <= 0.1, "%s dura o tempo do inchaço" % f)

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

	# sons das armas novas: automáticas curtas, escopeta um pouco maior, mecânica bem curta
	var max_len := {"ak": 1.0, "bullpup": 1.0, "bullpup_big": 1.0, "shotgun": 1.6, "shotgun_combat": 1.6}
	for nm in ["mag_out", "mag_in", "bolt", "pistol_mag_out", "pistol_mag_in", "pistol_bolt", "pump", "shell", "dry_fire", "ammo_pickup"]:
		max_len[nm] = 0.6
	for f in files:
		if not f.ends_with(".ogg"):
			continue
		var nm: String = f.get_basename().substr(0, f.get_basename().rfind("_"))
		if max_len.has(nm):
			var ws := load(DIR.path_join(f)) as AudioStream
			check(ws != null, "carrega " + f)
			if ws != null:
				check(ws.get_length() <= max_len[nm], "%s dura no máximo %.1f s (dura %.2f s)" % [f, max_len[nm], ws.get_length()])
	# a explosão da granada é a nova, mais longa (2,3 s e a variação 6% mais grave)
	for f in files:
		if f.begins_with("explosion_") and f.ends_with(".ogg"):
			var ex := load(DIR.path_join(f)) as AudioStream
			check(ex != null, "carrega " + f)
			if ex != null:
				check(ex.get_length() >= 2.2 and ex.get_length() <= 2.6, "%s dura de 2,2 a 2,6 s (dura %.2f s)" % [f, ex.get_length()])
	for id in Weapons.TABLE:
		var snd: String = Weapons.TABLE[id]["sound"]
		check(found.get(snd, 0) >= 1, "a arma %s tem o som '%s'" % [id, snd])

	# todo arquivo tem crédito
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.txt")
	# os passos, a chuva e os equipamentos ficam fora até o dono abrir o assunto dos créditos (os planos mandam não mexer neles)
	var no_credit_yet := ["step_", "rain_", "molotov_", "bottle_", "fire_", "mine_", "burster_"]
	for f in files:
		if not no_credit_yet.any(func(pre: String) -> bool: return f.begins_with(pre)):
			check(credits.contains(f), "crédito para " + f)

	finish()
