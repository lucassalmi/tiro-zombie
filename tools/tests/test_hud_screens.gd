extends "res://tools/tests/test_base.gd"
## Confere os textos das telas do HUD (lista de teclas, pausa e morte).

func _initialize() -> void:
	check(HudScreens.SPORE_LINE == "CADA INFECTADO MORTO SOLTA ESPOROS: +2", "frase da história")
	check(HudScreens.CONTROLS.size() == 10, "10 linhas na lista de teclas")
	check(HudScreens.CONTROLS.has(["1 / 2 / 3", "PISTOLA / ARMAS PRINCIPAIS"]), "a linha das armas mostra a tecla da segunda principal")
	var all := [HudScreens.SPORE_LINE]
	for row in HudScreens.CONTROLS:
		all.append(row[0])
		all.append(row[1])
	for line in HudScreens.phase_death_lines(1, 2.0, 3):
		all.append(line)
	all.append(RescueRules.RUN_TEXT)
	all.append(RescueRules.START_MESSAGE)
	all.append(RescueRules.death_text(23.0, false))
	all.append(RescueRules.death_text(1.0, false))
	all.append(RescueRules.death_text(0.0, true))
	all.append(HudScreens.death_subtitle(2, 1))
	all.append(HudScreens.death_subtitle(2, 5))
	for t in all:
		check(not String(t).to_upper().contains("ZUMBI"), "sem a palavra zumbi: " + t)

	check(HudScreens.time_text(0.0) == "0:00", "tempo zero")
	check(HudScreens.time_text(61.9) == "1:01", "1 min e 1 s")
	check(HudScreens.time_text(3725.0) == "62:05", "os minutos passam de 59")
	check(HudScreens.death_subtitle(3, 12) == "FASE 3 · FALTAVAM 12 INFECTADOS", "faltavam 12")
	check(HudScreens.death_subtitle(3, 1) == "FASE 3 · FALTAVA 1 INFECTADO", "faltava 1")
	check(HudScreens.death_subtitle(2, 70) == "FASE 2 · FALTAVAM 70 INFECTADOS", "faltavam 70")
	check(HudScreens.phase_death_lines(157, 754.0, 4) == ["MORTES  157", "TEMPO  12:34", "RECORDE  FASE 4"], "linhas da morte nas fases")
	check(HudScreens.death_subtitle(3, 0, "O ABOMINAÇÃO") == "FASE 3 · FALTAVA O ABOMINAÇÃO", "morreu na luta com o boss")
	check(HudScreens.death_footer(6) == "ENTER PARA VOLTAR À FASE 5", "morreu na 6, o rodapé manda para a 5")
	check(HudScreens.death_footer(2) == "ENTER PARA VOLTAR À FASE 1", "morreu na 2, o rodapé manda para a 1")
	check(HudScreens.death_footer(1) == "ENTER PARA RECOMEÇAR A FASE 1", "na fase 1, recomeça a 1")
	check(HudStyle.label().has_char("À".unicode_at(0)), "a letra do rodapé tem o À")
	finish()
