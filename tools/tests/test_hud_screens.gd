extends "res://tools/tests/test_base.gd"
## Confere os textos das telas do HUD (lista de teclas, pausa e morte).

func _initialize() -> void:
	check(HudScreens.SPORE_LINE == "CADA INFECTADO MORTO SOLTA ESPOROS: +2", "frase da história")
	check(HudScreens.CONTROLS.size() == 9, "9 linhas na lista de teclas")
	var all := [HudScreens.SPORE_LINE]
	for row in HudScreens.CONTROLS:
		all.append(row[0])
		all.append(row[1])
	for line in HudScreens.death_lines(1, 2, 3):
		all.append(line)
	for line in HudScreens.phase_death_lines(1, 2.0, 3) + HudScreens.victory_lines(1, 2.0):
		all.append(line)
	all.append(HudScreens.death_subtitle(2, 1))
	all.append(HudScreens.death_subtitle(2, 5))
	for t in all:
		check(not String(t).to_upper().contains("ZUMBI"), "sem a palavra zumbi: " + t)
	check(HudScreens.death_lines(87, 41, 112) == ["MÁXIMO DE INFECTADOS  87", "MORTES  41", "RECORDE  112"], "linhas da tela de morte")

	check(HudScreens.time_text(0.0) == "0:00", "tempo zero")
	check(HudScreens.time_text(61.9) == "1:01", "1 min e 1 s")
	check(HudScreens.time_text(3725.0) == "62:05", "os minutos passam de 59")
	check(HudScreens.death_subtitle(3, 12) == "FASE 3 · FALTAVAM 12 INFECTADOS", "faltavam 12")
	check(HudScreens.death_subtitle(3, 1) == "FASE 3 · FALTAVA 1 INFECTADO", "faltava 1")
	check(HudScreens.death_subtitle(2, 70) == "FASE 2 · FALTAVAM 70 INFECTADOS", "faltavam 70")
	check(HudScreens.phase_death_lines(157, 754.0, 4) == ["MORTES  157", "TEMPO  12:34", "RECORDE  FASE 4"], "linhas da morte nas fases")
	check(HudScreens.victory_lines(960, 1500.0) == ["MORTES  960", "TEMPO  25:00"], "linhas da vitória")
	finish()
