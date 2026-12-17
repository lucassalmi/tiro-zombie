extends "res://tools/tests/test_base.gd"
## Testa a campanha dentro do jogo: começo, +2 até o total, pausa, vitória, recorde e reinício.
## Rodar com: --fixed-fps 60

const RECORD := "user://teste_recorde_fase.txt"

var main: Node

func _frames(n: int) -> void:
	for i in n:
		if not main.player.dead:
			main.player.health = main.player.max_health # o soldado não pode morrer na espera
		await process_frame

func _new_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await _frames(10)

func _wait_zombie() -> Zombie:
	for i in 600:
		if main.alive_count() > 0:
			break
		await _frames(1)
	check(main.alive_count() > 0, "nasceu um infectado")
	return get_nodes_in_group("zombies")[0]

func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

## Fecha a fase n matando o último do total.
func _close_phase(n: int, z: Zombie) -> void:
	main.campaign.phase_kills = Phases.get_phase(n)["goal"] - 1
	main._on_zombie_killed(z)

## Abre e fecha a loja sem esperar.
func _pass_shop() -> void:
	main.open_shop()
	main.close_shop()

func _real_record() -> String:
	var path: String = load("res://scripts/main.gd").BEST_PATH
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "(sem arquivo)"

func _record_text() -> String:
	return FileAccess.get_file_as_string(RECORD) if FileAccess.file_exists(RECORD) else ""

func _write_record(t: String) -> void:
	var f := FileAccess.open(RECORD, FileAccess.WRITE)
	f.store_string(t)
	f.close()

func _delete_record() -> void:
	if FileAccess.file_exists(RECORD):
		DirAccess.remove_absolute(RECORD)

func _initialize() -> void:
	await process_frame
	var real_before := _real_record()
	_delete_record()
	_test_args()
	await _new_main()
	await _test_start_and_plus_two()
	await _test_break()
	await _test_cap_and_victory()
	await _test_record()
	_test_hint_best()
	main.queue_free()
	await process_frame
	await _test_dead_soldier_and_restart()
	_delete_record()
	check(_real_record() == real_before, "o teste não mexe no recorde de verdade")
	finish()

func _test_args() -> void:
	var ms: GDScript = load("res://scripts/main.gd")
	var cases := [[["--fase=4"], 4], [[], 1], [["--fase=x"], 1], [["--fase=99"], 7], [["saida.txt"], 1], [["--fase="], 1]]
	for c in cases:
		var got: int = ms.parse_phase_arg(PackedStringArray(c[0]))
		check(got == c[1], "parse_phase_arg(%s) == %d (deu %d)" % [c[0], c[1], got])
	check(ms.has_phase_arg(PackedStringArray(["--fase=1"])), "--fase=1 é teste")
	check(ms.has_phase_arg(PackedStringArray(["--fase=x"])), "--fase=x também é teste")
	check(not ms.has_phase_arg(PackedStringArray()), "sem argumento não é teste")
	check(not ms.has_phase_arg(PackedStringArray(["saida.txt"])), "arquivo de saída não é teste")

func _test_start_and_plus_two() -> void:
	var c: Campaign = main.campaign
	check(c.phase == 1 and c.state == "fight" and c.called == 2, "começa na fase 1 com 2 chamados")
	check(main.infected_count() == 2, "2 infectados no começo (deu %d)" % main.infected_count())
	check(main.record_enabled == false and main.dev_run == false, "carregado por teste não grava recorde")

	await _wait_zombie()
	main.start_phase(2)
	check(main.pending == 4 and c.called == 4, "a fase 2 começa com 4")
	check(main.alive_count() == 0, "start_phase tira os vivos")
	check(main.hud.logic.banner_t == 3.0, "faixa FASE por 3 s")

	var z := await _wait_zombie()
	var k: int = main.kills
	var p: int = main.pending
	main._on_zombie_killed(z)
	check(main.kills == k + 1, "morte conta")
	check(main.pending == p + 2, "morte chama mais 2")
	check(c.phase_kills == 1 and c.called == 6, "conta 1 na fase, 6 chamados")

	c.called = 70
	p = main.pending
	main._on_zombie_killed(z)
	check(main.pending == p, "com o total já chamado, a fila não cresce")

func _test_break() -> void:
	var c: Campaign = main.campaign
	var player: Player = main.player
	var z := await _wait_zombie()
	player.ammo["rifle"] = 3
	player.health = 50.0
	var g2: int = Phases.get_phase(2)["goal"]
	var g3: int = Phases.get_phase(3)["goal"]
	main.hud.logic.pop_t = 0.0
	_close_phase(2, z)
	check(c.phase == 3 and c.state == "shop" and main.pending == 0, "fecha a fase 2 e vai para a loja")
	check(player.ammo["rifle"] == 30 and player.reserve["rifle"] == player.max_reserve["rifle"], "pausa enche pente e reserva")
	check(is_equal_approx(player.health, 80.0), "pausa dá +30 de vida (%.0f)" % player.health)
	check(not main.hud.logic.banner_on(), "na espera da loja não há faixa")
	check(c.done_phase == 2 and HudTape.row_numbers(c) == [2, g2, g2], "a fita mostra a fase 2 completa")
	check(main.hud.logic.pop_t > 0.0, "o último kill faz o número pular")
	_clear_zombies()
	main.open_shop()
	main.close_shop()
	check(c.state == "break" and main.hud.logic.banner_t == 6.0 and not paused, "fechada a loja, começa a pausa com a faixa FASE")

	var k: int = main.kills
	main._on_zombie_killed(z)
	check(main.kills == k + 1 and main.pending == 0 and c.phase_kills == 0, "morte na pausa só conta nas MORTES")

	var left := c.break_t
	var banner: float = main.hud.logic.banner_t
	paused = true
	await _frames(30)
	check(c.break_t == left, "o Esc congela a pausa entre fases")
	check(main.hud.logic.banner_t == banner, "o Esc congela a faixa")
	paused = false
	await _frames(300)
	check(c.state == "break" and main.alive_count() == 0, "ninguém nasce antes da hora")
	check(main.hud.logic.banner_on(), "a faixa FASE aparece no resto da pausa")
	await _frames(72)
	check(c.state == "fight" and c.called == 4, "depois de 6 s a fase 3 começa com 4")
	check(c.done_phase == 0 and HudTape.row_numbers(c) == [3, 0, g3], "a fita volta para a fase nova zerada")

