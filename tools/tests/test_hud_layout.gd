extends "res://tools/tests/test_base.gd"
## Confere a posição da fita do topo em várias resoluções.

func _initialize() -> void:
	for vs in [Vector2(1600, 900), Vector2(1280, 720), Vector2(2560, 1080)]:
		var r: Rect2 = HudTape.tape_rect(vs)
		check(absf(r.get_center().x - vs.x / 2.0) < 0.01, "%s: fita centralizada" % vs)
		check(absf(r.size.x - vs.x * 0.42) < 0.01, "%s: fita com 42%% da largura" % vs)
		check(r.position.y >= 0.0, "%s: fita não sai pelo topo" % vs)
		check(r.end.y < vs.y * 0.12, "%s: fita só no topo da tela (termina em %.0f)" % [vs, r.end.y])
		var s := HudStyle.scale_for(vs)
		var row := HudTape.row_width(vs, 7, 250, 250)
		check(row > 0.0 and row <= r.size.x - 28.0 * s, "%s: a linha da fase 7 (250/250) cabe na fita (%.0f de %.0f)" % [vs, row, r.size.x])
		check(roundi(HudTape.LABEL_SIZE * s) >= 13, "%s: a letra da fita dá para ler (%d)" % [vs, roundi(HudTape.LABEL_SIZE * s)])
		for id in Weapons.TABLE:
			var wname: String = Weapons.TABLE[id]["name"]
			var w := HudCorners.weapon_width(vs, wname, "360")
			check(w > 0.0 and w <= vs.x * 0.45, "%s: o nome %s cabe no canto (%.0f)" % [vs, wname, w])
	_check_boss_bar()
	_check_corners()
	finish()

func _check_boss_bar() -> void:
	if not ResourceLoader.exists("res://scripts/hud/hud_boss_bar.gd"):
		check(false, "existe o scripts/hud/hud_boss_bar.gd")
		return
	var bar: GDScript = load("res://scripts/hud/hud_boss_bar.gd")
	for vs in [Vector2(1600, 900), Vector2(1280, 720), Vector2(2560, 1080)]:
		var r: Rect2 = bar.bar_rect(vs)
		var s := HudStyle.scale_for(vs)
		check(Rect2(Vector2.ZERO, vs).encloses(r) and absf(r.get_center().x - vs.x / 2.0) < 0.01, "%s: a barra do boss cabe e fica no meio" % vs)
		check(r.position.y - 14.0 * s > HudTape.tape_rect(vs).end.y + 62.0 * s, "%s: a barra fica abaixo da faixa de mensagens" % vs)
	check(bar.fill(3000.0, 6000.0) == 0.5 and bar.fill(-10.0, 6000.0) == 0.0, "a barra enche conforme a vida")

## Cantos de baixo com tudo cheio: 6 granadas, 3 equipamentos, o nome mais comprido e o colete.
func _check_corners() -> void:
	var corners: GDScript = load("res://scripts/hud/hud_corners.gd")
	if not corners.new().has_method("gear_rects"):
		check(false, "os cantos desenham o equipamento e o colete")
		return
	for vs in [Vector2(1600, 900), Vector2(1280, 720), Vector2(2560, 1080)]:
		var screen := Rect2(Vector2.ZERO, vs)
		var all: Array = corners.grenade_rects(vs, 6) + corners.gear_rects(vs, 6, 3)
		for id in Weapons.TABLE:
			var name_rect: Rect2 = corners.name_rect(vs, Weapons.TABLE[id]["name"], "360")
			check(all.all(func(r: Rect2) -> bool: return screen.encloses(r) and not r.intersects(name_rect)), "%s: granadas e equipamento não cobrem %s" % [vs, Weapons.TABLE[id]["name"]])
		for i in all.size():
			for j in range(i + 1, all.size()):
				check(not (all[i] as Rect2).intersects(all[j]), "%s: ícones %d e %d separados" % [vs, i, j])
		var armor: Rect2 = corners.armor_rect(vs)
		var health: Rect2 = corners.health_rect(vs)
		check(screen.encloses(armor) and not armor.intersects(health), "%s: o colete fica acima da vida" % vs)
		check(armor.end.y <= health.position.y, "%s: sem cobrir a palavra VIDA" % vs)
