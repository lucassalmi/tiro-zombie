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
		for id in Weapons.TABLE:
			var wname: String = Weapons.TABLE[id]["name"]
			var w := HudCorners.weapon_width(vs, wname, "360")
			check(w > 0.0 and w <= vs.x * 0.45, "%s: o nome %s cabe no canto (%.0f)" % [vs, wname, w])
	finish()
