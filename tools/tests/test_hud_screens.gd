extends "res://tools/tests/test_base.gd"
## Confere os textos das telas do HUD (lista de teclas, pausa e morte).

func _initialize() -> void:
	check(HudScreens.SPORE_LINE == "A HORDA VEM EM ONDAS PELAS BRECHAS DO MURO", "frase da história")
	check(HudScreens.CONTROLS.size() == 12, "12 linhas na lista de teclas")
	var all := [HudScreens.SPORE_LINE]
	for row in HudScreens.CONTROLS:
		all.append(row[0])
		all.append(row[1])
	for line in HudScreens.death_lines(1, 2, 3):
		all.append(line)
	for t in all:
		check(not String(t).to_upper().contains("ZUMBI"), "sem a palavra zumbi: " + t)
	check(HudScreens.death_lines(87, 41, 112) == ["MÁXIMO DE INFECTADOS  87", "MORTES  41", "RECORDE  112"], "linhas da tela de morte")
	finish()
