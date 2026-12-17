extends "res://tools/tests/test_base.gd"
## Testa a lógica do HUD (tempos e estados), sem cena e sem desenho.

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

func _initialize() -> void:
	HudLogic.controls_seen = false

	# --- +N ---
	var l := HudLogic.new()
	l.on_kill()
	check(l.gain == 2, "uma morte dá +2")
	check(l.gain_t == HudLogic.GAIN_TIME, "o +N dura GAIN_TIME")
	check(l.pop_t == HudLogic.POP_TIME, "o número dá um pulo na morte")
	l = HudLogic.new()
	for i in 3:
		l.on_kill()
		l.tick(0.1)
	check(l.gain == 6, "3 mortes seguidas somam +6 (deu +%d)" % l.gain)
	l = HudLogic.new()
	l.on_kill()
	l.tick(0.7)
	l.on_kill()
	check(l.gain == 2, "morte fora da janela de 0,6 s começa um +N novo (deu +%d)" % l.gain)
	l.tick(1.0)
	check(l.gain_t == 0.0, "o tempo do +N não fica negativo")

	# --- pulsar ---
	check(l.pulse(29) == 0.0, "pulse(29) == 0")
	check(l.pulse(30) == 0.0, "pulse(30) == 0")
	check(near(l.pulse(60), 0.5), "pulse(60) == 0,5")
	check(l.pulse(90) == 1.0, "pulse(90) == 1")
	check(l.pulse(500) == 1.0, "pulse(500) == 1")

	# --- mensagens e recorde ---
	l = HudLogic.new()
	l.show_message("+1 GRANADA")
	check(l.strip_text(105, 112) == "+1 GRANADA", "a mensagem aparece na faixa")
	l.tick(1.9)
	check(l.strip_text(105, 112) == "RECORDE 112 · FALTAM 8", "sem mensagem, a faixa mostra o recorde perto (%s)" % l.strip_text(105, 112))
	l.show_message("RÁDIO", HudStyle.CREAM, 4.0)
	check(l.message_t == 4.0 and l.message_color == HudStyle.CREAM, "mensagem com duração e cor próprias")
	check(l.record_hint(102, 112) == "", "longe do recorde: nada")
	check(l.record_hint(103, 112) == "RECORDE 112 · FALTAM 10", "faltam 10")
	check(l.record_hint(112, 112) == "RECORDE 112 · FALTA 1", "falta 1")
	check(l.record_hint(113, 112) == "", "passou do recorde: nada")
	check(l.record_hint(5, 0) == "", "sem recorde: nada")

	# --- novo recorde ---
	l = HudLogic.new()
	l.update_record(112, 112)
	check(l.new_record_t == 0.0, "empatar não é novo recorde")
	l.update_record(113, 112)
	check(l.new_record_t == HudLogic.NEW_RECORD_TIME, "passar o recorde liga NOVO RECORDE")
	l.tick(0.5)
	l.update_record(114, 112)
	check(near(l.new_record_t, 1.5), "NOVO RECORDE não reinicia na mesma partida")
	l = HudLogic.new()
	l.update_record(5, 0)
	check(l.new_record_t == 0.0, "sem recorde anterior não há NOVO RECORDE")

	# --- troca de arma ---
	l = HudLogic.new()
	l.update_weapon("rifle")
	check(l.weapon_flash_t == 0.0, "primeira arma só é guardada")
	l.update_weapon("rifle")
	check(l.weapon_flash_t == 0.0, "mesma arma não pisca")
	l.update_weapon("pistol")
	check(l.weapon_flash_t == HudLogic.WEAPON_FLASH_TIME, "trocar de arma pisca")

	# --- lista de teclas ---
	HudLogic.controls_seen = false
	var a := HudLogic.new()
	a.start_match()
	check(a.controls_t == HudLogic.CONTROLS_TIME, "a primeira partida mostra a lista de teclas")
	var b := HudLogic.new()
	b.start_match()
	check(b.controls_t == 0.0, "as partidas seguintes não mostram")
	b.show_controls()
	check(b.controls_t == HudLogic.CONTROLS_TIME, "show_controls mostra de novo")

	# --- fôlego ---
	l = HudLogic.new()
	l.update_stamina(100, 0.5)
	check(l.stamina_alpha == 0.0, "fôlego cheio desde o começo: arco escondido")
	l.update_stamina(80, 0.2)
	check(l.stamina_alpha == 1.0, "fôlego gasto: arco aparece")
	l.update_stamina(100, 0.5)
	check(l.stamina_alpha == 1.0, "cheio há 0,5 s: arco ainda espera")
	l.update_stamina(100, 0.6)
	check(l.stamina_alpha < 1.0 and l.stamina_alpha > 0.0, "o arco começa a sumir")
	l.update_stamina(100, 0.5)
	check(l.stamina_alpha == 0.0, "o arco some")

	# --- munição ---
	check(HudLogic.ammo_state(30, false) == "ok", "30 balas: ok")
	check(HudLogic.ammo_state(6, false) == "ok", "6 balas: ok")
	check(HudLogic.ammo_state(5, false) == "low", "5 balas: acabando")
	check(HudLogic.ammo_state(1, false) == "low", "1 bala: acabando")
	check(HudLogic.ammo_state(0, false) == "empty", "0 balas: vazio")
	check(HudLogic.ammo_state(0, true) == "reload", "recarregando com 0")
	check(HudLogic.ammo_state(12, true) == "reload", "recarregando com 12")

	# --- vida ---
	var h := HudLogic.health_fill(100, 100)
	check(h.size() == 10 and h.all(func(v): return v == 1.0), "vida cheia: 10 gomos cheios")
	h = HudLogic.health_fill(75, 100)
	check(h.size() == 10 and h[6] == 1.0 and near(h[7], 0.5) and h[8] == 0.0 and h[9] == 0.0, "vida 75: 7 cheios, meio, 2 vazios")
	check(near(HudLogic.health_fill(34, 100)[3], 0.4), "vida 34: o 4º gomo está com 40%")
	h = HudLogic.health_fill(0, 100)
	check(h.size() == 10 and h.all(func(v): return v == 0.0), "vida 0: tudo vazio")

	# --- faixa FASE ---
	l = HudLogic.new()
	l.show_banner(3.0)
	l.tick(1.0)
	check(near(l.banner_t, 2.0), "a faixa FASE conta o tempo")
	l.tick(5.0)
	check(l.banner_t == 0.0, "o tempo da faixa FASE não fica negativo")

	# --- recorde por fase ---
	check(HudLogic.record_label(0) == "—", "sem recorde")
	check(HudLogic.record_label(4) == "FASE 4", "recorde na fase 4")
	check(HudLogic.record_label(8) == "RESGATADO", "quem zerou")
	check(l.phase_hint(3, 8, 3) == "RECORDE FASE 3 · FALTAM 8", "faltam 8 para passar")
	check(l.phase_hint(3, 1, 3) == "RECORDE FASE 3 · FALTA 1", "falta 1 para passar")
	check(l.phase_hint(3, 11, 3) == "", "ainda longe: nada")
	check(l.phase_hint(2, 5, 3) == "", "fase antes do recorde: nada")
	check(l.phase_hint(1, 5, 0) == "", "sem recorde: nada")
	check(l.phase_hint(7, 5, 8) == "", "quem já zerou: nada")

	# --- faixa de mensagens nas fases ---
	l = HudLogic.new()
	check(l.phase_strip(2, 70, 70, 0, 2.4) == "META 70 · COMEÇA EM 3", "contagem da pausa")
	l.show_message("NOVO RECORDE")
	check(l.phase_strip(2, 70, 70, 0, 2.4) == "NOVO RECORDE", "mensagem passa na frente da contagem")
	l = HudLogic.new()
	check(l.phase_strip(3, 8, 100, 3, 0.0) == "RECORDE FASE 3 · FALTAM 8", "na luta, mostra o recorde perto")

	HudLogic.controls_seen = false
	finish()
