extends SceneTree
## Confere as tabelas dos mapas (a conta está em scripts/arena/map_check.gd).
##
## Uso: godot --headless --path . -s res://tools/mapa_check.gd -- [base|mercado|todos]
##      godot --headless --path . -s res://tools/mapa_check.gd -- sugerir <mapa>
## "sugerir" lista onde cabem brechas livres em cada muro e onde há espaço para o soldado nascer.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] == "sugerir":
		_sugerir(String(args[1]))
		quit(0)
		return
	var quais: Array = ArenaLayout.MAP_IDS if args.is_empty() or args[0] == "todos" else [args[0]]
	var total := 0
	for id in quais:
		var problemas := MapCheck.problems(String(id))
		total += problemas.size()
		print("")
		print("== %s (%s) ==" % [ArenaLayout.map_name(), id])
		print("  peças: %d  (com colisão: %d)  brechas: %d" % [
			ArenaLayout.pieces().size(), ArenaLayout.obstacles().size(), ArenaLayout.gates().size()])
		for p in problemas:
			print("  ! " + p)
	print("")
	print("problemas: %d" % total)
	quit(1 if total > 0 else 0)

## Para cada muro, mostra os trechos onde dá para abrir uma brecha sem nada na frente,
## e os pontos livres mais perto do meio para o soldado nascer.
func _sugerir(id: String) -> void:
	ArenaLayout.use(id)
	print("== sugestões para %s ==" % ArenaLayout.map_name())
	for lado in ["norte", "sul", "oeste", "leste"]:
		print("  %s: %s" % [lado, _trechos_livres(lado)])
	print("  nascimento do soldado:")
	var achados := 0
	for raio in [0.0, 3.0, 6.0, 9.0, 12.0]:
		for volta in 12:
			if achados >= 4:
				return
			if raio == 0.0 and volta > 0:
				continue
			var a := TAU * volta / 12.0
			var p := Vector3(cos(a) * raio, 0, sin(a) * raio)
			if MapCheck.circle_free(p, MapCheck.RAIO_NASCIMENTO):
				print("    livre em (%.1f, %.1f)" % [p.x, p.z])
				achados += 1
	if achados == 0:
		print("    nenhum ponto com %.1f m livres" % MapCheck.RAIO_NASCIMENTO)

func _trechos_livres(lado: String) -> String:
	var livres: Array[String] = []
	var inicio := 999.0
	var ultimo := 999.0
	for passo in range(-24, 25):
		var onde := float(passo)
		if MapCheck.corridor_free(lado, onde):
			if inicio > 900.0:
				inicio = onde
			ultimo = onde
		elif inicio < 900.0:
			if ultimo - inicio >= 4.0:
				livres.append("%.0f..%.0f (meio %.1f)" % [inicio, ultimo, (inicio + ultimo) * 0.5])
			inicio = 999.0
	if inicio < 900.0 and ultimo - inicio >= 4.0:
		livres.append("%.0f..%.0f (meio %.1f)" % [inicio, ultimo, (inicio + ultimo) * 0.5])
	return ", ".join(livres) if not livres.is_empty() else "nenhum trecho livre"