func _test_cap_and_victory() -> void:
	var c: Campaign = main.campaign
	var player: Player = main.player
	main.start_phase(1)
	main.pending = 100
	await _frames(480)
	check(main.alive_count() <= 40, "fase 1: no máximo 40 vivos (%d)" % main.alive_count())
	check(main.alive_count() >= 35, "fase 1: os vivos chegam perto do limite (%d)" % main.alive_count())

	main.start_phase(7)
	var z := await _wait_zombie()
	var g7: int = Phases.get_phase(7)["goal"]
	main.hud.logic.pop_t = 0.0
	_close_phase(7, z)
	check(c.state == "won" and main.pending == 0, "o último da fase 7 ganha")
	check(main.hud.logic.pop_t > 0.0 and HudTape.row_numbers(c) == [7, g7, g7], "na vitória o número pula e fica completo")
	check(player.controls_locked, "soldado travado na vitória")
	_clear_zombies()
	player.health = 20.0
	main.explode(player.global_position)
	check(player.health >= 20.0 and not player.dead, "a própria granada não mata depois da vitória")
	Input.action_press("pause")
	await _frames(3)
	Input.action_release("pause")
	await _frames(2)
	check(not paused, "Esc não pausa depois de ganhar")

func _test_record() -> void:
	var c: Campaign = main.campaign
	main.best_path = RECORD
	main.record_enabled = true
	main.best_phase = 0
	main.start_phase(1)
	var z := await _wait_zombie()
	_close_phase(1, z)
	_pass_shop()
	check(_record_text() == "2", "fechar a fase 1 grava 2 (%s)" % _record_text())
	check(main.best_phase == 0, "o recorde da tela não muda durante a partida")
	check(main.record_now() == 2, "record_now é a fase alcançada")

	_write_record("57")
	main._load_best()
	check(main.best_phase == 0, "arquivo com lixo não vira recorde")
	main.start_phase(7)
	_close_phase(7, z)
	check(main.record_now() == 8, "zerou")
	check(_record_text() == "8", "grava por cima do lixo (%s)" % _record_text())

	main.best_phase = 2
	main.start_phase(1)
	_close_phase(1, z)
	_pass_shop()
	check(main.hud.logic.message != "NOVO RECORDE", "igualar a fase do recorde não é novo recorde")
	check(_record_text() == "8", "nunca grava um recorde menor")
	main.best_phase = 1
	main.start_phase(1)
	_close_phase(1, z)
	check(main.hud.logic.message != "NOVO RECORDE", "o aviso de recorde espera a loja")
	_pass_shop()
	check(main.hud.logic.message == "NOVO RECORDE", "entrar numa fase inédita avisa")

	_delete_record()
	main.record_enabled = false
	main.start_phase(1)
	_close_phase(1, z)
	_pass_shop()
	check(_record_text() == "", "recorde desligado não cria o arquivo")

## O aviso "RECORDE FASE N" não aparece numa partida que não grava (Jogar fase.bat).
func _test_hint_best() -> void:
	main.best_phase = 3
	main.dev_run = true
	check(main.hint_best() == 0, "testando uma fase não há aviso de recorde")
	main.dev_run = false
	check(main.hint_best() == 3, "no jogo normal o aviso usa o recorde")
	main.best_phase = 0

## A granada que ainda estava no ar não faz a campanha andar; e Enter recomeça depois de ganhar.
func _test_dead_soldier_and_restart() -> void:
	await _new_main()
	var c: Campaign = main.campaign
	var z := await _wait_zombie()
	c.phase_kills = 49
	main.player.take_damage(999.0)
	var k: int = main.kills
	main._on_zombie_killed(z)
	check(main.kills == k + 1, "a morte ainda conta nas MORTES")
	check(c.phase == 1 and c.phase_kills == 49 and c.state == "fight", "soldado morto não passa de fase")
	check(main.player.health == 0.0, "e não recupera vida")
	main.queue_free()
	await process_frame

	await _new_main()
	current_scene = main
	# a cena recarregada é a "atual" e grava recorde: troca o arquivo antes do _ready dela
	var redirect := func(n: Node):
		if n.scene_file_path == "res://scenes/main.tscn":
			n.best_path = RECORD
	node_added.connect(redirect)
	z = await _wait_zombie()
	main.start_phase(7)
	z = await _wait_zombie()
	_close_phase(7, z)
	var old := main
	Input.action_press("restart")
	await process_frame
	await process_frame
	Input.action_release("restart")
	for i in 10:
		await process_frame
	check(not is_instance_valid(old) and current_scene != null, "Enter recomeça depois de ganhar")
	if current_scene != null:
		check(current_scene.campaign.phase == 1, "recomeça na fase 1")
		check(current_scene.record_enabled and _record_text() == "1", "a partida aberta pelo jogo grava o recorde")
		current_scene.queue_free()
	node_added.disconnect(redirect)
	await process_frame
